extends "res://mithila/space/kosala/battlefield.gd"

# Manthara's reminder cuts to Kaikeyi's memory. Each volley is tied to a
# single, visible firing line. Rewind to the last wreck, never to the court.
const SHELTER:=[Vector2(-3.,-6.),Vector2(3.,-15.),Vector2(-2.7,-24.),Vector2(3.,-33.),Vector2(-2.3,-42.)]
const GAPS:=[-3.45,3.4,-3.35,3.46,-3.31]
const KIT:=Vector2(1.77,-52.)
const EXIT:=Vector2(0.,-55.1)
const WALK_PERIOD:=6.6
const DRIVE_PERIOD:=4.39
const PACE:=3.24
const TROT:=4.79
var state:="grip"
var age:=.0
var index:=0
var foot:=Vector2.ZERO
var safe:=false
var salvoes:=0
var misses:=0
var last_contact:=.0
var recover:=.0
var assist:=false
var hand:MeshInstance3D
var pillow:MeshInstance3D
var released:=false
var resolved:=false
var steering:=.0
var angle:=PI
var aid:=preload("res://mithila/space/kosala/king_rescue.gd").new()

func begin(journey) -> void:
	stage(journey,"kaikeyi",true)
	coach.cart.position=ORIGIN+Vector3(EXIT.x,.0,EXIT.y)
	aid.build(self)
	for p:Vector2 in SHELTER:
		wreck(Vector3(p.x,.0,p.y-2.391),signf(p.x))
	# Beyond the shelter line, charred poles and detached wheels follow
	# the broken ranks rather than another procession of intact teams.
	for i in 12:
		var s:=1. if i%2 else -1.
		var spot:=Vector3(s*(9.23+.81*sin(i*2.51)),.0,-i*13.411-6.76)
		if i%4==1: wreck(spot,s)
		else:
			var edge:MeshInstance3D=w.props.part("wheel",field,spot+Vector3.UP*.326,s*1.368,false)
			edge.rotation.z=1.297
			edge.material_override=coach.wheels[0].material_override
			w.props.part("woodpile",field,spot+Vector3(-s*.374,.0,-.856),.86+s*.531,false)
			shade(spot,Vector2(3.883,4.63))
	var p=w.props
	hand=p.part("roller",field,Vector3.ZERO,.0,false)
	hand.hide()
	pillow=p.part("quilt",p.palace.hall,Vector3.ZERO,.0,false)
	w.acting.showing("dasharatha",false)
	var stored:Dictionary=w.chosen.get("under_fire",{})
	if not stored.is_empty():
		misses=int(stored.get("misses",0))
		enter_road()
		state="drive" if stored.get("escape",false) else "cross"
		index=clampi(int(stored.get("index",0)),0,4)
		salvoes=index+(5 if state=="drive" else 0)
		aid.restore(self,stored)
		if state in ["brace","path"]:salvoes=5
		reset_point()

func enter_road() -> void:
	w.props.palace.leave()
	pillow.hide()
	w.acting.showing("dasharatha",true)
	w.hero.rotation.y=PI
	foot=Vector2.ZERO
	coach.harness.hide()
	age=.0

func saved_phase() -> void:
	# Campaign position stays on the last safe street. Loading this record
	# enters the right phase with a fresh, full warning, even after Skip.
	w.chosen.under_fire={"index":index,"escape":state=="drive","misses":misses,"route":aid.path}
	if state in ["brace","path","cover"]:w.chosen.under_fire.rail=state
	w.checkpoint()

func reset_point() -> void:
	age=.0
	resolved=false
	released=false
	safe=false
	assist=false
	volley.hide()
	if state=="cover":
		aid.reset(self)
	elif state=="drive":
		var x:float=.0 if index==0 else aid.gap(self,index-1)
		foot=Vector2(x,EXIT.y-index*TROT*DRIVE_PERIOD)
		steering=.0
	else:
		foot=SHELTER[index-1] if index>0 else Vector2.ZERO

func grip_point(queen,place:Vector3) -> Vector3:
	var axis:Vector3=queen.global_basis.x.normalized()
	var facing:Vector3=queen.global_basis.z.normalized().rotated(Vector3.UP,.19)
	return place+w.props.hands.slot(queen,false).correction(place,axis,facing)

func grip(dt:float,returning:bool) -> void:
	var here:Vector3=w.props.CHAMBER+Vector3(.0,.0,-1.366)
	var queen=w.hero
	queen.position=here
	queen.rotation.y=PI
	perform("kaikeyi",dt,here+Vector3(.1,.967,-.421))
	var palm:=here+Vector3(.238,1.037,-.416)
	var family=w.props.family
	family.body(queen).bow(.151)
	palm=grip_point(queen,palm)
	family.raise_hand(queen,false,palm,1.,.811)
	pillow.show()
	pillow.scale=Vector3(.383,.313,.351)
	pillow.position=palm-w.props.CHAMBER+Vector3(.021,-.142,-.036)
	pillow.rotation=Vector3(.046,.154,-.091)
	camera_grip(palm,dt,returning)

func camera_grip(palm:Vector3,dt:float,returning:bool) -> void:
	var blend:=smoothstep(.0,1.,age)
	var open:=blend if returning else 1.-blend
	var offset:=Vector3(-.234,.23,-.653)+Vector3(-.192,.041,-.492)*open
	w.view.frame(palm+offset,palm+Vector3(-.043,.079*open,.0),29.,dt,true,false)

func hold_rail(dt:float) -> void:
	var queen=w.hero
	queen.position=ORIGIN
	queen.rotation.y=PI
	var palm:=ORIGIN+Vector3(.238,1.037,-.416)
	perform("kaikeyi",dt,palm)
	w.props.family.body(queen).bow(.151)
	palm=grip_point(queen,palm)
	w.props.family.raise_hand(queen,false,palm,1.,.811)
	hand.show()
	hand.position=palm-ORIGIN
	hand.rotation.y=PI*.5
	hand.scale=Vector3(.441,.85,.441)
	camera_grip(palm,dt,false)

func goal() -> Vector2:
	if state=="drive":return Vector2(aid.gap(self,index),EXIT.y-TROT*(index*DRIVE_PERIOD+DRIVE_PERIOD-.476))
	if state=="cross":return SHELTER[index]
	return KIT

func period() -> float:
	return DRIVE_PERIOD if state=="drive" else WALK_PERIOD

func remaining() -> float:
	return maxf(.0,period()-.476-age)

func act() -> void:
	if state in ["brace","path","cover"]:
		aid.act(self)
		return
	if state=="reach" and foot.distance_to(KIT)<1.41:
		state="climb"
		age=.0
		marker.hide()
		w.foley.play("timber",-15.)
	elif state in ["cross","drive","reach"] and misses>=2:
		assist=true

func follow(dt:float,raw:Vector2) -> void:
	var delta:=goal()-foot
	var input:=raw.limit_length(1.)
	if assist:input=delta.limit_length(1.)
	var step:=input*PACE*dt
	if step.length()>delta.length() and assist:step=delta
	var old:=foot
	var to:=foot+step
	var start:Vector2=SHELTER[index-1] if index>0 else Vector2.ZERO
	to.x=clampf(to.x,-5.55,5.55)
	to.y=clampf(to.y,goal().y-.536,start.y+1.45)
	if index>0:
		# The broken rail blocks a straight run through the previous
		# cart. The road side of its wheel is always open.
		var side:=signf(start.x)
		if to.x*side>absf(start.x)-1.794:
			if foot.y>start.y-.662:to.y=maxf(to.y,start.y-.641)
			elif foot.y<start.y-4.112:to.y=minf(to.y,start.y-4.131)
			else:to.x=side*(absf(start.x)-1.814)
	foot=to
	var actor=w.hero
	actor.position=ORIGIN+Vector3(foot.x,.0,foot.y)
	var v:=foot-old
	var moving:=v.length()>.001
	if moving:angle=lerp_angle(angle,atan2(v.x,v.y),1.-exp(-15.*dt))
	elif safe:angle=lerp_angle(angle,PI,1.-exp(-6.*dt))
	actor.rotation.y=angle
	var focus:Vector3=actor.position+actor.basis.z*3.811+Vector3.UP*1.121
	perform("kaikeyi",dt,focus,moving)
	safe=foot.distance_to(goal())<1.411
	var duck:=smoothstep(1.671,.446,remaining()) if state=="cross" and safe else .0
	if recover>.0:duck=1.
	if duck>.0:
		w.props.family.body(actor).lower(.631*duck,.393*duck,false,false)
		actor.bends.sample()
	if moving:
		w.director.played_seconds+=dt
		last_contact-=dt
		if last_contact<=.0:
			w.director.audio.effect("leaf-step",-19.)
			last_contact=.317
	var aim:=goal()
	ring(Vector3(aim.x,.0,aim.y),safe,1.226)
	var centre:Vector3=actor.position+Vector3((aim.x-foot.x)*.234,.916,-1.317)
	var eye:Vector3=actor.position+Vector3(-.69,3.132,4.186)
	# Rise above the wheel when leaving cover.
	if index>0 and foot.y>start.y-6.:eye.y+=1.248
	w.view.frame(eye,centre,49.,dt,false,false)

func carry(dt:float) -> void:
	var king=w.view.actors.dasharatha
	king.transform=coach.carriage.global_transform*Transform3D(Basis(Vector3.UP,2.79),aid.EDGE.lerp(aid.REST,aid.slide))
	perform("dasharatha",dt,w.hero.eye_position(),false,"loss")
	w.props.family.body(king).recline(.939,.067,.181)
	king.bends.sample()
	w.view.shadow_planes.dasharatha.hide()
	aid.carry(self)

func board(dt:float) -> void:
	var queen=w.hero
	var join:=ORIGIN+Vector3(foot.x,.0,foot.y)
	var deck:Vector3=coach.carriage.to_global(Vector3(.45,.268,-1.48))
	var place:Vector3=coach.carriage.to_global(Vector3(.0,.27,.61))
	var step:=smoothstep(.04,1.49,age)
	var cross:=smoothstep(1.52,2.731,age)
	queen.position=join.lerp(deck,step).lerp(place,cross)+Vector3.UP*.162*sin(step*PI)
	turn(queen,place+Vector3.FORWARD)
	perform("kaikeyi",dt,place,true)
	if step>.17:
		var bolt:Vector3=coach.carriage.to_global(Vector3(-1.137,.854,-1.221))
		var strength:=sin(PI*smoothstep(.279,1.736,age))
		w.props.family.raise_hand(queen,false,bolt,strength,.69)
	var centre:Vector3=coach.carriage.global_position+Vector3(.0,.682,-.64)
	w.view.frame(centre+Vector3(3.692,1.36,3.59),centre,35.,dt,true,false)
	if age>=1.518:aid.begin(self)

func drive(dt:float,raw:Vector2) -> void:
	var x:=raw.x
	if assist:x=clampf((goal().x-foot.x)*2.,-1.,1.)
	steering=lerpf(steering,x,1.-exp(-10.*dt))
	foot.x=clampf(foot.x+steering*dt*4.237,-5.59,5.59)
	foot.y=EXIT.y-(index*DRIVE_PERIOD+age)*TROT
	coach.cart.position=ORIGIN+Vector3(foot.x,.0,foot.y)
	coach.cart.rotation.y=PI-.223*steering
	reins("kaikeyi",dt,-steering*.38,TROT*w.tasks.warning(1.,age/period()))
	carry(dt)
	w.director.played_seconds+=dt
	var aim:=goal()
	safe=absf(foot.x-aim.x)<(1.393 if aid.path else 1.93)
	ring(Vector3(aim.x,.0,minf(aim.y,foot.y-5.94)),safe,1.63 if aid.path else 2.07)
	var centre:Vector3=coach.cart.position+Vector3(.0,1.732,-2.813)
	var eye:Vector3=coach.cart.position+Vector3(-.468*foot.x,5.218,8.323)
	w.view.frame(eye,centre,45.,dt,false,false)

func salvo_tick() -> void:
	var t:=period()-.476
	if age>=t-1.963 and not released:
		released=true
		w.director.audio.effect("bow-creak",-16.)
	if age>=t-.862 and not resolved and not volley.visible:
		w.director.audio.effect("promise-flight",-13.)
	var at:=goal()
	var centre:=Vector3(at.x,.0,at.y)
	salvo(centre,(age-t+.836)/.836,at.x,(3.02 if aid.path else 3.53) if state=="drive" else 1.53)
	if age>=t and not resolved:
		resolved=true
		w.foley.play("timber",-11.)
		if not safe:
			misses+=1
			recover=1.144
			return
		salvoes+=1
	if age<period():return
	index+=1
	age=.0
	resolved=false
	released=false
	assist=false
	volley.hide()
	if index==5:
		marker.hide()
		if state=="cross":state="reach"
		else:
			state="cover"
			reset_point()
			saved_phase()
	else:saved_phase()

func tick(dt:float,raw:Vector2) -> bool:
	time+=dt
	if recover>.0:
		recover-=dt
		if recover<=.0:reset_point()
		return false
	age+=w.tasks.warning(dt,age/(aid.HIT if state=="cover" else period())) if state in ["cross","drive","cover"] else dt
	match state:
		"grip":
			grip(dt,false)
			if age>1.28:
				state="rail"
				enter_road()
				w.foley.play("axle",-16.)
		"rail":
			hold_rail(dt)
			if age>1.28:
				state="cross"
				hand.hide()
				reset_point()
				saved_phase()
		"cross","reach":
			coach.idle(dt)
			follow(dt,raw)
			carry(dt)
			if state=="cross":salvo_tick()
		"climb":board(dt);carry(dt)
		"brace","path","reins":aid.board(self,dt,raw)
		"cover":aid.cover(self,dt,raw)
		"drive":
			drive(dt,raw)
			salvo_tick()
		"clear":
			var speed:=TROT*(1.-smoothstep(.0,2.17,age))
			coach.cart.position.z-=speed*dt
			reins("kaikeyi",dt,.0,speed)
			carry(dt)
			var centre:Vector3=coach.cart.position+Vector3(.0,1.673,.0)
			w.view.frame(centre+Vector3(4.382,1.789,-4.627+age),centre,33.,dt,true,false)
			if age>2.48:
				state="return"
				age=.0
				coach.cart.hide()
				w.acting.showing("dasharatha",false)
				w.props.palace.enter("manthara")
		"return":
			grip(dt,true)
			if age>1.29:
				pillow.queue_free()
				leave()
				w.chosen.erase("under_fire")
				w.chosen.earned_boons=true
				return true
	return false

func verb() -> String:
	if state in ["brace","path","cover"]:return aid.verb(self)
	if state=="reach" and safe:return "Take reins"
	if state in ["reach","cross","drive"] and misses>=2 and not assist:return "Help steer" if state=="drive" else "Help cross"
	return ""

func draw(ui) -> void:
	if state in ["grip","rail","return","climb","reins"]:return
	if state=="clear":
		ui.header("Beyond the volleys","Dasharatha lives. Two promises are hers.")
		return
	if recover>.0:
		if state=="cover":ui.header("A shaft reaches the rear","Raise the board before it arrives.")
		else:ui.header("Caught in the open","Watch the next flight. Return to the last safe place.")
		return
	if state in ["brace","path","cover"]:
		aid.hud(self,ui)
		return
	if state=="reach":
		ui.header("Dasharatha   ·   At the last chariot","Climb aboard and drive him clear." if safe else "Reach the rear of the king’s chariot.")
	else:
		var side:="left" if goal().x<.0 else "right"
		var title:="Kaikeyi    ·    Years earlier    ·    %d / 5"%(index+1)
		var tip:="Run behind the wreck on the "+side if not safe else "Stay behind the wreck"
		if state=="drive":
			title="Kaikeyi    ·    The escape    ·    %d / 5"%(index+1)
			tip="Steer "+side+" through the gap" if not safe else "Hold this line"
		# Convert the path clock to real seconds when a longer warning is on.
		var seconds:=remaining()
		if w.tasks.patient:
			var portion:=seconds/24.
			for n in 24:seconds+=portion*(1./w.tasks.warning(1.,(age+(n+.5)*portion)/period())-1.)
		ui.header(title,tip+"     ·     %.1f s"%seconds)
		var width:=minf(580.,ui.size.x*.58)
		ui.draw_rect(Rect2(28,114,width,7),Color("35211b"))
		ui.draw_rect(Rect2(28,114,width*remaining()/(period()-.476),7),ui.MINT if safe else Color("ffb95e"))
	if w.touch:ui.piloting()
	elif age<3.41 and index==0:ui.bottom("%s   Steer the team"%w.steer_keys() if state=="drive" else "%s   Move into the ring before the arrows land"%w.move_keys())
