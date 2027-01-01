extends RefCounted

const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const SURF=preload("res://mithila/space/scenery/tide_water.gdshader")
const SHORE=preload("res://mithila/space/scenery/tide_sand.gdshader")
var surface:TriangleMesh
var bank:MeshInstance3D
var scene:Node3D

func build(stage:Node3D,sea,evening:float) -> void:
	var scenery=stage.get_meta("location_scenery")
	sea.build(stage,evening,true,SURF)
	sea.water.set_shader_parameter("ripple",preload("res://mithila/space/art/kosala-water-normal.webp"))
	scene=Node3D.new()
	sea.root.add_child(scene)
	var sand:=ShaderMaterial.new()
	sand.shader=SHORE
	sand.set_shader_parameter("mineral",scenery.material.get_shader_parameter("mineral"))
	sand.set_shader_parameter("detail",scenery.material.get_shader_parameter("timber"))
	sand.set_shader_parameter("clay",sea.water.get_shader_parameter("foam_map"))
	sand.set_shader_parameter("evening",evening)
	bank=scenery.prop(scene,"TideBank",Vector3.ZERO)
	bank.lod_bias=128.
	surface=bank.mesh.generate_triangle_mesh()
	scenery.prop(scene,"TideShells",Vector3.ZERO)
	# The line of rocks leads the eye out to sea on the water offering
	# shot. In the opposite view the steps meet the gathering party.
	var stones:=[]
	for i in 4:
		stones.append(FORT.pose(-6.677+.283*sin(i*1.188),-3.103-8.692*i,.941+.198*sin(i*1.873),.043*sin(i*1.318)))
	stones.append(FORT.pose(9.942,-35.11,.783,-1.681))
	stones.append(FORT.pose(17.632,-34.29,1.173,-2.14))
	stones.append(FORT.pose(22.139,-30.64,.846,-2.92))
	scenery.group(scene,"TideBreak",stones)
	scenery.group(scene,"TideSkerry",[
		FORT.pose(-21.417,-8.483,.834,.317),
		FORT.pose(-30.542,-19.381,1.547,-.491),
		FORT.pose(19.419,-12.341,1.116,-.429)])
	scenery.group(scene,"TideDunes",[
		FORT.pose(-12.916,3.182,.977,.383),
		FORT.pose(-16.671,1.38,1.47,1.317),
		FORT.pose(14.671,-3.119,1.22,-.726),
		FORT.pose(18.381,1.671,1.7,1.361)])
	var palms:=[]
	for entry:Vector3 in [Vector3(-12.842,1.11,3.145),Vector3(-18.391,1.451,-.367),
			Vector3(-20.81,.913,5.213),Vector3(18.13,1.19,2.74),Vector3(16.724,.76,-3.79)]:
		var turn:=.39*entry.x
		palms.append(Transform3D(Basis(Vector3.UP,turn).scaled(Vector3.ONE*entry.y),
				Vector3(entry.x,.441,entry.z)))
	scenery.group(scene,"TidePalms",palms)
	for part:GeometryInstance3D in scene.get_children():part.material_override=sand
	var copper:=FORT.finish(scenery,Color("b87d51"),true)
	copper.set_shader_parameter("dusk",evening)
	var rest:=Vector3(13.83,.0,1.34)
	var yaw:=-2.184
	scenery.prop(scene,"TideFlight",rest,yaw).material_override=copper
	scenery.prop(scene,"TideHouse",rest+Vector3.UP*2.332,yaw).material_override=copper
	# A smaller shrine at the far end of the inlet appears through the
	# gap when the camera looks out over Hanuman's left shoulder.
	var isle:=Vector3(13.944,-.327,-34.981)
	scenery.prop(scene,"TideFlight",isle,-.444,.671).material_override=copper
	scenery.prop(scene,"TideHouse",isle+Vector3.UP*1.565,-.444,.671).material_override=copper
	var lamps:=[]
	var wicks:=[]
	for point:Vector3 in [Vector3(-7.093,.534,-4.66),Vector3(-6.691,.798,-17.297),
			Vector3(-7.134,.513,-33.296),Vector3(8.136,.543,-8.492)]:
		lamps.append(FORT.pose(point.x,point.z,point.y,.337))
		var wick:=FORT.pose(point.x,point.z,point.y,.337)
		wick.origin.y=2.814*point.y
		wicks.append(wick)
	scenery.group(scene,"TideLamp",lamps).material_override=copper
	scenery.group(scene,"TideFire",wicks).material_override=copper

func stand(at:Vector3) -> Vector3:
	# The importer may weld or compress the grid. Use its exact triangles
	# under the bearers, family and moving vessel instead of a second map.
	var local:=at-SEA.HIGH
	var top:=Vector3(local.x,3.,local.z)
	var hit:=surface.intersect_segment(top,top-Vector3.UP*4.)
	if not hit.is_empty():at.y=SEA.HIGH.y+hit.position.y+.004
	return at
