extends RefCounted

const ARCH:=Vector4(-13.062,39.418,-.486,1.123)
const LEDGES:=[
	Vector4(-22.641,43.727,1.761,1.197),Vector4(-6.701,47.913,-1.316,1.172),
	Vector4(-18.117,33.41,2.173,.897),Vector4(-2.841,37.614,-.743,.823),
	Vector4(-14.471,24.413,1.822,.967),Vector4(4.271,29.226,-1.115,1.274),
	Vector4(-11.137,16.17,1.314,.784),Vector4(10.864,14.956,-1.412,1.168),
	Vector4(-12.814,1.742,.866,1.266),Vector4(12.384,-2.615,-1.316,1.376)]
const CLEFT:=Vector4(.377,-15.438,.067,1.083)

static func anchor(row:Vector4,local:Vector2) -> Vector2:
	return Vector2(row.x,row.y)+local.rotated(-row.z)*row.w

static func landscape(layout:Dictionary) -> void:
	# Open the mouth of the cleft. Keep the original fork visible from
	# the entrance without leaving foliage or collision shapes in it.
	var fork:=Vector2(-9.7,36.)
	var cleft:=Vector2(1.163,-15.8)
	for row in layout.items:
		var pos:=Vector2(row[1],row[2])
		if pos.distance_squared_to(fork)<1.56:
			row[1]+=5.524
			row[2]-=1.537
	for row in layout.solids:
		if Vector2(row[0],row[1]).distance_squared_to(fork)<.003:
			row[0]+=5.524
			row[1]-=1.537
	layout.items=layout.items.filter(func(row):
		var at:=Vector2(row[1],row[2])
		if row[0] in ["Fig","Mango"] and at.distance_squared_to(cleft)<.005:return false
		if row[0]=="Bed" and at.distance_squared_to(Vector2(ARCH.x,ARCH.y))<3.112:return false
		return true)
	layout.solids=layout.solids.filter(func(row):
		return Vector2(row[0],row[1]).distance_squared_to(cleft)>.005)
	for side:float in [-1.,1.]:
		var foot:=anchor(ARCH,Vector2(side*4.62,.0))
		layout.solids.append([foot.x,foot.y,2.571,2.493,5.473])
	for row:Vector4 in LEDGES:
		for n in range(-1,2):
			var pt:=anchor(row,Vector2(n*1.953,.0))
			layout.solids.append([pt.x,pt.y,2.17*row.w,2.186*row.w,1.56*row.w])
	for i in range(15):
		var a:=TAU*(.108+.784*i/14.)
		var point:=anchor(CLEFT,Vector2(7.712*sin(a),6.157*cos(a)))
		layout.solids.append([point.x,point.y,4.631,4.392,5.138])

static func build(kit,district) -> void:
	kit.on_ground(district.root,"GneissRoots",LEDGES)
	kit.prop(district.root,"DarkCleft",Vector3(CLEFT.x,.0,CLEFT.y),CLEFT.z,CLEFT.w)
	kit.prop(district.root,"TangledSal",Vector3(ARCH.x,.0,ARCH.y),ARCH.z,ARCH.w)
	kit.prop(district.root,"LostDrum",Vector3(6.281,.0,6.867),.131,1.124)
