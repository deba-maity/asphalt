## Build only the static architecture, tree crowns and flower beds.
## No film needs a cast, a director, a save or a playable scene.
extends RefCounted
const FILES=preload("res://mithila/space/assets.gd")
const FILM=preload("res://mithila/space/promise/film_grove.gd")
const CEREMONY=preload("res://mithila/space/scenery/ceremony.gd")
const OMIT=["DistantHillPainting","River","MarbleCourt","Riverbank"]


static func create(root:Node,place:String) -> Node3D:
	var cache:={}
	for key in [FILES.SPRAYS,FILES.BOUGH,FILES.ARBOUR,FILES.HEAVENS]+FILES.SCENERY.files_for(place):
		cache[key]=load(key)
	var hall:Node3D=load(FILES.environment_path(place)).instantiate()
	root.add_child(hall)
	for mesh:MeshInstance3D in hall.find_children("*","MeshInstance3D",true,false):
		if mesh.name in OMIT or str(mesh.name).ends_with("-colonly"):
			mesh.free()
	var garden:=FILM.new()
	garden.build(hall,cache,place=="road",.0)
	CEREMONY.assemble(hall,cache,place,.0)
	if place=="wedding":
		# Include the altar and cloth canopy at their final transforms.
		var pavilion:Node3D=load(FILES.BASE+"wedding-pavilion.glb").instantiate()
		root.add_child(pavilion)
		for part:MeshInstance3D in pavilion.find_children("*","MeshInstance3D",true,false):
			part.reparent(hall,true)
		pavilion.free()
	return hall


static func surfaces(hall:Node3D) -> Array:
	var models:=[]
	for node in hall.get_children():
		var mesh:Mesh
		var poses:=[]
		var overrides:Material
		if node is MeshInstance3D:
			mesh=node.mesh
			poses.append(node.transform)
			overrides=node.material_override
		elif node is MultiMeshInstance3D:
			var batch:MultiMesh=node.multimesh
			mesh=batch.mesh
			overrides=node.material_override
			if batch.visible_instance_count==0 or batch.instance_count>500:continue
			for i in batch.instance_count:
				poses.append(node.transform*batch.get_instance_transform(i))
		else:
			continue
		for i in mesh.get_surface_count():
			var mat:=overrides
			if mat==null:
				if node is MeshInstance3D:mat=node.get_active_material(i)
				else:mat=mesh.surface_get_material(i)
			var soft:bool=mat is ShaderMaterial and mat.shader==preload("res://mithila/space/promise/bough.gdshader")
			models.append([node,mesh,i,poses,soft])
	return models
