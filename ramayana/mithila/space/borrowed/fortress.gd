extends RefCounted

# Reuse the landmark from Hanuman's first sight of Lanka to the siege.
# No model is loaded here. The active location supplies the whole set.
const FINISH=preload("res://mithila/space/scenery/battlement.gdshader")
const CONTACT=preload("res://mithila/space/scenery/contact.gdshader")
const TORN:=-10.236
const LADDER:=14.793
const DEBRIS:=[-12.837,16.363]

static func finish(scenery,colour:Color,offshore:bool) -> ShaderMaterial:
	var ink:=ShaderMaterial.new()
	ink.shader=FINISH
	for key:String in ["stone","timber","carving","pierced","weave"]:
		ink.set_shader_parameter(key,scenery.material.get_shader_parameter(key))
	ink.set_shader_parameter("dusk",minf(1.,1.36*float(scenery.material.get_shader_parameter("sunset"))))
	ink.set_shader_parameter("signal",Vector3(colour.r,colour.g,colour.b))
	ink.set_shader_parameter("offshore",offshore)
	return ink

static func pose(x:float,z:float,height:=1.,yaw:=.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(1.,height,1.)),Vector3(x,.0,z))

# The bridge landing and civilian streets also use this kit. Only the
# siege has directional lighting traced for the assembled models.
static func projected(scenery) -> bool:
	return not scenery.meshes.has("ArmyCauseway") or scenery.street_floor==null or scenery.site_maps.is_empty()

static func walls(scenery,parent:Node3D,at:Vector3,colour:Color,offshore:=false) -> Node3D:
	var keep:=Node3D.new()
	parent.add_child(keep)
	keep.position=at
	if offshore:
		# The ocean models face the incoming traveller across +Z. Their
		# parent moves as a whole with the reef on the return flights.
		keep.rotation.y=PI
		keep.scale=Vector3(1.,.79,.841)
	var ink:=finish(scenery,colour,offshore)
	var gate:=scenery.prop(keep,"SiegeGate",Vector3.ZERO) as MeshInstance3D
	gate.material_override=ink
	var turrets:=[]
	var halls:=[]
	var watches:=[]
	for side:float in [-1.,1.]:
		var wall:=[]
		for j in 6:
			wall.append(pose(side*(5.91+6.*j),.0))
		# Independent batches let the GPU omit the opposite wing in profile.
		scenery.group(keep,"SiegeCurtain",wall).material_override=ink
		turrets.append(pose(side*5.91,1.664))
		turrets.append(pose(side*23.91,1.664))
		for j in 3:
			halls.append(pose(side*(6.+12.*j),-6.83 if offshore else -9.215,.961+.117*cos(3.416*j+side)))
		if not offshore:
			halls.append(pose(side*44.34,-3.,.84,side*.53))
			halls.append(pose(side*54.83,-8.82,.714,side*.485))
			halls.append(pose(side*65.53,-13.934,.783,side*.419))
			halls.append(pose(side*76.25,-18.939,.932,side*.457))
			watches.append(pose(side*39.28,-.85,.763))
			watches.append(pose(side*49.41,-6.27,1.11+.132*side))
	# Outer towers at different depths frame the clear, level 9 m platform.
	# The shorter ocean layout also fits the moving sea dome at full travel.
	for j in range(-3,4):
		var x:=j*8.11
		var depth:=-(9.91+2.11*absi(j%2)) if offshore else -(15.868+7.138*absi(j%2))
		var height:=.921+.198*cos(2.63*j)+.19*sin(1.142*j)
		watches.append(pose(x,depth,height,.127*j))
	scenery.group(keep,"SiegeTurret",turrets).material_override=ink
	scenery.group(keep,"SiegeGallery",halls).material_override=ink
	scenery.group(keep,"SiegeWatch",watches).material_override=ink
	if not offshore and scenery.meshes.has("CourtTorn"):
		# Keep the damage with the gate across both the final charges
		# and the walk to the shore. Neither side reaches the gate lane.
		ink.set_shader_parameter("scarred",true)
		var cloth:=finish(scenery,Color("832817"),false)
		scenery.prop(keep,"CourtClimb",Vector3(LADDER,.0,.0)).material_override=ink
		scenery.prop(keep,"CourtTorn",Vector3(TORN,.0,.0)).material_override=cloth
		scenery.group(keep,"CourtRuin",[pose(DEBRIS[0],.0),pose(DEBRIS[1],.0,.73)])
	if not offshore and projected(scenery):
		var shade:=ShaderMaterial.new()
		shade.shader=CONTACT
		scenery.prop(keep,"SiegeGateShade",Vector3.ZERO).material_override=shade
	return keep

static func camp(scenery,parent:Node3D) -> Node3D:
	var camp_root:=Node3D.new()
	camp_root.name="SuvelaCamp"
	parent.add_child(camp_root)
	var ink:=finish(scenery,Color("923e2a"),false)
	var contacts:=projected(scenery)
	var shade:=ShaderMaterial.new()
	shade.shader=CONTACT
	var spots:=[]
	var stores:=[]
	var lamps:=[]
	var arms:=[]
	# The command lane stays open. Each wing faces the lane with lamps
	# at its three entrances and water jars between the guy ropes.
	for side:float in [-1.,1.]:
		var tents:=[]
		var inward:=-side*PI*.5
		for row in 3:
			var z:=-13.61+7.915*row
			for file in 2:
				var x:=side*(12.629+6.391*file)
				tents.append(pose(x,z,1.+.049*sin(4.61*row+2.97*file+side),inward))
			lamps.append(pose(side*8.888,z+1.627))
			if row<2:
				stores.append(pose(side*12.091,z+3.922,1.,inward+.138*side))
				spots.append(Transform3D(stores.back()).scaled_local(Vector3(2.79,1.,1.643)))
		for i in 4:
			arms.append(pose(side*8.077,-15.419-1.31*i,1.+.076*sin(i*2.416),i*2.41))
		scenery.group(camp_root,"SiegePavilion",tents).material_override=ink
		if contacts:scenery.group(camp_root,"SiegeCampShade",tents).material_override=shade
	scenery.group(camp_root,"SiegeLamp",lamps).material_override=ink
	scenery.group(camp_root,"SiegeStores",stores).material_override=ink
	scenery.group(camp_root,"SiegeArms",arms).material_override=ink
	if contacts:scenery.group(camp_root,"SiegeSpotShade",spots+arms+lamps).material_override=shade
	return camp_root
