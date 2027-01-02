extends "res://mithila/space/borrowed/giant_stage.gd"

# The three climbers have landed on different sides of the fallen stones.
# A ring expands from the point of impact. The jump is independent of
# steering so a player can cross the wave on the way to or from an ally.
const CREW:=["nila","sugriva","mainda"]
const BEYOND:=[Vector3(-7.843,.0,-21.37),Vector3(.136,.0,-19.28),Vector3(7.219,.0,-20.17)]
const HAVENS:=[Vector3(-5.86,.0,-7.11),Vector3(.25,.0,-6.82),Vector3(5.911,.0,-7.33)]
const BREAKS:=[Vector3(-4.61,.0,-14.21),Vector3(3.86,.0,-13.32),Vector3(-.21,.0,-16.65)]
const FIELD_EDGE:=Rect2(-9.1,-22.61,18.2,18.13)
const COLOURS:=[Color("fbd179"),Color("df6937"),Color("b44c2c")]
const SPEED:=5.57
const HANG:=1.058
var team:=[]
var rescued:=[]
var shields:=[]
var pickups:=[]
var fallen:=[]
var rings:=[]
var stride:=0
var cast_time:=.0
var radius:=.0
var rate:=.0
var eta:=999.
var struck:=false
var airborne_time:=-1.
var shock:=.0
var hit_at:=Vector3.ZERO
var camera_shake:=.0
var guide_on:=false
var hops:=0
var safety:=0
var waves:=0
var trail:=[]
var close_call:=false

func setup() -> void:
	field("north",false)
	brothers(Vector3(.0,.0,-9.47))
	chief(Vector3(.0,.0,-27.61))
	hammer=mace()
	lead.position=LINE+Vector3(3.517,.0,1.983)
	for i in CREW.size():
		team.append(friend(CREW[i],BEYOND[i]))
		pickups.append(mark_floor(BEYOND[i],1.28))
		var refuge:Vector3=HAVENS[i]
		shields.append(mark_floor(refuge,1.28,Color("87d7bd")))
		flag(refuge+Vector3.RIGHT*1.428,["east","north","west"][i],.71)
		var rubble:=block(BREAKS[i]+Vector3.UP*.109,1.21)
		fallen.append(rubble)
		var ring:=mark_floor(Vector3.ZERO,1.,COLOURS[i])
		ring.visible=false
		rings.append(ring)
	# A company already recovered at the gate can cover one missed jump.
	if w.chosen.get("ix_rescued",[]).size()==3:safety=1
	if w.chosen.get("ix_first","")=="nila":number=0
	else:number=2
	enter("reach")
	say("Lakshmana","The ground is splitting. Get them behind Rama!",3.74)
	new_wave()
	# Let the longer of the two spoken instructions finish before
	# even a player running towards the hammer can take the first hit.
	cast_time=minf(cast_time,-3.82)

func arrive(phase:String) -> void:
	match phase:
		"reach","home":
			var at:Vector3=BEYOND[number] if phase=="reach" else HAVENS[number]
			seek(at)
			guide_on=false
			trace_path(at)
			for i in team.size():
				pickups[i].visible=i==number and phase=="reach"
				shields[i].visible=i==number and phase=="home"
			if phase=="home":
				say(CREW[number].capitalize(),"Go. I’ll jump when you do.",2.11)
				guide_on=true
		"gather":
			guide_on=false
			say("Hanuman","All three are behind you, Rama.",2.514)

func trace_path(end:Vector3) -> void:
	trail.clear()
	var from:Vector3=lead.position
	if (from.z<-15. and end.z>-13.) or (from.z>-13. and end.z<-15.):
		var aisle:=signf(end.x)*7.47 if absf(end.x)>3. else 1.91
		var outer:=(from.z>-13.)
		var first:=Vector3(aisle,.0,-11.12 if outer else -18.43)
		var second:=Vector3(aisle,.0,-18.43 if outer else -11.12)
		trail.append_array([first,second])
	trail.append(end)

func new_wave() -> void:
	stride+=1
	rate=(6.73+minf(2.14,rescued.size()*.83))/sqrt(CHALLENGE.reaction(w))
	cast_time=-1.67*CHALLENGE.reaction(w)
	if not CHALLENGE.pro(w):
		rate-=minf(1.71,misses*.381)
		cast_time-=minf(1.31,misses*.33)
	radius=.0
	struck=false
	hit_at=Vector3([-.71,2.127,-2.417][stride%3],.0,-24.279)
	for ring in rings:ring.hide()

func wave(dt:float) -> void:
	var was:=cast_time
	cast_time+=dt
	var dip:=smoothstep(-1.37,.0,cast_time)*(1.-smoothstep(.0,1.46,cast_time))
	face("kumbhakarna",hit_at,dt,"strike",.281+.718*dip,"firm")
	wield(hammer,hit_at,.14+.86*dip)
	if was<.0 and cast_time>=.0:
		scatter(hit_at,1.271,SET.ROCK,15)
		camera_shake=.0 if w.director.profile.reduce_motion else .377
		waves+=1
	radius=maxf(.0,cast_time*rate)
	for i in rings.size():
		var ring:Node3D=rings[i]
		var r:=radius-.273*i
		ring.visible=r>.37
		if not ring.visible:continue
		ring.position=hit_at
		ring.scale=Vector3(r,1.+i,r)
	if radius>=24.87:new_wave()

func clear_path(p:Vector3) -> Vector3:
	if p.y<1.22:
		p=pass_ally(p,actors.rama)
		p=pass_ally(p,actors.lakshmana)
		if state=="reach":p=pass_ally(p,team[number],1.039)
	if airborne_time>.104 and airborne_time<HANG-.118:return p
	for i in BREAKS.size():
		var gap:Vector3=p-BREAKS[i]
		gap.y=.0
		if gap.length()<1.46:
			if guide_on and absf(gap.normalized().dot(moving.normalized()))>.53:
				var slide:=Vector3(gap.z,.0,-gap.x).normalized()
				if slide.dot(destination-p)<.0:slide=-slide
				gap+=slide*maxf(.019,p.distance_to(lead.position)*.86)
			var fixed:Vector3=BREAKS[i]+gap.normalized()*1.46
			p.x=fixed.x
			p.z=fixed.z
	return p

func take_step(dt:float,axis:Vector2) -> void:
	if axis.length()>.14:
		guide_on=false
		trail.clear()
	if guide_on and not trail.is_empty():
		if lead.position.distance_to(trail[0])<.68:trail.pop_front()
		destination=mark if trail.is_empty() else trail[0]
	if shock>.0:
		shock=maxf(.0,shock-dt)
		lead.play(time,dt,"stagger",hit_at,shock/.643)
		return
	var before:Vector3=lead.position
	run(axis,dt,FIELD_EDGE,SPEED if state=="reach" else 4.46)
	if airborne_time>=.0:
		airborne_time+=dt
		if airborne_time>=HANG:airborne_time=-1.
		else:
			var u:=airborne_time/HANG
			lead.position.y=5.917*u*(1.-u)
			lead.play(.139+.993*u,dt,"leap",before+moving)
	lead.get_node("Ground").visible=airborne_time<.0
	if state=="home":
		var body=team[number]
		var target:Vector3=lead.position
		target.y=.0
		var delta:Vector3=target-body.position
		delta.y=.0
		if delta.length()>.94:
			body.position+=delta.normalized()*minf(delta.length()-.94,dt*5.113)
			body.face_direction(delta,dt,9.78)
		body.position.y=lead.position.y
		body.get_node("Ground").visible=airborne_time<.0
		if airborne_time>=.0:body.play(.139+.993*airborne_time/HANG,dt,"leap",lead.position)
		else:body.play(time,dt,"run" if playing else "idle",lead.position,.79)

func resolve_wave() -> void:
	var p:Vector3=lead.position
	p.y=.0
	var gap:=p.distance_to(hit_at)-radius
	var speed:=maxf(1.,rate-moving.dot(hit_at.direction_to(p)))
	eta=gap/speed+maxf(.0,-cast_time)
	close_call=not struck and eta>=-.04 and eta<(.46 if CHALLENGE.pro(w) else .711) and airborne_time<.0
	if close_call and CHALLENGE.guided(w) and eta<.52:press()
	if gap>.18 or struck or cast_time<.0:return
	struck=true
	if lead.position.y>.43:
		success+=1
		return
	if safety>0:
		safety-=1
		say("Nila","The others have you. Keep moving!",2.331)
		return
	shock=.643
	misses+=1
	CHALLENGE.setback(w)
	camera_shake=.223
	say("Hanuman","Jump as the dust reaches us!",1.741)
	# Only the current stretch is at risk. A companion already under
	# cover remains there and the ring cannot strike twice.
	var push:Vector3=hit_at.direction_to(p)*1.928
	p=within_field(p+push)
	lead.position=clear_path(p)
	lead.position.y=.0
	lead.get_node("Ground").show()
	airborne_time=-1.
	if guide_on:trace_path(mark)

func within_field(p:Vector3) -> Vector3:
	p.x=clampf(p.x,FIELD_EDGE.position.x,FIELD_EDGE.end.x)
	p.z=clampf(p.z,FIELD_EDGE.position.y,FIELD_EDGE.end.y)
	return p

func step(dt:float,axis:Vector2) -> void:
	if state=="gather":
		face(role,eye("rama"),dt,"talk")
		face("rama",eye(role),dt)
		lens(Vector3(6.33,3.47,-2.061),Vector3(.0,1.34,-8.74),46.,dt)
		if time>2.511:enter("finish")
		return
	lead.position.y=.0
	if CHALLENGE.guided(w) and state=="reach" and not guide_on and axis.length()<.14:alternate()
	wave(dt)
	take_step(dt,axis)
	resolve_wave()
	for id in ["rama","lakshmana"]:face(id,eye("kumbhakarna"),dt,"ready")
	for i in team.size():
		if i in rescued:face(CREW[i],giant.position,dt,"ready")
		elif i!=number or state!="home":team[i].play(time,dt,"down",lead.position,.74)
	if distance<1.263 and shock<=.0 and airborne_time<.0:
		if state=="reach":
			enter("home",false)
		elif team[number].position.distance_to(mark)<2.38:
			rescued.append(number)
			shields[number].hide()
			if rescued.size()==CREW.size():
				w.chosen.ix_safe_order=rescued.duplicate()
				w.chosen.ix_leaps=success
				w.chosen.ix_stumbles=misses
				enter("gather")
				return
			next_ally()
	camera_shake=maxf(.0,camera_shake-dt)
	var p:Vector3=lead.position
	p.y=.0
	var eye_at:=p+Vector3(.0,6.56+camera_shake*sin(age*61.),7.661)
	lens(eye_at,p.lerp(hit_at,.244)+Vector3.UP*1.69,58.,dt)

func next_ally() -> void:
	for i in 3:
		number=(number+1)%3
		if number not in rescued:break
	enter("reach",false)

func press() -> void:
	if state=="gather":
		enter("finish")
		return
	if airborne_time>=.0 or shock>.0:return
	airborne_time=.0
	hops+=1
	w.impact("march",-16.,1.162)

func alternate() -> void:
	if state=="gather":return
	if state=="reach" and guide_on and rescued.size()<2:next_ally()
	trace_path(mark)
	guide_on=true

func secondary() -> String:
	if state=="gather":return ""
	if state=="reach" and guide_on and rescued.size()<2:return "Change ally"
	return "Follow path"

func in_play() -> bool:return state!="gather"

func verb() -> String:
	if state=="gather":return "Next"
	if airborne_time>=.0 or shock>.0:return ""
	return "Jump now" if close_call else "Leap"

func hint() -> String:
	match state:
		"reach":return "Reach %s. Jump over the ring of dust as it arrives."%CREW[number].capitalize()
		"home":return "Lead %s behind Rama. Jump together."%CREW[number].capitalize()
	return ""

func overlay(g) -> void:
	if state=="gather":return
	var mid:=Vector2(g.size.x*.5,g.size.y*.207)
	for i in team.size():
		g.diamond(mid+Vector2((i-1)*27.,.0),8.,g.MINT if i in rescued else g.GOLD if i==number else g.CREAM)
	if not struck:
		var q:=mid+Vector2(.0,35.)
		g.strip(Rect2(q-Vector2(115.,16.),Vector2(230.,32.)))
		g.draw_rect(Rect2(q+Vector2(-97.,-4.),Vector2(194.*clampf(1.-eta/2.75,.0,1.),8.)),g.MINT if close_call else g.GOLD)
		if close_call:light(g,lead.position+Vector3.UP*2.34,"Jump",19,g.MINT)

func report(data:Dictionary) -> void:
	data.guided=guide_on
	data.rescued=rescued.duplicate()
	data.hops=hops
	data.jumped=success
	data.wave=waves
	data.until_impact=eta
	data.hurt=misses
	data.in_range=close_call
