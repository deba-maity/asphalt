extends SceneTree

# The production pack contains only an indexed surface per moving part.
func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	var src:=FileAccess.open(args[0],FileAccess.READ)
	var library:=Resource.new()
	var total:=0
	for i in src.get_32():
		var key:=src.get_32()
		var vertices:=src.get_32()
		var faces:=src.get_32()
		var id:=src.get_buffer(key).get_string_from_ascii()
		var data:=src.get_buffer(vertices*40).to_float32_array()
		var pos:=PackedVector3Array()
		var normal:=PackedVector3Array()
		var dye:=PackedColorArray()
		for k in vertices:
			var n:=10*k
			pos.append(Vector3(data[n],data[n+1],data[n+2]))
			normal.append(Vector3(data[n+3],data[n+4],data[n+5]))
			dye.append(Color(data[n+6],data[n+7],data[n+8],data[n+9]))
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=pos
		a[Mesh.ARRAY_NORMAL]=normal
		a[Mesh.ARRAY_COLOR]=dye
		a[Mesh.ARRAY_INDEX]=src.get_buffer(faces*12).to_int32_array()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.resource_name=id
		library.set_meta(id,mesh)
		total+=faces
	if src.get_position()!=src.get_length():
		quit(1)
		return
	print(library.get_meta_list().size()," meshes, ",total," triangles")
	quit(ResourceSaver.save(library,args[1],ResourceSaver.FLAG_COMPRESS))
