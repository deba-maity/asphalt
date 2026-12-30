extends RefCounted

# Two short decisions using the landmarks already on the route. These
# leave the subsequent hunting, offering and ascent branches independent.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
var w
var state:=""
var age:=.0
var time:=.0
var origin:=Vector3.ZERO
var axis:=Vector3.RIGHT
var front:=Vector3.FORWARD
var offset:=.0
var wind:=1.
var before:={}
var lead:=""
var root:Node3D
var bow:Node3D
var pack:Node3D
var animal
var leaves:=[]
var warning:=.0
var tracing:=false
var hand_error:=.0
const STAND:=Vector3(.0,.0,-.596)
# Inside the brass stop, with the lower nock on the red plinth.
const SOCKET:=STAND+Vector3(-.825,1.112,.042)
const BENCH:=Vector3(1.466,.0,-.361)
const FOLDS:=BENCH+Vector3(.0,.728*1.353+.001,.0)
const GRASP_HEIGHT:=Vector3.UP*.039

func begin(journey,task:String) -> void:
	w=journey
	lead=w.view.lead
	origin=w.place(w.target_point)
	root=w.props.bundle(w.props.root,origin)
	for id in ["rama","lakshmana","sita"]:
		var who=w.view.actors[id]
		before[id]=[who.transform,who.visible,who.controlled]
		who.controlled=false
		w.acting.showing(id,id!="sita")
	w.view.lead="lakshmana"
	w.hero=w.view.actors.lakshmana
	w.hero.controlled=true
	w.hero.stop()
	w.view.has_shown=false
	if task=="provisions":
		state="lower"
		w.props.part("bowstand",root,STAND,.0,false)
		bow=w.props.part("river_bow",root,SOCKET,-PI*.5,false)
		pack=w.props.part("cloth_roll",root,FOLDS,.0,false)
		pack.scale=Vector3.ONE*.628
		w.props.part("work_bench",root,BENCH,.0,false).scale=Vector3(.428,1.353,.529)
		offset=-.616
		w.view.actors.rama.position=origin+Vector3(-1.832,.0,-.218)
	else:
		tracing=true
		state="tracks"
		wind=-1. if w.chosen.get("meal","")=="figs" else 1.
		w.view.actors.rama.position=origin+Vector3(-.931,.0,1.813)
		for n in 8:
			var point:=Vector3(.11 if n%2 else -.11,.024,-.31-.461*n)
			var hoof:MeshInstance3D=w.props.part("hoofprint",root,point,PI+.16*sin(n),false)
			hoof.scale=Vector3.ONE*1.37
		animal=preload("res://mithila/space/kosala/chital.gd").new()
		animal.build(w.props,root,true,1.041)
		animal.deer.position=Vector3(.0,.0,-6.029)
		animal.deer.rotation.y=-PI*.5*wind
		for j in 13:
			var leaf:=FORM.new()
			leaf.oval(Vector3.ZERO,Vector3(.093,.013,.032),Color("b49b4e") if j%2 else Color("976e32"),6)
			leaves.append(leaf.finish(root))
	w.hero.position=origin+axis*offset
	if state=="lower":w.hero.position-=front*.219

func options() -> String:
	match state:
		"lower":return "Set bow down"
		"collect":return "Take the roll" if offset>.299 else ""
		"tracks":return "Read tracks"
		"line":return "Take this line" if absf(offset)>.665 else ""
	return ""

func change(next:String) -> void:
	state=next
	age=.0
	w.interact_lock=.24

func act() -> void:
	if age<.34:return
	match state:
		"lower":change("rack")
		"collect":
			if offset>.299:change("approach")
		"tracks":change("kneel")
		"line":
			if absf(offset)<.665:return
			if wind*offset<.0:
				warning=2.81
				w.foley.play("leaves",-17.)
				return
			change("through")
			w.foley.play("leaves",-16.)

func bodies(dt:float,raw:Vector2) -> void:
	var moving:=state in ["collect","line"]
	var last:=offset
	if moving:
		offset=clampf(offset+raw.x*1.66*dt,-1.618 if tracing else -.616,1.618 if tracing else BENCH.x)
	if state=="approach":
		offset=move_toward(offset,BENCH.x,dt*1.66)
		if offset>=BENCH.x:change("carry")
	var walking:=absf(last-offset)>.002
	if walking:w.director.played_seconds+=dt
	var hero=w.hero
	hero.position=origin+axis*offset
	if state in ["lower","rack"]:
		var stride:=smoothstep(.0,.551,age) if state=="rack" else .0
		hero.position-=front*.219*(1.-stride)
		walking=stride>.001 and stride<.999
	if state=="through":hero.position+=front*minf(3.482,age*1.218)
	hero.rotation.y=lerp_angle(hero.rotation.y,PI-.904*signf(offset-last),minf(1.,dt*9.687)) if time>.11 else PI
	var rama=w.view.actors.rama
	var delta:Vector3=hero.position-rama.position
	rama.rotation.y=atan2(delta.x,delta.z)
	for id in ["rama","lakshmana"]:
		var person=w.view.actors[id]
		var motion:bool=id=="lakshmana" and (walking or state=="through")
		var clip:String=person.pace_clip if motion else person.rest_clip
		var length:float=person.player.get_animation(clip).length
		var sample:float=person.directed_stride(dt,length) if motion else fposmod(time,length)
		var look:Vector3=origin+Vector3(.0,.664,-1.381) if tracing else pack.global_position if state in ["collect","approach","carry"] else bow.global_position
		if id=="rama":look=hero.eye_position()
		person.acting(clip,dt,sample,w.clock,{},.0,"resolve",look)
		w.view.sync_shadow(id)

func prepare(dt:float) -> bool:
	var actor=w.hero
	var place:=smoothstep(.043,1.62,age) if state=="rack" else .0 if state=="lower" else 1.
	var loadup:=smoothstep(.81,1.81,age) if state=="carry" else .0
	if state in ["lower","rack"]:
		# The bind point is in the actor's local coordinates. Positive Z
		# keeps the grip in front of his sash, clear of the quiver behind him.
		var set_down:=smoothstep(.54,1.33,age) if state=="rack" else .0
		var release:=smoothstep(1.37,1.79,age) if state=="rack" else .0
		w.props.family.body(actor).bow(.245*place*(1.-release))
		var grip:Vector3=w.props.family.bind_point(actor,"upperarm_l",Vector3(.078,-.227,.313))
		var position:=grip.lerp(origin+SOCKET,set_down)
		position.y+=.046*sin(PI*set_down)
		var weight:=1.-release
		bow.global_position=position
		bow.rotation=Vector3(.06*(1.-set_down),-PI*.5,.24*(1.-set_down))
		var normal:=bow.global_basis.y
		var correction:Vector3=w.props.hands.slot(actor,true).correction(position,normal,front)
		bow.global_position+=correction*weight
		var gap:float=w.props.hands.touch(actor,true,bow.global_position,normal,front,weight,.837)
		if weight>.999:hand_error=maxf(hand_error,gap)
		if state=="rack" and age>=1.86:
			w.foley.play("timber",-16.)
			change("collect")
	elif state=="carry":
		var hold:=smoothstep(.18,.77,age)
		var above:Vector3=actor.position+Vector3(.0,1.089,-.343)
		var point:Vector3=(origin+FOLDS+GRASP_HEIGHT).lerp(above,loadup)
		w.props.family.body(actor).bow(.46*hold*(1.-loadup))
		var balanced:Vector3=w.props.hands.balance(actor,point,.279)
		var centre:=point.lerp(balanced,smoothstep(.77,.98,age))
		pack.global_position=centre-GRASP_HEIGHT
		var gap:float=w.props.hands.carry(actor,centre,.279,hold,.48)
		if hold>.999:hand_error=maxf(hand_error,gap)
	actor.bends.sample()
	var at:=origin+Vector3(.0,1.136,-.281)
	var angle:=smoothstep(-.616,1.391,offset)
	at.x+=.839*angle
	w.view.frame(at+Vector3(-2.557,.676,2.464).lerp(Vector3(-1.737,.736,2.857),angle),at,36.218,dt,false,false)
	if state=="carry" and age>2.68:
		w.chosen.travel_gear=true
		return true
	return false

func trail(dt:float) -> bool:
	var speed:=.0
	if state=="through":speed=animal.advance(Vector3(-wind*4.756,.0,-7.237),1.51,dt)
	animal.pose(dt,speed,.721 if warning<=.0 else .0,1. if warning>.0 else .0,w.hero.position)
	for j in leaves.size():
		var f:=fposmod(time*.394+.173*j,1.)
		var leaf:Node3D=leaves[j]
		leaf.position=Vector3((f-.5)*5.239*wind,(1.-f)*(.43+.093*j)+.063,-1.77-.243*j)
		leaf.rotation=Vector3(j*.53+f*6.,j+3.4*f,cos(f*14.+j)*1.176)
	var centre:=origin+Vector3(.0,.757,-3.66)
	var eye:=origin+Vector3(.051,2.203,3.078)
	if state=="tracks" or state=="kneel":
		var f:=sin(PI*smoothstep(.0,2.43,age)) if state=="kneel" else .0
		w.props.family.body(w.hero).lower(f,.319,false,false)
		w.hero.bends.sample()
		centre=origin+Vector3(.0,.132,-.916)
		eye=origin+Vector3(.627,1.551,.826)
		if state=="kneel" and age>2.43:change("line")
	w.view.frame(eye,centre,39.812,dt,false,false)
	if state=="through" and age>2.707:
		w.chosen.yamuna_track="east" if wind>.0 else "west"
		return true
	return false

func tick(dt:float,raw:Vector2) -> bool:
	age+=dt
	time+=dt
	warning-=dt
	bodies(dt,raw)
	var done:=trail(dt) if tracing else prepare(dt)
	if done:
		w.props.hands.restore()
		w.props.family.restore()
		w.view.lead=lead
		w.hero=w.view.actors[lead]
		for id in before:
			var actor=w.view.actors[id]
			actor.transform=before[id][0]
			actor.controlled=before[id][2]
			actor.stop()
			w.acting.showing(id,before[id][1])
		root.hide()
		root.queue_free()
		w.view.has_shown=false
	return done

func draw(ui) -> void:
	match state:
		"lower","rack":ui.header("Lakshmana   ·   His brother’s answer","Rama will not take the throne by force.")
		"collect":ui.header("The journey ahead","Move right to take up the travel roll.")
		"approach","carry":ui.header("The journey ahead","Lakshmana takes up the travel roll.")
		"tracks","kneel":ui.header("Beyond the Yamuna","Read the hoofprints on the path to the hill.")
		"line":
			ui.header("Lakshmana   ·   Watch the wind","Follow the leaves to the downwind side." if warning<=.0 else "The deer caught your scent. Cross to the other side.")
			ui.bottom("Left bank" if offset<-.665 else "Right bank" if offset>.665 else "Move to the left or right")
		"through":ui.header("A clear line","The deer passes. The brothers take the hill path.")
	if w.touch and state in ["line","collect"]:ui.piloting()
