extends RefCounted

# The low stance, capsule and camera share a single height curve. An
# obstacle can veto standing even after the player has released C.
const RISE:=.462
const GRAVITY:=11.38
const PREPARE:=.127
const LAND:=.181
var crouched:=false
var low:=.0
var airborne:=false
var start:=Vector3.ZERO
var travel:=Vector3.ZERO
var delay:=.0
var spring:=.0
var span:=.0
var age:=.0
var foot:=1
var vault:=false
var planted:=false
var land_sound:=false

func reset() -> void:
	crouched=false
	low=.0
	airborne=false
	age=.0
	planted=false
	land_sound=false

func capsule() -> float:
	return 1.829-RISE*low

func toggle(body) -> bool:
	if body.rolling or airborne or body.cautious:return false
	var map=body.walk_clearance
	if crouched and map and map.has_method("overhead") and map.overhead(Vector2(body.position.x,body.position.z)):
		return false
	crouched=not crouched
	return true

func lower(body,dt:float) -> void:
	low=move_toward(low,1. if crouched else .0,dt*(4.32 if crouched else 3.21))
	var map=body.walk_clearance
	if map and map.has_method("set_capsule"):map.set_capsule(capsule())

func permitted(body,p:Vector2,limits:Rect2,clearance:float,landing:bool) -> bool:
	if not limits.has_point(p):return false
	var map=body.walk_clearance
	if map==null:return true
	if map.area=="ford" and p.x>25.8 and p.y<40.89 and p.y>23.29:return false
	if map.has_method("air_step"):return map.air_step(p,clearance,landing)
	return map.can_stand(p)

func start_jump(body,axis:Vector3,bounds:Rect2,clock:float) -> bool:
	if body.rolling or airborne or body.cautious or crouched or low>.04 or clock<body.roll_until:return false
	if not body.player.has_animation("agile/Sprint"):return false
	var along:Vector3=axis.normalized() if axis.length()>.11 else body.global_basis.z.normalized()
	along.y=.0
	var point:=Vector2(body.position.x,body.position.z)
	var step:=Vector2(along.x,along.z).normalized()
	var map=body.walk_clearance
	var crossing:=.0
	if map and map.has_method("log_crossing"):crossing=map.log_crossing(point,step)
	vault=crossing>.0
	var length:=clampf(crossing+1.13,2.07,3.15) if vault else (2.35 if body.running else 1.64)
	spring=sqrt(2.*GRAVITY*(.774 if vault else .409))
	span=2.*spring/GRAVITY
	delay=.24*(1.-smoothstep(.51,1.26,crossing)) if vault else .0
	var count:=ceili(length/.055)
	for i in range(1,count+1):
		var u:=i/float(count)
		var p:=point+step*drive(u)*length
		var height:=spring*span*u*(1.-u)
		if not permitted(body,p,bounds,height,i==count):return false
	# Take off from the foot already planted. Leave the bow in the hand.
	foot=0 if body.feet.midpoint(0).y<=body.feet.midpoint(1).y else 1
	body.stop()
	body.roll_until=clock+PREPARE+span+LAND+.085
	body.rotation.y=atan2(step.x,step.y)
	start=body.position
	travel=Vector3(step.x,.0,step.y)*length
	age=.0
	airborne=true
	planted=false
	land_sound=false
	return true

func drive(t:float) -> float:
	if delay<.001:return t
	return smoothstep(delay,1.,t)

func stride() -> float:
	return clampf((age-PREPARE)/span,.0,1.)

func compression() -> float:
	if age<=PREPARE:return sin(PI*age/PREPARE)*.154
	return sin(PI*clampf((age-PREPARE-span)/LAND,.0,1.))*.187

func advance(body,dt:float,clock:float) -> void:
	age+=dt
	var u:=stride()
	var height:=spring*span*u*(1.-u)
	body.position=start+travel*drive(u)+Vector3.UP*height
	var phase:=fposmod(.213+.5*foot+.23*u,.999)
	if u>=1. and not planted:
		planted=true
		land_sound=true
	if age<PREPARE+delay*span*.55:
		body.pose(body.rest_clip,.35+age,.088)
	else:
		body.pose("agile/Sprint",phase*body.player.get_animation("agile/Sprint").length,.116)
	body.finish_pose(dt,clock,{},.0,"resolve",Vector3.INF)
	if age>=PREPARE+span+LAND:
		airborne=false
		body.position=start+travel
		body.feet.reset()
