extends "res://mithila/space/borrowed/hunt_field.gd"
# The golden-deer fragment's crossing, watch and wheel phases, now on the
# Panchavati route. Rama's ordinary bow and arrow solve the actual flight.
const ARROW=preload("res://scripts/arrow.gd")
const BEATS:=[.16,.929,1.764]
const REST:=Vector3(.632,.0,-8.49)
const CROSS:=3.84
const TURN:=5.02
const LOOP:=7.67
var maricha
var man
var bow
var watch_age:=.0
var beats:=0
var pull:=.0
var recoil:=-1.
var origin:=Vector3.ZERO
var destination:=Vector3.ZERO
var arrow
var speed:=.0
var travel:=.0
var impact:=false
var pinned:=false
var aim:=Vector2(.5,.5)
var trigger:=false
var mouse:=false
var source:=""
var voiced:=false
var crossing_side:=1.
var known:=false

func setup() -> void:
	change("watch",true)
	bow=w.archery
	bow.cancel()
	bow.bow.show()
	bow.yaw=PI
	w.props.armoury.carried[0].hide()
	w.hero.travel_kit.draw_from_bag(true)
	crossing_side=-1. if w.chosen.get("iv_lure","west")=="east" else 1.
	known=w.chosen.get("iv_tricked",false)
	maricha=stag(base+REST+Vector3.LEFT*CROSS*crossing_side,PI*.5*crossing_side)
	choices.append(maricha.centre())
	man=w.view.actors.guha
	w.tasks.speak_as(man,"marichahost")
	w.acting.showing("guha",false)
	# A tree on either side of the clearing breaks line of sight until
	# the stag reaches the gap. Its return retraces the same ground.
	for i in 2:
		var trunk:Node3D=w.props.part("shyama",stage,base+Vector3(-2.45 if i==0 else 3.76,.0,-6.4-.97*i),1.81*i,false)
		trunk.scale=Vector3.ONE*(.472 if i==0 else .59)

func clear_view() -> bool:return watch_age>=(2.04 if known else 2.25) and watch_age<=TURN-.194

func charged() -> bool:return pull>=.96

func aligned() -> bool:
	var delta:Vector2=(cursor(choices[0])-aim)*w.size
	return delta.length()<w.size.y*.078*w.director.profile.aim_assist

func prompt() -> String:
	if state=="watch":return "Draw"
	if state=="draw":return "Release"
	return ""

func advice() -> String:
	if state=="watch":return "Draw now. He stops after three hoofbeats."
	if state=="draw":
		if not charged():return "Let the bow come to full draw."
		if not aligned():return "Bring the ring over the stag."
		if clear_view():return "The way is clear. Release."
		return "Hold. Wait for the third beat and the turn."
	return ""

func act() -> void:
	if state=="watch":
		change("draw")
		pull=.0
		recoil=-1.
		w.director.audio.effect("bow-creak",-17.)
	elif state=="draw":
		if charged():shoot()
		else:say("Rama","Steady.",.686)

func point(p:Vector2) -> void:
	if state!="watch" and state!="draw":return
	aim=(p/w.size).clamp(Vector2(.132,.196),Vector2(.886,.813))
	pinned=true
	act()

func release() -> void:
	mouse=false
	trigger=false
	source=""
	if state=="draw":
		change("watch")
		pull=.0
		pinned=false

func press_from(kind:String) -> void:
	if w.interact_lock>.0:return
	if state=="draw" and w.director.profile.tap_draw:
		act()
		source=""
	elif state=="watch":
		source=kind
		act()
	elif state=="draw":source=kind

func lift(kind:String) -> void:
	if state!="draw" or source!=kind:return
	source=""
	if not w.director.profile.tap_draw and charged():shoot()

func event(e) -> bool:
	if e is InputEventKey and e.pressed and e.keycode in [KEY_Z,KEY_BACKSPACE] or e is InputEventJoypadButton and e.button_index==JOY_BUTTON_Y and e.pressed:
		release()
		return true
	if e is InputEventJoypadMotion and e.axis==JOY_AXIS_TRIGGER_RIGHT:
		if e.axis_value>.56 and not trigger:
			trigger=true
			press_from("trigger")
		elif e.axis_value<.24 and trigger:
			trigger=false
			lift("trigger")
		return true
	if e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			if w.guide.hits_button(e.position) or w.interact_lock>.0:return false
			mouse=true
			aim=e.position/w.size
			pinned=true
			if state=="draw" and source.is_empty():act()
			else:press_from("mouse")
		elif mouse:
			lift("mouse")
			mouse=false
		else:return false
		return true
	if e is InputEventMouseMotion and mouse and state=="draw":
		aim=(e.position/w.size).clamp(Vector2(.15,.2),Vector2(.85,.76))
		return true
	return false

func shoot() -> void:
	var spot:=cursor(choices[0])
	bow.aim=aim
	bow.release_time=.0
	bow.pull=1.
	bow.pose(.0)
	origin=bow.bow.to_global(bow.bow.nock)
	impact=clear_view() and aligned()
	if impact:destination=choices[0]
	elif not aligned():destination=bow.aim_on_plane(choices[0].z)
	else:
		# A snap shot strikes the bark or passes behind the moving stag.
		var side:=signf(.5-spot.x)
		destination=choices[0]+Vector3(.824*side,-.562,-1.66)
		if watch_age<2.25:destination=base+(Vector3(-2.45,1.03,-6.23) if crossing_side>0 else Vector3(3.76,1.03,-7.22))
	bow.origin=origin
	travel=bow.solve(destination)
	arrow=ARROW.new()
	stage.add_child(arrow)
	arrow.get_child(0).material_override=w.props.shafts
	arrow.align_from(origin,bow.velocity)
	w.director.audio.effect("loose",-8.)
	recoil=.0
	moving_to=Vector3.INF
	change("flight")

func flight(dt:float) -> void:
	recoil+=dt
	var t:=minf(recoil,travel)
	var tangent:Vector3=(bow.velocity+bow.GRAVITY*t).normalized()
	arrow.align_from(bow.position_at(t)-tangent*ARROW.LENGTH,tangent)
	if recoil<travel:return
	arrow.queue_free()
	arrow=null
	if impact and maricha.centre().distance_to(destination)<.36:
		w.chosen.iv_cry=true
		w.foley.play("leaves",-9.)
		change("reveal",true)
		bow.bow.hide()
		man.position=maricha.deer.position
		man.rotation=Vector3(.0,.119,.0)
		w.hero.stop()
	else:
		w.foley.play("timber",-17.)
		mistakes+=1
		change("recover")
		say("Rama","He turns at the third beat.",1.28)

func crossing(dt:float) -> void:
	watch_age+=dt
	if watch_age>=LOOP:
		watch_age-=LOOP
		beats=0
	if beats<3 and watch_age>=BEATS[beats]:
		w.foley.play("hoof-earth",-13.)
		beats+=1
	var p:Vector3=maricha.deer.position
	var x:=smoothstep(.0,2.05,watch_age)-smoothstep(5.65,7.19,watch_age)
	var turn:=smoothstep(TURN,5.65,watch_age)-smoothstep(7.19,LOOP,watch_age)
	maricha.deer.position=base+REST+Vector3.LEFT*CROSS*(1.-x)*crossing_side
	maricha.deer.rotation.y=PI*(.5+turn)*crossing_side
	speed=p.distance_to(maricha.deer.position)/maxf(dt,.001)
	maricha.pose(dt,speed,.0,1. if clear_view() else .32,base)
	choices[0]=maricha.centre()

func reveal(dt:float) -> void:
	w.props.family.restore()
	var fade:=smoothstep(.0,.461,time)
	sun.set_shader_parameter("reveal",fade)
	if maricha.axis:maricha.axis.reveal(fade)
	maricha.deer.visible=fade<.991
	if fade>.546 and not man.visible:w.acting.showing("guha",true)
	var fall:=smoothstep(.351,1.19,time)
	var gaze:=base+Vector3.UP*1.571
	if man.visible:
		man.acting(man.rest_clip,dt,time,w.clock,{},.0,"grief",gaze,true)
		w.props.family.body(man).lower(fall,.35+.18*fall,true,false)
		w.view.sync_shadow("guha")
	listen(w.hero,dt,man.position+Vector3.UP,"warn")
	var at:Vector3=man.position+Vector3.UP*(.932+.411*fade-.437*fall)
	lens(at+Vector3(-.641,.274,2.92),at,39.,dt)
	if time>.804 and not voiced:
		voiced=true
		say("Maricha, in Rama’s voice","Sita! Lakshmana! Help me!",2.84)
	if time>3.684:w.tasks.complete()

func update(dt:float,axis:Vector2) -> void:
	playing=state=="draw" or state=="flight"
	if state=="reveal":
		reveal(dt)
		return
	crossing(dt)
	var shoulder:=base+Vector3(.58,1.665,1.461)
	var target:=base+Vector3(-.251,.963,-7.741)
	lens(shoulder,target,33.45,dt)
	if state=="recover":
		recoil+=dt
		if time>.612:
			change("watch")
			pinned=false
			pull=.0
			recoil=-1.
	if state=="draw":
		pull=minf(1.,pull+dt/.482)
		if axis.length()>.195:
			pinned=true
			aim=(aim+axis*dt*Vector2(.397,.638)).clamp(Vector2(.12,.19),Vector2(.89,.81))
	if not pinned:aim=cursor(choices[0])
	bow.marks.assign(choices)
	bow.aim=aim
	bow.shoulder=w.view.camera.position
	bow.pull=pull
	bow.release_time=recoil
	bow.pose(dt)
	if state=="flight":flight(dt)

func overlay(g) -> void:
	if not state in ["watch","draw"]:return
	var ready:=charged() and clear_view() and aligned()
	var colour:Color=g.GOLD if ready else g.CREAM
	var p:Vector2=aim*g.size
	var rad:float=g.size.y*lerpf(.084,.043,pull)
	g.draw_arc(p,rad,.0,TAU,42,g.INK,5.6,true)
	g.draw_arc(p,rad,.0,TAU,42,colour,2.8,true)
	if ready:g.diamond(p,9.,g.GOLD)
	if pinned and not aligned():g.diamond(g.projected(choices[0]),9.,g.CREAM)
	for i in 3:
		var mark:=Vector2(g.size.x*.5+(i-1)*34.,g.size.y*.757)
		g.diamond(mark,11. if i<beats else 8.,g.GOLD if i<beats else g.CREAM,i<beats)

func report(data:Dictionary) -> void:
	data.side=crossing_side
	data.beats=beats
	data.pull=pull
	data.open=clear_view()
	data.aligned=aligned()
	data.time_to_turn=TURN-watch_age

func end() -> void:
	w.props.family.restore()
	w.acting.showing("guha",false)
	w.hero.travel_kit.draw_from_bag(false)
	w.props.armoury.carried[0].show()
	bow.bow.hide()
	bow.cancel()
