extends RefCounted

const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const ASH=preload("res://mithila/space/borrowed/ashfield.gd")
const FIRE=preload("res://mithila/space/scenery/war_coals.gdshader")
const HEARTH=preload("res://mithila/space/scenery/war_hearth.gdshader")

# Keep the council's tent lanes, the river and the three tracks reserved
# for the scenes that use them. Leave 14 m either side of the centre free
# for the chariots, the king's charge and Rama's escort routes.
enum Layout { RANKS, TEAMS, CAMP, RIVER, SEARCH }
const ROCKS:=["CourtBeam","CourtCover","CourtShelter"]

static func lines(stage:Node3D,layout:Layout) -> void:
	var scenery=stage.get_meta("location_scenery")
	var ink:=FORT.finish(scenery,Color("973c2a"),false)
	var works:=Node3D.new()
	works.name="ReturnWalls"
	stage.add_child(works)
	var banks:=[]
	var holes:=[]
	var wrecks:=[]
	var loose:=[]
	for s:float in [-1.,1.]:
		if layout==Layout.RIVER and s<.0:continue
		var yaw:=-s*.5*PI
		for j in 5:
			if layout==Layout.CAMP and j in [1,2,3]:continue
			var z:=-25.16+j*8.931+.188*sin(j*2.781+s)
			var x:=s*19.571+.182*cos(2.731*j+s)
			var height:=.938+.116*sin(1.197*j+2.731*s)
			var turn:=yaw+.061*cos(1.197*j+.571*s)
			var pose:=FORT.pose(x,z,height,turn)
			if (j==0 and s<.0) or (j==3 and s<.0) or (j in [1,4] and s>.0):
				holes.append(pose)
				wrecks.append(FORT.pose(x-s*2.073,z+.417*s,.931+.103*s,turn-.274*s))
			else:
				banks.append(pose)
		if layout in [Layout.RANKS,Layout.TEAMS]:
			for j in 3:
				var x:=s*(12.871 if layout==Layout.RANKS else 9.916)+.681*cos(j*3.617+s)
				loose.append(FORT.pose(x,-27.911+j*10.639+s*1.173,1.,s*.424+.312*j))
	scenery.group(works,"CourtBank",banks)
	scenery.group(works,"CourtBreach",holes)
	scenery.group(works,"CourtRise",banks).material_override=scenery.street_floor
	scenery.group(works,"CourtCut",holes).material_override=scenery.street_floor
	scenery.group(works,"CourtLongShade",banks+holes).material_override=ASH.shadows()
	scenery.group(works,"CourtScreen",banks).material_override=ink
	scenery.group(works,"CourtVolley",banks).material_override=ink
	scenery.group(works,"CourtBroken",holes).material_override=ink
	scenery.group(works,"CourtAxle",wrecks).material_override=ink
	scenery.group(works,"CourtShade",wrecks).material_override=ASH.shadows()
	if layout==Layout.TEAMS:
		var smoke:MultiMeshInstance3D=scenery.group(works,"CourtSparks",wrecks)
		smoke.material_override=ASH.particles(ASH.SMOKE,ink)
		smoke.extra_cull_margin=.94
	if loose.is_empty():return
	if stage.has_node("Lanka_north"):coals(scenery,stage.get_node("Lanka_north"),ink)
	scenery.prop(works,"CourtScree",Vector3.ZERO)
	scenery.group(works,"CourtDebris",loose).material_override=ink
	var turns:MeshInstance3D=scenery.prop(works,"CourtTurns",Vector3.ZERO)
	turns.material_override=ASH.particles(ASH.TREAD,ink)
	turns.lod_bias=128.

static func coals(scenery,wall:Node3D,ink:ShaderMaterial) -> void:
	var curtain:ShaderMaterial=wall.get_node("SiegeGate").material_override
	curtain.set_shader_parameter("embers",true)
	var heat:=[]
	var rising:=[]
	for x:float in FORT.DEBRIS:
		var lift:=1.074 if x<.0 else .734
		heat.append(FORT.pose(x,.0,lift))
		rising.append(FORT.pose(x+.411,3.216,2.434*lift).scaled_local(Vector3(1.931,1.,1.427)))
	scenery.group(wall,"CourtEmbers",heat).material_override=ink
	scenery.group(wall,"CourtFire",heat).material_override=ASH.particles(FIRE,ink)
	scenery.group(wall,"CourtHearth",heat).material_override=ASH.particles(HEARTH,ink)
	var cloud:MultiMeshInstance3D=scenery.group(wall,"CourtSparks",rising)
	cloud.material_override=ASH.particles(ASH.SMOKE,ink)
	cloud.extra_cull_margin=2.1

static func stone(stage:Node3D,p:Vector3,i:int,size:=1.) -> void:
	var scenery=stage.get_meta("location_scenery")
	scenery.prop(stage,ROCKS[i%3],p,.0,size)
	scenery.prop(stage,"CourtShade",p,.0,size).material_override=ASH.shadows()

static func tyre(stage:Node3D,p:Vector3,i:int) -> void:
	var scenery=stage.get_meta("location_scenery")
	scenery.prop(stage,"CourtTyre",p,1.317*i,.863)
	scenery.prop(stage,"CourtShade",p,.0,.663).material_override=ASH.shadows()

# The root still turns around the post's foot in the rescue, landing and
# surrender signals. The tally travels with the cloth through the lean.
static func standard(stage:Node3D,p:Vector3,gate:String) -> Node3D:
	var scenery=stage.get_meta("location_scenery")
	var flag:MeshInstance3D=scenery.prop(stage,"CourtGuidon",p)
	flag.name="Standard_"+gate
	flag.extra_cull_margin=.113
	var fabric:=FORT.finish(scenery,YARD.BANNERS[gate],false)
	fabric.set_shader_parameter("marks",float(YARD.SIDE.find(gate)+1))
	flag.material_override=fabric
	scenery.prop(flag,"CourtPostShade",Vector3.ZERO).material_override=ASH.shadows()
	return flag
