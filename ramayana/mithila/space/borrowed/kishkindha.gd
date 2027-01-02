extends RefCounted

# Summit, scale, roof type, optional angle of the last stair. Turn each
# stair towards the lower town, between the bridge bearings of its ledge.
const GATE:=[
	[Vector3(-11.742,7.334,-7.13),.93,false],
	[Vector3(-17.788,9.05,5.894),1.126,true,.831],
	[Vector3(11.291,7.86,-8.61),1.087,true,-.757],
	[Vector3(15.753,5.136,4.796),1.019,false],
	[Vector3(-.97,11.314,-22.671),1.18,false]]
const MEETING:=[
	[Vector3(-45.533,5.146,20.187),1.03,false],
	[Vector3(-42.471,8.248,4.116),1.14,true,1.127],
	[Vector3(-25.31,11.642,.97),1.231,false],
	[Vector3(-12.517,8.817,13.061),1.219,true,-1.041],
	[Vector3(-13.841,4.219,29.911),1.038,false]]
const ASCENT:=[
	[Vector3(-25.131,9.541,-2.926),1.043,true,.817],
	[Vector3(-20.746,7.128,-19.761),1.214,false],
	[Vector3(-13.764,9.877,-36.49),1.21,true],
	[Vector3(18.247,8.441,-20.943),1.091,true,-.719],
	[Vector3(24.861,6.571,-34.367),1.046,false],
	[Vector3(37.257,5.462,-43.436),1.247,true]]
const PACT:=[
	[Vector3(-14.827,7.175,-35.14),1.124,false],
	[Vector3(-12.439,9.471,-54.123),1.114,true,1.137],
	[Vector3(4.943,5.047,-59.316),1.067,false],
	[Vector3(34.623,6.368,-27.921),1.126,true],
	[Vector3(43.397,8.184,-42.814),1.21,false,-1.181],
	[Vector3(45.119,5.936,-59.724),1.213,true]]
const LOOKOUT:=[
	[Vector3(34.17,6.841,-74.362),1.141,false],
	[Vector3(14.443,7.646,-77.944),1.047,true,.774]]
const COUNCIL:=[
	[Vector3(5.821,8.114,-51.164),1.174,true,.761],
	[Vector3(-8.267,6.347,-41.643),1.036,false],
	[Vector3(35.61,8.634,-59.847),1.129,true,-.872],
	[Vector3(42.613,6.264,-43.779),1.136,false],
	[Vector3(18.649,9.671,-65.713),1.106,false]]
const CONTINUOUS:=[Vector2i(0,1),Vector2i(1,2),Vector2i(2,3),Vector2i(3,4)]
const GATE_LINKS:=[Vector2i(1,0),Vector2i(0,4),Vector2i(4,2),Vector2i(2,3)]
const TWO_BANKS:=[Vector2i(0,1),Vector2i(1,2),Vector2i(3,4),Vector2i(4,5)]

# The three approaches use the same clear passage, a porch behind the
# staircase and two open wings. Reserve just the depth of the actual
# buildings, including the back eaves which lie beyond the action area.
static func reserve(area:String,clearings:Array[Rect2]) -> void:
	if area=="firstduel":
		clearings.append(Rect2(-38.,-5.,18.,16.))
	if area in ["firstduel","tara"]:
		clearings.append(Rect2(-41.,-32.,18.,21.))
	if area=="tara":
		clearings.append(Rect2(-28.,40.91,20.,5.47))
		clearings.append(Rect2(-29.,30.,21.,9.))
		clearings.append(Rect2(-30.,10.43,16.,6.77))
	if area=="rainsend":
		clearings.append(Rect2(-23.,-17.,18.,17.))
		clearings.append(Rect2(-2.,-39.,19.,9.))
	var land:=sites(area)
	if area in ["rishyamuka","firepact"]:land=land+LOOKOUT
	for spec in land:
		var p:Vector3=spec[0]
		clearings.append(Rect2(p.x-5.43,p.z-5.43,10.86,10.86))

static func gate(world,stage:Node3D,site:Vector3,span:=1.) -> void:
	var scenery=world.district.scenery
	var portal:=Node3D.new()
	portal.name="Kishkindha"
	portal.position=site
	stage.add_child(portal)
	var posts:Array[Transform3D]=[]
	for side:float in [-1.,1.]:
		for z:float in [.0,-2.854]:
			posts.append(Transform3D(Basis.IDENTITY,Vector3(2.49*side,.0,z)))
	scenery.group(portal,"KishkindhaPier",posts)
	if world.area!="rainsend":wings(scenery,portal,Vector3.ZERO)
	scenery.prop(portal,"KishkindhaVault",Vector3.ZERO)
	scenery.prop(portal,"KishkindhaStair",Vector3.ZERO)
	scenery.prop(portal,"RidgeHall",Vector3(.0,1.822,-11.307),PI*.101,1.173)
	var shade:MeshInstance3D=scenery.prop(portal,"KishkindhaShade",Vector3.ZERO)
	var mark:=ShaderMaterial.new()
	mark.shader=preload("res://mithila/space/scenery/contact.gdshader")
	mark.set_shader_parameter("floor_height",.006)
	shade.material_override=mark
	court(world,portal,Vector3(.0,.0,6.821*span),span)
	village(world,portal,GATE,GATE_LINKS)
	border(world,portal,[
		Vector3(-5.761,.836,1.176),Vector3(5.711,.842,1.13),
		Vector3(-8.961,1.121,2.052),Vector3(8.127,1.097,2.87),
		Vector3(9.917,.896,6.483),Vector3(-10.263,1.11,5.563)])

static func wings(scenery,root:Node3D,at:Vector3) -> void:
	var walls:Array[Transform3D]=[]
	for side:float in [-1.,1.]:
		walls.append(Transform3D(Basis(Vector3.UP,side*.242),at+Vector3(5.511*side,.0,-.747)))
	scenery.group(root,"KishkindhaWall",walls)

static func sites(area:String) -> Array:
	match area:
		"questions":return MEETING
		"rishyamuka":return ASCENT
		"firepact":return PACT
		"rainsend":return COUNCIL
	return []

static func landscape(world,root:Node3D) -> void:
	var land:=sites(world.area)
	if land.is_empty():return
	if world.area=="rainsend":
		council(world,root)
		return
	if world.area=="questions":
		village(world,root,land,CONTINUOUS)
		border(world,root,[
			Vector3(-37.812,1.126,19.36),Vector3(-39.719,.94,24.118),
			Vector3(-22.741,.874,19.963),Vector3(-20.461,1.152,25.46),
			Vector3(-16.778,.92,27.432),Vector3(-42.162,1.162,29.225)])
		return
	village(world,root,land+LOOKOUT,TWO_BANKS+[Vector2i(6,7)])
	if world.area=="rishyamuka":
		# Beyond the meadow's close grass, follow the foot of the ravine.
		# Leave the final set-down and both camera reverses in the open.
		border(world,root,[
			Vector3(-16.4,1.26,-8.4),Vector3(4.8,1.151,-14.17),
			Vector3(-6.84,1.382,-30.83), Vector3(-2.28,.991,-32.51),
			Vector3(13.64,1.317,-28.86),Vector3(17.92,.92,-30.48),
			Vector3(2.72,1.657,-46.8),Vector3(7.96,1.039,-48.81),
			Vector3(25.81,1.113,-46.74),Vector3(32.146,1.279,-56.36),
			Vector3(17.612,1.246,-65.1),Vector3(24.72,1.308,-68.66),
			Vector3(29.61,1.057,-66.14),Vector3(36.18,1.274,-62.93)])

static func council(world,root:Node3D) -> void:
	# A pair of wings and two porches occupy the four existing house
	# footprints. Leave their walking and roof clearances intact.
	var scenery=world.district.scenery
	wings(scenery,root,Vector3(-14.,.0,-2.186))
	var porches:Array[Transform3D]=[]
	for x:float in [2.,12.]:
		porches.append(Transform3D(Basis(Vector3.UP,PI*.083),Vector3(x,.0,-31.)))
	scenery.group(root,"RidgePorch",porches)
	scenery.group(root,"PorchShade",porches).material_override=ground_shade()
	court(world,root,Vector3(7.,.0,-26.),.911)
	court(world,root,Vector3(23.,.0,-46.))
	border(world,root,[
		Vector3(-.711,1.04,-28.641),Vector3(13.309,1.137,-27.611),
		Vector3(15.24,1.061,-53.647),Vector3(11.718,1.091,-49.641),
		Vector3(29.813,.974,-54.923),Vector3(34.773,1.132,-50.187),
		Vector3(33.41,.882,-40.773),Vector3(13.219,.839,-40.632)])
	village(world,root,COUNCIL,GATE_LINKS)

static func court(world,root:Node3D,p:Vector3,size:=1.) -> void:
	var tile:MeshInstance3D=world.district.scenery.prop(root,"CompassCourt",p)
	tile.scale=Vector3(size,1.,size)
	tile.material_override=world.district.ground
	tile.lod_bias=5.

static func ground_shade() -> ShaderMaterial:
	var pigment:=ShaderMaterial.new()
	pigment.shader=preload("res://mithila/space/scenery/contact.gdshader")
	pigment.set_shader_parameter("floor_height",.0062)
	return pigment

static func gathering(world,root:Node3D,key:String,at:Vector3) -> void:
	var scenery=world.district.scenery
	scenery.prop(root,key,at)
	scenery.prop(root,key+"Shade",at).material_override=ground_shade()

static func sala_roots(world,root:Node3D,trees:Array[Vector3]) -> void:
	# The shot and the return flight pass above these buttresses. The
	# trunks themselves are already positioned by the archery scene.
	var scenery=world.district.scenery
	var fittings:Array[Transform3D]=[]
	for j in trees.size():
		var frame:=Basis(Vector3.UP,j*1.181).scaled(Vector3(.327,.548,.327))
		fittings.append(Transform3D(frame,trees[j]))
	scenery.group(root,"LoamFold",fittings).material_override=world.district.ground
	scenery.group(root,"SalRoots",fittings)

static func border(world,root:Node3D,offsets:Array) -> void:
	var nursery:Array[Transform3D]=[]
	for p:Vector3 in offsets:
		var yaw:float=.247*sin(p.x)+.181*cos(p.z)
		var frame:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*p.y)
		nursery.append(Transform3D(frame,Vector3(p.x,.0,p.z)))
	var scenery=world.district.scenery
	scenery.group(root,"GateThicket",nursery)
	scenery.group(root,"GateCanopy",nursery).material_override=world.props.leaves_in_view()
	scenery.group(root,"GateBed",nursery).material_override=ground_shade()

static func village(world,root:Node3D,hills:Array,links:Array) -> void:
	# Width and rise are independent. A steeper climb never tilts a
	# post, roof or supply bridge away from vertical.
	var scenery=world.district.scenery
	var hillsides:Array[Transform3D]=[]
	var stairs:Array[Transform3D]=[]
	var towers:Array[Transform3D]=[]
	var porches:Array[Transform3D]=[]
	var walks:Array[Transform3D]=[]
	var radii:PackedFloat32Array=[]
	for i in hills.size():
		var site:Array=hills[i]
		var p:Vector3=site[0]
		var size:float=site[1]
		var yaw:=2.331*i-.071*p.z
		# Local stair sweeps 2.188 radians from a bearing of 1.21.
		if site.size()>3:yaw=site[3]-3.398
		var turn:=Basis(Vector3.UP,yaw)
		var slope:=turn.scaled(Vector3(size,p.y/8.,size))
		hillsides.append(Transform3D(slope,p.slide(Vector3.UP)))
		if site.size()>3:stairs.append(hillsides.back())
		var frame:=Transform3D(turn.scaled(Vector3.ONE*size),p)
		if site[2]:
			towers.append(frame)
			radii.append(2.847*size)
		else:
			porches.append(frame)
			radii.append(2.19*size)
	for ends:Vector2i in links:
		var a:Vector3=hills[ends.x][0]
		var b:Vector3=hills[ends.y][0]
		var walk:=(b-a).slide(Vector3.UP).normalized()
		var lo:=a+walk*radii[ends.x]+Vector3.UP*.142
		var hi:=b-walk*radii[ends.y]+Vector3.UP*.142
		walks.append(Transform3D(Basis(Vector3.UP.cross(walk),Vector3.UP,(hi-lo)/12.),lo))
	scenery.group(root,"PavilionSeat",hillsides)
	scenery.group(root,"PavilionMantle",hillsides).material_override=world.district.ground
	scenery.group(root,"PavilionRoots",hillsides)
	var shade:=ground_shade()
	scenery.group(root,"PavilionShade",hillsides).material_override=shade
	if not stairs.is_empty():
		scenery.group(root,"PavilionStair",stairs)
		scenery.group(root,"PavilionFootShade",stairs).material_override=shade
	if not porches.is_empty():scenery.group(root,"RidgePorch",porches)
	if not towers.is_empty():scenery.group(root,"RidgeHall",towers)
	if not walks.is_empty():scenery.group(root,"RopeWalk",walks)
