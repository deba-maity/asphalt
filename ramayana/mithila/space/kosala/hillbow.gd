extends "res://mithila/space/promise/archery.gd"

# The same physical nock, fingers and ballistic draw as the city range.
# Here cover moves during flight, so a screen-space hit is insufficient.
var reply=preload("res://mithila/space/kosala/return_fire.gd").new()
var owner_ref:WeakRef
var episode:
	get:return owner_ref.get_ref()
var blocked:=0
var flight_age:=.0
var crossing_now:=0
var withheld:=0
const CART:=AABB(Vector3(-.989,.0,-.671),Vector3(1.978,3.181,1.342))

func driver(j:int) -> AABB:
	var feet:=Vector3(-2.541 if j==0 else .873,.0,-.527)
	return AABB(feet,Vector3(1.668,1.874,1.054))

func live(j:int,begin:float,end:float) -> bool:
	return end>=j*2.76 and begin<10.37+j*2.76

# Anticipate the position of the family at the time of the crossing.
# Match the ballistic shot, including time still needed to finish the draw.
func predict_crossing() -> int:
	var nock:Vector3=bow.to_global(bow.nock)
	var span:=aim_on_plane(marks[closest()].z)-nock
	var b:=SPEED*SPEED+span.dot(GRAVITY)
	var seconds:=sqrt(2.*span.length_squared()/(b+sqrt(maxf(.0,b*b-GRAVITY.length_squared()*span.length_squared()))))
	var speed:=span/seconds-GRAVITY*(.5*seconds)
	var release:float=episode.age+DRAW_TIME*(1.-pull)
	var blocked_by:=0
	for j in episode.carts.size():
		var z:float=episode.cart_pos(j,release).z-nock.z
		var u:float=(z+.739)/minf(-.1,speed.z)
		var v:float=(z-.739)/minf(-.1,speed.z)
		if not live(j,release+u,release+v):continue
		var a:Vector3=nock+speed*u+GRAVITY*(.5*u*u)-episode.cart_pos(j,release+u)
		var c:Vector3=nock+speed*v+GRAVITY*(.5*v*v)-episode.cart_pos(j,release+v)
		if driver(j).grow(.046).intersects_segment(a,c)!=null:return 2
		if CART.intersects_segment(a,c)!=null:blocked_by=1
	return blocked_by

func start(activity) -> void:
	owner_ref=weakref(activity)
	w=activity.w
	hero=w.hero
	bow=w.archery.bow
	shaft_ink=w.props.shafts
	hero.travel_kit.draw_from_bag(true)
	hero.blending.restore()
	hero.rotation.y=PI
	w.view.has_shown=false
	bow.show()
	shoulder=hero.position+Vector3(1.538,1.693,2.512)
	for i in episode.archers.size():
		marks.append(episode.arm(i))
		hit.append(i in w.chosen.get("watch",{}).get("broken",[]))
	hits=hit.count(true)
	cancel()
	frame(.0)

func frame(dt:float) -> void:
	# Leave room for the drawing elbow to pass the leftmost bow mark.
	var centre:Vector3=episode.ORIGIN+Vector3(-.75,1.241,episode.HILL.z-17.17)
	w.view.frame(shoulder,centre,34.52,dt,true,false)
	for i in marks.size():marks[i]=episode.arm(i)
	pose(dt)

func finish() -> void:
	hero.mobility.reset()
	hero.mobility.lower(hero,.0)
	episode.volley.hide()
	cancel()
	bow.hide()
	hero.travel_kit.draw_from_bag(false)
	hero.stop()
	for arrow in lodged:
		if is_instance_valid(arrow):arrow.queue_free()
	lodged.clear()
	if is_instance_valid(flight):flight.queue_free()
	flight=null

func cancel_zone(size:Vector2) -> Rect2:
	return Rect2(23. if w.director.profile.left_handed else size.x-264.,size.y-116.,241.,91.)

func press(down:bool) -> void:
	if reply.ready() and hits<hit.size():super.press(down)

func handle(event:InputEvent) -> void:
	if event is InputEventKey and event.keycode in [KEY_C,KEY_R]:
		if event.pressed and not event.echo:reply.take_cover(self)
		return
	if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_LEFT_SHOULDER:
		if event.pressed:reply.take_cover(self)
		return
	if event is InputEventKey and event.keycode in [KEY_F,KEY_V,KEY_ESCAPE]:
		if event.pressed:cancel()
		return
	if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y]:
		if event.pressed:cancel()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		if event.pressed:cancel()
		return
	if event is InputEventScreenTouch and holding:
		if (event.pressed or event.index==finger) and cancel_zone(w.size).has_point(event.position):
			cancel()
			return
	super.handle(event)

func crossing(from:Vector3,to:Vector3,u:float,v:float) -> bool:
	# Put the shaft in cart-local space at each end of the interval.
	# This catches a wheel entering the line at 20 Hz as well as 60.
	for j in episode.carts.size():
		if not live(j,u,v):continue
		var a:Vector3=from-episode.cart_pos(j,u)
		var b:Vector3=to-episode.cart_pos(j,v)
		var contact=CART.intersects_segment(a,b)
		if contact==null:
			if driver(j).intersects_segment(a,b)==null:continue
			# A low-rate step can straddle a corner of the protected area.
			# Never leave a shaft attached to a person.
			flight.queue_free()
			flight=null
			feedback="Wait until the family is clear."
			show_for=1.65
			blocked+=1
			return true
		var local:Vector3=contact
		flight.align_from(episode.cart_pos(j,v)+local-velocity.normalized()*ARROW.LENGTH,velocity.normalized())
		flight.reparent(episode.carts[j])
		lodged.append(flight)
		flight=null
		blocked+=1
		feedback="Cart in the way. Wait for clear ground."
		show_for=1.97
		w.foley.play("timber",-11.)
		return true
	return false

func land() -> void:
	if struck>=0 and not hit[struck]:
		hit[struck]=true
		hits+=1
		episode.retreat(struck)
		feedback="The archer falls back."
		w.director.audio.effect("promise-peg",-10.)
	else:
		feedback="Lead the bow arm. Wait for a clear line."
		w.foley.play("leaves",-18.)
	show_for=1.33
	flight.queue_free()
	flight=null

func step(dt:float,raw:Vector2) -> bool:
	show_for-=dt
	reply.tick(self,dt)
	if not pending and raw.length()>.075:
		point(aim*w.size+raw*dt*(247. if holding else 489.))
	if holding or pending or release_time>=.0 or raw.length()>.075:w.director.played_seconds+=dt
	if release_time>=.0:
		release_time+=dt
		if release_time>.541 and not flight:
			release_time=-1.
			pull=.0
	elif holding or pending:pull=minf(1.,pull+dt/DRAW_TIME)
	frame(dt)
	crossing_now=predict_crossing() if pending or holding else 0
	if pending and pull>=1.:
		if crossing_now==2:
			withheld+=1
			cancel()
			feedback="Rama holds his shot. Wait until the family is clear."
			show_for=1.697
			return false
		loose_arrow()
		flight_age=episode.age
	if flight:
		var from:=position_at(travel)
		var u:=travel
		travel=minf(duration,travel+dt)
		var tangent:=(velocity+GRAVITY*travel).normalized()
		var to:=position_at(travel)
		flight.align_from(to-tangent*ARROW.LENGTH,tangent)
		if not crossing(from,to,flight_age+u,flight_age+travel) and travel>=duration:land()
	if lodged.size()>8:lodged.pop_front().queue_free()
	return hits==hit.size() and show_for<=.0 and not reply.released

func sights(ui) -> void:
	for i in hit.size():
		if hit[i]:continue
		var p:=projected(i)*Vector2(ui.size)
		var close:=aim.distance_to(projected(i))<.039
		var tint:Color=ui.MINT if close else ui.GOLD
		ui.draw_arc(p,19.,-.31,PI+.31,21,tint,2.1,true)
		ui.draw_line(p+Vector2(.0,21.),p+Vector2(.0,31.),tint,2.)
	var here:=aim*Vector2(ui.size)
	ui.draw_circle(here,4.,Color("16110e"))
	ui.draw_circle(here,2.5,Color("fffdde"))
	ui.draw_arc(here,16.,.0,TAU,33,Color("2a130d"),3.,true)
	ui.draw_arc(here,16.,-PI*.5,-PI*.5+maxf(.005,pull*TAU),33,ui.MINT,3.,true)
	if crossing_now>0:
		var danger:=Color("ffb95e") if crossing_now==1 else Color("ff6e46")
		if w.director.profile.contrast:danger=Color("ffce1a")
		ui.draw_line(here-Vector2(12.,12.),here+Vector2(12.,12.),danger,4.,true)
		ui.draw_line(here-Vector2(-12.,12.),here+Vector2(-12.,12.),danger,4.,true)
	reply.draw(ui,self)
	if w.touch and holding:
		var zone:=cancel_zone(ui.size)
		ui.strip(zone)
		ui.text_ink("Slide to cancel",zone.get_center()+Vector2.DOWN*9.,21,ui.CREAM,214.,true)
	elif show_for>.0:ui.bottom(feedback)
	elif shots==0:
		if w.director.profile.tap_draw:ui.bottom("Tap once to draw. Tap again to release.")
		else:ui.bottom("Drag to draw. Lift to loose." if w.touch else "Drag to draw. Release to shoot. Right click cancels.")
