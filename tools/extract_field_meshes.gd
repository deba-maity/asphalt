extends SceneTree

func _initialize() -> void: call_deferred("bake")

func bake() -> void:
	for id in ["rama","maricha","portrait"]:
		var document:=GLTFDocument.new()
		var state:=GLTFState.new()
		state.create_animations=false
		var input:=ProjectSettings.globalize_path("res://../tools/cache/chapter-field/"+id+".glb")
		var result:=document.append_from_file(input,state)
		if result!=OK:
			push_error("Could not import field geometry "+id)
			quit(1); return
		var actor:=document.generate_scene(state)
		var pieces:=actor.find_children("*","MeshInstance3D",true,false)
		if actor is MeshInstance3D: pieces.append(actor)
		if pieces.size()!=1:
			push_error("Expected one mesh on "+id)
			quit(1); return
		var piece:=pieces[0] as MeshInstance3D
		var mesh:=piece.mesh
		mesh.surface_set_material(0,null)
		result=ResourceSaver.save(mesh,"res://actors/"+id+"-field.res",ResourceSaver.FLAG_COMPRESS)
		actor.free()
		if result!=OK:
			push_error("Could not save "+id)
			quit(1); return
		print("FIELD ",id," ",mesh.surface_get_array_len(0)," vertices")
	quit()
