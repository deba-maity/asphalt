extends RefCounted

# One attack breaks off from the airborne host. The thrower commits to
# the archer's lane while he raises the spear. His target never tracks a roll.
const GRIP:=Vector3(-.383,1.228,.316)
const HEIGHT:=3.97
var rank:=4
var origin:=Vector3.ZERO
var aim:=Vector3.ZERO
var floor_at:=Vector3.ZERO
var start:=Vector3.ZERO
var fall:=Vector3.ZERO
var velocity:=Vector3.ZERO
var release:=-1.
var finish:=-1.
var impact:=-1.
var broken:=false
var right:=false
var tip:=1.12

func reset() -> void:
	release=-1.
	finish=-1.
	impact=-1.
	broken=false

func lock(w) -> void:
	reset()
	right=w.hero.position.x>=.0
	rank=5 if right else 4
	var side:=1. if right else -1.
	origin=Vector3(5.41*side,HEIGHT,50.83)
	aim=w.hero.position+Vector3.UP*.961
	start=origin+GRIP-Vector3.UP*1.26
	var bounds:AABB=w.court.ranks.hand.mesh.get_aabb()
	tip=maxf(.3,bounds.end.y)

func throw_from_hand(w) -> void:
	release=w.clock
	var held:Transform3D=w.court.ranks.grips[rank]
	if held.origin.distance_to(origin)<2.:start=held.origin

func at(t:float) -> Vector3:
	return start.lerp(aim,t)+Vector3.UP*3.26*t*(1.-t)

func flying(w) -> bool:
	return w.leg==1 and w.wave==1 and w.phase in ["signal","attack"]

func clear_of(w) -> bool:
	var p:Vector3=w.hero.position
	var dx:=Vector2(p.x-aim.x,p.z-aim.z)
	# A low roll lets the point pass overhead. The roll's first and
	# last frames have the same vulnerability as a normal sidestep.
	var low:bool=w.hero.rolling and not w.hero.short_step and w.hero.roll_age>.146 and w.hero.roll_age<.568
	return dx.length()>.624 or low

func drop(w,deflected:bool) -> void:
	broken=deflected
	finish=w.clock
	fall=w.shot.seen
	velocity=(at(1.)-at(.99))/(.01*w.shot.span)
	if broken:
		velocity=Vector3(3.27 if right else -3.27,.74,1.8)
	else:
		# Extend the incoming tangent past the archer to plant the
		# recovered point on the ramp, even when it crosses a slope.
		var dt:=.0
		for i in 24:
			dt+=.026
			floor_at=fall+velocity*dt+Vector3.DOWN*4.905*dt*dt
			if floor_at.y<=w.field.rise(floor_at.x):break
		floor_at.y=w.field.rise(floor_at.x)-.017
		impact=dt

func direct(w,p:Vector3,lean:float) -> Vector3:
	var weight:=.0
	if flying(w):
		weight=smoothstep(.0,.61,w.age) if w.phase=="signal" else 1.
	elif finish>.0:weight=1.-smoothstep(.0,.95,w.clock-finish)
	return p.lerp(origin+Vector3.UP*(.153*lean),weight)

func frame(w,ranks) -> void:
	if release<.0:return
	var p:Vector3
	var direction:Vector3
	var spin:=.0
	if finish<.0:
		var t:float=w.shot.time/w.shot.span
		p=at(t)
		direction=(at(t+.014)-p).normalized()
		p-=direction*tip*smoothstep(.0,.23,t)
	elif broken:
		var dt:float=w.clock-finish
		p=fall+velocity*dt+Vector3.DOWN*4.905*dt*dt
		direction=velocity.normalized().rotated(Vector3.RIGHT,dt*11.)
		spin=dt*7.
		if p.y<w.field.rise(p.x):p.y=-13.
	else:
		var dt:float=minf(impact,w.clock-finish)
		var point:=fall+velocity*dt+Vector3.DOWN*4.905*dt*dt
		if dt>=impact:point=floor_at
		direction=(velocity+Vector3.DOWN*9.81*dt).normalized()
		p=point-direction*tip
	var basis:=Basis(Quaternion(Vector3.UP,direction))*Basis(Vector3.UP,spin)
	ranks.hand.set_instance_transform(rank,Transform3D(basis,p))
