extends SceneTree
## Export original head surfaces and WebGL morph texels from the import cache.
## Run with the desktop project, which retains both versions of each head.
const Files:=preload("res://mithila/space/assets.gd")
const ROLES:=["rama","lakshmana","sita","vishvamitra","janaka","dasharatha","ketu","malini"]

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if not args or OS.has_feature("web"):
		quit(2)
		return
	var report:={}
	for role:String in ROLES:
		if args.size()>1 and not args.has(role):continue
		var direct:String=Files.files(role,"road")[1]
		var web:String=Files.BASE+("road-" if role=="rama" else "")+role+"-expressions.scn"
		var base_node:Node3D=load(direct).instantiate()
		var web_node:Node3D=load(web).instantiate()
		var normal:Mesh=base_node.find_children("*","MeshInstance3D",true,false)[0].mesh
		var packed:Mesh=web_node.find_children("*","MeshInstance3D",true,false)[0].mesh
		var mesh:=normal as ArrayMesh
		var shapes:=mesh.surface_get_blend_shape_arrays(0)
		var src:=normal.surface_get_arrays(0)
		var dst:=packed.surface_get_arrays(0)
		var lookup:PackedVector2Array=dst[Mesh.ARRAY_TEX_UV2]
		var texture:Image=packed.get_meta("deltas")
		var channels:PackedStringArray=packed.get_meta("channels")
		var count:int=src[Mesh.ARRAY_VERTEX].size()
		if channels.size()!=28 or shapes.size()!=28 or texture.get_width()!=768 or texture.get_format()!=Image.FORMAT_RGBAH:
			push_error(role+" has different morph formats")
			quit(1)
			return
		if src[Mesh.ARRAY_INDEX]!=dst[Mesh.ARRAY_INDEX] or src[Mesh.ARRAY_TEX_UV]!=dst[Mesh.ARRAY_TEX_UV] or lookup.size()!=count:
			push_error(role+" has different topology or texture coordinates")
			quit(1)
			return
		var file:=FileAccess.open(args[0].path_join(role+"-faces.bin"),FileAccess.WRITE)
		file.store_buffer(lookup.to_byte_array())
		file.store_buffer(texture.get_data())
		for frame:Array in [src,dst]+shapes:
			file.store_buffer(frame[Mesh.ARRAY_VERTEX].to_byte_array())
			file.store_buffer(frame[Mesh.ARRAY_NORMAL].to_byte_array())
			file.store_buffer(frame[Mesh.ARRAY_TANGENT].to_byte_array())
		file.close()
		for i in channels.size():
			if channels[i]!=mesh.get_blend_shape_name(i):
				push_error(role+" has mismatched channel order")
				quit(1)
				return
		report[role]={"count":count,"height":texture.get_height(),"channels":channels,"scale":packed.get_meta("delta_scale",1.)}
		print(role," verified surface order, writing ",count," vertices and ",texture.get_height()," texel rows")
		base_node.free()
		web_node.free()
	var stream:=FileAccess.open(args[0].path_join("cast-morphs.json"),FileAccess.WRITE)
	stream.store_string(JSON.stringify(report))
	stream.close()
	quit()
