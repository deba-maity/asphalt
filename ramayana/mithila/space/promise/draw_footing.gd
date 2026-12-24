extends RefCounted

# A shooting stance cannot use the walk loop. Step one foot underneath
# the moving hips while the other stays planted in world space. Reuse
# the actor's knee and ankle solve, before the bow samples either hand.
var active:=false
var anchors:=[Vector3.ZERO,Vector3.ZERO]
var planted:=[Vector3.ZERO,Vector3.ZERO]
var start:=Vector3.ZERO
var side:=-1
var move_time:=.0
var span:=.0
var weight:=.0
var pace:=Vector3.ZERO
var applied:=false
var owner_id:=0
var terrain
var next_foot:=0
var steps:=0
var peak:=.0
var slip:=.0

func clear() -> void:
	active=false
	weight=.0
	pace=Vector3.ZERO
	move_time=.0
	side=-1
	owner_id=0
	terrain=null
	applied=false

func advance(body,wish:Vector3,dt:float,bounds:Rect2,paths=null) -> Vector3:
	if dt<=.0 or body.rolling or body.mobility.airborne:return Vector3.ZERO
	if owner_id!=0 and owner_id!=body.get_instance_id():clear()
	if not active and wish.length_squared()<.0001:return Vector3.ZERO
	if not active:
		body.stop()
		owner_id=body.get_instance_id()
		steps=0
		peak=.0
		slip=.0
		active=true
		next_foot=0 if wish.dot(body.global_basis.x)>.0 else 1
	var old:Vector3=body.position
	var intended:=pace.move_toward(wish,dt*8.77)
	var point:=old+intended*dt
	if paths and point!=old:point=paths.slide(old,point)
	point.x=clampf(point.x,bounds.position.x,bounds.end.x)
	point.z=clampf(point.z,bounds.position.y,bounds.end.y)
	terrain=paths if paths and paths.has_method("rise") else null
	point.y=terrain.rise(point.x) if terrain else old.y
	body.position=point
	pace=(point-old)/dt
	pace.y=.0
	body.velocity=pace
	return point-old

func floor_y(body,pos:Vector3) -> float:
	return terrain.rise(pos.x)+.004 if terrain else body.position.y+.004

func apply(body,dt:float) -> void:
	if not active:return
	if owner_id!=body.get_instance_id() or body.rolling or body.motion!="range/Shoot":
		clear()
		return
	var moving:=pace.length()>.047
	weight=move_toward(weight,1. if moving or side>=0 else .0,dt*6.1)
	if weight<=.001 and not moving:
		clear()
		return
	var feet=body.feet
	var rest:Array[Vector3]=[feet.midpoint(0),feet.midpoint(1)]
	if not applied:
		for i in 2:
			anchors[i]=rest[i]
			anchors[i].y=floor_y(body,rest[i])
			planted[i]=anchors[i]
		applied=true
	# Short, close steps keep the bow arm horizontal. An existing
	# crouch already made its own transfer through the same solver.
	if body.combat.loaded and body.combat.legs.is_empty():
		var sink:=.087*weight
		if terrain:sink+=.052*weight
		body.combat.transfer(body,Vector3.DOWN*sink)
	if side<0 and moving:
		side=next_foot
		start=anchors[side]
		move_time=.0
		span=.244 if body.actor=="rama" else .191
	if side>=0:
		move_time=minf(span,move_time+dt)
		var p:=move_time/span
		var dest:=rest[side]+pace*(span*.72)
		dest.y=floor_y(body,dest)
		var lift:=sin(p*PI)*(.073 if body.actor=="rama" else .086)
		anchors[side]=start.lerp(dest,smoothstep(.0,1.,p))+Vector3.UP*lift
		peak=maxf(peak,lift)
	for i in 2:
		var wanted:Vector3=rest[i].lerp(anchors[i],weight)
		wanted.y=maxf(wanted.y,floor_y(body,wanted))
		feet.translate_sole(i,wanted-feet.midpoint(i))
		if i!=side and weight>.999:
			slip=maxf(slip,feet.midpoint(i).distance_to(planted[i]))
	if side>=0 and move_time>=span:
		planted[side]=anchors[side]
		next_foot=1-side
		side=-1
		steps+=1
