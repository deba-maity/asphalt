extends SceneTree

# One colour-coded surface for each instrument. The same shader reads
# the material index from the first channel and baked occlusion from green.
func triples(src:FileAccess,n:int)->PackedVector3Array:
	var result:=PackedVector3Array()
	result.resize(n)
	for i in n:result[i]=Vector3(src.get_float(),src.get_float(),src.get_float())
	return result

func pairs(src:FileAccess,n:int)->PackedVector2Array:
	var result:=PackedVector2Array()
	result.resize(n)
	for i in n:result[i]=Vector2(src.get_float(),src.get_float())
	return result

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var src:=FileAccess.open(args[0],FileAccess.READ)
	var n:=src.get_32()
	var count:=src.get_32()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=triples(src,n)
	a[Mesh.ARRAY_NORMAL]=triples(src,n)
	a[Mesh.ARRAY_TEX_UV]=pairs(src,n)
	var palette:=PackedColorArray()
	palette.resize(n)
	for i in n:palette[i]=Color(src.get_float(),src.get_float(),src.get_float(),src.get_float())
	a[Mesh.ARRAY_COLOR]=palette
	a[Mesh.ARRAY_INDEX]=src.get_buffer(count*4).to_int32_array()
	if src.get_position()!=src.get_length():quit(1);return
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.custom_aabb=mesh.get_aabb().grow(.129)
	var result:=ResourceSaver.save(mesh,args[1],ResourceSaver.FLAG_COMPRESS)
	print("MUSIC ",n," vertices, result ",result)
	quit(0 if result==OK else 1)
