extends RefCounted

# Reserve the rocky edges, leaving the route from sal to wheel, the
# feather bearing and Jatayu's three conversation angles open.
const LEDGES:=[
	Vector4(-12.946,27.586,1.194,.782), Vector4(-14.42,33.826,1.714,1.094),
	Vector4(-11.986,40.814,2.113,1.131), Vector4(5.467,32.432,-1.14,1.121),
	Vector4(6.071,41.641,-1.607,.842), Vector4(8.393,51.335,-1.433,.891),
	Vector4(-5.784,52.816,1.145,.658), Vector4(-3.844,62.967,2.609,1.024),
	Vector4(3.053,64.187,3.217,1.377), Vector4(9.42,61.546,-2.349,.871)]
const TRUNKS:=[
	Vector4(-9.691,27.722,.734,.981), Vector4(.761,35.511,-.742,1.343),
	Vector4(-6.88,44.964,.69,1.117), Vector4(6.679,59.421,2.971,.752)]
const SPLINTERS:=[
	Vector4(-10.721,31.183,-.349,.614), Vector4(-5.269,31.814,.216,.819),
	Vector4(-8.854,34.881,-1.362,1.007)]

static func reserve(layout:Dictionary) -> void:
	for row:Vector4 in TRUNKS:
		layout.solids.append([row.x,row.y,row.w*1.191,row.w*1.191,row.w*2.861])
	for row:Vector4 in LEDGES:
		# Stagger the boxes along each rotated outcrop. A single large
		# axis-aligned obstacle here would occlude a corner of the path.
		for offset:float in [-1.948,.0,1.948]:
			var point:=Vector2(row.x,row.y)+Vector2(cos(row.z),-sin(row.z))*offset*row.w
			layout.solids.append([point.x,point.y,1.977*row.w,1.964*row.w,row.w*(1.69 if offset==.0 else 1.213)])

static func build(kit,district) -> void:
	kit.on_ground(district.root,"DustMound",LEDGES)
	kit.on_ground(district.root,"RakedStump",TRUNKS)
	kit.on_ground(district.root,"CartSplinters",SPLINTERS)

static func wreckage(kit,parent:Node3D,label:String) -> bool:
	var shape:String={"wheel":"SplitWheel","axle":"ShearedAxle","branch":"SnappedSal",
		"bow":"FracturedBow","feather":"FlightQuills"}.get(label,"")
	if shape.is_empty() or not kit.meshes.has(shape):return false
	kit.prop(parent,shape,Vector3.ZERO)
	return true
