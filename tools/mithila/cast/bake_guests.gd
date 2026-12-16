extends SceneTree
# Offline bake. Each visitor has one surface, shared by the near and far draws.
# Three sets of half floats carry animation. UV2 includes eyelids and normals.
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

func lod(src:FileAccess)->ArrayMesh:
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
	var flags:=0
	for j in 3:
		var shift:int=[Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT][j]
		flags|=Mesh.ARRAY_CUSTOM_RGBA_HALF<<shift
		a[Mesh.ARRAY_CUSTOM0+j]=src.get_buffer(n*8)
	a[Mesh.ARRAY_TEX_UV2]=pairs(src,n)
	a[Mesh.ARRAY_INDEX]=src.get_buffer(count*4).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
	mesh.custom_aabb=mesh.get_aabb().grow(.57)
	return mesh

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	for i in 7:
		var src:=FileAccess.open(args[0]+"guest-%d.bin"%i,FileAccess.READ)
		var near:=lod(src)
		var far:=lod(src)
		if src.get_position()!=src.get_length() or not near.get_surface_count() or not far.get_surface_count():
			quit(1)
			return
		near.set_meta("distant",far)
		if i==0:
			var shadows:=FileAccess.open(args[0]+"guest-shadows.bin",FileAccess.READ)
			var w:=shadows.get_32()
			var h:=shadows.get_32()
			near.set_meta("sunlight",Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,shadows.get_buffer(w*h*4)))
		var result:=ResourceSaver.save(near,args[1]+"promise-guest-%d.res"%i,ResourceSaver.FLAG_COMPRESS)
		print("Guest ",i,"  ",near.surface_get_array_len(0),"/",far.surface_get_array_len(0)," vertices  ",result)
		if result!=OK:
			quit(1)
			return
	quit()
