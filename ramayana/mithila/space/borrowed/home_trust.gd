extends RefCounted
# The dais, sandals and petition are the ones Bharata used in Chapter II.
# Observe the regent before announcing the news. The order of the three
# stories is the messenger's choice and cannot cost Bharata the reunion.
const ART=preload("res://mithila/space/borrowed/pushpaka.gd")
const REGENT=preload("res://mithila/space/kosala/regent.gd")
const SEAT:=REGENT.FIELD
const PAIR:=REGENT.PAIR
const MEET:=Vector3(.0,.0,54.)
const CLUES:=["seat","paper","keeper"]
const REPORT:=["alliance","ashoka","causeway"]
const TITLES:=["The pact","Sita","The bridge"]
var h
var w
var key:String
var shoes:MeshInstance3D
var petition:Node3D
var vessel:Node3D
var original:=Vector3.ZERO
var known:=[]
var remaining:=[0,1,2]
var choice:=0
var held_axis:=false
var cradle:=.0
var contact:=.0
var snap:=.0
var old:=.0
var light:=.0
var notes:Array[Vector3]=[]
var foot:=Vector3.ZERO

func setup(session) -> void:
	h=session
	w=h.w
	key=h.key
	shoes=w.props.sandals
	petition=w.props.regent.petition
	h.mover="bharata"
	if key in ["watch","greeting","account"]:
		petition.show()
		petition.position=Vector3(.0,.088,.706)
		h.actor("bharata",SEAT+Vector3(-1.061,.0,.912),1.246)
		h.actor("ascetic",SEAT+Vector3(1.123,.0,1.506),-1.904)
		h.actor("sumantra",SEAT+Vector3(-2.001,.0,.048),1.163)
		h.actor("shatrughna",SEAT+Vector3(2.086,.0,.043),-.981)
		h.faced={"bharata":"ascetic","ascetic":"bharata"}
		h.mover="ascetic"
		if key=="watch":
			h.faced.erase("bharata")
			h.cast.bharata.rotation.y=2.411
			notes.assign([PAIR+Vector3.UP*.071,SEAT+Vector3(.0,.147,.739),h.cast.bharata.eye_position()])
			h.enter("study")
		elif key=="greeting":h.choose(["Rama lives","All three safe"])
		else:resume("stories")
		return
	petition.hide()
	if key=="pair":
		h.actor("bharata",SEAT+Vector3(.0,.0,.754),PI)
		h.actor("shatrughna",SEAT+Vector3(-1.764,.0,1.135),1.71)
		h.actor("sumantra",SEAT+Vector3(1.582,.0,1.447),-1.834)
		h.say("pair","reverence")
		return
	vessel=ART.ship(w.district.scenery,h.stage,MEET+Vector3(.0,ART.DECK_HEIGHT,8.78))
	vessel.rotation.y=PI
	original=vessel.position
	shoes.global_position=MEET+Vector3(-1.214,.0,-.733)
	h.actor("rama",MEET+Vector3(-.58,.0,.125),1.517)
	h.actor("bharata",MEET+Vector3(.626,.0,.0),-1.479)
	h.actor("sita",MEET+Vector3(-1.599,.0,.643),1.734)
	h.actor("lakshmana",MEET+Vector3(-2.437,.0,.178),1.626)
	h.actor("shatrughna",MEET+Vector3(1.627,.0,.166),-1.451)
	h.actor("sumantra",MEET+Vector3(2.572,.0,-.537),-1.19)
	h.actor("sugriva",MEET+Vector3(1.79,.0,1.486),-2.365)
	h.actor("hanuman",MEET+Vector3(-2.577,.0,1.447),2.083)
	foot=h.cast.rama.global_position+Vector3.RIGHT*.366
	h.faced={"rama":"bharata","bharata":"rama","sita":"bharata","shatrughna":"lakshmana"}
	if key=="embrace":h.say("embrace")
	elif key=="give":h.enter("offering")
	else:
		h.mover="rama"
		h.faced.rama=""
		h.cast.rama.rotation.y=.137
		shoes.global_position=foot
		shoes.rotation.y=PI*.5
		h.say("release","release")

func resume(tag:String) -> void:
	match tag:
		"study":
			if known.size()==3:
				w.chosen.home_clues=known.duplicate()
				h.enter("end")
			else:
				rotate_focus(1)
				h.enter("study")
		"gratitude":h.say("gratitude")
		"stories":
			if remaining.is_empty():
				w.chosen.home_account=known.duplicate()
				h.say("judgment")
			else:
				var tags:=[]
				for i:int in remaining:tags.append(TITLES[i])
				h.choose(tags,1 if tags.size()==3 and w.chosen.get("home_news","")=="family" else 0)
		_:h.enter(tag)

func rotate_focus(n:int) -> void:
	for j in 3:
		choice=posmod(choice+n,3)
		if choice not in known:return

func verb() -> String:
	match h.state:
		"study":return "Examine"
		"reverence":return "Kneel"
		"take":return "Lift"
		"offering":return "Offer"
		"return":return "Set down"
		"release":return "Send home"
	return ""

func hint() -> String:
	match h.state:
		"study":return "Read the signs of Bharata’s stewardship.   %d / 3"%known.size()
		"choose":return "What will you tell him first?" if key=="greeting" else "Tell Bharata how the brothers found allies.   %d / 3"%known.size()
		"reverence","take":return "Lift the sandals from the place of honour."
		"offering","return":return "Put the sandals at Rama’s feet."
		"release":return "Point Pushpaka towards Kubera’s northern home."
	return ""

func extra() -> String:return "Look across" if h.state=="study" and known.size()<2 else ""
func other() -> void:rotate_focus(1)

func tap(p:Vector2) -> void:
	if h.state=="study":
		var best:=122.
		for j in 3:
			if j in known:continue
			var pos:Vector2=w.guide.projected(notes[j])
			if pos.distance_to(p)<best:
				best=pos.distance_to(p)
				choice=j
	press()

func accept(i:int) -> void:
	if key=="greeting":
		w.chosen.home_news="family" if i==1 else "rama"
		h.say("greetingF" if i==1 else "greetingR","gratitude")
	else:
		var topic:int=remaining.pop_at(i)
		known.append(REPORT[topic])
		h.say(REPORT[topic],"stories")

func press() -> void:
	match h.state:
		"study":
			known.append(choice)
			h.say(CLUES[choice],"study")
		"reverence","offering":
			h.enter("lower",false)
			h.busy=true
		"take","return":
			h.enter("transfer",false)
			h.busy=true
		"release":
			h.enter("parting")
			w.chosen.pushpaka_returned=true

func update(_dt:float,axis:Vector2) -> void:
	match h.state:
		"study":
			if absf(axis.x)>.393 and not held_axis:
				rotate_focus(1 if axis.x>.0 else -1)
				held_axis=true
			if absf(axis.x)<.189:held_axis=false
		"lower":
			if h.t>1.046:h.enter("take" if key=="pair" else "return",false)
		"transfer":
			if h.t>1.809:
				if key=="pair":h.enter("end")
				else:
					w.chosen.sandals_returned=true
					h.say("give")
		"parting":
			var u:=smoothstep(.0,4.291,h.t)
			vessel.position=original+Vector3(14.71*u*u,13.821*u,27.122*u*u)
			vessel.rotation.y=PI-.573*u
			vessel.rotation.z=.059*sin(PI*u)
			if h.t>4.73:h.enter("end")

func kneeling() -> float:
	if h.state=="lower":return smoothstep(.0,1.01,h.t)
	if h.state=="transfer":return 1.-smoothstep(.21,1.644,h.t)
	return 1. if h.state in ["take","return"] else .0

func transfer() -> void:
	var brother=h.cast.bharata
	var receiving:=key=="pair"
	var at_end:bool=h.state=="talk" and not receiving
	var kneel:=kneeling()
	var settle:float=smoothstep(.0,.592,h.t) if h.state=="transfer" else 1. if at_end else .0
	var ease:float=smoothstep(.47,.963,h.t) if h.state=="lower" else 1. if h.state in ["take","return","transfer"] else .0
	var at_foot:Vector3=PAIR if receiving else foot
	h.family.body(brother).lower(kneel,.084+(.483 if receiving else .54)*kneel,true,false)
	var centre:Vector3=h.family.bind_point(brother,"spine_03",Vector3(.0,-.109,.412))
	var fit:Vector3=h.hands.balance(brother,centre,.163)
	var pos:Vector3=fit-Vector3.UP*.031
	if receiving:
		shoes.position=at_foot.lerp(pos,settle)
		shoes.rotation.y=.0
		contact=maxf(ease,settle)
	else:
		shoes.position=pos.lerp(at_foot,1. if at_end or h.state in ["transfer","return"] else ease)
		shoes.rotation.y=PI*.5
		contact=1.-settle
	h.hands.carry(brother,shoes.position+Vector3.UP*.031,.163,contact,.224)

func embrace() -> void:
	var elder=h.cast.rama
	var younger=h.cast.bharata
	var u:=smoothstep(.0,.691,h.t) if h.line==0 else 1.-smoothstep(.0,.989,h.t) if h.line==1 else .0
	if h.line==1 and h.t<.12:u=1.
	if h.line>=2:return
	elder.global_position=MEET+Vector3(-.58+.398*u,.0,.113)
	younger.global_position=MEET+Vector3(.626-.415*u,.0,-.031)
	h.family.body(elder).bend("Head",-.117*u)
	h.family.body(younger).bend("Head",-.129*u)
	for side:float in [-1.,1.]:
		var back:Vector3=h.family.bind_point(younger,"spine_03",Vector3(.122,.114*side,.158*side))
		var arm:Vector3=h.family.bind_point(elder,"spine_03",Vector3(-.118,-.147*side,-.152*side))
		h.hands.touch(elder,side>.0,back,Vector3.LEFT,Vector3.DOWN,u,.136)
		h.hands.touch(younger,side>.0,arm,Vector3.RIGHT,Vector3.DOWN,u,.128)

func render(dt:float) -> void:
	if key=="watch":
		h.family.body(h.cast.bharata).lower(.98,.18,true,false)
		notes[2]=h.cast.bharata.eye_position()
		var point:Vector3=notes[choice]
		if h.state=="talk":
			var offset:Vector3=Vector3(.655,.124,1.618) if choice==2 else Vector3(.633,.451,1.228)
			h.frame(dt,point+offset,point,33.)
		else:h.frame(dt,SEAT+Vector3(.078,2.467,3.779),SEAT+Vector3(-.081,.741,.564),42.)
	elif key in ["greeting","account"]:
		if h.state=="choose":
			h.frame(dt,SEAT+Vector3(.358,1.83,4.641),SEAT+Vector3(.0,1.22,1.16),43.)
		elif h.scene in ["greetingR","greetingF"] and h.line==1:
			var actor=h.cast.bharata
			var drop:=smoothstep(.0,.548,h.t)*(1.-smoothstep(1.316,1.941,h.t))
			h.family.body(actor).lower(drop,.293,true,false)
			h.family.namaste(actor,drop,.13)
			h.frame(dt,SEAT+Vector3(.081,1.432,3.491),actor.eye_position()-Vector3.UP*.097,37.)
		elif h.speaker()=="ascetic":
			var head:Vector3=h.cast.ascetic.eye_position()-Vector3.UP*.109
			h.frame(dt,head+Vector3(-1.426,.108,-.25),head,39.)
		elif h.speaker()=="bharata":
			var head:Vector3=h.cast.bharata.eye_position()-Vector3.UP*.133
			h.frame(dt,head+Vector3(1.692,.154,.398),head,39.)
		else:h.face(dt,-1.)
	elif key=="pair":
		transfer()
		# Stay on the open side of the dais, clear of the tilted parasol.
		if h.state=="talk":
			h.frame(dt,SEAT+Vector3(1.404,1.614,-.035),h.cast.bharata.eye_position()-Vector3.UP*.151,35.)
		else:
			var height:=1.059-.295*kneeling()
			h.frame(dt,SEAT+Vector3(2.423,1.243,.174),SEAT+Vector3(.0,height,.477),45.)
	elif key=="give":
		transfer()
		if h.state=="talk":h.face(dt)
		else:h.frame(dt,MEET+Vector3(-.087,1.069,-2.768),MEET+Vector3(.0,.792,.0),41.)
	elif key=="embrace":
		embrace()
		if h.line<=1:h.frame(dt,MEET+Vector3(.133,1.556,-2.278),MEET+Vector3(.0,1.312,.0),39.)
		else:h.face(dt,-1.)
	elif h.state=="parting":
		var takeoff:=smoothstep(.0,3.672,h.t)
		h.frame(dt,MEET+Vector3(-5.771,3.031,-5.13),MEET.lerp(vessel.position,.36+.438*takeoff)+Vector3.UP*1.493,48.)
	elif h.state=="talk":h.face(dt)
	else:h.frame(dt,MEET+Vector3(-6.713,3.24,-3.883),MEET+Vector3(.0,1.697,3.133),47.)

func paint(g) -> void:
	if h.state=="study":
		for j in 3:
			if j not in known:h.mark(g,notes[j],choice==j)
	elif h.state in ["reverence","take","offering","return"]:h.mark(g,shoes.global_position+Vector3.UP*.071,h.state in ["take","return"])

func sample(data:Dictionary) -> void:
	data.known=known
	data.focus=choice
	data.contact=contact

func end() -> void:
	petition.hide()
	h=null
