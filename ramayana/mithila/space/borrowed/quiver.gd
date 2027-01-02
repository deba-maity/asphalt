extends RefCounted

# The same draw, loose, bow grip and gravity as the ford. The caller supplies
# target positions and resolves hits against their position on arrival.
const ARROW=preload("res://scripts/arrow.gd")
const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
var w
var bow
var hero
var aim:=Vector2(.5,.5)
var draw:=.0
var lifting:=false
var recoil:=-1.
var start:=Vector3.ZERO
var extra:Node3D
var flights:=[]
var hits:=[]
var target:=Vector3.ZERO
var target_acceleration:=Vector3.ZERO
var contact:=Vector2.ZERO
var near:=false
var focus_mode:=true
var threshold:=.078
var travel_time:=.0
var reach:=.0
var aim_hold:=.0
var draw_time:=.584
var armed:=false
var audible:=true
var fired:=0
var delay:=.39

var stowed:Node3D
var was_visible:=false

func mount(journey,actor,settings) -> void:
	w=journey
	hero=actor
	bow=settings
	extra=w.tasks.stage
	bow.cancel()
	# A line can end after the last pose of a frame. Never expose the
	# previous archer's grip while waiting for this archer's first draw.
	bow.bow.hide()
	bow.yaw=PI
	var slot:=1 if hero==w.view.actors.get("lakshmana") else 0
	if slot<w.props.armoury.carried.size():
		stowed=w.props.armoury.carried[slot]
		was_visible=stowed.visible
		stowed.hide()
	hero.travel_kit.draw_from_bag(true)
	hero.show()
	hero.walk_clearance=null
	armed=true

func cursor(at:Vector3) -> Vector2:
	return w.view.camera.unproject_position(at)/Vector2(w.view.viewport.size)

func pin(p:Vector2) -> void:
	aim=(p/w.size).clamp(Vector2(.026,.096),Vector2(.957,.911))
	focus_mode=false
	aim_hold=.711

func focus() -> void:
	focus_mode=true
	aim_hold=.0

func raise() -> void:
	if not armed or recoil>=.0:return
	if audible:w.director.audio.effect("bow-creak",-18.)
	lifting=true

func lower() -> void:
	lifting=false
	draw=.0
	recoil=-1.
	bow.cancel()

func ready() -> bool:return lifting and draw>=.973 and recoil<.0

func update(dt:float,axis:Vector2,position:Vector3,radius:=.078) -> void:
	if not armed:return
	aim_hold=maxf(.0,aim_hold-dt)
	if recoil>=.0:
		recoil+=dt
		if recoil>=delay:
			recoil=-1.
			draw=.0
	if lifting:draw=minf(1.,draw+dt/draw_time)
	target=position
	if w.view.camera.is_position_behind(position):target=hero.position+Vector3(.0,1.3,-8.)
	contact=cursor(target)
	if CHALLENGE.guided(w):
		aim=contact
	elif axis.length()>.194:
		focus_mode=false
		aim_hold=.373
		aim=(aim+axis*dt*Vector2(.49,.756)).clamp(Vector2(.012,.089),Vector2(.989,.911))
	elif focus_mode:
		aim=aim.move_toward(contact,dt*2.113) if dt>0. else contact
	elif aim_hold<=.0 and ((aim-contact)*w.size).length()<w.size.y*.11:
		aim=aim.move_toward(contact,dt*.404)
	threshold=radius*clampf(w.director.profile.aim_assist,.54,1.639)*CHALLENGE.target(w)
	near=((aim-contact)*w.size).length()<w.size.y*threshold
	bow.marks.assign([target])
	bow.aim=aim
	bow.shoulder=w.view.camera.position
	bow.pull=draw
	bow.release_time=recoil
	bow.pose(dt,delay)
	bow.bow.show()
	reach=hero.position.distance_to(target)
	if not lifting and recoil<.0:focus_mode=true

func loose(id:int,velocity:=Vector3.ZERO,adjust:=Vector3.ZERO,trajectory:=Callable()) -> bool:
	if not ready():return false
	bow.aim=aim
	bow.release_time=.0
	bow.pull=1.
	bow.pose(.0)
	start=bow.bow.to_global(bow.bow.nock)
	bow.origin=start
	var dest:Vector3=target if near else bow.aim_on_plane(target.z)
	if near:
		dest+=adjust
		if trajectory.is_valid():
			# Some projectiles launch during our arrow's flight. Predict once,
			# using the same path and clock as the incoming projectile.
			var lo:=.0
			var hi:=1.65
			for i in 13:
				var seconds:=(lo+hi)*.5
				if bow.solve(trajectory.call(seconds))>seconds:lo=seconds
				else:hi=seconds
			dest=trajectory.call(hi)
		elif target_acceleration.is_zero_approx():
			var predicted:=dest
			for i in 3:predicted=dest+velocity*minf(.92,start.distance_to(predicted)/bow.SPEED)
			dest=predicted
		else:
			# Intercept a falling boulder at the time both projectiles reach
			# the same point. A constant-velocity lead misses fast throws.
			var low:=.0
			var high:=1.65
			for i in 13:
				var t:=(low+high)*.5
				var future:=dest+velocity*t+target_acceleration*(.5*t*t)
				if bow.solve(future)>t:low=t
				else:high=t
			dest+=velocity*high+target_acceleration*(.5*high*high)
	travel_time=bow.solve(dest)
	var shaft=ARROW.new()
	extra.add_child(shaft)
	shaft.get_child(0).material_override=w.props.shafts
	shaft.align_from(start,bow.velocity)
	flights.append({"t":.0,"span":travel_time,"object":shaft,"v":bow.velocity,"from":start,"to":dest,"near":near,"id":id})
	recoil=.0
	lifting=false
	fired+=1
	w.director.audio.effect("loose",-9.)
	return true

func step(dt:float) -> void:
	hits.clear()
	for i in range(flights.size()-1,-1,-1):
		var flight:Dictionary=flights[i]
		var previous:=float(flight.t)
		var t:float=minf(float(flight.span),previous+dt)
		var origin:Vector3=flight.from
		var v:Vector3=flight.v
		var tangent:Vector3=(v+bow.GRAVITY*t).normalized()
		var pos:Vector3=origin+v*t+bow.GRAVITY*t*t*.5
		flight.object.align_from(pos-tangent*ARROW.LENGTH,tangent)
		flight.t=t
		if t>=flight.span:
			flight.overshoot=dt-(t-previous)
			hits.append(flight)
			flight.object.queue_free()
			flights.remove_at(i)

func reticle(g,show_target:=true,clear:=true) -> void:
	if not armed or recoil>=.0:return
	var p:Vector2=aim*g.size
	var spot:Vector2=contact*g.size
	var radius:float=g.size.y*lerpf(.061,.028,draw)
	var colour:Color=g.GOLD if ready() and near and clear else g.CREAM
	if not clear:colour=Color("eb9b78")
	g.draw_arc(p,radius,.0,TAU,36,Color("10120fca"),6.,true)
	g.draw_arc(p,radius,.0,TAU,36,colour,2.,true)
	if show_target:g.diamond(spot,8.,colour)
	if lifting:
		g.draw_arc(p,radius+8.,-PI*.5,TAU*draw-PI*.5,39,g.GOLD,3.,true)
	if ready() and near and clear:g.draw_circle(p,4.,g.GOLD)

func clear() -> void:
	if not armed:return
	armed=false
	bow.bow.hide()
	lower()
	hero.travel_kit.draw_from_bag(false)
	if is_instance_valid(stowed):stowed.visible=was_visible
	stowed=null
