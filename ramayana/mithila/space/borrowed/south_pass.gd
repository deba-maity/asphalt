extends RefCounted

# The six tasks share one piece of country. The oxen use the mouth of
# the west gully, while the column turns east around the spring. Nothing
# at the ford is tied to the transient company or its direction of travel.
const LIP:=-18.64
const SEA:=-5.27
const SEATS:=[[-15.36,71.79,.347,1.123],[14.387,66.218,-.376,.883]]
const OUTPOSTS:=[[-8.161,65.421,1.264,.864],[7.543,61.776,-1.48,.79]]
const UPSTREAM:=[
	[-18.327,53.689,.639,1.086],[13.828,49.392,-.589,1.23],
	[-15.369,38.374,-.27,.976],[19.914,29.693,.337,1.13],
	[4.169,26.964,-1.17,.812],[-21.14,31.978,2.136,1.107]]
const PASTURE:=[
	[-18.521,9.64,1.165,.949],[-20.986,3.191,.784,1.034],
	[-28.416,14.661,1.643,.984],[-22.761,23.674,1.531,.71]]
const FENCES:=[
	[-16.593,17.291,-.293,1.028],[-14.912,11.784,-1.416,.781],
	[-26.224,18.476,.134,.782]]
const HEAPS:=[
	[-17.147,14.091,-.271,.723],[-25.644,9.511,1.443,.949],
	[-22.819,7.656,-.411,.746]]
const BLUFFS:=[
	[20.743,10.381,.496,1.464],[-14.637,-3.47,.786,.942],
	[-12.786,-11.369,1.279,.842],[21.117,-11.463,-.481,1.071]]
const SAL:=[
	[8.115,69.33,-1.964,1.451],[-8.219,60.316,.329,1.471],
	[7.112,54.871,-1.341,1.309],[11.834,56.743,1.727,1.146],
	[-12.87,56.917,.813,1.227],[-14.186,48.27,1.76,1.369],
	[3.279,48.421,1.123,1.184],[8.827,44.519,.663,1.584],
	[-9.418,41.661,-2.16,1.271],[9.464,37.614,.541,1.384],
	[-15.299,32.563,.977,1.218],[7.124,32.814,-1.617,1.56],
	[.661,29.416,.163,1.264],[-16.16,24.186,-.249,1.344],
	[-18.413,22.526,1.243,.941],[.366,24.071,.314,1.427],
	[13.771,20.361,1.284,1.53],[-26.971,3.721,-.571,1.627],
	[14.973,14.641,-1.061,1.269],[-11.723,1.346,.072,1.267],
	[14.191,6.364,1.434,1.27],[-11.642,-6.117,.747,1.427],
	[10.461,-2.815,2.76,1.192],[15.417,-5.381,-1.716,1.357]]
const OUTCROPS:=[
	[-10.21,59.171,1.476,1.066],[6.761,50.633,-.616,1.146],
	[-12.864,44.07,.913,.843],[10.184,40.271,1.217,1.141],
	[-18.133,34.747,-1.262,1.18],[4.863,31.441,.486,.843],
	[-16.386,26.097,-1.674,1.07],[11.117,21.338,-.217,.861],
	[-17.644,-1.883,.396,.899],[16.124,10.47,-.614,.879],
	[-12.346,-1.274,.438,.794],[12.447,-.967,1.37,.914],
	[-6.17,-11.341,.734,1.228],[.174,-15.173,-.356,.717],
	[15.824,-14.478,-1.871,1.104]]
const PALMS:=[
	[13.172,2.371,2.68,1.694],[14.847,3.857,2.246,1.212],
	[-8.126,-9.417,-2.746,1.681],[-3.047,-11.173,.613,1.524],
	[13.567,-8.376,-1.611,1.133],[16.334,-15.913,.283,1.691],
	[14.283,-16.834,-.796,1.171],[2.443,-16.238,.741,1.289],
	[.067,-16.461,1.231,1.716]]
const REEFS:=[
	[-4.17,-31.94,.349,3.439],[26.41,-28.96,-.471,3.967],
	[6.49,-57.23,-.281,2.919],[33.19,-53.32,.143,5.331],
	[-29.11,-46.387,.684,4.81],[-37.326,-63.29,1.143,6.973],
	[56.378,-59.721,-1.24,6.836],[51.387,-68.376,.1,4.527]]

static func landscape(data:Dictionary) -> void:
	data.sea_drop=true
	data.water[0]=[-198.,LIP]
	var yard:=Rect2(-31.343,10.916,5.779,6.816)
	data.items=data.items.filter(func(item):
		return item[2]>LIP+.82 and not yard.has_point(Vector2(item[1],item[2])))
	data.solids=data.solids.filter(func(shape):return not yard.has_point(Vector2(shape[0],shape[1])))
	data.solids.append([.0,-40.,110.,2.*(40.+LIP),.15])

static func rows(scenery,root:Node3D,key:String,sites:Array,h:=.0,canopy:ShaderMaterial=null) -> void:
	var poses:Array[Transform3D]=[]
	for row in sites:
		var turn:=Basis(Vector3.UP,row[2]).scaled(Vector3.ONE*row[3])
		poses.append(Transform3D(turn,Vector3(row[0],h,row[1])))
	scenery.group(root,key,poses)
	if canopy:
		scenery.group(root,"MarchSalLeaves",poses).material_override=canopy

static func spring(w,root:Node3D,scenery) -> void:
	rows(scenery,root,"Byre",PASTURE)
	rows(scenery,root,"StockFence",FENCES)
	rows(scenery,root,"StrawRick",HEAPS)
	var bed:=preload("res://mithila/space/scenery/brook.gd").water(w.view.pigments.sunset)
	bed.set_shader_parameter("bend",true)
	var falls:=ShaderMaterial.new()
	falls.shader=preload("res://mithila/space/scenery/cascade.gdshader")
	falls.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	falls.set_shader_parameter("grain",w.district.ground.get_shader_parameter("courtyard"))
	falls.set_shader_parameter("evening",clampf(w.view.pigments.sunset*1.256,.0,1.))
	scenery.prop(root,"FordHead",Vector3.ZERO)
	scenery.prop(root,"FordShingle",Vector3.ZERO)
	scenery.prop(root,"FordFall",Vector3.ZERO).material_override=falls
	var current:MeshInstance3D=scenery.prop(root,"WildSpring",Vector3.ZERO)
	current.material_override=bed
	current.lod_bias=12.

static func build(w,root:Node3D) -> void:
	var scenery=w.district.scenery
	var dais:=Vector3(.0,.0,76.261)
	scenery.prop(root,"MarchDais",dais,PI)
	scenery.prop(root,"RidgeHall",dais+Vector3.UP*.813,PI,1.148)
	for row in SEATS:
		var at:=Vector3(row[0],.0,row[1])
		scenery.prop(root,"MarchShelf",at,row[2],row[3])
		scenery.prop(root,"RidgeHall",at+Vector3.UP*(6.144*row[3]),row[2],row[3])
	rows(scenery,root,"RidgePorch",OUTPOSTS)
	rows(scenery,root,"MarchShelf",UPSTREAM)
	rows(scenery,root,"MarchShelf",BLUFFS)
	# Separately cull the grove behind the camera after reaching the ford.
	var canopy:ShaderMaterial=w.props.leaves_in_view()
	rows(scenery,root,"MarchSal",SAL.slice(0,13),.0,canopy)
	rows(scenery,root,"MarchSal",SAL.slice(13),.0,canopy)
	rows(scenery,root,"MarchSpur",OUTCROPS.slice(0,7))
	rows(scenery,root,"MarchSpur",OUTCROPS.slice(7))
	spring(w,root,scenery)
	rows(scenery,root,"CapePalm",PALMS)
	rows(scenery,root,"SeaTooth",REEFS,SEA)
	scenery.prop(root,"MahendraDrop",Vector3.ZERO)
