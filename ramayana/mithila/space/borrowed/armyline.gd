extends RefCounted

const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const INLET=preload("res://mithila/space/scenery/army_water.gdshader")
const OFFSHORE=preload("res://mithila/space/scenery/harbour.gdshader")
const CENTRE:=Vector3(.0,.0,23.641)
const GROUND:=Vector3(.0,-7.,68.)
const FIRST_LINE:=Vector3(.0,-10.,72.)
const FLANK:=37.914
const SPAN:=6.48
const ROAD_START:=40.19
const COURSE:=6.*2.729

static func reserve(clearings:Array) -> void:
	# Keep the central fighting area unchanged. Remove the forest from
	# under the outer spurs, beach and open sea behind the inlet.
	clearings.append(Rect2(-53.,-38.,26.,55.))
	clearings.append(Rect2(27.,-38.,26.,55.))
	clearings.append(Rect2(-82.,30.,164.,108.))
	clearings.append(Rect2(-82.,17.,55.,13.))
	clearings.append(Rect2(27.,17.,55.,13.))

# Resolve only after the last structure is in place. On one stretch of
# road the camp can appear on one cut, clear for a duel and reappear on
# the next. Direct replays can begin on any one of those cuts.
static func layout(stage:Node3D) -> String:
	if not stage.has_node("ArmyRear"):return ""
	if stage.has_node("QuietWater"):return "war-dawn"
	if stage.has_node("Suvela"):return "war-suvela"
	if stage.has_meta("army_first_line"):return "war-watch" if stage.has_node("SuvelaCamp") else "war-front"
	if not stage.has_node("SuvelaCamp"):return "war-wall"
	return "war-camp" if stage.has_meta("army_rampart") else "war-tents"

static func light(stage:Node3D) -> void:
	var key:=layout(stage)
	if key.is_empty():return
	if key=="war-tents":outer_camp(stage)
	var scenery=stage.get_meta("location_scenery")
	var ground:ShaderMaterial=scenery.street_floor
	if ground==null or not scenery.site_maps.has(key):return
	ground.set_shader_parameter("site_light",scenery.site_maps[key])
	ground.set_shader_parameter("site_bounds",FIRST_LINE if stage.has_meta("army_first_line") else GROUND)
	stage.set_meta("army_floor",ground)

static func retire(stage:Node3D) -> void:
	if not stage.has_meta("army_floor"):return
	var ground:ShaderMaterial=stage.get_meta("army_floor")
	ground.set_shader_parameter("site_bounds",Vector3.ZERO)
	ground.set_shader_parameter("site_light",null)
	stage.remove_meta("army_floor")

# Add this last, after the site's gate, tower and water decisions. A
# council outside the wall looks out on the second watch. Other scenes
# use exactly this strip of ground for the rampart or the sacred stream.
static func outer_camp(stage:Node3D) -> void:
	if stage.has_node("SecondWatch"):return
	var scenery=stage.get_meta("location_scenery")
	var ink:=FORT.finish(scenery,Color("b07335"),false)
	var yard:=Node3D.new()
	yard.name="SecondWatch"
	stage.add_child(yard)
	var stakes:=[]
	var towers:=[]
	var fires:=[]
	var stores:=[]
	var tents:=[]
	for s:float in [-1.,1.]:
		towers.append(FORT.pose(s*5.841,-31.733+.741*s,.812+.114*s,-.091*s))
		towers.append(FORT.pose(s*20.17,-35.156-1.428*s,.674-.127*s,.191*s))
		fires.append(FORT.pose(s*3.374,-29.486+.847*s,1.+.093*s))
		fires.append(FORT.pose(s*14.831,-25.418+1.266*s,.94-.148*s))
		stores.append(FORT.pose(s*20.68,-25.247-1.716*s,.874-.133*s,-.316*s))
		stakes.append(FORT.pose(s*11.644,-27.947+.284*s,.783+.122*s,-.173*s))
		stakes.append(FORT.pose(s*19.633,-31.634-.321*s,.879-.13*s,.059*s))
		for j in 3:
			tents.append(FORT.pose(s*(3.711+j*6.341),-40.973-1.147*cos(3.14*j+s),1.241+.271*sin(j*1.676+s),.157*cos(j*2.077+s)))
	stores.append(FORT.pose(.721,-47.617,1.43,.06))
	scenery.group(yard,"ArmyLookout",towers).material_override=ink
	scenery.group(yard,"ArmyStore",stores).material_override=ink
	scenery.group(yard,"ArmyBrazier",fires).material_override=ink
	scenery.group(yard,"ArmyFence",stakes)
	scenery.group(yard,"SiegePavilion",tents).material_override=ink
	# The reserve tents lie beyond the traced field, so they always
	# carry the compact grounding layer used by the camp on Suvela.
	var shade:=ShaderMaterial.new()
	shade.shader=FORT.CONTACT
	if not FORT.projected(scenery):
		shade.set_shader_parameter("edge",GROUND.y-GROUND.z*.5)
	scenery.group(yard,"SiegeCampShade",tents).material_override=shade
	if FORT.projected(scenery):
		scenery.group(yard,"ArmyWatchShade",towers).material_override=shade
		scenery.group(yard,"ArmyStoreShade",stores).material_override=shade

# Both the gate and the council can arrive first on a replay. The camera
# must see the same rear approach and never a second set of posts.
static func place(stage:Node3D) -> void:
	var scenery=stage.get_meta("location_scenery")
	if not scenery.meshes.has("ArmyCauseway") or stage.has_node("ArmyRear"):return
	var root:=Node3D.new()
	root.name="ArmyRear"
	stage.add_child(root)
	var ochre:=FORT.finish(scenery,Color("c27b32"),false)
	var shade:=ShaderMaterial.new()
	shade.shader=FORT.CONTACT
	var surge:=ShaderMaterial.new()
	surge.shader=INLET
	surge.set_shader_parameter("ripple",preload("res://mithila/space/art/kosala-water-normal.webp"))
	surge.set_shader_parameter("dusk",ochre.get_shader_parameter("dusk"))
	scenery.prop(root,"ArmyCauseway",CENTRE).material_override=ochre
	scenery.prop(root,"ArmyMouth",CENTRE)
	var water:MeshInstance3D=scenery.prop(root,"ArmyInlet",CENTRE)
	water.material_override=surge
	water.extra_cull_margin=.34
	water.lod_bias=128.
	var watchers:=[]
	var stacks:=[]
	var lamps:=[]
	var fences:=[]
	for s:float in [-1.,1.]:
		var inward:=-s*PI*.5
		# Keep at least a full metre between the stake line and the
		# broadest combat or escort lane, even at its outer corners.
		for i in 3:
			var z:=-23.187+11.173*i
			fences.append(FORT.pose(25.691*s,z,.96+.163*sin(i+s),inward))
			lamps.append(FORT.pose(24.867*s,z+4.765,.831+.143*sin(i*4.741+s)))
		watchers.append(FORT.pose(s*10.37,19.476,1.+s*.127,PI))
		watchers.append(FORT.pose(s*26.166,10.319,.746-s*.143,inward))
		stacks.append(FORT.pose(18.437*s,19.518,.949-s*.087,PI+s*.137))
		lamps.append(FORT.pose(7.541*s,17.443,1.064))
		lamps.append(FORT.pose(24.271*s,13.324,.978))
	scenery.group(root,"ArmyLookout",watchers).material_override=ochre
	scenery.group(root,"ArmyStore",stacks).material_override=ochre
	if FORT.projected(scenery):
		scenery.group(root,"ArmyWatchShade",watchers).material_override=shade
		scenery.group(root,"ArmyStoreShade",stacks).material_override=shade
	scenery.group(root,"ArmyBrazier",lamps).material_override=ochre
	scenery.group(root,"ArmyFence",fences)
	if scenery.meshes.has("PlainWalk"):flanks(scenery,stage,ochre)
	if scenery.meshes.has("HarbourStep"):harbour(scenery,stage,ochre)

static func harbour(scenery,stage:Node3D,ink:ShaderMaterial) -> void:
	var beach:=Node3D.new()
	beach.name="SeaGate"
	stage.add_child(beach)
	for mesh:String in ["HarbourDunes","HarbourPoint","HarbourPalm","HarbourCape"]:
		scenery.prop(beach,mesh,Vector3.ZERO)
	scenery.prop(beach,"HarbourStep",Vector3.ZERO).material_override=ink
	var sea:=ShaderMaterial.new()
	sea.shader=OFFSHORE
	sea.set_shader_parameter("surface_wave",preload("res://mithila/space/art/kosala-water-normal.webp"))
	sea.set_shader_parameter("foam_map",preload("res://mithila/space/art/earth.webp"))
	sea.set_shader_parameter("dusk",ink.get_shader_parameter("dusk"))
	var water:MeshInstance3D=scenery.prop(beach,"HarbourSwell",Vector3.ZERO)
	water.material_override=sea
	water.extra_cull_margin=.41
	water.lod_bias=128.
	var spans:=[]
	for j in 9:spans.append(FORT.pose(.0,ROAD_START+COURSE*(j+.5)))
	scenery.group(beach,"HarbourRoad",spans).material_override=ink
	for side:float in [-1.,1.]:
		var marks:=[]
		for j in 4:marks.append(FORT.pose(5.713*side,ROAD_START+COURSE*j,1.,PI if side<.0 else .0))
		var cloth:=FORT.finish(scenery,Color("d97029") if side<.0 else Color("22878d"),false)
		scenery.group(beach,"HarbourSignals",marks).material_override=cloth

static func flanks(scenery,stage:Node3D,ink:ShaderMaterial) -> void:
	var sides:=Node3D.new()
	sides.name="FieldWings"
	stage.add_child(sides)
	var lights:=[]
	var towers:=[]
	for side:float in [-1.,1.]:
		var east:=side>.0
		var inward:=-PI*.5*side
		var at:=Vector3(side*FLANK,.0,-10.8)
		scenery.prop(sides,"PlainSpur" if east else "PlainRise",at,inward)
		scenery.prop(sides,"PlainBrush" if east else "PlainTrees",at,inward)
		var growth:MeshInstance3D=scenery.prop(sides,"PlainSprays" if east else "PlainLeaves",at,inward)
		growth.material_override=stage.get_meta("field_canopy")
		var arches:=[]
		for j in (2 if east else 5):
			arches.append(FORT.pose(at.x,-30.11+j*SPAN,1.,inward))
		scenery.group(sides,"PlainWalk",arches).material_override=ink
		var first:=-30.11+SPAN*.5
		lights.append(FORT.pose(at.x,first if not east else 2.87,1. if not east else .813,inward))
		towers.append(FORT.pose(at.x,first if east else first+SPAN*4.,1. if east else .932,inward))
		if east:
			scenery.prop(sides,"PlainBreak",Vector3(at.x,.0,first+SPAN*1.5),inward).material_override=ink
	scenery.group(sides,"PlainLight",lights).material_override=ink
	scenery.group(sides,"PlainRelay",towers).material_override=ink
