extends "res://mithila/space/borrowed/court_stage.gd"
# Both arguments are made. Choosing which to lead with affects who gets
# to answer first, and the account entered in the journal.
const KING=preload("res://mithila/space/borrowed/king.gd")
const CRAFT=preload("res://mithila/space/borrowed/lanka_craft.gd")
const FLOOR:=Rect2(-5.17,-17.933,10.34,15.47)
const SEAT:=Vector3(.0,.724,-21.09)
const STAND:=Vector3(.0,.0,-14.245)
const BROTHER:=Vector3(-4.153,.0,-17.16)
const MARSHAL:=Vector3(3.557,.0,-16.92)
const GOLDEN:=Color("dfa75d")
const DARK:=Color("3e3147")
const WINE:=Color("892432")
const REDWOOD:=Color("6f392f")
const STONE:=Color("564656")
var king=KING.new()
var guard
var brother
var lord
var between:=Vector3(1.008,.0,-15.06)
var purpose:=0
var near:=.0
var corridor:=PackedVector3Array()
var late:=false
var remonstrance:=false

static func tile(g,a:Vector3,dx:float,dz:float,color:Color) -> void:
	var b:=a+Vector3.RIGHT*dx
	var c:=b+Vector3.BACK*dz
	var d:=a+Vector3.BACK*dz
	g.section(a,b,c,d,color.darkened(.16),color)

static func hall(parent:Node3D,scenery,coronation:=false) -> Node3D:
	var g:=G.new()
	var eaves:=Color("291f33")
	var lamps:=[]
	for i in range(-5,5):
		for j in range(-13,2):tile(g,Vector3(2*i,.01,2*j),2.,2.,STONE if (i+j)%2 else DARK)
	for s in [-1,1]:
		tile(g,Vector3(s*2.18-.054,.019,-18.432),.108,20.,GOLDEN)
		tile(g,Vector3(s*2.37-.029,.021,-18.432),.059,20.,GOLDEN)
		CRAFT.facade(g,s,DARK,eaves)
		for i in 6:
			var a:=Vector3(6.1*s,.0,-23.+i*4.74)
			g.rod(a,a+Vector3.UP*7.62,.526,.367,REDWOOD,12)
			g.rod(a,a+Vector3.UP*.663,.766,.603,GOLDEN,10)
			for h in [.79,1.194,4.864,5.031,6.83]:
				g.rod(a+Vector3.UP*h,a+Vector3.UP*(h+.105),.582,.582,GOLDEN,10)
			g.rod(a+Vector3.UP*6.882,a+Vector3.UP*7.62,.521,.887,GOLDEN,10)
			CRAFT.pillar(g,a,lamps)
			if i<5:CRAFT.bay(g,a+Vector3.BACK*2.37,s,coronation)
			if s==1:g.rod(a+Vector3.UP*7.633,a+Vector3(-12.2,7.633,.0),.482,.482,REDWOOD,8)
		for i in 4:
			var a:=Vector3(s*(1.55+1.876*i),.0,-24.87)
			g.section(a-Vector3.RIGHT*.778,a+Vector3.RIGHT*.778,a+Vector3(.778,7.,.0),a+Vector3(-.778,7.,.0),WINE,eaves)
			g.rod(a-Vector3.RIGHT*.84,a+Vector3(-.84,7.,.0),.039,.039,GOLDEN,8)
	# The reverse angle used to see straight out past the last carpet
	# tile. Close the entrance with paired timber doors under a lintel.
	g.section(Vector3(-10.,.0,3.24),Vector3(10.,.0,3.24),Vector3(10.,8.,3.24),Vector3(-10.,8.,3.24),DARK,eaves)
	for side:float in [-1.,1.]:
		for j in 9:
			var x:=side*(.177+.343*j)
			var foot:=Vector3(x,.0,3.112)
			g.rod(foot,foot+Vector3.UP*5.58,.197,.194,REDWOOD.lightened(.026*(j%3)),8)
			for h:float in [.47,1.77,3.64,4.978]:
				g.oval(foot+Vector3(.0,h,-.231),Vector3(.067,.067,.056),GOLDEN,6)
		for j in 3:
			var post:=Vector3(side*(3.298+2.561*j),.0,3.11)
			g.rod(post,post+Vector3.UP*7.791,.266,.184,REDWOOD,12)
			for h:float in [.0,.612,5.349,6.835]:g.rod(post+Vector3.UP*h,post+Vector3.UP*(h+.211),.28,.311,GOLDEN,12)
		var seal:=Vector3(side*1.491,2.723,2.872)
		g.oval(seal,Vector3(.602,.602,.115),WINE,14)
		for i in 18:
			var angle:=TAU*i/18.
			var radial:=Vector3(sin(angle),cos(angle),.0)
			g.rod(seal+radial*.113-Vector3.BACK*.161,seal+radial*.621-Vector3.BACK*.153,.058,.017,GOLDEN,6)
	for h:float in [.361,1.661,3.537,4.869,5.466,5.772]:
		g.rod(Vector3(-3.221,h,2.894),Vector3(3.221,h,2.894),.068,.068,GOLDEN,8)
	CRAFT.dais(g,coronation,lamps)
	g.section(Vector3(-10.,.0,-25.),Vector3(10.,.0,-25.),Vector3(10.,8.,-25.),Vector3(-10.,8.,-25.),DARK,eaves)
	tile(g,Vector3(-10.,7.941,-26.),20.,29.,eaves)
	tile(g,Vector3(-2.15,.016,-18.201),4.3,21.,WINE)
	for i in 4:
		var corner:=Vector3(-4.+.33*i,.181*i,-18.5-.337*i)
		var side:=Vector3.RIGHT*(8.-.66*i)
		var height:=Vector3.UP*.181
		g.section(corner,corner+side,corner+side+height,corner+height,GOLDEN,REDWOOD)
		tile(g,corner+height,side.x,-5.133,REDWOOD.lightened(.08))
		for x in [corner,corner+side]:
			g.section(x,x+height,x+height+Vector3.FORWARD*5.133,x+Vector3.FORWARD*5.133,REDWOOD,DARK)
	var throne:=SEAT+Vector3.FORWARD*1.472
	var room:=CRAFT.finish(g,parent,CRAFT.Place.COURT,Vector3.ZERO,coronation)
	# The whole assembly follows the existing room through the cut to
	# the roof. Inlay lighting shares the hall's existing torch positions.
	if scenery.site_maps.has("lanka-gallery"):
		room.material_override.set_shader_parameter("gallery",scenery.site_maps["lanka-gallery"])
		room.material_override.set_shader_parameter("lit_floor",true)
	var view:=ShaderMaterial.new()
	view.shader=preload("res://mithila/space/borrowed/mooncity.gdshader")
	view.set_shader_parameter("coronation",coronation)
	view.set_shader_parameter("heavens",load(preload("res://mithila/space/assets.gd").HEAVENS))
	# The two banks remain independently cullable in a side conversation.
	for turn:float in [.0,PI]:
		scenery.prop(room,"WindowCity",Vector3(.0,.0,-11.15),turn).material_override=view
	var bronze:=room.material_override.duplicate() as ShaderMaterial
	bronze.set_shader_parameter("hall_fitting",true)
	bronze.set_shader_parameter("hall_from_world",room.global_transform.affine_inverse())
	scenery.group(room,"Censer",lamps).material_override=bronze
	var fire:=ShaderMaterial.new()
	fire.shader=preload("res://mithila/space/borrowed/flames.gdshader")
	scenery.group(room,"OilTongues",lamps).material_override=fire
	scenery.prop(room,"SerpentDais",throne).material_override=bronze
	scenery.prop(room,"CrownSeat" if coronation else "LionSeat",throne).material_override=bronze
	var arches:Array=[]
	var coffers:Array=[]
	var windows:Array=[]
	for side in [-1.,1.]:
		for i in 5:
			var z:float=-20.63+i*4.74
			var inward:=Basis(Vector3.UP,-side*PI*.5)
			arches.append(Transform3D(inward,Vector3(side*6.1,.0,z)))
			windows.append(Transform3D(inward,Vector3(side*8.74,1.464,z)))
			coffers.append(Transform3D(Basis.IDENTITY,Vector3(side*3.64,7.891,z)))
	scenery.group(room,"Cusp",windows).material_override=bronze
	scenery.group(room,"BronzeArcade",arches).material_override=bronze
	scenery.group(room,"IronCoffer",coffers).material_override=bronze
	return room

func setup() -> void:
	courtyard=hall(stage,w.district.scenery)
	lord=actor("ravana","warden",SEAT)
	king.build(lord)
	king.pose(.0,false)
	brother=actor("vibhishana","pilot",BROTHER,.928)
	actor("prahasta","sumantra",MARSHAL,-1.031)
	guard=actor("guard","ferryman",STAND+Vector3(2.411,.0,.63),-1.989)
	lead.position=STAND
	tied=restraints()
	listener="ravana"
	match mode:
		"court_audience":
			lead.position=Vector3(.0,.0,-2.998)
			corridor=PackedVector3Array([Vector3(.0,.0,-8.94),STAND])
			enter("walk")
		"court_message":enter("warn")
		"court_intercede":
			guard.position=Vector3(4.763,.0,-13.67)
			enter("defend")
		"court_sentence":
			brother.position=between
			guard.position=STAND+Vector3(1.467,.0,.177)
			tell("sentence","path")

func arrive(phase:String) -> void:
	match phase:
		"walk":seek(corridor[purpose])
		"query":options=["Answer Prahasta","Address the king"]
		"warn":options=["Speak of Sita","Speak of Rama’s vow"]
		"defend":
			mark=between
			destination=Vector3.INF
			moving=Vector3.ZERO
		"argument":options=["An envoy’s rights","A reply for Rama"]
		"path":options=["Watch the gates","Count the patrols"]

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	super.face(id,focus,dt,gesture,weight,mood)
	if id=="ravana":king.pose(time,false)

func shot(role:String,other:String,dt:float) -> bool:
	if role=="ravana":
		lens(SEAT+Vector3(1.641,1.51,3.17),eye(role)+Vector3.DOWN*.142,36.,dt)
		return true
	if role=="hanuman":
		lens(lead.position+Vector3(-2.036,1.831,-2.769),eye(role)+Vector3.DOWN*.233,37.,dt)
		return true
	return false

func defend(dt:float,axis:Vector2) -> void:
	var to_man:Vector3=guard.position.direction_to(lead.position)
	var away:float=guard.position.distance_to(lead.position)
	if away>1.366:
		guard.walk(to_man*1.149,dt,FLOOR,w.clock)
		w.view.sync_shadow("ferryman")
	else:
		if not late:
			late=true
			say("Vibhishana","Wait! Brother, hear me first.",2.025)
		face("guard",eye("vibhishana"),dt,"strike",.55)
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.126:destination=Vector3.INF
	elif destination.is_finite():wish=((destination-brother.position)*1.477).limit_length(1.)
	brother.walk(wish*3.903,dt,FLOOR,w.clock)
	w.view.sync_shadow("pilot")
	distance=brother.position.distance_to(mark)
	lead.play(time,dt,"guard",guard.position)
	face("prahasta",eye("vibhishana"),dt)
	face("ravana",eye("vibhishana"),dt)
	if distance<.917:
		w.chosen.vii_stayed_hand=not late
		enter("argument",false)
	var centre:Vector3=brother.position.lerp(lead.position,.463)
	# Keep both ends of the crossing in view while the guard closes in.
	centre.x=lerpf(centre.x,(brother.position.x+guard.position.x)*.5,.82)
	lens(centre+Vector3(.0,3.623,6.094),centre+Vector3(.0,.927,-1.056),53.,dt)

func step(dt:float,axis:Vector2) -> void:
	if state=="defend":
		defend(dt,axis)
		return
	var focus:=eye("vibhishana") if state=="argument" else eye("hanuman")
	face("ravana",focus,dt)
	face("vibhishana",eye("ravana"),dt,"strike" if state=="argument" else "idle",.531)
	face("prahasta",focus,dt)
	if state=="walk":
		run(axis,dt,FLOOR,3.398)
		guard.position=lead.position+Vector3(1.488,.0,.353)
		face("guard",lead.position,dt)
		var p:Vector3=lead.position
		lens(p+Vector3(.0,2.966,4.768),p.lerp(SEAT,.467)+Vector3.UP*1.33,52.,dt)
		if distance<1.029:
			purpose+=1
			if purpose==corridor.size():tell("throne","query")
			else:seek(corridor[purpose])
		return
	face("guard",focus,dt)
	var role:="prahasta" if state=="query" and selected==0 else "ravana"
	face("hanuman",eye(role),dt,"idle")
	if state=="argument":lens(STAND+Vector3(3.34,2.649,3.121),brother.position+Vector3.UP*1.361,42.,dt)
	elif state=="path":lens(STAND+Vector3(-3.266,2.399,-3.327),lead.position+Vector3.UP,42.,dt)
	else:lens(STAND+Vector3(-1.447,2.177,3.286),STAND.lerp(SEAT,.59)+Vector3.UP*1.414,42.,dt)

func press() -> void:
	match state:
		"walk","defend":destination=mark
		"query":
			listener="prahasta" if selected==0 else "ravana"
			w.chosen.vii_address=listener
			tell("identity","finish")
		"warn":
			w.chosen.vii_message="sita" if selected==0 else "rama"
			tell("warn+warnarmy+anger" if selected==0 else "warnarmy+warn+anger","finish")
		"argument":
			w.chosen.vii_intercession="law" if selected==0 else "answer"
			tell("envoy+sender" if selected==0 else "sender+envoy","finish")
		"path":
			w.chosen.vii_watch="gates" if selected==0 else "patrols"
			tell("streets","finish")

func hint() -> String:
	match state:
		"walk":return "Walk between the pillars to the throne."
		"query":return "Who do you answer?"
		"warn":return "How will you open Sugriva’s message?"
		"defend":return "As Vibhishana, step between the guard and the envoy."
		"argument":return "What will make your brother listen?"
		"path":return "What can you learn as they take you through Lanka?"
	return ""

func verb() -> String:
	match state:
		"walk":return "Advance"
		"query":return "Answer"
		"warn":return "Speak"
		"defend":return "Intercede"
		"argument":return "Plead"
		"path":return "Watch"
	return ""

func report(data:Dictionary) -> void:
	data.late=late
	data.walked=purpose
	if state=="defend":
		var delta:Vector3=between-brother.position
		data.between=[delta.x,delta.z]

func leave() -> void:king.end()
