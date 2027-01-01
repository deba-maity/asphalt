extends RefCounted

# The shore and the bank duel share the same bend. Local Z increases
# back towards the camp. Each replay builds only the objects it needs.
const WATER=preload("res://mithila/space/scenery/dawn_stream.gdshader")
const ASH=preload("res://mithila/space/borrowed/ashfield.gd")
const SHELTERS:=["DawnShelf","DawnShelfB","DawnShelfC"]
const SHELVES:=[Vector3(-5.8,.0,-1.51),Vector3(-.31,.0,1.54),Vector3(5.36,.0,-2.16)]
const RIVER:=[Vector2(-5.471,9.67),Vector2(-8.168,4.67),Vector2(-5.88,-3.17),Vector2(2.619,-8.493),Vector2(8.492,-12.147)]
const RIDGES:=[Vector2(-8.44,-7.843),Vector2(.42,-12.173),Vector2(8.721,-6.744)]
const FINS:=[Vector2(-1.26,.84),Vector2(-1.49,.30),Vector2(-1.26,-.84),Vector2(-.84,-1.26),Vector2(.58,-1.4)]
const LILIES:=[Vector2(-15.641,-12.),Vector2(-14.16,-10.32),Vector2(-11.943,-5.643),
	Vector2(-12.146,-1.371),Vector2(-15.091,2.692),Vector2(-12.146,5.639),
	Vector2(-11.37,7.917),Vector2(-9.914,10.327),Vector2(-14.12,12.327),Vector2(-11.61,15.128)]

static func pose(at:Vector3,size:float,angle:float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*size),at)

static func shore(stage:Node3D,base:Vector3,canopy:Material) -> Node3D:
	var scenery=stage.get_meta("location_scenery")
	var root:=Node3D.new()
	root.name="QuietWater"
	stage.add_child(root)
	root.position=base
	var current:=ShaderMaterial.new()
	current.shader=WATER
	current.set_shader_parameter("ripple",preload("res://mithila/space/art/kosala-water-normal.webp"))
	current.set_shader_parameter("earth",ASH.EARTH)
	current.set_shader_parameter("evening",scenery.material.get_shader_parameter("sunset"))
	var surface:MeshInstance3D=scenery.prop(root,"DawnWater",Vector3.ZERO)
	surface.material_override=current
	# The shallow margin uses a distance in the second UV coordinate.
	surface.lod_bias=128.
	surface.extra_cull_margin=.121
	var bank:MeshInstance3D=scenery.prop(root,"DawnBank",Vector3.ZERO)
	bank.material_override=scenery.street_floor
	for model:String in ["DawnBluff","DawnRoots","DawnReeds","DawnRocks"]:
		scenery.prop(root,model,Vector3.ZERO)
	scenery.prop(root,"DawnLeaves",Vector3.ZERO).material_override=canopy
	var white:=[]
	var rose:=[]
	var pads:=[]
	for j in LILIES.size():
		var p:=Vector3(LILIES[j].x,.0,LILIES[j].y)
		for k in 3:
			var angle:=2.394*k+1.473*j
			var size:=.214+.043*sin(2.184*j+1.712*k)
			var bud:=p+Vector3(.467*sin(angle),.019,.363*cos(angle))
			if (j+k)%3==0:white.append(pose(bud,size,angle))
			else:rose.append(pose(bud,size,angle))
			for i in 2:
				var a:=angle+2.173*i
				var pad:=bud+Vector3(.242*cos(a),.04,.314*sin(a))
				pads.append(pose(pad,size*(1.124+.137*i),-a))
	scenery.group(root,"DawnPads",pads)
	scenery.group(root,"DawnWhite",white)
	scenery.group(root,"DawnRose",rose)
	return root

static func stones(stage:Node3D,base:Vector3,route:Array) -> void:
	var scenery=stage.get_meta("location_scenery")
	var poses:=[]
	for i in route.size():
		var q:Vector2=route[i]+FINS[i]
		var p:=base+Vector3(q.x,.0,q.y)
		poses.append(pose(p,.794+.176*sin(i*2.481),.671*q.x))
	scenery.group(stage,"DawnStone",poses)
	scenery.group(stage,"DawnShade",poses).material_override=ASH.shadows()
	scenery.prop(stage,"DawnSprig",base+Vector3(-9.417,.016,4.271),1.418,.739)

static func ruts(stage:Node3D,base:Vector3,spots:Array) -> void:
	var scenery=stage.get_meta("location_scenery")
	var imprints:=ShaderMaterial.new()
	imprints.shader=ASH.TREAD
	imprints.set_shader_parameter("earth",ASH.EARTH)
	imprints.set_shader_parameter("dusk",scenery.material.get_shader_parameter("sunset"))
	var rocks:=[]
	for i in spots.size():
		var q:Vector2=spots[i]
		var d:=q.normalized()
		var across:=d.orthogonal()
		var p:=base+Vector3(q.x,.0,q.y)
		var yaw:=atan2(d.x,d.y)
		var scar:MeshInstance3D=scenery.prop(stage,"DawnTrack" if i==1 else "DawnScuff",p,yaw)
		scar.material_override=imprints
		scar.lod_bias=128.
		var ahead:=Vector3(d.x,.0,d.y)
		var side:=Vector3(across.x,.0,across.y)
		if i==1:
			var at:=p+side*1.163+ahead*.83
			scenery.prop(stage,"DawnWheel",at,.711)
			scenery.prop(stage,"DawnShade",at,.0,.671).material_override=ASH.shadows()
		if i==2:
			scenery.prop(stage,"DawnSprig",p+ahead*1.173,atan2(-across.y,across.x),.768)
		rocks.append(pose(p+ahead*.84-side*1.94,.694,.341*i))
	scenery.group(stage,"DawnStone",rocks)
	scenery.group(stage,"DawnShade",rocks).material_override=ASH.shadows()

static func shelter(stage:Node3D,p:Vector3,i:int) -> MeshInstance3D:
	var scenery=stage.get_meta("location_scenery")
	var barrier:MeshInstance3D=scenery.prop(stage,SHELTERS[i],p)
	var shade:MeshInstance3D=scenery.prop(barrier,"DawnShade",Vector3.ZERO)
	shade.scale=Vector3(1.293,.97,1.)
	shade.material_override=ASH.shadows()
	return barrier
