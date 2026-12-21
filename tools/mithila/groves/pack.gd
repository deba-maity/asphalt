extends SceneTree

# A resource containing only shared mesh data. The district attaches its
# own lighting, fog, wind and palette to shallow duplicates at load time.
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var stride:=14 if args.size()>2 else 12
	var src:=FileAccess.open(args[0],FileAccess.READ)
	var library:=Resource.new()
	var total:=0
	for i in src.get_32():
		var key:=src.get_32()
		var vertices:=src.get_32()
		var faces:=src.get_32()
		var id:=src.get_buffer(key).get_string_from_ascii()
		var stream:=src.get_buffer(vertices*stride*4).to_float32_array()
		var pos:=PackedVector3Array()
		var normal:=PackedVector3Array()
		var uv:=PackedVector2Array()
		var dye:=PackedColorArray()
		var light:=PackedVector2Array()
		for k in vertices:
			var n:=stride*k
			if stride>12:light.append(Vector2(stream[n+12],stream[n+13]))
			pos.append(Vector3(stream[n],stream[n+1],stream[n+2]))
			normal.append(Vector3(stream[n+3],stream[n+4],stream[n+5]))
			uv.append(Vector2(stream[n+6],stream[n+7]))
			dye.append(Color(stream[n+8],stream[n+9],stream[n+10],stream[n+11]))
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=pos
		arrays[Mesh.ARRAY_NORMAL]=normal
		arrays[Mesh.ARRAY_TEX_UV]=uv
		if stride>12:arrays[Mesh.ARRAY_TEX_UV2]=light
		arrays[Mesh.ARRAY_COLOR]=dye
		arrays[Mesh.ARRAY_INDEX]=src.get_buffer(faces*12).to_int32_array()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.resource_name=id
		library.set_meta(id,mesh)
		total+=faces
	if src.get_position()!=src.get_length():
		quit(1)
		return
	print(library.get_meta_list().size()," scenery meshes, ",total," triangles")
	quit(ResourceSaver.save(library,args[1],ResourceSaver.FLAG_COMPRESS))
