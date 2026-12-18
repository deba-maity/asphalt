extends RefCounted
# Work continues until a visitor actually approaches. Acknowledge him
# once and go back to the task if he lingers. These clips never advance
# dialogue or take input away from the player.
const WORK:={
	"malini":[["promise/Reed",3.66],["promise/RestPiper",2.73],["promise/Listen",3.7],["promise/RestPiper",3.63]],
	"janaka":[["promise/WitnessElder",5.2],["chapter/RestJanaka",2.91],["promise/Blessing",6.],["chapter/RestJanaka",4.42]],
	"dasharatha":[["promise/GatherHands",3.48],["promise/RestElder",3.36],["promise/Indicate",4.7],["promise/WitnessElder",4.11]],
	"vishvamitra":[["promise/River",4.35],["chapter/RestVishvamitra",4.81],["promise/Answer",4.95],["chapter/RestVishvamitra",3.89]]
}
const ANSWER:={
	"malini":"promise/Call","janaka":"chapter/Welcome",
	"dasharatha":"promise/Father","vishvamitra":"promise/Indicate"
}
const MOOD:={"malini":"warm","janaka":"warm","dasharatha":"tender","vishvamitra":"resolve"}
var elapsed:=.0
var mark:=Vector3.ZERO
var relocate:=Vector3.INF
var home_yaw:=.0
var near:=false
var response:=10.
var visits:=0
var job:=0
var surprised:=false

func arrive(actor,at:Vector3,face:float,late:=false) -> void:
	mark=at
	home_yaw=face
	actor.stop()
	actor.travelling=false
	actor.position=at
	actor.rotation.y=face
	elapsed=.27
	near=false
	response=10.
	relocate=Vector3.INF
	job=2 if late else 0

func work(actor,hero,dt:float,clock:float,camera:Camera3D) -> void:
	var id:String=actor.actor
	var distance:float=actor.position.distance_to(hero.position)
	# Keep Malini at the first street corner through the goodbye. Move
	# her to the later palace entrance only once the old corner is out of
	# sight. A checkpoint always starts directly at the new destination.
	if relocate.is_finite():
		var hidden:=not camera.is_position_in_frustum(actor.position+Vector3.UP)
		if (distance>11. and hidden) or distance>37.:
			arrive(actor,relocate,.61,true)
			distance=actor.position.distance_to(hero.position)
	var gap:Vector3=hero.position-actor.position
	if not near and distance<5.26:
		near=true
		visits+=1
		surprised=hero.rolling or hero.velocity.length()>4.06 or visits%4==0
		response=.0
	elif near and distance>7.2:
		near=false
	var schedule:Array=WORK[id]
	var current:Array=schedule[job]
	response+=dt
	var yaw:=home_yaw+(.45 if job==2 else -.36)
	var interest:=mark+Vector3(1.8*sin(yaw),1.43,1.8*cos(yaw))
	var mood:String=MOOD[id]
	var clip:String=current[0]
	var t:=elapsed
	var meeting:=near and response<3.86
	if meeting:
		yaw=atan2(gap.x,gap.z)
		interest=hero.eye_position()
		if surprised and response<.83:
			clip="promise/HearCall"
			mood="alarm"
		else:
			clip=ANSWER[id]
		t=maxf(.0,response-(.8 if surprised and response>=.83 else .0))
	else:
		elapsed+=dt
		if elapsed>=float(current[1]):
			elapsed-=float(current[1])
			job=(job+1)%schedule.size()
		if clip=="promise/GatherHands":interest=actor.to_global(Vector3(.0,1.11,.51))
		if clip=="promise/River":interest=actor.to_global(Vector3(-1.1,.3,2.6))
		if near:
			yaw=lerp_angle(yaw,atan2(gap.x,gap.z),.32)
			if sin(clock*1.14)>.81:interest=hero.eye_position()
	var travel:Vector3=mark-actor.position
	var passing:=relocate.is_finite() and distance>2.45
	if passing:
		# Walk to the verge while the brothers set out for the palace.
		travel+=Vector3(-.31,0.,-1.21)
	if travel.length()>.18 and not meeting and actor.pivot_span<=.0:
		actor.walk(travel.normalized()*minf(1.18,travel.length()*2.4),dt,actor.walk_clearance.LIMITS,clock)
		return
	if actor.pivot_span>.0 or actor.travelling:
		actor.walk(Vector3.ZERO,dt,actor.walk_clearance.LIMITS,clock)
		return
	actor.rotation.y=rotate_toward(actor.rotation.y,yaw,dt*(2.82 if meeting else .79))
	actor.acting(clip,dt,t,clock,{},.0,mood,interest)
