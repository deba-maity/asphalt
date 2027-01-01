extends RefCounted

const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const ASH=preload("res://mithila/space/borrowed/ashfield.gd")
const WAR=preload("res://mithila/space/borrowed/warcourt.gd")
const GLOW=preload("res://mithila/space/scenery/watch_fire.gdshader")
const MARKS:=[Vector3(-2.61,.0,-1.743),Vector3(.36,.0,-3.641),Vector3(2.683,.0,-5.621),Vector3(-.618,.0,-8.591)]
const COVER_ANGLES:=[.569,.706,-.733,.0]
const GUSTS:=46

# Defences stay on the wings of the first assault. The gate already has
# its own light map. Cast short, local shadows only under temporary cover.
static func line(stage:Node3D,night:bool) -> void:
	var kit=stage.get_meta("location_scenery")
	var root:=Node3D.new()
	root.name="FirstAssault"
	stage.add_child(root)
	var ink:=FORT.finish(kit,Color("954021"),false)
	var shade:=ASH.shadows()
	var screens:=[]
	var litter:=[]
	var beacons:=[]
	var wrecks:=[]
	for side:float in [-1.,1.]:
		var turn:=-.643*side
		screens.append(FORT.pose(10.271*side,-29.741+.644*side,.913+.074*side,turn))
		screens.append(FORT.pose(16.448*side,-32.514-.92*side,1.074-.086*side,turn-.19*side))
		wrecks.append(FORT.pose(12.743*side,-23.193+.83*side,.87+.061*side,turn-.721*side))
		if not stage.has_node("SuvelaCamp"):
			screens.append(FORT.pose(11.947*side,-15.347,1.,-1.437*side))
			wrecks.append(FORT.pose(14.974*side,-8.293,1.,-.913*side))
		for j in 3:
			litter.append(FORT.pose(7.37*side+.371*cos(j*2.16),-25.987+j*10.41+.376*side,1.,.151+.37*j))
		if night:
			beacons.append(FORT.pose(side*7.827,-26.173,.869+.172*side))
			beacons.append(FORT.pose(side*16.684,-21.944,.983-.117*side))
			beacons.append(FORT.pose(side*6.951,-8.731,.727))
	kit.group(root,"FrontScreen",screens).material_override=ink
	kit.group(root,"FrontScreenShade",screens).material_override=shade
	kit.group(root,"CourtDebris",litter).material_override=ink
	kit.group(root,"CourtAxle",wrecks).material_override=ink
	kit.group(root,"CourtShade",wrecks).material_override=shade
	var tyre:=kit.prop(root,"CourtTurns",Vector3.ZERO) as MeshInstance3D
	tyre.material_override=ASH.particles(ASH.TREAD,ink)
	tyre.lod_bias=128.
	if beacons.is_empty():return
	kit.group(root,"FrontBeacon",beacons).material_override=ink
	kit.group(root,"FrontGlow",beacons).material_override=ASH.particles(GLOW,ink)
	var smoke:=[]
	for pose:Transform3D in beacons:
		pose.origin.y=.777*pose.basis.y.y
		smoke.append(pose)
	var plume:=kit.group(root,"CourtSparks",smoke) as MultiMeshInstance3D
	plume.material_override=ASH.particles(ASH.SMOKE,ink)
	plume.extra_cull_margin=1.1

static func guard(stage:Node3D) -> MeshInstance3D:
	var kit=stage.get_meta("location_scenery")
	var plate:=kit.prop(stage,"FrontShield",Vector3.ZERO) as MeshInstance3D
	plate.material_override=FORT.finish(kit,Color("b03024"),false)
	return plate

static func fallen(plate:MeshInstance3D) -> void:
	# Let the boss carry the shield's weight after it is struck.
	plate.rotation.x=1.476
	plate.position.y=.161

static func cover(stage:Node3D,base:Vector3,i:int,side:String) -> Node3D:
	var kit=stage.get_meta("location_scenery")
	# Keep the broken stone between the marks and the incoming volley.
	# Each wall runs parallel to the exit segment for a clean turn.
	var turn:float=COVER_ANGLES[i]
	var point:Vector3=base+MARKS[i]+Vector3.FORWARD.rotated(Vector3.UP,turn)*1.127
	var pile:=kit.prop(stage,"FrontGrey" if i%2==0 else "FrontRed",point,turn) as MeshInstance3D
	pile.material_override=FORT.finish(kit,Color("b03024"),false)
	kit.prop(stage,"CourtShade",point,turn,.927).material_override=ASH.shadows()
	var at:=point+Vector3(-.951 if i<2 else .951,.0,-.361).rotated(Vector3.UP,turn)
	var banner:=WAR.standard(stage,at,side)
	# At the final dash the lens passes the second flag almost level
	# with its hem. Let the cloth fly outside the central camera lane.
	if i<2:banner.rotation.y=PI
	return banner

static func leaves(stage:Node3D) -> MultiMeshInstance3D:
	var kit=stage.get_meta("location_scenery")
	var poses:=[]
	for i in GUSTS:poses.append(Transform3D.IDENTITY)
	var patch:=kit.group(stage,"FrontGust",poses) as MultiMeshInstance3D
	patch.material_override=FORT.finish(kit,Color("ac5421"),false)
	patch.custom_aabb=AABB(Vector3(-7.,-.417,-7.),Vector3(14.,3.781,14.))
	return patch

static func gust(patch:MultiMeshInstance3D,base:Vector3,elapsed:float,goal:int) -> void:
	patch.position=base
	for i in GUSTS:
		var t:=fposmod(elapsed*.741+i*.309,1.)
		var p:=Vector3(-5.764+11.52*t,.157+sin(PI*t)*(1.538+.78*cos(i)),5.4*sin(i*3.84))
		var turn:=Basis.from_euler(Vector3(elapsed*6.19,i*.162,elapsed*3.291))
		var fade:=.027+smoothstep(.0,.097,t)*(1.-smoothstep(.926,1.,t))
		patch.multimesh.set_instance_transform(i,Transform3D(turn.scaled(Vector3.ONE*fade),p.rotated(Vector3.UP,goal*PI*.5)))
