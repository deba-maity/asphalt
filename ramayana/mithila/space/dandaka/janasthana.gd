extends RefCounted

const BANKS:=[
	Vector4(-17.686,23.913,1.4,.841),Vector4(16.317,18.124,-1.321,.958),
	Vector4(-15.663,12.006,1.624,1.063),Vector4(16.717,6.531,-1.913,.886),
	Vector4(-17.035,-5.219,1.116,1.084),Vector4(16.334,-12.224,-1.124,.974),
	Vector4(-18.412,-17.193,1.323,1.337),Vector4(18.893,-23.84,-1.813,1.122)]
const WALLS:=[
	Vector4(-14.076,18.302,1.832,1.126),Vector4(13.724,12.831,-1.316,1.163),
	Vector4(-14.497,3.941,.961,1.364),Vector4(14.174,-4.927,-1.116,1.271),
	Vector4(-15.672,-13.077,1.117,1.166),Vector4(16.728,-19.841,-1.236,1.138)]
const STANDARDS:=[
	Vector4(-14.832,18.409,.221,1.271),Vector4(14.096,11.448,-.661,1.084),
	Vector4(-13.618,8.617,.553,1.258),Vector4(14.313,.371,-.832,1.124),
	Vector4(-14.248,-15.932,.93,1.428),Vector4(15.047,-17.169,-.728,1.376),
	Vector4(-8.361,-34.698,.491,1.571),Vector4(9.287,-34.245,-.337,1.633)]

static func landscape(layout:Dictionary) -> void:
	# Keep the river strip and the line of stones marking the end of
	# the combat ground. Thin only the central band of the sal canopy.
	layout.items=layout.items.filter(func(row):
		return not (row[0] in ["Fig","Mango"] and absf(row[1])<10.829 and row[2]<-33.4 and row[2]>-36.2))
	layout.solids=layout.solids.filter(func(row):
		return not (row[4]==3.63 and absf(row[0])<10.829 and row[1]<-33.4 and row[1]>-36.2))
	for row:Vector4 in STANDARDS:
		layout.solids.append([row.x,row.y,.454*row.w,.454*row.w,5.168*row.w])
	for structures in [BANKS,WALLS]:
		var wall:bool=structures==WALLS
		var radius:=.717 if wall else 1.486
		for row:Vector4 in structures:
			var axis:=Vector2(cos(row.z),-sin(row.z))
			for i in range(-1,2):
				var pt:=Vector2(row.x,row.y)+axis*i*(2.*radius*row.w)
				layout.solids.append([pt.x,pt.y,2.*radius*row.w,2.*radius*row.w,(2.1 if wall else 1.18)*row.w])

static func build(kit,district) -> void:
	var stage:Node3D=district.root
	kit.prop(stage,"JanaHold",Vector3(.0,.0,-80.462),.063,1.253)
	kit.prop(stage,"JanaStair",Vector3(.768,.0,-68.727),.063,1.261)
	kit.on_ground(stage,"JanaCliff",[
		Vector4(-28.21,-74.221,.708,1.114),Vector4(-47.812,-64.722,.226,1.484),
		Vector4(31.211,-72.418,-.737,1.139),Vector4(48.718,-65.112,-.252,1.226),
		Vector4(-20.414,-49.772,-.359,.984),Vector4(23.483,-48.718,.341,1.183)])
	kit.on_ground(stage,"JanaWatch",[
		Vector4(-11.949,-51.148,.34,1.193),Vector4(11.747,-51.003,-.34,1.193),
		Vector4(32.213,-75.177,-.326,1.418),Vector4(-29.176,-74.088,.272,1.456)])
	kit.on_ground(stage,"JanaRampart",[
		Vector4(-21.446,-52.377,.139,1.072),Vector4(21.139,-52.718,-.232,1.116)])
	kit.on_ground(stage,"JanaScar",BANKS)
	kit.on_ground(stage,"JanaTimber",WALLS)
	kit.on_ground(stage,"JanaStandard",STANDARDS)
	var silk:=kit.material.duplicate() as ShaderMaterial
	silk.set_shader_parameter("standard",true)
	stage.get_node("JanaStandard").material_override=silk
