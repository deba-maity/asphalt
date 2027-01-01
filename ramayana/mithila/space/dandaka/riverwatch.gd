extends RefCounted

# The same sites are visible while walking and circling in either direction.
# A flight can therefore begin or end without replacing either island.
const ROCKS:=Vector3(-34.2,-.12,-57.31)
const REEDS:=Vector3(29.75,-.13,-46.21)
const LINE:=Vector3(19.69,.0,29.58)
const PATH:=Vector3(-26.69,.0,31.12)
const STAIR:=PATH+Vector3(.81,.0,-.431)
const FIG:=STAIR+Vector3(2.94,.0,.311)
const POSTS:=[
	[-1.842,.0,1.315,.771,1.123],[1.814,.0,-1.113,-2.359,.89],
	[.227,.0,-9.457,.614,.631],[.884,.0,9.706,-2.963,.664]]
const PLANTS:=[
	[-3.71,.165,.16,.781],[-3.11,.189,.634,.974],[-2.323,.211,.411,1.076],
	[-1.717,.233,.07,1.16],[-1.41,.182,-.637,.927],[-1.16,.173,1.143,.863],
	[-.927,.271,.431,1.22],[-.34,.229,-.438,1.057],[.36,.194,.081,1.162],
	[.024,.241,.917,.917],[1.119,.237,.334,1.071],[1.612,.171,-.921,.94],
	[2.141,.219,-.331,1.167],[2.68,.176,-.086,.914],[3.314,.154,.573,.884],
	[3.829,.094,.01,.734],[3.687,.083,-.827,.763],[2.073,.141,-1.374,.787],
	[1.69,.122,.817,.784],[-4.081,.034,1.07,.811],[-2.788,.041,1.682,.872]]

static func clear(p:Vector2) -> bool:
	var z:=p.y-LINE.z
	var middle:=LINE.x+.291*z+1.242*sin(.321*z)
	return absf(z)<13.2 and absf(p.x-middle)<1.44

static func reserve(boxes:Array) -> void:
	boxes.append(Rect2(STAIR.x-2.344,STAIR.z-4.317,6.119,6.531))
	for row:Array in POSTS:boxes.append(Rect2(LINE.x+row[0]-1.,LINE.z+row[2]-1.,2.,2.))

static func landscape(layout:Dictionary) -> void:
	# Keep the live path west of the altar clear. Bound the large hanging
	# roots separately so the rectangular space under the fig stays open.
	layout.solids.append([STAIR.x-.254,STAIR.z-.07,4.057,2.976,1.713])
	layout.solids.append([STAIR.x,STAIR.z-2.41,3.136,2.572,.987])
	layout.solids.append([FIG.x,FIG.z,1.937,1.761,4.621])
	for post:Vector2 in [Vector2(4.889,1.621),Vector2(2.87,1.372),Vector2(3.649,2.241),
			Vector2(3.28,2.515),Vector2(2.207,1.518),Vector2(4.038,2.845),Vector2(3.618,-2.946),
			Vector2(6.004,1.559),Vector2(3.815,.865),Vector2(3.29,3.099),Vector2(5.594,2.818),
			Vector2(4.25,3.233)]:
		layout.solids.append([STAIR.x+post.x,STAIR.z+post.y,.296,.296,3.697])
	for row:Array in POSTS:
		layout.solids.append([LINE.x+row[0],LINE.z+row[2],1.126*row[4],1.017*row[4],1.62*row[4]])

static func landmarks(w,root:Node3D) -> void:
	var site=w.district.scenery
	site.prop(root,"ShinglePath",LINE).lod_bias=4.
	site.prop(root,"SentryAltar",STAIR)
	site.prop(root,"ShyamaWood",FIG,PI,.808).material_override=preload("res://mithila/space/dandaka/roost.gd").bark(w)
	site.prop(root,"ShyamaCrown",FIG,PI,.808).material_override=w.props.leaves_in_view()
	var markers:Array[Transform3D]=[]
	for row:Array in POSTS:
		var basis:=Basis(Vector3.UP,row[3]).scaled(Vector3.ONE*row[4])
		markers.append(Transform3D(basis,LINE+Vector3(row[0],row[1],row[2])))
	site.group(root,"PatrolCairn",markers)

static func islands(w,root:Node3D) -> ShaderMaterial:
	var site=w.district.scenery
	site.prop(root,"FoamingRidge",ROCKS)
	site.prop(root,"ReedIsland",REEDS)
	var shoots:Array[Transform3D]=[]
	for i in PLANTS.size():
		var row:Array=PLANTS[i]
		var yaw:=2.397*i
		var basis:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*row[3])
		shoots.append(Transform3D(basis,REEDS+Vector3(row[0],row[1],row[2])))
	site.group(root,"IslandRush",shoots)
	var spray:=ShaderMaterial.new()
	spray.shader=preload("res://mithila/space/scenery/watchwater.gdshader")
	spray.set_shader_parameter("swell",w.district.water.get_shader_parameter("swell"))
	spray.set_shader_parameter("dusk",w.view.pigments.sunset)
	# The two nearly flat meshes carry rock distances in their interior
	# vertices. A reduced plane would lose the shape of the shoreline.
	for water:MeshInstance3D in [site.prop(root,"WhiteWater",ROCKS),site.prop(root,"SedgeWake",REEDS)]:
		water.material_override=spray
		water.lod_bias=128.
		water.visibility_range_end=81.
	return spray
