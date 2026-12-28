extends RefCounted

# A ridge, two flanks, a pair of invisible attacks and the final rush.
# There is no invulnerable timer after a good counter. Once an arrow
# meets the stone, its thrower is immediately exposed.
const LANES:=["Left bank","Middle path","Right bank"]
const RIDGE:=Vector3(.0,.0,45.11)
const EMERGE:=1.06
const HEAVE:=1.94
var w
var age:=.0
const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
var hp:=3
var harm:=.0
var echo_damage:=.0
var successful:=0
var volley:=0
var lane:=0
var selected:=0
var protect:=false
var feint:=false
var perfect:=false
var shifting_from:=Vector3.ZERO
var shifting_to:=Vector3.ZERO
var rush_start:=Vector3.ZERO
var rush_dir:=Vector3.ZERO
var first_side:=1
var last_lane:=-2
var retries:=0
var patient:=false
var cause:=""
var counters:={"throws":0,"intercepts":0,"dodges":0,"blocks":0,"hits":0,"shots":0,"wide":0,"misread":0}
var seed_source:=RandomNumberGenerator.new()

func build(walk) -> void:
	w=walk
	seed_source.randomize()

func set_phase(id:String) -> void:
	age=.0
	w.phase=id
	w.acting_clock=.0

func warning_story() -> void:
	w.say("Vishvamitra","Tataka was a yaksha. Agastya’s curse turned her into a rakshasi.",6.8)

func reset() -> void:
	w.flight.clear()
	if w.foe:
		w.foe.rotation=Vector3.ZERO
		w.foe.position=RIDGE
	hp=3
	harm=.0
	echo_damage=.0
	volley=0
	protect=false
	feint=false
	perfect=false
	successful=0
	selected=0
	lane=0
	last_lane=-2
	if w.shower.enter(w):return
	match w.leg:
		0:
			set_phase("approach")
			if not w.first_string.active:warning_story()
		1:
			set_phase("guard")
			w.say("Rama","If I can stop her hands, must she die?",3.5)
		2:
			set_phase("escort")
			w.say("Lakshmana","I’ll get close. Watch my back, brother.",3.4)
		3:
			set_phase("guard")
			w.say("Vishvamitra","She has vanished. Trust your ears, Rama.",3.8)
		4:
			set_phase("guard")
			w.say("Vishvamitra","She comes in person. One clear shot!",3.)
		5:
			set_phase("lesson")
			w.say("Lakshmana","Listen. The first bird has come back.",3.8)
		6:
			set_phase("return")
			w.say("Vishvamitra","At Siddhashrama I must keep silence. Guard the fire with your brother.",8.2)

func windup() -> float:
	# Her first stone fells a sapling. Give everyone the same time to
	# see the source, the throw and its consequence before they fight.
	if w.leg==0:return HEAVE+1.43
	return (1.51 if protect else 1.2)*(1.5 if patient else 1.)*CHALLENGE.reaction(w)

func charge_warning() -> float:
	return (1.54 if patient else 1.01)*CHALLENGE.reaction(w)

func ring() -> void:
	if w.phase!="string":return
	w.fx("loose",-4.,.78)
	w.fx("bow-creak",-11.,1.25)
	w.flight.nocked_at=w.clock
	w.district.birds.startle(w.hero.position)
	w.fx("promise-chirp1",-8.,1.13)
	w.director.audio.request_music("gold-between-trees")
	w.clearing.first_steps=0
	set_phase("answer")

func warning() -> void:
	if w.leg==0:
		lane=0
	elif w.leg==3:
		w.clearing.sound_step(lane)
		w.say("Lakshmana",LANES[lane+1]+"! Watch the ground.",1.6)
	elif protect:
		w.say("Lakshmana","Here! Break the stone before it reaches me!",2.25)
		w.clearing.sound_step(lane)
	else:
		w.fx("promise-timbers",-12.,.73)
	set_phase("windup")

func start_exchange() -> void:
	volley+=1
	perfect=false
	if w.leg==1:
		w.foe.position=RIDGE
		warning()
	elif w.leg==2:
		lane=first_side if volley%2==1 else -first_side
		shifting_from=w.foe.position
		shifting_to=Vector3(lane*5.34,.0,49.68)
		set_phase("shift")
	elif w.leg==3:
		# Avoid a memorised left-right sequence and consecutive equal
		# cues. A new directional choice is required after each echo.
		lane=seed_source.randi_range(-1,1)
		if last_lane==-2 and lane==0:lane=first_side
		if lane==last_lane:lane=(lane+2)%3-1
		last_lane=lane
		selected=0
		w.foe.position=echo(lane)-Vector3.UP*2.06
		set_phase("listen")
	elif w.leg==4:
		lane=first_side if volley%2 else -first_side
		w.foe.position=Vector3(lane*2.71,0.,44.25)
		rush_start=w.foe.position
		rush_dir=(w.hero.position-rush_start).normalized()
		w.clearing.sound_step(lane)
		set_phase("rush_cue")

func echo(side:int) -> Vector3:
	return Vector3(side*5.48,2.06,48.13+absf(side)*1.2)

func throw() -> void:
	if w.leg>0:counters.throws+=1
	var p:Vector3=w.hero.position+Vector3.UP*1.1
	var start:Vector3=w.clearing.hand()
	if w.leg==0:p=w.place(w.paths.SAPLING)+Vector3.UP*1.07
	if protect:p=w.brother.position+Vector3.UP*1.21
	if w.leg==3:start=echo(lane)
	w.flight.launch(start,p)
	w.fx("promise-flight",-4.,.65)
	set_phase("flight")

func open_window(clean:bool) -> void:
	perfect=clean
	if w.leg==3 and successful==1 and not feint:
		feint=true
		w.toast("A second stone follows. Turn with the sound.",1.37)
		set_phase("rearm")
	elif w.leg==2 and not protect:
		protect=true
		set_phase("rearm")
	else:
		protect=false
		set_phase("exposed")
		if w.leg==3:w.clearing.sound_step(lane)

func take_hit() -> void:
	CHALLENGE.setback(w)
	harm+=CHALLENGE.incoming(w)
	hp=CHALLENGE.hearts(harm)
	counters.hits+=1

func damage(message:String) -> void:
	cause=message
	w.cancel_draw()
	take_hit()
	w.hurt_at=w.clock
	w.fx("promise-tumble",-6.,.82)
	w.toast(message,1.65)
	if CHALLENGE.guided(w) and w.leg in [1,2,3]:
		open_window(true)
		return
	protect=false
	if hp<=0:
		w.flight.clear()
		w.hero.stop()
		retries+=1
		set_phase("down")
	else:set_phase("recover")

func land_stone(result:String,point:Vector3) -> void:
	w.flight.end_stone()
	w.flight.marks.leave_rock(point,w.flight.impact-w.flight.origin)
	w.clearing.scatter(point)
	w.fx("stone-step",-5.,.63)
	match result:
		"sapling":
			w.clearing.chop(true)
			w.say("Lakshmana","Look out! She’ll throw at you next.",2.14)
			set_phase("answer_end")
		"tree":
			counters.blocks+=1
			w.clearing.chop(false)
			w.toast("The split tree has one hit left." if w.paths.remaining>0 else "The tree has fallen. The path is clear.",1.42)
			open_window(false)
		"hit":damage("A stone hit you. Move after release or shoot it in flight.")
		"friend":
			w.clearing.brace_until=w.clock+1.07
			damage("The stone struck Lakshmana. Intercept the next one.")
		"dodge":
			counters.dodges+=1
			open_window(false)

func land_arrow(kind:String,point:Vector3) -> void:
	if w.phase=="down":return
	match kind:
		"rain":
			w.shower.answer(w,point)
			return
		"stone":
			if w.phase=="flight" and w.flight.elapsed>=.0:
				counters.intercepts+=1
				w.flight.end_stone()
				w.clearing.scatter(point)
				w.fx("promise-peg",-4.,.72)
				open_window(true)
				return
		"arm":
			if w.phase=="exposed" and w.leg in [1,2]:
				if not CHALLENGE.guided(w) and not perfect and not w.flight.charged and hit_distance()>16.2:
					w.fx("promise-peg",-7.,1.61)
					w.toast("At this range, hold to draw fully or step closer.",1.62)
					return
				w.fx("promise-peg",-3.,.82)
				w.clearing.scatter(point)
				w.clearing.guard.update(w.leg)
				if w.leg==1:w.advance()
				else:
					w.say("Lakshmana","Both arms are down. I can reach her!",2.81)
					set_phase("counter")
				return
		"echo":
			if w.leg==3 and w.phase=="exposed":
				w.fx("promise-peg",-5.,1.16)
				successful+=1
				echo_damage+=CHALLENGE.outgoing(w)
				w.clearing.scatter(point)
				if echo_damage>=1.999:w.advance()
				else:
					w.toast("She stumbled. Listen for the other flank.",1.54)
					set_phase("recover")
				return
		"wrong":
			counters.misread+=1
			w.toast("Wrong flank. Her footsteps came from the "+LANES[lane+1].to_lower()+".",1.57)
			return
		"charge":
			if w.phase=="charge" and hit_distance()>1.35 and point.distance_to(w.foe.position+Vector3.UP*2.34)<1.24*CHALLENGE.target(w):
				w.fx("promise-peg",-4.,.68)
				w.clearing.scatter(point)
				w.director.audio.request_music("promise-breeze")
				set_phase("fall")
				return
		"wood":
			w.fx("promise-timbers",-9.,1.31)
			w.toast("The trunk caught your arrow. Step clear.",1.53)
			return
	counters.wide+=1
	if w.phase=="windup":w.toast("Wait for the stone to leave her hand.",.89)
	elif w.phase=="charge":w.toast("Wait for the crest to dip.",.72)
	else:w.toast("Wide. Draw again.",.71)

func hit_distance() -> float:
	return w.foe.position.distance_to(w.hero.position)

func rush_speed() -> float:
	return clampf((rush_start.distance_to(w.hero.position)-1.75)/2.98,3.4,7.49)/CHALLENGE.reaction(w)

func charge_open() -> bool:
	return w.phase=="charge" and (age>.92 or hit_distance()<8.3)

func window() -> float:
	return (4.2 if perfect else 3.03)*CHALLENGE.reaction(w)

func danger() -> bool:
	return w.phase in ["flight","rush_cue","charge"] or (w.phase=="windup" and age>windup()-.42)

func tick(dt:float) -> void:
	age+=dt
	w.acting_clock=age
	w.flight.fly(dt)
	if w.shower.active:
		w.shower.tick(w,dt)
		return
	match w.phase:
		"approach":
			if w.hero.position.z<w.paths.SHOOTING_LINE:
				first_side=-1 if w.hero.position.x>0. else 1
				set_phase("string")
				w.say("Vishvamitra","A thousand elephants’ strength. She has driven everyone from this wood.",6.3)
		"answer":
			if age>=windup():throw()
		"answer_end":
			if age>=1.42:w.advance()
		"guard":
			if age>=3.32:start_exchange()
		"escort":
			if w.hero.position.z<62.78:start_exchange()
		"shift":
			var t:=smoothstep(.0,1.34,age)
			w.foe.position=shifting_from.lerp(shifting_to,t)
			if age>=1.34:warning()
		"windup":
			if age>=windup():throw()
		"rearm":
			if age>=.77:start_exchange()
		"exposed":
			if age>=window() and w.flight.lifetime<.0:
				w.toast("She has slipped away. Watch the next throw.",1.17)
				start_exchange()
		"recover":
			if age>=1.32:start_exchange()
		"counter":
			if age>=2.76:w.advance()
		"listen":
			if age>=(.41 if feint else 1.07):warning()
		"rush_cue":
			if age>=charge_warning():
				w.fx("promise-tumble",-8.,.8)
				set_phase("charge")
		"charge":
			var chase:Vector3=w.hero.position-w.foe.position
			if chase.length()>5.:rush_dir=chase.normalized()
			w.foe.position+=rush_dir*rush_speed()*dt
			if hit_distance()<1.69:damage("The charge got through. Strike as her crest dips.")
			elif age>4.2 or (w.hero.position-w.foe.position).dot(rush_dir)<.0:
				w.toast("She ran past. Catch her on the return.",1.08)
				set_phase("recover")
		"fall":
			if age>=1.39:
				w.fx("promise-chirp3",-11.)
				w.advance()
		"lesson":
			if w.distance<=3.58:
				w.steer_to.clear()
				w.say("Vishvamitra","I give you the celestial weapons, Rama. Learn to recall them.",4.2)
				set_phase("grant")
		"outbound","inbound":w.recall.tick(dt)
		"down":
			if age>=1.37:w.restart_phase()
