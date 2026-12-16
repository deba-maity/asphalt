extends SceneTree

# Inspect the actual imported scene. An import setting alone does not
# show which skinned surfaces acquired lower-resolution index buffers.
const Files:=preload("res://mithila/space/assets.gd")

func _initialize()->void:
	for pair:Array in [["rama","road"],["lakshmana","road"],["sita","wedding"],["janaka","janaka"],["vishvamitra","road"]]:
		var asset:String=Files.files(pair[0],pair[1])[0]
		var actor:Node3D=load(asset).instantiate()
		print(asset.get_file())
		for obj:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			if not obj.skin:continue
			var mesh:=obj.mesh
			var first:=mesh.surface_get_material(0)
			if "--summary" in OS.get_cmdline_user_args():
				print("  ",obj.name," ",mesh.get_surface_count()," surfaces, ",first.resource_name)
				continue
			var surfaces:Array=mesh.get("_surfaces")
			for index in mesh.get_surface_count():
				var mat:=mesh.surface_get_material(index)
				var report:Array=[]
				var data:Dictionary=surfaces[index]
				var levels:Array=data.get("lods",[])
				for k in range(0,levels.size(),2):
					var entry:PackedByteArray=levels[k+1]
					var width:int=2 if mesh.surface_get_array_len(index)<65536 else 4
					report.append([snappedf(levels[k],.00001),int(float(entry.size())/(width*3.))])
				print(mat.resource_name," ",mesh.surface_get_array_len(index)," verts ",int(mesh.surface_get_array_index_len(index)/3.)," faces ",report)
		actor.free()
	quit()