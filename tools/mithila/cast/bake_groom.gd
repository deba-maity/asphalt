extends SceneTree
# Pack the hair curves once. No procedural strand generation or image
# decompression needs to run on a speaking frame.
func vectors(src:FileAccess,count:int) -> PackedVector3Array:
	var v:=PackedVector3Array()
	v.resize(count)
	for i in count:v[i]=Vector3(src.get_float(),src.get_float(),src.get_float())
	return v

func pairs(src:FileAccess,count:int) -> PackedVector2Array:
	var v:=PackedVector2Array()
	v.resize(count)
	for i in count:v[i]=Vector2(src.get_float(),src.get_float())
	return v

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var src:=FileAccess.open(args[0],FileAccess.READ)
	var n:=src.get_32()
	var count:=src.get_32()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vectors(src,n)
	a[Mesh.ARRAY_NORMAL]=vectors(src,n)
	a[Mesh.ARRAY_TANGENT]=src.get_buffer(n*16).to_float32_array()
	a[Mesh.ARRAY_TEX_UV]=pairs(src,n)
	a[Mesh.ARRAY_TEX_UV2]=pairs(src,n)
	var palette:=PackedColorArray()
	palette.resize(n)
	for i in n:palette[i]=Color(src.get_float(),src.get_float(),src.get_float(),src.get_float())
	a[Mesh.ARRAY_COLOR]=palette
	a[Mesh.ARRAY_INDEX]=src.get_buffer(count*4).to_int32_array()
	var anchors:=vectors(src,28*10)
	if src.get_position()!=src.get_length():quit(1);return
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.custom_aabb=mesh.get_aabb().grow(.022)
	mesh.set_meta("anchors",anchors)
	var result:=ResourceSaver.save(mesh,args[1],ResourceSaver.FLAG_COMPRESS)
	print("CURVES ",n," vertices, result ",result)
	quit(0 if result==OK else 1)
