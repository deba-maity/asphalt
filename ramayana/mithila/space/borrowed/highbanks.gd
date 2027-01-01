extends RefCounted

# Raised flight sets have an independent shoreline and lighting. All
# coordinates below are local to that set, including the projected shade.
const ART=preload("res://mithila/space/borrowed/pushpaka.gd")
const WORKS=preload("res://mithila/space/borrowed/stonework.gd")
const DISTANCE=preload("res://mithila/space/promise/skyline.gd")
const WATER=preload("res://mithila/space/scenery/flight_water.gdshader")
const EARTH=preload("res://mithila/space/scenery/flight_earth.gdshader")
const REACH:={"span":0,"kishkindha":1,"riverflight":2,"memories":3,"tracks":4}
const FLATS:={"span":"air-passage","kishkindha":"air-court","riverflight":"air-delta","memories":"air-memory","tracks":"air-inland"}
const SPAN:=[Vector3(-18.,4.,-10.),Vector3(.0,.57,-6.42),Vector3(18.,4.,-10.)]
const HUTS:=[Vector3(-15.,4.,-12.),Vector3(.0,3.,-5.),Vector3(15.,2.87,-12.)]
const SHORE:=[Vector3(3.,4.523,16.),Vector3(-8.,3.745,8.),Vector3(-2.,4.231,-2.),Vector3(8.,3.671,-6.),Vector3(5.,3.214,-16.),Vector3(-7.,3.562,-23.)]
const SMOKE:=[Vector3(-13.,2.721,11.),Vector3(-4.,3.968,-3.),Vector3(14.,4.213,-6.),Vector3(4.,6.079,-18.)]
var root:Node3D
var models
var water:ShaderMaterial
var ground:=ShaderMaterial.new()
var ridge:ShaderMaterial
var road:ShaderMaterial
var dais:ShaderMaterial
var fields:ShaderMaterial
var wetland:ShaderMaterial
var dusk:=.0

func setup(sky,district,key:String) -> void:
	root=sky.root
	models=district.scenery
	# Only the strait meets open sea. At the upper inland search camera
	# the view over the tree line rises into mist, never blue sea stripes.
	sky.ocean_view(key=="span")
	water=sky.water
	dusk=water.get_shader_parameter("evening")
	water.set_shader_parameter("reach",REACH[key])
	water.set_shader_parameter("current",preload("res://mithila/space/art/kosala-water-normal.webp"))
	models.material.set_shader_parameter("sunset",dusk)
	ground.shader=EARTH
	for id in ["stone","mineral"]:
		ground.set_shader_parameter(id,models.material.get_shader_parameter(id))
	ground.set_shader_parameter("earth",water.get_shader_parameter("foam_map"))
	ground.set_shader_parameter("dusk",dusk)
	ground.set_shader_parameter("sea_level",root.global_position.y)
	# Packaged by place. Restore the precise shelf along each bend even
	# when the player resumes in the middle of the messenger's flight.
	var map:String=FLATS[key]
	if models.site_maps.has(map):
		for surface:ShaderMaterial in [ground,water]:
			surface.set_shader_parameter("banks",models.site_maps[map])
			surface.set_shader_parameter("mapped",true)
	ridge=ground.duplicate() as ShaderMaterial
	ridge.set_shader_parameter("highland",true)
	if key!="span":
		var cold:=ridge.duplicate() as ShaderMaterial
		cold.set_shader_parameter("divide",true)
		for id in ["DistantDivide","FarPlateau"]:
			var divide:MeshInstance3D=models.prop(root,id,Vector3.ZERO)
			divide.scale.y=1.101 if key=="memories" else .914
			divide.material_override=cold
	if key=="span":strait(district)
	if key=="kishkindha":court(district)
	if key=="memories":memorial(district)
	if key=="riverflight":delta(district)
	if key=="tracks":smoke(district)

func move(time:float,ship:Node3D) -> void:
	if is_instance_valid(ship):
		var p:=ship.position
		var offset:=maxf(.0,p.y-.824)
		var shade:=Vector3(p.x+.329*offset,p.z-.417*offset,1.-.61*smoothstep(2.,10.,offset))
		water.set_shader_parameter("pavilion",shade)
		ground.set_shader_parameter("pavilion",shade)
		if dais:dais.set_shader_parameter("pavilion",shade)
	ground.set_shader_parameter("clock",time)
	ridge.set_shader_parameter("clock",time)
	if road:road.set_shader_parameter("clock",time)
	if fields:fields.set_shader_parameter("clock",time)
	if wetland:
		wetland.set_shader_parameter("clock",time)
		wetland.set_shader_parameter("run",water.get_shader_parameter("distance_run"))

func shallows(keys:Array) -> void:
	wetland=ShaderMaterial.new()
	wetland.shader=preload("res://mithila/space/scenery/freshet.gdshader")
	for name in ["earth","mineral","dusk","mapped","banks"]:
		wetland.set_shader_parameter(name,ground.get_shader_parameter(name))
	for key in keys:
		var leaves:MeshInstance3D=models.prop(root,key,Vector3.ZERO)
		leaves.material_override=wetland
		leaves.extra_cull_margin=.16

func planted(district,key:String) -> void:
	models.prop(root,key+"Terrace",Vector3.ZERO).material_override=ground
	models.prop(root,key+"Groves",Vector3.ZERO)
	models.prop(root,key+"Leaves",Vector3.ZERO).material_override=district.terraces.grove.canopy

func springs(key:String) -> void:
	var falls:=ShaderMaterial.new()
	falls.shader=preload("res://mithila/space/scenery/cascade.gdshader")
	falls.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	falls.set_shader_parameter("grain",water.get_shader_parameter("foam_map"))
	falls.set_shader_parameter("evening",dusk)
	models.prop(root,key,Vector3.ZERO).material_override=falls

func strait(district) -> void:
	# Link the western rampart to the same bend that Nala describes. The
	# unobstructed eastern camp is intentionally quieter than the city.
	for key in ["SetuWest","SetuEast"]:planted(district,key)
	road=WORKS.finish(models,root,water)
	for key in ["SetuMasonry","SetuTrestle","SetuLines","PassageGate"]:
		var crossing:MeshInstance3D=models.prop(root,key,Vector3.ZERO)
		crossing.material_override=road
		crossing.extra_cull_margin=.161
	models.prop(root,"PassageRocks",Vector3.ZERO)
	models.prop(root,"PassageTown",Vector3.ZERO)
	var distance:=DISTANCE.finish(74.,dusk)
	models.prop(root,"BeaconSpire",Vector3(-34.,7.16,-19.),.396,.431).material_override=distance
	models.prop(root,"OuterLane",Vector3(-35.,5.119,2.),-.428,.381).material_override=distance
	models.prop(root,"LankaCitadel",Vector3(-27.,4.51,-16.),.411,.654)
	models.prop(root,"LankaGallery",Vector3(-21.93,3.361,-7.318),-.087,.481)
	models.prop(root,"LankaWatch",Vector3(-21.112,3.397,-12.613),.341,.439)
	models.prop(root,"LankaWatch",Vector3(-29.,4.11,-5.),.176,.718)
	models.prop(root,"PlasterHouse",Vector3(22.78,3.473,-8.713),-.952,.533)
	models.prop(root,"PottersHouse",Vector3(23.16,3.463,-12.235),-1.286,.617)
	ART.ridge(district,root,Vector3(-38.,.0,-35.),.43,Vector3(.719,.583,.745),ridge)
	ART.ridge(district,root,Vector3(31.,.0,-34.),-.224,Vector3(1.167,.737,1.012),ridge)
	ART.ridge(district,root,Vector3(40.,.0,-19.),-.721,Vector3(.731,.718,.817),ridge)
	ART.ridge(district,root,Vector3(-7.,.0,-54.),.782,Vector3(.939,.47,.743),ridge)
	ART.ridge(district,root,Vector3(11.,.0,-49.),-.172,Vector3(.697,.369,.661),ridge)

func court(district) -> void:
	planted(district,"Valley")
	for key in ["ValleyFerns","ValleyLotus","RidgeWalks","ValleySpouts"]:
		models.prop(root,key,Vector3.ZERO)
	models.prop(root,"ValleyRocks",Vector3.ZERO).material_override=ridge
	dais=ART.finish(models)
	models.prop(root,"RidgeCourt",Vector3.ZERO).material_override=dais
	models.prop(root,"RidgeLamps",Vector3.ZERO).material_override=dais
	springs("ValleySpray")
	var halls:=[
		DISTANCE.pose(-16.,7.433,-23.3,.528,1.),
		DISTANCE.pose(-2.961,10.246,-25.317,-.048,1.113),
		DISTANCE.pose(23.97,6.157,-13.41,-1.013,.936)]
	var porches:=[
		DISTANCE.pose(-21.3,3.461,-3.4,1.248,1.),
		DISTANCE.pose(11.72,7.93,-24.,-.637,1.173),
		DISTANCE.pose(22.5,3.964,3.47,-1.952,1.021)]
	models.group(root,"RidgeHall",halls)
	models.group(root,"RidgePorch",porches)
	ART.ridge(district,root,Vector3(-35.,.0,-21.),1.413,Vector3(1.177,.973,1.151),ridge)
	ART.ridge(district,root,Vector3(33.,.0,-21.),-1.128,Vector3(1.321,.856,.914),ridge)
	ART.ridge(district,root,Vector3(-6.,.0,-48.),-.084,Vector3(1.441,1.224,1.131),ridge)
	ART.ridge(district,root,Vector3(-29.,.0,-44.),.772,Vector3(.836,.846,.836),ridge)
	ART.ridge(district,root,Vector3(23.,.0,-47.),-.273,Vector3(1.021,.983,.847),ridge)

func memorial(district) -> void:
	planted(district,"Memory")
	springs("MemorySpring")
	for key in ["MemoryRock","MemoryLamps","MemoryShore","MemoryFence","MemoryFlowers","MemoryLedge","MemoryFern","MemoryGully"]:
		models.prop(root,key,Vector3.ZERO)
	for key in ["ForestPlinth","WovenGables","LeafToran","MemoryHut"]:
		models.prop(root,key,Vector3(15.,1.057,-12.),.273)
	for key in ["JatayuStone","JatayuRelief"]:
		models.prop(root,key,Vector3(.0,1.125,-5.),.097)
	var trees:=[]
	ART.tree(trees,Vector3(-15.67,3.805,-12.27),3.716,11)
	ART.tree(trees,Vector3(-3.663,1.026,-6.773),4.421,3)
	ART.tree(trees,Vector3(3.741,1.021,-7.133),3.74,27)
	ART.tree(trees,Vector3(10.731,1.04,-12.61),3.816,15)
	ART.tree(trees,Vector3(19.623,1.034,-14.213),4.279,36)
	ART.orchard(district,root,trees)
	ART.ridge(district,root,Vector3(-35.,.0,-22.),1.19,Vector3(1.214,.697,.861),ridge)
	ART.ridge(district,root,Vector3(34.,.0,-17.),-.928,Vector3(1.039,.676,.736),ridge)
	ART.ridge(district,root,Vector3(-24.,.0,-42.),.416,Vector3(1.123,.788,1.034),ridge)
	ART.ridge(district,root,Vector3(8.,.0,-44.),-.281,Vector3(1.407,.817,.951),ridge)
	ART.ridge(district,root,Vector3(34.,.0,-33.),-.812,Vector3(.913,.649,.791),ridge)

func delta(district) -> void:
	planted(district,"Delta")
	shallows(["DeltaStones","DeltaReeds","DeltaBrush","DeltaWetland"])
	for key in ["DeltaLandings","DeltaGhat","DeltaPorch","DeltaQuays"]:
		models.prop(root,key,Vector3.ZERO)
	# The six fishing boats mark the flyable channel. Ground moorings
	# against the four level shelves cut into the bank in home_delta.
	models.group(root,"WaterSteps",[
		DISTANCE.pose(-13.547,.243,8.191,-PI*.5,.829),
		DISTANCE.pose(12.616,.243,-8.614,PI*.5,.873),
		DISTANCE.pose(-7.36,.243,-32.51,PI,.949)])
	models.group(root,"Jetty",[
		DISTANCE.pose(11.963,.284,17.953,1.36,.934),
		DISTANCE.pose(-13.417,.276,11.894,-1.361,.789),
		DISTANCE.pose(-10.931,.293,-32.911,2.846,.851)])
	models.group(root,"Fishery",[
		DISTANCE.pose(13.861,.226,15.388,1.31,.411),
		DISTANCE.pose(-3.973,.21,-33.167,.397,.59)])
	var homes:=[
		DISTANCE.pose(-27.133,2.916,12.619,1.561,.749),
		DISTANCE.pose(26.639,3.113,-9.113,-1.233,.793),
		DISTANCE.pose(-10.511,2.927,-39.621,.133,.743)]
	var kiln:=[
		DISTANCE.pose(-26.514,2.916,7.851,1.142,.709),
		DISTANCE.pose(24.451,3.113,-13.521,-.696,.614),
		DISTANCE.pose(-4.671,2.927,-39.313,-.487,.652)]
	models.group(root,"PlasterHouse",homes)
	models.group(root,"PottersHouse",kiln)
	models.group(root,"DeltaSill",homes+kiln)
	var shade:=[]
	ART.tree(shade,Vector3(-13.78,2.934,-37.36),4.291,9)
	ART.tree(shade,Vector3(-1.084,2.591,-37.62),4.734,38)
	ART.tree(shade,Vector3(15.893,3.873,-35.641),5.316,17)
	ART.tree(shade,Vector3(-21.729,2.071,17.263),4.973,41)
	ART.tree(shade,Vector3(21.837,2.298,-4.146),5.431,56)
	ART.tree(shade,Vector3(1.211,1.161,-34.86),3.613,63)
	ART.orchard(district,root,shade)
	var distance:=DISTANCE.finish(74.,dusk)
	models.group(root,"InlandHouses",[
		DISTANCE.pose(-29.18,4.181,-15.147,.858,.891),
		DISTANCE.pose(29.697,3.331,14.171,-1.447,.859)])
	models.prop(root,"TempleCrest",Vector3(9.213,2.235,-37.83),.0,.361).material_override=distance
	ART.ridge(district,root,Vector3(-40.,.0,-16.),1.332,Vector3(1.182,.639,.86),ridge)
	ART.ridge(district,root,Vector3(39.,.0,-17.),-1.32,Vector3(1.109,.763,.797),ridge)
	ART.ridge(district,root,Vector3(-27.,.0,-46.),.48,Vector3(1.133,.659,.817),ridge)
	ART.ridge(district,root,Vector3(.0,.0,-51.),-.216,Vector3(1.317,.794,.761),ridge)
	ART.ridge(district,root,Vector3(27.,.0,-43.),-.447,Vector3(1.018,.551,.934),ridge)

func smoke(district) -> void:
	planted(district,"Inland")
	fields=ShaderMaterial.new()
	fields.shader=preload("res://mithila/space/scenery/rice.gdshader")
	fields.set_shader_parameter("soil",water.get_shader_parameter("foam_map"))
	fields.set_shader_parameter("breeze",water.get_shader_parameter("current"))
	fields.set_shader_parameter("dusk",dusk)
	for key in ["InlandFields","RiceHeads"]:
		var rice:MeshInstance3D=models.prop(root,key,Vector3.ZERO)
		rice.material_override=fields
		rice.extra_cull_margin=.226
	shallows(["InlandShore","InlandWetland"])
	for key in ["InlandBridge","InlandHearths","InlandFence"]:
		models.prop(root,key,Vector3.ZERO)
	# Cooking fires stand in front of their houses. Keep even the lowest
	# smoke visible all the way down to the ground from the search camera.
	models.group(root,"PlasterHouse",[
		DISTANCE.pose(-15.624,1.057,10.213,.631,.592),
		DISTANCE.pose(-1.494,1.121,-4.579,-.653,.713),
		DISTANCE.pose(7.73,1.956,-19.18,-.514,.861)])
	models.group(root,"PottersHouse",[
		DISTANCE.pose(-6.861,1.121,-4.323,.498,.63),
		DISTANCE.pose(16.814,1.326,-7.261,-.413,.697),
		DISTANCE.pose(.877,1.956,-19.826,.331,.836)])
	models.prop(root,"Fishery",Vector3(13.711,1.146,-9.238),.137,.587)
	models.group(root,"InlandHouses",[
		DISTANCE.pose(-30.861,2.395,6.34,.358,.916),
		DISTANCE.pose(26.861,2.706,-10.271,-1.367,.826),
		DISTANCE.pose(-16.291,4.751,-35.18,.347,.923)])
	var trees:=[]
	ART.tree(trees,Vector3(-17.11,1.057,11.637),4.21,2)
	ART.tree(trees,Vector3(-8.778,1.121,-3.187),3.399,31)
	ART.tree(trees,Vector3(10.183,1.326,-5.34),4.133,3)
	ART.tree(trees,Vector3(4.58,1.956,-22.483),5.625,4)
	ART.tree(trees,Vector3(-1.427,1.956,-17.847),4.858,8)
	ART.orchard(district,root,trees)
	ART.ridge(district,root,Vector3(-38.,.0,-19.),1.081,Vector3(1.093,.771,.784),ridge)
	ART.ridge(district,root,Vector3(39.,.0,-21.),-1.216,Vector3(1.238,.773,.816),ridge)
	ART.ridge(district,root,Vector3(-25.,.0,-47.),.47,Vector3(1.239,.831,.791),ridge)
	ART.ridge(district,root,Vector3(-3.,.0,-54.),-.162,Vector3(1.431,1.103,.811),ridge)
	ART.ridge(district,root,Vector3(23.,.0,-44.),-.321,Vector3(1.018,.643,.971),ridge)
