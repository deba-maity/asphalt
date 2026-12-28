extends RefCounted

# Local time is owned by the current pass. The archer commits at loose.
# Neither the arrow nor a diving attacker homes toward a moving target.
const FIRE:=Vector3(.0,.78,62.34)
const WIND_GATE:=Vector3(.0,3.57,49.11)
const GRAVITY:=Vector3(0.,-9.81,.0)
const LEFT:=-1
const RIGHT:=1
const HIT:=["","broken","cast_out","burned","scattered"]
const RADIUS:=[.0,.48,.81,.73,1.04]
var w
var side:=LEFT
var time:=.0
var span:=.0
var speed:=.0
var origin:=Vector3.ZERO
var target:=Vector3.ZERO
var elapsed:=-1.
var duration:=.0
var strike:=false
var from_high:=false
var loose_time:=.0
var landing:=Vector3.ZERO
var seen:=Vector3.ZERO
var stone_from:=Vector3.ZERO

func reset(walk) -> void:
	w=walk
	time=.0
	elapsed=-1.
	strike=false
	w.flight.clear()

func prepare(direction:int) -> void:
	reset(w)
	side=direction
	var help:float=w.reaction_scale()
	span=[1.,2.26,3.35,4.36,4.72][w.leg]*help
	if w.leg==1 and w.wave==1:
		span=1.61*help
		w.lance.lock(w)
	elif w.leg==1 and w.wave>1:span*=.813
	speed=39. if w.leg==1 else 34.
	stone_from=Vector3(7.85*side,3.6,45.7)
	seen=at(.0)

func carry(fist:Vector3) -> void:
	# Freeze this exact pre-release position when the warning ends. The
	# follow-through should never curve a stone already in the air.
	stone_from=fist+Vector3(.0,.103,.115)
	seen=stone_from

func at(seconds:float) -> Vector3:
	var t:=clampf(seconds/span,.0,1.)
	match w.leg:
		1:
			if w.wave==1:return w.lance.at(t)
			# A thrown stone, seen against the sky before it drops to the fire.
			return stone_from.lerp(FIRE,t)+Vector3.UP*(10.08*t*(1.-t))
		2:
			# Maricha banks over the tree line and accelerates into the dive.
			return Vector3(side*(1.-t)*(6.72-7.41*t),lerpf(4.79,.89,t*t)+.79*sin(t*PI),lerpf(43.5,61.93,pow(t,1.36)))
		3:
			# Subahu crosses the smoke then descends on the altar. The
			# Agneya shot must be sent ahead while he is crossing.
			if t<.76:
				var glide:=t/.76
				return Vector3(side*lerpf(7.82,-7.82,glide),3.68-.72*sin(PI*glide),46.17+6.31*glide)
			var p:=(t-.76)/.24
			return Vector3(-side*7.82*(1.-p),lerpf(3.68,.96,p*p),lerpf(52.48,61.53,p))
		4:
			return WIND_GATE+Vector3(side*4.28,.47*sin(t*TAU),1.63*t)
	return FIRE

func opened(t:float) -> bool:
	match w.leg:
		1:return true
		2:return t>=.23 and t<=.91
		3:return t>=.13 and t<=.76
		4:return t>=.12 and t<=.98
	return false

func visible_at(seconds:float) -> bool:
	if w.leg!=3:return true
	var p:=at(seconds)
	return w.hero.position.y>.67 or absf(p.x)>2.13 or seconds/span>.76

func high() -> bool:
	return w.hero.position.y>.67

func gate(which:int) -> Vector3:
	return Vector3(4.28*which,seen.y,seen.z)

func station() -> Vector3:
	if w.leg==4:return WIND_GATE if w.lane==0 else gate(w.lane)
	return seen

# Intercept the committed path at flight speed. The chosen gravity arc
# and time to contact are fixed before advancing either body again.
func prediction(start:Vector3) -> Vector3:
	var dt:=.0
	for i in 7:
		var delta:=at(time+dt)-start-GRAVITY*(dt*dt*.5)
		dt=delta.length()/speed
	return at(time+dt)

func flight_time(start:Vector3,mark:Vector3) -> float:
	var duration_s:=maxf(.085,start.distance_to(mark)/speed)
	for i in 3:
		duration_s=maxf(.085,(mark-start-GRAVITY*(duration_s*duration_s*.5)).length()/speed)
	return duration_s

# The ring describes the time of impact, not the instant of release.
# The first edge of the collision sphere arrives a little before the
# centre. Leave a small margin for that and the next frame of input.
func timing(start:Vector3) -> int:
	var arrival:=time+flight_time(start,prediction(start))
	if arrival>span-.045:return 1
	if w.leg==1:return 0
	var early:=opened((arrival-.065)/span)
	var late:=opened((arrival+.045)/span)
	if early and late:return 0
	return -1 if arrival<span*.5 else 1

func release(start:Vector3,mark:Vector3,strong:bool) -> void:
	origin=start
	target=mark
	duration=flight_time(start,mark)
	elapsed=.0
	loose_time=time
	from_high=high()
	strike=strong
	w.flight.arrow.show()
	w.flight.nocked_at=w.clock
	w.fx("loose",-6.,1.06 if w.leg==1 else .86)
	w.counters.shots+=1
	put_arrow()

func position(t:float) -> Vector3:
	return origin.lerp(target,t/duration)+GRAVITY*(.5*t*(t-duration))

func put_arrow() -> void:
	var p:=position(elapsed)
	w.flight.arrow.align_from(p,(position(elapsed+.002)-p).normalized())

func end_shot() -> void:
	elapsed=-1.
	w.flight.arrow.hide()

func changed() -> String:
	var t:=time/span
	if w.leg==1 and w.wave==1:return "deflected" if strike else "weak"
	if w.leg>1 and not strike:return "weak"
	if not w.CHALLENGE.guided(w) and not opened(t):return "early" if t<.5 else "late"
	return HIT[w.leg]

func update(dt:float) -> String:
	var step:=minf(dt,maxf(.0,span-time))
	var old:=seen
	time+=step
	seen=at(time)
	if elapsed>=.0:
		# Continuous test in relative coordinates. A missile passing through
		# the stone between two frames still counts exactly once.
		var before:=position(elapsed)-old
		elapsed+=step
		put_arrow()
		var after:=position(elapsed)-seen
		var v:=after-before
		var u:=clampf(-before.dot(v)/maxf(.000001,v.length_squared()),.0,1.)
		if (before+v*u).length()<=RADIUS[w.leg]*sqrt(w.CHALLENGE.target(w)):
			landing=old.lerp(seen,u)
			end_shot()
			return changed()
		if elapsed>=duration+.11:
			landing=position(elapsed)
			end_shot()
			if time<span:return "miss"
	if time>=span:
		end_shot()
		if w.leg==1 and w.wave==1 and w.lance.clear_of(w):return "passed"
		return "breach"
	return ""
