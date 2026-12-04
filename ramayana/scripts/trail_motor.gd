extends RefCounted

const TURN:=preload("res://scripts/trail_turn.gd")
var velocity:=Vector3.ZERO
var pivot:=""
var angle:=0.
var duration:=0.
var clock:=0.
var start_yaw:=0.
var yaw_rate:=0.
var acceleration:=0.

func steer(hero,wish: Vector3,delta: float) -> Vector3:
	if not pivot.is_empty():
		clock=minf(duration,clock+delta)
		hero.rotation.y=start_yaw+angle*TURN.progress(clock/duration)
		hero.pose_at(pivot,clock)
		if clock>=duration:
			hero.let_go()
			pivot=""
		return Vector3.ZERO
	var heading: float=hero.rotation.y
	var magnitude:=wish.length()
	var turn:=angle_difference(heading,atan2(wish.x,wish.z)) if magnitude>.05 else 0.
	var braking:=magnitude>.15 and absf(turn)>deg_to_rad(77.)
	var was_speed:=velocity.length()
	if braking and was_speed<.51:
		var degrees_i: int=TURN.ANGLES[clampi(roundi((absf(rad_to_deg(turn))-90.)/45.),0,2)]
		angle=deg_to_rad(degrees_i)*signf(turn)
		duration=TURN.seconds(degrees_i)
		start_yaw=heading
		clock=0.
		pivot=TURN.take(degrees_i,turn)
		velocity=Vector3.ZERO
		yaw_rate=0.
		acceleration=0.
		hero.pose_at(pivot,0.)
		return velocity
	var goal:=Vector3.ZERO if braking else wish
	var push:=16.8 if braking else (12.7 if magnitude<.05 else 8.6)
	velocity=velocity.move_toward(goal,delta*push)
	if velocity.length_squared()>.013 and not braking:
		var next:=atan2(velocity.x,velocity.z)
		var travel:=clampf(angle_difference(heading,next),-delta*(5.5+.72*was_speed),delta*(5.5+.72*was_speed))
		hero.rotation.y=heading+travel
		yaw_rate=lerpf(yaw_rate,travel/maxf(.001,delta),1.-exp(-delta*8.))
	else:
		yaw_rate=lerpf(yaw_rate,0.,1.-exp(-delta*9.))
	acceleration=lerpf(acceleration,(velocity.length()-was_speed)/maxf(.001,delta),1.-exp(-delta*7.))
	return velocity

func stop(hero) -> void:
	if not pivot.is_empty(): hero.let_go()
	pivot=""
	velocity=Vector3.ZERO
	yaw_rate=0.
	acceleration=0.
