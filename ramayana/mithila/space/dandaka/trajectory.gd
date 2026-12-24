extends RefCounted

# Observe the aim point during the draw. A successful sight sets one
# intercept at release. Changes of course after release can still evade it.
const SPEED:=41.
const STEP:=1./120.
var last:=Vector3.ZERO
var part:=Vector3.ZERO
var sight:=Vector3.ZERO
var rate:=Vector3.ZERO
var destination:=Vector3.ZERO
var slot:=-1
var landed:=false
var stopped:=false
var clearance:=INF
var radius:=.0
var elapsed:=.0

func observe(a,dt:float) -> void:
	if dt<=.0 or slot!=a.count:
		rate=Vector3.ZERO
	else:
		var per_second:Vector3=(a.focus-sight)/dt
		if per_second.length()>21.:rate=Vector3.ZERO
		else:rate=rate.lerp(per_second,1.-exp(-dt*43.))
	slot=a.count
	sight=a.focus

func span(a) -> float:
	if a.enemy.rider:return .572 if a.enemy.rider.current in ["pin","axle","rim"] else .748
	match a.mode:
		"triple":return .136 if a.count<3 else .263
		"mace":return .182 if a.count<2 else .324
		"spear":return .283
		"rescue":return .428
		"antlers":return .427
		"tree":return .472
		"vines":return .174
		"last":return .311
		"commanders":return .384
	return .486

func lead(a,seconds:float) -> Vector3:
	if a.enemy.rider:return part+a.enemy.rider.lead*seconds
	if a.mode=="mace" or a.mode=="triple" and a.count<3:return a.duel.intercept(a,seconds)
	if a.mode=="last":return part+rate*seconds*.173
	if a.mode=="antlers" and a.count==2:return part
	return part+rate*seconds

func start(a) -> void:
	if a.enemy.rider:a.enemy.rider.shot_lock=true
	last=a.flight_from
	part=a.focus
	landed=false
	stopped=false
	clearance=INF
	radius=span(a)
	elapsed=.0
	var estimate:=maxf(.081,last.distance_to(a.flight_end)/SPEED)
	if a.hits:
		if a.mode=="last":estimate=.691
		for i in 5:
			a.flight_end=lead(a,estimate)
			if a.mode=="last":break
			estimate=maxf(.081,last.distance_to(a.flight_end)/SPEED)
	destination=a.flight_end
	a.flight_time=estimate

func position(a,u:float) -> Vector3:
	return a.flight_from.lerp(destination,u)+Vector3.UP*(4.905*a.flight_time*a.flight_time*u*(1.-u))

# A substep tests the arrow point against the moving target and the
# obstruction in the same world interval. The first contact takes priority.
func section(a,point:Vector3,target:Vector3) -> Vector3:
	var ride=a.enemy.rider
	var delta:=point-last
	var hit:Vector3=Vector3.INF
	var wood:Vector3=Vector3.INF
	if ride and ride.wreck:wood=ride.wreck.contact(last,point)
	if a.hits:
		var relative:Vector3=last-part
		var travel:Vector3=delta-(target-part)
		var along:=clampf(-relative.dot(travel)/maxf(.000001,travel.length_squared()),.0,1.)
		var gap:=(relative+travel*along).length()
		clearance=minf(clearance,gap)
		if gap<radius:hit=last+delta*along
	if wood.is_finite() and last.distance_squared_to(wood)<last.distance_squared_to(hit):
		ride.wreck.blocked+=1
		a.w.foley.play("timber",-10.)
		stopped=true
		a.hits=false
		return wood
	if hit.is_finite():
		landed=true
		return hit
	part=target
	last=point
	return point

func advance(a,dt:float) -> Vector3:
	var from:=elapsed
	var start:=part
	var end:=minf(a.flight_time,from+dt)
	var point:=last
	# The third animal turns away at the sound of the bow. Preserve the
	# release line, then let this arrow continue into the earth behind it.
	if a.mode=="antlers" and a.count==2:
		elapsed=end
		landed=a.hits and end>=a.flight_time
		return position(a,end/a.flight_time)
	while elapsed<end:
		elapsed=minf(end,elapsed+STEP)
		point=position(a,elapsed/a.flight_time)
		var weight:float=(elapsed-from)/dt
		var target:=start.lerp(a.focus,weight)
		point=section(a,point,target)
		if stopped or landed:break
	return point
