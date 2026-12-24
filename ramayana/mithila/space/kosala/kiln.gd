extends RefCounted

# A check on the family can end in a greeting. Stopping by their work
# bench first lets Rama return the light the brothers will see again.
const LAMP=preload("res://mithila/space/kosala/lamplight.gd")
const BENCH:=Vector3(-2.65,.0,-167.137)
const STAND:=Vector2(-1.967,BENCH.z)
const PARK:=Vector3(3.18,.0,-167.91)
const FOOT:=Vector3(2.484,.0,-1.986)
const BASE:=BENCH+Vector3(.251,.729,.0)
const SPAN:=.108
var lamp:MeshInstance3D
var phase:="walk"
var planted:=Vector2.ZERO
var facing:=.0
var grip_error:=.0
var reach_error:=.0

func build(s) -> void:
	var p=s.w.props
	p.part("work_bench",s.field,BENCH,PI*.5,false)
	s.shade(BENCH,Vector2(1.481,2.413))
	for z:float in [-.639,.597]:
		p.part("terracotta",s.field,BENCH+Vector3(-.016,.728,z),z,false)
	lamp=LAMP.make(p,s.field,false)
	lamp.position=BASE
	lamp.rotation.y=-PI*.5
	lamp.show()

func leave_cart(s) -> void:
	s.coach.cart.position=s.ORIGIN+PARK
	s.coach.cart.rotation.y=PI
	var at:=PARK+FOOT.rotated(Vector3.UP,PI)
	phase="carry" if s.w.chosen.get("watch",{}).get("light",false) else "walk"
	s.visit=STAND if phase=="carry" else Vector2(at.x,at.z)
	if phase=="carry":s.w.hero.rotation.y=-PI*.5

func next_to_lamp(s) -> bool:
	return phase=="walk" and s.visit.distance_to(STAND)<1.064

func near_family(s) -> bool:
	return s.visit.distance_to(Vector2(s.POTTER.x,s.POTTER.z))<(1.992 if phase=="carry" else 2.34)

func verb(s) -> String:
	if next_to_lamp(s):return "Take lamp"
	if phase in ["walk","carry"] and near_family(s):
		return "Return lamp" if phase=="carry" else "Check on them"
	return ""

func act(s) -> void:
	var action:=verb(s)
	if action=="":return
	planted=s.visit
	facing=s.w.hero.rotation.y
	s.age=.0
	s.marker.hide()
	if action=="Take lamp":
		phase="lift"
		s.w.foley.play("leaves",-22.)
	elif action=="Return lamp":phase="pass"
	else:
		s.state="home"
		s.w.foley.play("timber",-21.)

func walk(s,raw:Vector2,dt:float) -> void:
	var amount:=1.441 if phase=="carry" else 2.417
	var old:Vector2=s.visit
	s.visit+=raw.limit_length(1.)*dt*amount
	s.visit.y=clampf(s.visit.y,s.POTTER.z+.841,-164.831)
	# The last wagon and its handles are to the left of the lane.
	# Let the player brush along them or double back to the lamp.
	var west:=-4.292
	if s.visit.y>-172.57:
		if old.y<=-172.57 and s.visit.x<-2.17:s.visit.y=-172.57
		else:west=-2.17
	if s.visit.y>-168.69:
		if old.y<=-168.69 and s.visit.x<-1.967:s.visit.y=-168.69
		else:west=-1.967
	s.visit.x=clampf(s.visit.x,west,.891)

func body(s,dt:float,raw:Vector2) -> void:
	var w=s.w
	var actor=w.hero
	var mother=w.view.actors.potter
	var prev:Vector2=s.visit
	if s.state=="potter":
		if phase in ["walk","carry"]:walk(s,raw,dt)
		elif phase=="lift":
			var line:=smoothstep(.0,.683,s.age)
			s.visit=planted.lerp(STAND,line)
			actor.rotation.y=lerp_angle(facing,-PI*.5,line)
		elif phase=="pass":
			var line:=smoothstep(.0,.89,s.age)
			s.visit=planted.lerp(Vector2(s.POTTER.x,s.POTTER.z+.842),line)
			actor.rotation.y=lerp_angle(facing,PI,line)
	actor.position=s.ORIGIN+Vector3(s.visit.x,.0,s.visit.y)
	var delta:Vector2=s.visit-prev
	var moving:=delta.length()>.001
	if phase in ["walk","carry"]:
		if moving:
			w.director.played_seconds+=dt
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(delta.x,delta.y),1.-exp(-dt*11.))
		elif phase=="walk" and next_to_lamp(s):
			actor.rotation.y=lerp_angle(actor.rotation.y,-PI*.5,1.-exp(-dt*8.))
		else:s.turn(actor,mother.eye_position())
	s.perform("rama",dt,mother.eye_position() if phase!="lift" else lamp.global_position,moving,"warm")
	for id in ["potter","dipika"]:
		var who=w.view.actors[id]
		s.turn(who,actor.position)
		s.perform(id,dt,lamp.global_position if phase=="pass" and s.age>1. else actor.eye_position(),false,"tender")

func held(s,person,centre:Vector3,span:float,weight:float) -> void:
	var error:float=s.w.props.hands.carry(person,centre,span,weight,.209)
	if weight>=.999:grip_error=maxf(grip_error,error)
	person.bends.sample()

func centre(p,person) -> Vector3:
	var mark:Vector3=p.family.bind_point(person,"spine_03",Vector3(.0,-.152,.396))
	return p.hands.balance(person,mark,SPAN)

func lift(s) -> void:
	var p=s.w.props
	var actor=s.w.hero
	var reach:=smoothstep(.517,1.341,s.age)
	var rise:=smoothstep(1.383,2.417,s.age)
	var bend:=smoothstep(.371,1.137,s.age)*(1.-rise)
	if bend>.001:
		var rig=p.family.body(actor)
		rig.lower(.671*bend,.706,true,false)
		for i in 2:rig.plant(actor,i,actor.to_global(Vector3(.17 if i==0 else -.17,.009,.045-.091*i)),.0)
	var rest:Vector3=s.ORIGIN+BASE+Vector3.UP*.037
	var centreline:=rest.lerp(centre(p,actor),rise)
	var pos:Vector3=p.hands.balance(actor,centreline,SPAN)
	if rise<.01 and reach>.999:reach_error=maxf(reach_error,rest.distance_to(pos))
	lamp.global_position=rest.lerp(pos,smoothstep(.0,.156,rise))-Vector3.UP*.037
	held(s,actor,pos,SPAN,reach)
	if s.age>=2.526:
		phase="carry"
		s.age=.0
		s.save()

func exchange(s) -> void:
	var p=s.w.props
	var actor=s.w.hero
	var mother=s.w.view.actors.potter
	var reach:=smoothstep(.831,1.928,s.age)
	var pass_on:=smoothstep(1.252,2.827,s.age)
	var release:=smoothstep(2.147,3.324,s.age)
	p.family.body(actor).bow(.137*sin(PI*pass_on))
	p.family.body(mother).bow(.092*sin(PI*pass_on))
	var pos:=centre(p,actor).lerp(centre(p,mother),pass_on)
	# Rama supports the underside until the potter has both edges.
	var support:=Vector3.UP*.027*sin(PI*pass_on)
	var rim:=SPAN+.019*sin(PI*pass_on)
	if s.age>1.17:
		if release<.999:pos=p.hands.balance(actor,pos-support,rim)+support
		if reach>.735:pos=p.hands.balance(mother,pos,SPAN)
	lamp.global_position=pos-Vector3.UP*.037
	lamp.rotation.y=PI-PI*.5*smoothstep(.212,1.49,s.age)
	held(s,actor,pos-support,rim,1.-release)
	held(s,mother,pos,SPAN,reach)
	if s.age>=3.576:
		s.w.chosen.kiln_lamp=true
		s.state="home"
		phase="given"
		s.age=.0

func greet(s) -> void:
	var w=s.w
	var family=w.props.family
	var actor=w.hero
	var mother=w.view.actors.potter
	var fold:=sin(PI*smoothstep(.0,3.429,s.age))
	if phase=="given":
		family.body(mother).bow(fold*.211)
		grip_error=maxf(grip_error,LAMP.hold(w.props,lamp,mother))
	else:family.namaste(mother,fold)
	family.namaste(actor,fold)
	family.namaste(w.view.actors.dipika,fold*.824)

func tick(s,dt:float,raw:Vector2) -> void:
	s.coach.idle(dt)
	var actor=s.w.hero
	var mother=s.w.view.actors.potter
	body(s,dt,raw)
	var focus:Vector3=actor.position+Vector3.UP*1.247
	var eye:Vector3=focus+Vector3(-.443,1.261,3.647)
	if s.state=="home" or phase=="pass":
		if s.state=="home":greet(s)
		else:exchange(s)
		focus=(mother.eye_position()+actor.eye_position())*.5-Vector3.UP*(.217 if phase=="pass" else .146)
		eye=focus+Vector3(-2.873,.267,1.332)
		if phase=="pass":
			var closeup:=smoothstep(.814,1.773,s.age)*(1.-smoothstep(2.234,3.517,s.age))
			focus=focus.lerp(lamp.global_position+Vector3.UP*.132,closeup*.83)
			eye=eye.lerp(focus+Vector3(-1.437,.311,.342),closeup)
	elif phase=="lift":
		lift(s)
		focus=actor.position.lerp(lamp.global_position,.42)+Vector3.UP*.58
		eye=focus+Vector3(.804,.667,2.684)
	else:
		if phase=="carry":grip_error=maxf(grip_error,LAMP.hold(s.w.props,lamp,actor))
		if phase=="walk" and s.visit.y>BENCH.z-1.614:s.ring(Vector3(STAND.x,.0,STAND.y),next_to_lamp(s),.681)
		else:s.ring(s.POTTER,near_family(s),.88)
	s.w.view.frame(eye,focus,36.47,dt,false,false)

func draw(ui,s) -> void:
	if s.state=="home":
		ui.header("Dipika and her mother","Their lamp is home again." if phase=="given" else "The family reached Ayodhya together.")
		return
	var line:="Find Dipika and her mother."
	if phase=="walk" and s.visit.y>BENCH.z-1.614:line="Take the lamp on the left, or go straight to the family."
	elif phase=="carry":line="Bring the lamp to Dipika’s mother."
	elif phase in ["lift","pass"]:line="The potter’s lamp"
	ui.header("Rama   ·   At the potters’ kiln",line)
	if phase in ["walk","carry"] and s.w.touch:ui.piloting()
