extends "res://mithila/space/promise/archery.gd"
# The forest uses the same drawing hand, release and arrow as the range.
# Aiming is free. A shot is tested against the moving torso in world space
# during flight, never against a screen-space marker.
const START:=Vector3(-35.,.0,27.)
const START_AIM:=Vector2(.51,.496)
var wood
var buck:=false
var range_min:=Vector2(-41.67,14.81)
var range_max:=Vector2(-26.81,28.)
var weapon:=0
var stag
var state:="trail"
var age:=.0
var ready:=false
var stand:=0
var running:=.0
var approach:=.0
var scare:=.0
var distance:=.0
var unseen:=.0
var nearest_approach:=INF
var marked:=false
var caught:=-1.
var made:=false
var elapsed:=.0
var after_miss:=.0
var old_pitch:=.0

func start(journey) -> void:
	w=journey
	buck=w.area=="hermitage"
	wood=w.props.shelter.meadow if buck else w.props.forest
	weapon=1 if buck else 0
	if buck:
		range_min=Vector2(25.394,.886)
		range_max=Vector2(38.39,14.414)
	stag=wood.stag
	hero=w.hero
	if not made:
		hero.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
		bow=BOW.new()
		hero.rig.add_child(bow)
		bow.hide()
		w.props.dress_bow(bow)
		shaft_ink=w.props.shafts
		made=true
	shots=0
	hits=0
	elapsed=.0
	caught=-1.
	feedback=""
	show_for=.0
	approach=.0
	scare=.0
	nearest_approach=INF
	ready=false
	age=.0
	running=.0
	cancel()
	state="trail"
	hero.position=wood.START if buck else START
	hero.rotation.y=PI
	hero.stop()
	hero.cautious=false
	old_pitch=w.view.pitch
	w.view.yaw=.0
	w.view.pitch=.124
	w.view.has_shown=false
	for id in ["rama","sita"] if buck else ["lakshmana","sita"]:w.acting.showing(id,false)
	wood.alarm=.0
	wood.grazing=3.746
	wood.stage=1
	wood.stag.deer.position=wood.GLADE[0]
	wood.stag.deer.rotation.y=-1.376 if buck else 1.394
	stage_camera(.0,true)

func stage_camera(dt:float,snap:bool) -> void:
	var p:Vector3=hero.position
	var interest:Vector3=stag.centre()
	var gap:=interest-p
	var turn:=atan2(-gap.x,-gap.z)
	var ease:=1.-exp(-dt*3.38)
	w.view.yaw=lerp_angle(w.view.yaw,turn,ease if not snap else 1.)
	var fwd:=Vector3.FORWARD.rotated(Vector3.UP,w.view.yaw)
	var right:=Vector3.RIGHT.rotated(Vector3.UP,w.view.yaw)
	var duck:float=hero.mobility.low*.419
	var eye:=p+right*1.07-fwd*2.471+Vector3.UP*(1.69-duck)
	var point:=p+right*.826+fwd*4.23+Vector3.UP*(1.221-duck*.61)
	w.view.frame(eye,point,38.76,dt,snap)

func trail(dt:float,raw:Vector2) -> void:
	var running_now:bool=not hero.mobility.crouched and w.director.profile.held(KEY_SHIFT) and raw.length()>.27 and not w.test_move
	var v:Vector3=Vector3(raw.x,.0,raw.y).rotated(Vector3.UP,w.view.yaw)*(3.47 if running_now else 1.194)
	if raw.length()<.079:v=Vector3.ZERO
	var prior:Vector3=hero.position
	hero.cautious=not running_now and not hero.mobility.crouched
	hero.step_side=""
	hero.walk(v,dt,w.paths.LIMITS,w.clock)
	hero.cautious=false
	hero.position.x=clampf(hero.position.x,range_min.x,range_max.x)
	hero.position.z=clampf(hero.position.z,range_min.y,range_max.y)
	approach+=prior.distance_to(hero.position)
	if v.length()>.05:w.director.played_seconds+=dt
	if hero.step_side!="":w.foley.play("leaves",-28.2 if hero.mobility.crouched else -15.1 if running_now else -23.3)
	# Running sends the animal to another stand. Waiting for it to
	# graze again, or changing position to the opposite side, both work.
	if running_now and v.length()>2.:
		running+=dt
		if running>.42 and wood.alarm<=.0:
			wood.alarm=2.719
			wood.stage=(wood.stage+2)%4
			wood.grazing=.0
			scare+=1.
			w.foley.play("leaves",-16.7)
			running=.0
	else:running=.0
	ready=distance<=(16.501 if hero.mobility.low>.81 else 15.001) and wood.alarm<=.0
	if ready and not marked:
		marked=true
		w.foley.play("leaves",-22.)
	stage_camera(dt,false)

func ready_bow() -> void:
	if not ready or state!="trail":return
	w.tasks.release()
	hero.stop()
	hero.travelling=false
	hero.cautious=false
	hero.spoken_line=-1
	hero.travel_kit.draw_from_bag(true)
	hero.blending.restore()
	w.props.armoury.carried[weapon].hide()
	state="bow"
	cancel()
	aim=START_AIM
	release_time=-1.
	finish_in=-1.
	after_miss=.0
	show_for=.0
	feedback=""
	marks.assign([stag.centre()])
	hit.assign([false])
	bow.show()
	age=.0
	var point:Vector3=stag.centre()
	var gap:Vector3=point-hero.position
	yaw=atan2(gap.x,gap.z)
	var right:=Vector3.LEFT.rotated(Vector3.UP,yaw)
	var back:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	shoulder=hero.position+right*1.097+back*2.22+Vector3.UP*(1.647-.419*hero.mobility.low)
	w.view.frame(shoulder,point,23.41,.0,true)
	pose(.0)

func aim_on_plane(z:float) -> Vector3:
	var pixel:=aim*Vector2(w.view.viewport.size)
	var ray:Vector3=w.view.camera.project_ray_normal(pixel)
	var plane:Vector3=stag.centre()
	var forward:Vector3=(plane-shoulder).normalized()
	return shoulder+ray*((plane-shoulder).dot(forward)/maxf(.21,forward.dot(ray)))

func loose_arrow() -> void:
	marks[0]=stag.centre()
	super.loose_arrow()
	# No static target plane. Integrate to the ground on a miss.
	struck=-1
	duration=minf(1.13,(velocity.y+sqrt(velocity.y*velocity.y+19.62*maxf(.0,origin.y)))/9.81)

func cancel_area() -> Rect2:
	return Rect2(24. if w.director.profile.left_handed else w.size.x-265.,w.size.y-217.,241.,91.)

func handle(event:InputEvent) -> void:
	if event is InputEventScreenTouch and holding and cancel_area().has_point(event.position):
		if event.pressed or event.index==finger:
			cancel()
			return
	super.handle(event)

func within(a:Vector3,b:Vector3) -> bool:
	var shape:=Vector3(.198,.243,.496)
	var centre:=Vector3(.0,.769,-.034)
	var axis:Transform3D=stag.body.global_transform.affine_inverse()
	var start:Vector3=(axis*a-centre)/shape
	var finish:Vector3=(axis*b-centre)/shape
	var track:=finish-start
	var at:=clampf(-start.dot(track)/maxf(.000001,track.length_squared()),.0,1.)
	var miss:=(start+track*at).length()
	nearest_approach=minf(nearest_approach,miss)
	return miss<=w.director.profile.aim_assist

func land() -> void:
	flight.queue_free()
	flight=null
	if struck==0:
		hits=1
		caught=.0
		state="return"
		w.foley.play("leaves",-16.4)
		w.director.audio.effect("promise-arrival",-20.)
	else:
		wood.alarm=2.614
		wood.grazing=.0
		wood.stage=posmod(wood.stage+2,wood.GLADE.size())
		after_miss=1.24
		feedback="The buck has moved. Let it settle." if buck else "The stag has moved. Follow the tracks."
		show_for=3.47
		w.foley.play("leaves",-13.1)
		cancel()

func shoot(dt:float,raw:Vector2) -> void:
	var current:Vector3=stag.centre()
	marks[0]=current
	if raw.length()>.09 and not pending:
		point(aim*w.size+raw*dt*(207. if holding else 419.))
	if raw.length()>.09 or holding or pending or release_time>=.0:w.director.played_seconds+=dt
	if release_time>=.0:
		release_time+=dt
	elif holding or pending:
		pull=minf(1.,pull+dt/DRAW_TIME)
	pose(dt)
	if pending and pull>.999:loose_arrow()
	if flight:
		var p:=position_at(travel)
		travel=minf(duration,travel+dt)
		var end:=position_at(travel)
		var tangent:=(velocity+GRAVITY*travel).normalized()
		flight.align_from(end-tangent*ARROW.LENGTH,tangent)
		if within(p,end):
			struck=0
			land()
		elif travel>=duration:land()
	if after_miss>.0:
		after_miss-=dt
		if after_miss<=.0:lower_bow()
	elif not (holding or pending or flight):
		# The camera follows grazing, then stops the moment a draw starts.
		w.view.frame(shoulder,current,23.41,dt,false)
	if state=="bow":
		var pos:Vector2=projected(0)
		if pos.x<.03 or pos.x>.97 or pos.y<.045 or pos.y>.935:unseen+=dt
		else:unseen=.0
		if unseen>1.3 and not flight:lower_bow()

func lower_bow() -> void:
	if flight:return
	bow.hide()
	cancel()
	state="trail"
	hero.travel_kit.draw_from_bag(false)
	hero.stop()
	hero.cautious=false
	w.props.armoury.carried[weapon].show()
	w.view.has_shown=false
	ready=false
	unseen=.0
	after_miss=.0

func step(dt:float,raw:Vector2) -> bool:
	elapsed+=dt
	age+=dt
	show_for-=dt
	distance=hero.position.distance_to(stag.deer.position)
	if state!="return":
		wood.animate_stag(dt,false)
		if wood.alarm>.0 and stag.contacts!=stand:
			stand=stag.contacts
			w.foley.play("hoof-earth",-26.)
	match state:
		"trail":trail(dt,raw)
		"bow":shoot(dt,raw)
		"return":
			caught+=dt
			w.director.directed_seconds+=dt
			var fade:=smoothstep(.0,.193,caught)
			w.district.grade.set_shader_parameter("cut",fade)
			return caught>.336
	return false

func finish(aborted:bool) -> void:
	if is_instance_valid(flight):flight.queue_free()
	flight=null
	cancel()
	bow.hide()
	hero.travel_kit.draw_from_bag(false)
	hero.cautious=false
	hero.mobility.reset()
	hero.mobility.lower(hero,.0)
	w.props.armoury.carried[weapon].show()
	w.district.grade.set_shader_parameter("cut",.0)
	w.view.pitch=old_pitch
	if not aborted:
		if buck:
			w.chosen.hearth="antelope"
			w.chosen.antelope=shots
		else:
			w.chosen.meal="venison"
			w.chosen.venison=shots
		stag.deer.hide()

func hud(g) -> void:
	if state=="return":return
	if state=="trail":
		var tip:="Walk to within 15 m. Running will startle the stag."
		if w.touch:tip="Use the stick to approach within 15 m."
		if hero.mobility.crouched:tip="Stay low. You can draw at 16.5 m."
		if wood.alarm>.0:tip="Keep still while it settles."
		elif ready:tip="Raise your bow while the stag grazes."
		var name:="Blackbuck" if buck else "Deer trail"
		g.header(name+"     ·     %d m"%ceili(distance),tip.replace("stag","buck") if buck else tip)
		var where:Vector2=g.projected(stag.centre())
		if where.y>205. and not w.view.camera.is_position_behind(stag.centre()):g.diamond(where-Vector2(.0,77.),10.,g.GOLD,false)
		if w.touch:g.piloting()
		if show_for>.0:g.bottom(feedback)
		return
	var advice:String="Aim with the mouse or %s. Release click or %s."%[w.move_keys(),w.key_label(KEY_SPACE)]
	if w.touch:advice="Touch and drag to aim. Lift your finger to shoot."
	if w.director.profile.tap_draw:advice="Tap again to release." if holding else "Tap once to draw. Tap again to release."
	if w.touch and holding:
		var zone:=cancel_area()
		g.strip(zone)
		g.text_ink("Cancel",zone.get_center()+Vector2.DOWN*8.,21,g.CREAM,218.,true)
	g.header("Draw the bow",advice)
	var p:Vector2=aim*g.size
	var r:=18.-7.*pull
	for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		g.draw_line(p+v*r,p+v*(r+8.),g.INK,5.,true)
		g.draw_line(p+v*r,p+v*(r+8.),g.CREAM,2.,true)
	g.draw_circle(p,3.6,g.INK)
	g.draw_circle(p,2.2,g.GOLD)
	if pull>.0:g.draw_arc(p,28.,-PI*.5,-PI*.5+pull*TAU,52,g.MINT,2.3,true)
	if show_for>.0:g.bottom(feedback)
