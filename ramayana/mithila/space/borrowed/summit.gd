extends RefCounted

const CAMP=preload("res://mithila/space/borrowed/embassy_set.gd")
const WARDROBE=preload("res://mithila/space/borrowed/court_costume.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const RANGE=preload("res://mithila/space/borrowed/summit_range.gd")
const FLIGHT=preload("res://mithila/space/borrowed/ridgeflight.gd")
const HUNT=preload("res://mithila/space/borrowed/summit_hunt.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const LAWS:=[
	["Jambavan","Go north beyond the sea. Look for golden Rishabha and white Kailasa."],
	["Jambavan","Between those peaks a ridge shines with four herbs. Sanjivani, Vishalyakarani, Suvarnakarani and Sandhani."],
	["Jambavan","Bring them to the field. The brothers and all our fallen companions need them."],
	["Hanuman","Watch for me from the camp."]]
const FIND:=[
	["Jambavan","Vibhishana, can you tell me whether Hanuman lives?"],
	["Vibhishana","You ask for him before Rama, before Sugriva?"],
	["Jambavan","If he lives, we have hope for every one of them."],
	["Hanuman","I am here, elder. Tell me what I can do."]]
const EMBRACE:=[
	["Hanuman","I could not tell the plants apart. I brought you the peak."],
	["Sushena","Here it is. Come close, Rama. He is breathing more deeply."],
	["Rama","Lakshmana. Come here, my brother."],
	["Rama","What could victory mean to me if you were gone?"],
	["Lakshmana","You still owe Vibhishana your promise. Finish what you came to do."]]
const REVIVAL:=[
	["Angada","I remember arrows in the dark. Now the ground smells of flowers."],
	["Rama","Lakshmana! You are awake."],
	["Lakshmana","I can stand. Look, brother. Our people are rising too."],
	["Hanuman","I will put the peak back where it stood."]]
const START:=Vector3(.0,.0,-12.)
const IX:={
	"rama":Vector3(-4.,.0,-19.),"lakshmana":Vector3(-2.6,.0,-19.),"pilot":Vector3(-2.,.0,-12.),
	"hanuman":START,"angada":Vector3(4.02,.0,-14.768),"jambavan":Vector3(2.11,.0,-24.42),
	"mainda":Vector3(5.172,.0,-17.437),"nila":Vector3(-5.391,.0,-14.681)}
const X:={
	"lakshmana":START,"rama":Vector3(-1.38,.0,-12.),"pilot":Vector3(.0,.0,-13.78),
	"sushena":Vector3(1.38,.0,-12.),"hanuman":Vector3(2.09,.0,-10.86)}
const CHECKS:=[Vector3(-3.287,.0,-17.711),Vector3(2.976,.0,-14.33),Vector3(4.016,.0,-17.961)]
const STANDARDS:=[Vector3(-3.483,.0,-21.672),Vector3(2.241,.0,-23.341),Vector3(5.391,.0,-21.66)]
const MOUNT:=Vector3(-5.291,.0,-10.18)
# MOUNT marks the near lip of the rock where the rescuers stop.
const LEDGE:=MOUNT+Vector3(-1.59,-.37,-.944)
const STEM:=LEDGE+Vector3(2.148,1.424,.96)
const PICKING:=Vector3(STEM.x+.421,.0,STEM.z+.618)
const BEDSIDE:=START+Vector3(1.047,.0,-.394)
const TAKEOFF:=LEDGE+Vector3(2.79,.37,1.301)
const HERB=preload("res://mithila/space/company/herb_mount.gd")
const ROOM:=Rect2(-7.,-28.,14.,22.)
var w
var stage:Node3D
var key:=""
var second:=false
var driver
var look:=WARDROBE.new()
var hands:=HANDS.new()
var family
var active
var roster:Dictionary={}
var state:=""
var t:=.0
var age:=.0
var after:=""
var rows:Array=[]
var line:=0
var selection:=0
var pressed:=false
var seen:Array=[]
var goals:Array[Vector3]=[]
var previous:=""
var phase:=0
var assist:=false
var near:=false
var cut:=true
var torch:Node3D
var breeze:Array[Node3D]=[]
var fragment:Node3D
var ridge:=RANGE.ridge(2)
var sprig:Node3D
var awake:Dictionary={}
var contact:=Vector3.ZERO
var place:=Vector3.ZERO
var speed:=Vector3.ZERO
var anchor:=Vector3.ZERO
var focus:=Vector3.ZERO
var carrier:=""
var steady:=.0
var delay:=.0
var progress:=.0
var towards:=Vector3.ZERO
var angle:=.0
var aim:=.0
var errors:=0
var progress_hold:=.0
var bias:=Vector2.ZERO
var travelled:=.0

func begin(journey,which:String) -> void:
	w=journey
	second=which.begins_with("secondflight_")
	key=which.get_slice("_",1)
	if key in FLIGHT.FLIGHTS:driver=FLIGHT.new()
	elif key in HUNT.CLIMBS or key in HUNT.LEAVES or key in HUNT.LOOSEN or key in ["peaks","remember"]:driver=HUNT.new()
	if driver:
		driver.begin(w,key,second)
		return
	stage=w.tasks.stage
	family=w.props.family
	for id in w.view.actors:
		var actor=w.view.actors[id]
		actor.hide()
		actor.walk_clearance=null
	for plane in w.view.shadow_planes.values():plane.hide()
	CAMP.camp(stage)
	CAMP.rampart(stage)
	var cast:Dictionary=X if second else IX
	for id in cast:
		var person
		if id in ["rama","lakshmana","pilot"]:
			person=w.view.actors[id]
			person.show()
		else:person=VANARA.spawn(stage,id)
		roster[id]=person
		person.position=cast[id]
		person.rotation.y=PI if id=="hanuman" and not second else .0
		awake[id]=1. if id in ["pilot","hanuman","sushena"] or (second and id=="rama") or key=="rise" else .0
	look.fit(roster.pilot,"vibhishana")
	w.tasks.speak_as(roster.pilot,"Vibhishana")
	active=roster.hanuman
	carrier="hanuman"
	if key in ["watch","bear","advice"]:make_torch()
	if key in ["breath","rise","healer","awake"]:make_crest()
	match key:
		"watch":
			goals.assign(CHECKS)
			lines([["Vibhishana","Hanuman, bring the light. We must find who still answers."],["Hanuman","I will check the brothers and the scattered ranks."]],"order")
		"bear":
			goals.assign(STANDARDS)
			for i in goals.size():CAMP.standard(stage,goals[i]+Vector3(-.641,.0,-.864),["south","north","west"][i])
			active.position=CHECKS[2]
			roster.pilot.position=CHECKS[2]+Vector3(-1.12,.0,.497)
			lines([["Vibhishana","I heard someone behind the standards. Try the fallen line."]],"roam")
		"advice":
			active.position=STANDARDS[1]
			roster.pilot.position=STANDARDS[1]+Vector3(-1.432,.0,.291)
			lines(LAWS,"end")
		"ready":
			active.position=Vector3(.0,.0,-15.16)
			lines([["Hanuman","The river gives me a low passage. The gold crags catch a stronger wind."]],"route")
		"leap":
			selection=1 if w.chosen.get("ix_ascent","river")=="river" else 0
			var clue:="The valley is full of cloud." if selection else "The high route is lost in cloud."
			lines([["Hanuman",clue+" I know the shape of the ridge. I can reach it again."]],"route")
		"breath":
			var first:String=w.chosen.get("ix_rescue_first","brothers")
			goals.assign([IX.angada,IX.mainda,IX.jambavan,IX.lakshmana,IX.rama,IX.nila] if first=="ranks" else [IX.rama,IX.lakshmana,IX.nila,IX.jambavan,IX.angada,IX.mainda])
			active.position=MOUNT+Vector3(1.352,.0,1.123)
			roster.pilot.position=MOUNT+Vector3(2.842,.0,1.228)
			lines([["Vibhishana","The mountain has come down by the camp. The scent is already on the wind."]],"air")
		"rise":
			active.position=TAKEOFF
			lines(REVIVAL,"end")
		"healer":
			active=roster.sushena
			carrier="sushena"
			roster.hanuman.position=MOUNT+Vector3(.0,.0,1.684)
			goals.assign([PICKING,START+Vector3(1.064,.0,.65)])
			enter("roam")
		"awake":
			roster.sushena.position=BEDSIDE
			roster.sushena.rotation.y=-1.113
			roster.hanuman.position=MOUNT+Vector3(1.04,.0,1.677)
			lines(EMBRACE,"end")
	frame(.0)

func make_torch() -> void:
	var g:=G.new()
	g.rod(Vector3.DOWN*.27,Vector3.UP*.29,.023,.036,RANGE.BARK,7)
	g.rod(Vector3.UP*.29,Vector3.UP*.347,.073,.091,RANGE.GOLD,8)
	for j in 6:
		var h:=.116+.027*j
		g.rod(Vector3.UP*h,Vector3.UP*(h+.022),.041,.042,RANGE.GOLD if j%3==0 else RANGE.BARK.lightened(.27),9)
	torch=g.finish(stage)
	var light:=OmniLight3D.new()
	light.light_color=Color("ffc16b")
	light.light_energy=2.273
	light.omni_range=4.93
	light.shadow_enabled=false
	torch.add_child(light)
	for j in 3:
		var flame:=MeshInstance3D.new()
		var face:=QuadMesh.new()
		face.size=Vector2(.291-.025*j,.42+.081*j)
		face.center_offset=Vector3(.0,face.size.y*.404,.0)
		flame.mesh=face
		var fire:=ShaderMaterial.new()
		fire.shader=preload("res://mithila/space/fire.gdshader")
		fire.set_shader_parameter("flame",preload("res://mithila/art/flame-1.webp"))
		fire.set_shader_parameter("phase",1.58*j)
		flame.material_override=fire
		flame.rotation.y=j*PI/3.
		flame.position=Vector3.UP*.345
		flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		torch.add_child(flame)
	light.position=Vector3.UP*.447
	var broken:=G.new()
	for i in 67:
		var p:=START+Vector3(6.41*sin(i*41.278),.021,-11.716+14.671*sin(i*3.273))
		var h:=Vector3(.447*cos(i*2.176),.024+.324*absf(sin(i*24.1)),.512)
		broken.rod(p,p+h,.017,.011,RANGE.BARK,5)
		broken.rod(p+h,p+h*1.136,.047,.006,RANGE.IRON,5)
	broken.finish(stage)

func make_crest() -> void:
	fragment=RANGE.peak(stage,w.district.scenery)
	fragment.position=LEDGE
	if second:
		var stem:MeshInstance3D=w.district.scenery.prop(stage,"RecoveryStem",STEM)
		stem.material_override=preload("res://mithila/space/scenery/alpine.gd").pigment(.612,true)
		sprig=stem
		HERB.mount(sprig,HERB)
	else:
		for i in 21:
			var g:=G.new()
			g.oval(Vector3.ZERO,Vector3(.044,.027,.081),RANGE.BLOOM[i%4],4)
			breeze.append(g.finish(stage,MOUNT))

func enter(next:String) -> void:
	state=next
	t=.0
	held_action_reset()
	if state=="end":w.tasks.complete()
	if state=="roam" and not goals.is_empty() and selection>=goals.size():selection=0

func held_action_reset() -> void:
	pressed=false
	near=false
	assist=false
	steady=.0
	speed=Vector3.ZERO

func lines(list:Array,next:String) -> void:
	rows=list
	line=0
	after=next
	enter("words")
	cut=true

func advance() -> void:
	w.director.audio.finish_line()
	if key=="awake" and line==1:awake.lakshmana=1.
	if key=="awake" and line==2:
		enter("embrace")
		return
	if key=="rise" and line+1>=rows.size():
		enter("restore")
		return
	line+=1
	t=.0
	cut=true
	if line>=rows.size():enter(after)

func prompt() -> String:
	if driver:return driver.prompt()
	match state:
		"words":return "Next"
		"order":return "Search"
		"route":return "Take route"
		"air":return "Follow" if absf(angle_difference(angle,aim))>.374 else "Guide"
		"roam":
			if not near:return "Approach"
			if key=="healer":return "Take herb" if phase==0 else "Attend"
			return "Call out" if key=="bear" else "Look"
		"restore":return "Return peak"
	return ""

func advice() -> String:
	if driver:return driver.advice()
	match state:
		"order":return "Choose where to carry the light first."
		"route":return "Pick an opening through the cloud." if second else "Choose a course north."
		"roam":
			if key=="healer":return "Guide Sushena to the peak." if phase==0 else "Bring Sushena to Lakshmana’s side."
			return ("Stick" if w.touch else w.move_keys())+" to approach the marked figures."
		"air":return "Turn the breeze towards the marked group."
		"restore":return "Take the peak back to its place in the mountains."
	return ""

func act() -> void:
	if driver:
		driver.act()
		return
	match state:
		"words":
			if t>.151:advance()
		"order":
			w.chosen.ix_rescue_first="brothers" if selection==0 else "ranks"
			if selection==1:goals.assign([CHECKS[1],CHECKS[2],CHECKS[0]])
			selection=0
			enter("roam")
		"route":
			if second:w.chosen.x_pass="west" if selection else "east"
			else:w.chosen.ix_ascent="peaks" if selection else "river"
			enter("end")
		"roam":
			if not near:assist=true
			else:inspect()
		"air":
			if absf(angle_difference(angle,aim))>.374:assist=true
			else:
				angle=aim
				enter("restore_group")
		"restore":
			w.chosen.ix_summit_return=true
			enter("lift")

func inspect() -> void:
	var p:=goals[selection]
	seen.append(selection)
	phase+=1
	if key=="healer":
		if phase==1:
			anchor=active.position
			enter("pick")
		else:
			w.chosen.x_physician=true
			enter("end")
	elif key=="bear":
		if selection==1:
			active.position=STANDARDS[1]
			lines(FIND,"end")
		else:
			selection=1
			lines([["Vibhishana","Closer to the middle. There, beside the standard."]],"roam")
	else:
		var rows_here:=[["Hanuman","The brothers lie together. Their bows have fallen."]]
		if p==CHECKS[1]:rows_here=[["Vibhishana","Angada is here. I can barely hear him."]]
		elif p==CHECKS[2]:rows_here=[["Hanuman","Mainda, I will come back for you."]]
		if phase<goals.size():selection+=1
		lines(rows_here,"roam" if phase<goals.size() else "end")

func point(p:Vector2) -> void:
	if driver:
		driver.point(p)
		return
	if state in ["order","route"]:selection=0 if p.x<w.guide.size.x*.5 else 1
	elif state=="air":
		var center:Vector2=w.guide.projected(MOUNT+Vector3.UP*2.)
		var d:=p-center
		angle=atan2(d.x,-d.y)
	elif state=="roam" and key=="bear":
		var best:=INF
		for j in goals.size():
			if j in seen:continue
			var d:float=p.distance_to(w.guide.projected(goals[j]))
			if d<best:
				best=d
				selection=j
		near=active.position.distance_to(goals[selection])<1.17
	act()

func in_play() -> bool:
	if driver:return driver.in_play()
	return assist or state in ["restore_group","pick"]

func roam(dt:float,axis:Vector2) -> void:
	var goal:=goals[selection]
	var drive:=Vector3(axis.x,.0,axis.y)
	if drive.length()>.119:assist=false
	if assist:drive=(goal-active.position).limit_length()
	speed=speed.move_toward(drive*3.873,dt*10.478)
	var p:Vector3=active.position+speed*dt
	if key=="healer":
		var edge:=Vector3(p.x-LEDGE.x,.0,p.z-LEDGE.z)
		if edge.length()<2.904:
			p=Vector3(LEDGE.x,.0,LEDGE.z)+edge.normalized()*2.904
	p.x=clampf(p.x,ROOM.position.x,ROOM.end.x)
	p.z=clampf(p.z,ROOM.position.y,ROOM.end.y)
	travelled+=p.distance_to(active.position)
	active.position=p
	if key=="bear" and not assist:
		for j in goals.size():
			if j not in seen and p.distance_to(goals[j])<1.17:selection=j
	near=active.position.distance_to(goals[selection])<1.117
	if near and assist:
		assist=false
		speed=Vector3.ZERO
	if carrier=="hanuman":
		var delta:Vector3=roster.pilot.position-active.position
		var distance:=delta.length()
		if distance>2.362:roster.pilot.position=roster.pilot.position.move_toward(active.position,dt*3.347)

func current_ally() -> String:
	for id in IX:
		if IX[id]==goals[phase]:return id
	return "angada"

func wind(dt:float,axis:Vector2) -> void:
	var delta:=goals[phase]-MOUNT
	aim=atan2(delta.x,-delta.z)
	if state=="air":
		if axis.length()>.174:
			assist=false
			angle=rotate_toward(angle,atan2(axis.x,-axis.y),dt*3.876)
		elif assist:angle=rotate_toward(angle,aim,dt*3.436)
		else:angle=wrapf(angle+dt*.193*sin(age*1.472),-PI,PI)
	else:
		awake[current_ally()]=smoothstep(.067,.944,t)
		if t>1.138:
			phase+=1
			if phase>=goals.size():
				w.chosen.ix_field_restored=true
				enter("end")
				return
			enter("air")
	var out:=Vector3(sin(angle),.0,-cos(angle))
	var place:=MOUNT+Vector3.UP*1.861
	for j in breeze.size():
		var u:=fposmod(age*.54+j*.14271,1.)
		breeze[j].position=place+out*(delta.length()*u)+Vector3.UP*(.393*sin(TAU*u*2.+j)-1.489*u)
		breeze[j].position+=out.cross(Vector3.UP)*.494*cos(5.731*u+j)
		breeze[j].rotation.y=-angle

func tick(dt:float,axis:Vector2) -> void:
	if driver:
		driver.tick(dt,axis)
		return
	t+=dt
	age+=dt
	match state:
		"words":
			if t>w.director.audio.event_span(rows[line],clampf(str(rows[line][1]).length()*.048+1.377,2.918,6.117)):advance()
		"roam":roam(dt,axis)
		"pick":
			var step:=anchor.lerp(PICKING,smoothstep(.0,.574,t))
			speed=(step-active.position)/maxf(.001,dt)
			active.position=step
			if t>1.274:
				selection=1
				lines([["Sushena","Here. Hanuman, let me through."]],"roam")
		"air","restore_group":wind(dt,axis)
		"order","route":
			if absf(axis.x)>.38:selection=1 if axis.x>.0 else 0
		"lift":
			if t>2.683:enter("end")
		"embrace":
			if t>2.229:
				w.chosen.x_lakshmana_awake=true
				line=3
				enter("words")
	if state!="end":frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func spoken() -> String:
	if state!="words":return ""
	var name:String=rows[line][0].to_lower()
	return "pilot" if name=="vibhishana" else name

func acting(dt:float) -> void:
	hands.restore()
	family.restore()
	var voice:=spoken()
	if key=="awake":
		var lift:=smoothstep(.0,1.,t) if line==1 else .0 if line==0 else 1.
		awake.lakshmana=lift
		roster.lakshmana.rotation.y=-PI*.5
		roster.rama.rotation.y=PI*.5
	if key=="rise":
		var help_up:=smoothstep(.15,1.784,t) if line==1 else 1. if line>1 else .0
		roster.rama.position=IX.rama+Vector3.RIGHT*.487
		roster.rama.rotation.y=1.39
		roster.lakshmana.rotation.y=-1.383
		awake.lakshmana=.452+.548*help_up
	for id in roster:
		var actor=roster[id]
		var strength:float=awake[id]
		var aim:Vector3=active.eye_position()
		if id==carrier:
			if state=="pick":aim=STEM
			elif state=="roam":aim=goals[selection]+Vector3.UP*.761
			elif voice in roster and voice!=carrier:aim=roster[voice].eye_position()
			else:aim=roster.lakshmana.eye_position()
		if key=="awake" and id in ["rama","lakshmana","sushena"] or key=="rise" and id in ["rama","lakshmana"]:
			aim=roster.rama.eye_position() if id=="lakshmana" else roster.lakshmana.eye_position()
		if id in ["rama","lakshmana","pilot"]:
			if id=="pilot" or key!="awake" and strength>.96:
				actor.rotation.y=lerp_angle(actor.rotation.y,atan2(aim.x-actor.position.x,aim.z-actor.position.z),1.-exp(-dt*4.042))
			var look_at:Vector3=aim if strength>.48 else Vector3.INF
			actor.acting(actor.rest_clip,dt,age,t,{},.0,"loss" if strength<.73 else "warm" if key in ["awake","rise"] else "warn",look_at,true)
			if strength<1.:
				var seated:=1.-smoothstep(.38,1.,strength)
				family.body(actor).recline(1.-strength,.471*strength,.357*(1.-strength),.0,seated)
				actor.bends.sample()
			elif key=="awake" and id=="rama" and line<=2 and state=="words":
				var rise:=smoothstep(.0,.933,t) if line==2 else .0
				family.body(actor).lower(.844*(1.-rise),.238,true,false)
		else:
			var moving:bool=id==carrier and state in ["roam","pick"] and speed.length()>.097
			var pose:="down" if strength<.917 else "run" if moving else "talk" if id==voice else "idle"
			var amount:=1.-strength if pose=="down" else speed.length()/5.128 if moving else 1.
			if id=="hanuman" and state in ["lift","restore"]:
				var u:=smoothstep(.268,1.28,t) if state=="lift" else .0
				actor.rotation.y=-.449+.933*smoothstep(.457,1.,u)
				actor.scale=Vector3.ONE*(1.+.342*u)
				actor.position=TAKEOFF+Vector3.UP*6.81*(smoothstep(1.419,2.654,t) if state=="lift" else .0)
				pose="crouch"
				amount=.502*(1.-smoothstep(.0,.55,u))
				aim=LEDGE+ridge[5]+Vector3.UP*(u*3.8)
			elif moving:actor.face_direction(speed,dt,7.361)
			elif pose!="down":actor.face_direction(aim-actor.position,dt,4.229)
			if key=="awake" and id=="sushena" and line==1:
				pose="crouch"
				amount=1.-smoothstep(.82,1.987,t)
			actor.play(age,dt,pose,aim,amount)
	if key=="rise" and line in [0,1,2]:
		var lift:=clampf((float(awake.lakshmana)-.452)/.548,.0,1.)
		var hold:=1.-smoothstep(.0,.88,t) if line==2 else 1.
		var support:Vector3=roster.rama.position+Vector3(.456,.659+.402*lift,.193)
		family.body(roster.rama).lower(.416*(1.-lift),.302*(1.-lift),false,false)
		hands.touch(roster.rama,false,support,Vector3.UP,Vector3.RIGHT,hold,.632)
		hands.touch(roster.lakshmana,true,support+Vector3.UP*.064,Vector3.DOWN,Vector3.LEFT,hold,.617)
	if torch:
		var grip:Vector3=active.to_global(Vector3(-.389,1.273,.363))
		torch.position=grip
		hands.touch(active,false,grip,Vector3.LEFT,Vector3.UP,1.,.924)
		torch.get_child(0).light_energy=2.016+.253*sin(8.147*age)
	if sprig and (key=="awake" or phase>=1):
		var healer=roster.sushena
		var position:Vector3=healer.to_global(Vector3(-.344,1.037,.442))
		var reach:=1.
		if state=="pick":
			reach=smoothstep(.384,.84,t)
			position=(STEM+Vector3.UP*.083).lerp(position,smoothstep(.882,1.274,t))
			sprig.picked=smoothstep(.801,.913,t)
		if key=="awake":
			var u:=smoothstep(.0,.533,t)*(1.-smoothstep(1.076,2.041,t)) if line==1 else .0
			position=position.lerp(roster.lakshmana.eye_position()+Vector3(.186,-.215,.068),u)
			sprig.visible=line<=1
		sprig.healer=healer
		if sprig.visible:
			hands.touch(healer,false,position,Vector3.UP,Vector3.FORWARD,reach,.647)
	if state=="embrace" or key=="awake" and line>=3:embrace()
	if state in ["restore","lift"]:
		var hero=roster.hanuman
		var elapsed:=t if state=="lift" else .0
		var lift:=smoothstep(.268,1.28,elapsed)
		var slide:=smoothstep(.827,1.607,elapsed)
		var hand:=Vector3(-.611,.812,.126).lerp(Vector3(-.778,1.623,.113),smoothstep(.0,.469,lift))
		hand=hand.lerp(Vector3(-.276,2.133,.197),smoothstep(.412,1.,lift))
		hands.touch(hero,false,hero.to_global(hand),Vector3.UP,hero.global_basis.z.normalized(),1.,.082)
		# Slide in from the rim along the actual underside of the rock.
		var edge:float=5.*(1.-slide)
		var i:=mini(4,floori(edge))
		var support:=ridge[i].lerp(ridge[i+1],edge-i)
		fragment.lift(hero,LEDGE,smoothstep(.219,.519,elapsed),.0,support)

func embrace() -> void:
	var rama=roster.rama
	var brother=roster.lakshmana
	var u:=smoothstep(.0,.781,t) if state=="embrace" else 1.
	var hold:=smoothstep(.357,.983,t) if state=="embrace" else 1.-smoothstep(.0,1.751,t) if line==3 else .0
	rama.position=X.rama.lerp(START+Vector3(-.331,.0,.133),u)
	rama.rotation.y=1.567
	brother.rotation.y=-1.566
	brother.position=START+Vector3(.0,.0,-.041*hold)
	family.body(rama).bend("Head",-.154*hold)
	family.body(brother).bend("Head",-.097*hold)
	for side:float in [-1.,1.]:
		# Each arm goes around the nearer shoulder. Their local X axes
		# point in opposite directions while they face one another.
		var back:Vector3=family.bind_point(brother,"spine_03",Vector3(-side*.197,.118*side,-.111))
		var shoulder:Vector3=family.bind_point(rama,"spine_03",Vector3(-side*.191,-.11*side,-.109))
		hands.touch(rama,side>.0,back,Vector3.LEFT,Vector3.DOWN,hold,.118)
		hands.touch(brother,side>.0,shoulder,Vector3.RIGHT,Vector3.DOWN,hold,.118)
	if line>=3 and state=="words":rama.position.x-=.523*(1.-hold)

func frame(dt:float) -> void:
	acting(dt)
	var voice:=spoken()
	var eye:Vector3=active.position+Vector3(.723,3.926,5.542)
	var sight:Vector3=active.position+Vector3(.0,.516,-1.569)
	var lens:=48.
	match state:
		"words","embrace":
			var point:Vector3=roster[voice].eye_position() if voice in roster else START+Vector3.UP*1.11
			if key=="rise" and line in [1,2]:
				sight=roster.rama.position+Vector3(.46,1.106,.0)
				eye=sight+Vector3(.221,.692,2.832)
				lens=39.
			elif key=="awake":
				sight=START+Vector3(-.317,1.272 if line>=2 else .926,.0)
				eye=sight+Vector3(.374,.627,3.649)
				if line==1:
					# Cover both the stretcher level and his full standing height.
					eye=sight+Vector3(.737,1.051,4.221)
				elif line>=2:
					eye=sight+Vector3(.49,.224,2.976)
				if line==0:
					sight=point-Vector3.UP*.17
					eye=sight+Vector3(2.53,.236,1.04)
				lens=37.4
			elif key=="advice" or key=="bear" and line>0:
				sight=STANDARDS[1]+Vector3(.0,.754,-.391)
				eye=sight+Vector3(2.583,1.383,3.18)
			else:
				sight=point-Vector3.UP*.139
				var side:=Vector3(-.168,.39,3.14)
				if voice in roster:side=roster[voice].global_basis.z.normalized()*2.61+Vector3(.843,.673,.256)
				eye=sight+side
				lens=39.
		"air","restore_group":
			sight=MOUNT.lerp(goals[phase],.591)+Vector3.UP*.37
			eye=sight+Vector3(.21,12.88,6.471)
			lens=57.1
		"route","order":
			sight=active.position+Vector3.UP*1.367
			eye=sight+Vector3(2.614,.609,2.817)
		"lift","restore":
			var u:=smoothstep(.279,1.621,t) if state=="lift" else .0
			sight=roster.hanuman.position+Vector3(-1.079+.819*u,1.247+1.28*u,.0)
			eye=sight+Vector3(.415+1.537*u,.417-1.537*u,5.744+1.348*u)
	w.view.frame(eye,sight,lens,dt,cut)
	cut=false

func marker(g,p:Vector3,hot:bool) -> void:
	var pos:Vector2=g.projected(p)
	pos=pos.clamp(Vector2(86.,145.),g.size-Vector2(91.,151.))
	var hue:Color=g.MINT if hot else g.GOLD
	g.draw_arc(pos,21.,.0,TAU,32,g.INK,5.67,true)
	g.draw_arc(pos,21.,.0,TAU,32,hue,2.67,true)
	g.diamond(pos,9.,hue,hot)

func draw(g) -> void:
	if driver:
		driver.draw(g)
		return
	if state=="words":g.speech(rows[line][0],rows[line][1])
	elif state in ["order","route"]:
		var labels:Array=["Brothers","Ranks"] if state=="order" else ["East","West"] if second else ["River","Peaks"]
		for i in 2:
			var panel:=Rect2(g.size.x*.5-236.+239.*i,g.size.y-217.,232.,81.)
			g.strip(panel)
			if i==selection:g.draw_rect(panel,g.GOLD,false,2.84,true)
			g.text_ink(labels[i],panel.get_center()+Vector2.DOWN*7.,22,g.GOLD if i==selection else g.CREAM,201.,true,true)
	elif state=="roam":
		if key=="bear":
			for j in goals.size():
				if j not in seen:marker(g,goals[j]+Vector3.UP*.437,selection==j)
		else:marker(g,goals[selection]+Vector3.UP*.497,near)
	elif state in ["air","restore_group"]:
		marker(g,goals[phase]+Vector3.UP*.383,absf(angle_difference(angle,aim))<.374)
		var base:Vector2=g.projected(MOUNT+Vector3.UP*2.)
		g.arrow(Vector2(sin(angle),-cos(angle)),44.,base,g.GOLD)

func sample(data:Dictionary) -> void:
	if driver:
		driver.sample(data)
		return
	data.summit={"state":state,"phase":phase,"line":line,"assist":assist,"near":near,"choice":selection,
		"gap":absf(angle_difference(angle,aim)),"distance":travelled,"healed":awake,"prompt":prompt()}

func end() -> void:
	if driver:
		driver.end()
		return
	hands.restore()
	family.restore()
	look.end()
	for plane in w.view.shadow_planes.values():plane.visible=w.view.quality==0
