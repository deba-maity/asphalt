extends "res://scripts/chapter_stage.gd"

const GROVE := preload("res://sets/godavari.glb")
const DISTANCE := preload("res://art/forest-distance.webp")
const ANIMAL := preload("res://actors/maricha.glb")
const DRESSING := preload("res://scripts/grove_dressing.gd")
var grove
const CALL := preload("res://audio/three-calls.ogg")
const AIR := preload("res://audio/understory.ogg")
const STARTS := [Vector3(0,0,7.0),Vector3(-2.8,0,-4.),Vector3(3.1,0,-14.),Vector3(-1.1,0,-27.)]
const SIGNS := [Vector3(-3.2,0,-3.6),Vector3(3.65,0,-14.1),Vector3(-.95,0,-25.),Vector3(-1.7,0,-33.2)]
const RESTS := [Vector3(-3.95,0,-5.8),Vector3(4.65,0,-16.9),Vector3(-3.4,0,-26.8),Vector3(.65,0,-40.2)]
const CLUES := ["A flash beneath the sal trees","The grove goes quiet","Three prints in the shallows","The split sal"]
const DETAILS := ["Follow the glint through the trees.","Listen for the call, then find its trail.","Approach the water and listen to the returning rhythm.","Wait where the paths meet. Watch when it stops."]
const LINES := ["There. By the low branch.","The sound comes back from the right.","Three beats. Then it crosses the water.","It will turn at the split tree."]
var mark := 0
var deer: Node3D
var deer_anim: AnimationPlayer
var deer_clips: Dictionary={}
var deer_clip:=""
var deer_attention:=preload("res://scripts/deer_attention.gd").new()
var turn_time:=-1.
var field_stag:=preload("res://scripts/field_double.gd").new()
var deer_shadow: MeshInstance3D
var hoof_shadow:=preload("res://scripts/ground_shadow.gd").new()
var trail
var read_goal:=Vector3.ZERO
var read_point:=Vector3.ZERO
var read_heading:=Vector3.FORWARD
var listen_gate:=0.
var splashed:=false
var call: AudioStreamPlayer3D
var air: AudioStreamPlayer
var echo_clock := 0.
var ears := 0.
var glimpse := false
var flight := -1.
var flee_from := Vector3.ZERO
var flee_to := Vector3.ZERO
var mode := "track"
var speed := 0.
var velocity := Vector3.ZERO
var motor:=preload("res://scripts/trail_motor.gd").new()
var yaw := 0.
var pitch := .0
var free_look := 0.
var held := false
var shot_time := 0.
var loose_time := 0.
var valid_release := false
var cycle := 0.
var misses := 0
var hoof_phase := 0.
var feedback := ""
var feedback_left := 0.
var arrow: Node3D
var arrow_start := Vector3.ZERO
var arrow_forward := Vector3.BACK
var arrow_end := Vector3.ZERO
var arrow_released := false
var impacted := false
var clear_view := false
var sign_seen := false
var aim_offset := Vector2(.28,.13)
var aim_world := Vector3.ZERO
var lung_error := Vector2.ZERO
var has_line := false
var aim_recent := 0.
var cross_start := Vector3.ZERO
var watch_age := 0.
var flight_duration := 1.
var flight_side:=1.
const STARTLE_TIME:=.48
var cry_started := false
var arrival_time := 0.
var sign_clock := 0.
var just_read := -1


func _init() -> void:
	actor_type=preload("res://scripts/archer.gd")
	stage_id="hunt"
	set_resource=GROVE
	backdrop=DISTANCE

func prepare_set() -> void:
	grove=DRESSING.new()
	grove.scenery=scenery
	add_child(grove)
	grove.detail(director.profile.quality)
	grove.view_from(camera.global_position)

func prepare_actors() -> void:
	deer=ANIMAL.instantiate()
	add_child(deer)
	var animal_draw:=deer.find_child("GoldenChital",true,false) as MeshInstance3D
	field_stag.attach(animal_draw,load("res://actors/maricha-field.res"),load("res://actors/maricha-field.webp"),4)
	deer_anim=deer.find_children("*","AnimationPlayer",true,false)[0]
	deer_anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip_name in deer_anim.get_animation_list():
		for kind in ["Watch","Tread","Bound","Fold","Startle","WheelLeft","WheelRight"]:
			if str(clip_name).begins_with(kind):
				deer_clips[kind]=clip_name
				deer_anim.get_animation(clip_name).loop_mode=Animation.LOOP_LINEAR if kind in ["Watch","Tread","Bound"] else Animation.LOOP_NONE
				break
	deer_shadow=contact(Vector2(.99,1.52))
	var rig:=deer.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	deer_attention.bind(rig)
	hoof_shadow.bind(deer_shadow,rig,sun,true)
	call=AudioStreamPlayer3D.new()
	call.stream=CALL
	call.unit_size=6.
	call.max_distance=48.
	call.volume_db=-10.
	add_child(call)
	air=AudioStreamPlayer.new()
	air.stream=AIR
	air.volume_db=-16.
	add_child(air)
	air.finished.connect(func(): if is_inside_tree() and not paused: air.play())
	arrow=preload("res://scripts/arrow.gd").new()
	add_child(arrow)
	arrow.hide()

func prepare_entry() -> void:
	mark=clampi(entry_mark,0,3)
	hero.position=STARTS[mark]
	hero.rotation.y=PI
	place_sign()
	if entry_mark==4:
		hero.position=SIGNS[3]+Vector3(0,0,1.15)
		enter_watch(false)
	if mark==1: deer.hide()
	feedback="Sita  ·  There, Rama. Between the trees." if mark==0 else ""
	feedback_left=3.8

func begin_play() -> void:
	air.play()
	super.begin_play()

func apply_quality(value: int) -> void:
	super.apply_quality(value)
	if grove: grove.detail(value)

func place_sign(preserve_flight: bool=false) -> void:
	if trail: trail.free()
	trail=preload("res://scripts/trail_sign.gd").new()
	add_child(trail)
	trail.lay(SIGNS[mark],mark==2,[.23,-.18,.37,-.24][mark])
	if not preserve_flight:
		deer.position=RESTS[mark]
		deer.rotation.y=-1.05
		deer.visible=mark!=1
		deer_play("Watch")
		flight=-1.
	echo_clock=1.55
	glimpse=false
	sign_seen=false
	call.position=RESTS[mark]+Vector3.UP

func deer_play(prefix: String,rate: float=1.) -> void:
	if deer_clip!=prefix and deer_clips.has(prefix):
		deer_clip=prefix
		deer_anim.play(deer_clips[prefix],.13)
	deer_anim.speed_scale=rate

func step(delta: float) -> void:
	super.step(delta)
	deer_attention.restore()
	turn_time=-1.
	free_look=maxf(0,free_look-delta)
	listen_gate=maxf(0.,listen_gate-delta)
	if absf(hero.position.z+25.)<10.: grove.water_step(delta)
	feedback_left=maxf(0,feedback_left-delta)
	ears=maxf(0,ears-delta)
	if mode=="track":
		if is_instance_valid(director.hud.sight): director.hud.sight.hide()
		walk(delta)
		track(delta)
	elif mode=="approach":
		var reach: Vector3=read_goal-hero.position
		reach.y=0.
		var step_size:=minf(delta*1.32,reach.length())
		hero.position+=reach.normalized()*step_size
		speed=step_size/maxf(.0001,delta)
		hero.face_direction(read_heading,delta,12.)
		if reach.length()<=step_size+.001:
			mode="read"
			speed=0.
			hero.pose_at("ReadTrail",0.)
	elif mode=="read":
		sign_clock+=delta
		if sign_clock<.62: hero.face_direction(read_heading,delta,12.)
		hero.pose_at("ReadTrail",minf(sign_clock,1.86))
		if mark==2 and sign_clock>=.84 and not splashed:
			splashed=true
			grove.disturb(hero.fingertip())
			director.audio.effect("water-step",-27.,1.43)
		if sign_clock>=1.86:
			hero.let_go()
			mode="track"
			sign_seen=true
	elif mode=="lower":
		watch(delta)
		shot_time=maxf(0.,shot_time-delta*1.42)
		hero.pose_at("WoodlandShot",shot_time)
		if shot_time<=.01: cancel_draw("Draw through the breath. The deer will turn again.")
	elif mode=="watch":
		watch(delta)
	elif mode=="draw":
		watch(delta)
		shot_time=minf(hero.FULL_DRAW,shot_time+delta)
		hero.pose_at("WoodlandShot",shot_time,hero.anchor_time+delta if shot_time>=hero.FULL_DRAW else 0.)
	elif mode=="release":
		release_step(delta)
		if not is_inside_tree() or is_queued_for_deletion(): return
	if mode in ["watch","draw"]:
		aim_step(delta)
	elif is_instance_valid(director.hud.sight): director.hud.sight.hide()
	if deer.visible:
		deer_anim.advance(delta)
		if turn_time>=0.: deer_anim.seek(turn_time,true)
		var attention:=.96 if deer_clip=="Watch" else (.24 if deer_clip=="Tread" else .0)
		deer_attention.observe(hero.global_position+Vector3.UP*1.42,attention,delta)
	deer_shadow.visible=deer.visible
	if deer.visible: hoof_shadow.sample(deer.global_position)
	var listening:=mode=="track" and ears>.08
	hero.move_pose(speed if mode in ["track","approach"] else 0.,delta,listening,motor.acceleration,motor.yaw_rate)
	figure_shadow.sample(hero.global_position)
	if mode in ["track","approach","read"]:
		hero.attention.look_at_point(call.position+Vector3.UP*.82,smoothstep(0.,.40,ears)*.84 if listening else 0.,delta)
	if mode in ["track","approach"] and not hero.stride.landed.is_empty():
		var sole: Vector3=hero.foot_contact()
		var water_z:=-24.9+.63*sin(sole.x*.5)
		if absf(sole.z-water_z)<.68:
			grove.disturb(sole)
			director.audio.effect("water-step",-13.5,.97+.07*sin(time))
		else: director.audio.effect("leaf-step",-17.5,.93+.10*sin(time*2.3))
	update_camera(delta)
	hero.view_from(camera.global_position,quality,mode in ["draw","release","lower"])
	var animal_near: float=[4.2,5.6,7.1][quality]+(.43 if field_stag.near else 0.)
	field_stag.detailed(camera.global_position.distance_squared_to(deer.global_position)<animal_near*animal_near)
	grove.view_from(camera.global_position)
	if mode=="draw" and shot_time>.43 and is_instance_valid(director.hud.sight):
		director.hud.sight.place(camera.unproject_position(aim_world),has_line and clear_view and shot_time>=1.49)
	update_hint()

func walk(delta: float) -> void:
	var input_dir:=Vector3(input_walk.x,0,input_walk.y).rotated(Vector3.UP,yaw)
	var run:=Input.is_physical_key_pressed(KEY_SHIFT) or touch_move.length()>.86 or use_qa_move
	var target:=input_dir*(3.95 if run else 1.88)
	velocity=motor.steer(hero,target,delta)
	var previous: Vector3=hero.position
	var next: Vector3=previous+velocity*delta
	next.x=clampf(next.x,-6.65,6.65)
	next.z=clampf(next.z,-35.5,9.4)
	# Solid foreground trunks and their roots. The shallow stream can be crossed.
	for solid: Vector3 in grove.solids:
		var offset:=Vector2(next.x-solid.x,next.z-solid.y)
		if offset.length_squared()<solid.z*solid.z:
			offset=offset.normalized()*solid.z if offset.length_squared()>.00001 else Vector2(solid.z,0)
			next.x=solid.x+offset.x
			next.z=solid.y+offset.y
	hero.position=next
	speed=previous.distance_to(next)/maxf(delta,.0001)
	if speed>.12:
		last_direction=(next-previous).normalized()

func track(delta: float) -> void:
	var proximity: float=hero.position.distance_to(SIGNS[mark])
	echo_clock-=delta
	if echo_clock<=0.:
		call.play()
		echo_clock=7.4 if mark<2 else 5.8
	if mark==1 and flight<0. and (ears>0 or proximity<4.4): deer.show()
	if flight>=0.:
		flight+=delta
		var t:=clampf((flight-STARTLE_TIME)/flight_duration,0.,1.)
		var ease:=t*t*(3.-2.*t)
		var last:=deer.position
		deer.position=flee_from.lerp(flee_to,ease)
		deer.position.x+=1.35*sin(PI*ease)*flight_side
		var tangent:=deer.position-last
		if tangent.length_squared()>.00001:
			deer.rotation.y=lerp_angle(deer.rotation.y,atan2(tangent.x,tangent.z),1.-exp(-delta*9.))
		var pace:=tangent.length()/maxf(.001,delta)
		if flight>=STARTLE_TIME:
			deer_play("Bound" if pace>1.35 else "Tread",clampf(pace/(4.2 if pace>1.35 else 1.04),.25,1.55))
		if flight>=flight_duration+STARTLE_TIME:
			flight=-1.
			deer_play("Watch")
			if mark==1 and ears<=0. and proximity>4.4: deer.hide()
	if mark<3 and not glimpse and flight<0. and proximity<5.5 and deer.visible:
		glimpse=true
		flight=0.
		flight_side=1. if mark%2==0 else -1.
		deer_play("Startle")
		flee_from=deer.position
		flee_to=RESTS[mark+1]
		flight_duration=maxf(1.7,flee_to.distance_to(flee_from)/3.85)
		director.audio.effect("hoof",-12.)
	if mark==3:
		if proximity<2.55:
			enter_watch(true)
		return
	if proximity<2.25 and (mark==0 or sign_seen):
		feedback="Rama  ·  "+LINES[mark]
		feedback_left=3.2
		mark+=1
		director.remember_trail(mark)
		place_sign(flight>=0.)
		if mark==2: director.audio.request_music("borrowed-voice")
	elif proximity<2.25 and mark>0 and feedback_left<=0.:
		feedback="Inspect the tracks and listen."
		feedback_left=1.2

func listen() -> void:
	if mode!="track" or listen_gate>0.: return
	listen_gate=.47
	ears=3.2
	call.play()
	echo_clock=6.
	var gap: Vector3=SIGNS[mark]-hero.position
	if gap.length()<3.55:
		if mark in [1,2] and just_read!=mark:
			read_point=trail.closest(hero.position)
			var forward: Vector3=(read_point-hero.position).slide(Vector3.UP)
			if forward.length()>1.32:
				feedback="The prints are close. Step up to them."
				feedback_left=2.0
				return
			if forward.length()<.08: forward=last_direction
			forward=forward.normalized()
			read_heading=forward
			read_goal=read_point-forward*.389-forward.cross(Vector3.UP)*.199
			read_goal.y=hero.position.y
			motor.stop(hero)
			mode="approach"
			sign_clock=0.
			just_read=mark
			splashed=false
			velocity=Vector3.ZERO
			director.audio.speak("trail-"+str(mark))
		else:
			if not sign_seen: director.audio.speak("trail-"+str(mark))
			sign_seen=true
		feedback="Rama  ·  "+LINES[mark]
	else:
		var right_dir:=gap.normalized().dot(camera.global_basis.x)
		var forward_dir:=gap.normalized().dot(-camera.global_basis.z)
		var side:="behind you" if forward_dir<-.35 else ("to your left" if right_dir<-.24 else ("to your right" if right_dir>.24 else "ahead"))
		feedback="[Three calls, "+side+".]"
	feedback_left=2.6

func enter_watch(save_mark: bool) -> void:
	motor.stop(hero)
	mode="watch"
	speed=0.
	velocity=Vector3.ZERO
	cross_start=deer.position
	watch_age=0.
	cycle=0.
	flight=-1.
	deer.show()
	feedback="Rama  ·  I know this turn."
	feedback_left=2.5
	if save_mark: director.remember_trail(4)

func watch(delta: float) -> void:
	watch_age+=delta
	cycle=fmod(cycle+delta,9.2)
	var rest: Vector3=RESTS[3]
	var old_position:=deer.position
	var crossing:=cycle<2.05 or (cycle>=6.34 and cycle<8.02)
	if crossing:
		var outward:=cycle<2.05
		var fraction:=smoothstep(0.,2.05,cycle) if outward else 1.-smoothstep(6.34,8.02,cycle)
		deer.position=rest+Vector3(-2.6*(1.-fraction),0.,0.)
		deer.rotation.y=PI*.5 if outward else -PI*.5
	elif cycle<4.98:
		deer.position=rest
		deer.rotation.y=PI*.5
		deer_play("Watch")
	else:
		var at_far_end:=cycle<6.34
		var start:=4.98 if at_far_end else 8.02
		var section_length:=(6.34-4.98)*.5 if at_far_end else (9.2-8.02)*.5
		var section:=(cycle-start)/section_length
		var u:=fposmod(section,1.)
		var direction:=1. if at_far_end else -1.
		deer.position=rest if at_far_end else rest+Vector3.LEFT*2.6
		deer.rotation.y=direction*PI*.5*(1.+floorf(section)+smoothstep(.04,.96,u))
		deer_play("WheelLeft" if at_far_end else "WheelRight")
		turn_time=u*.72
	if watch_age<.65:
		deer.position=cross_start.lerp(deer.position,smoothstep(0.,.65,watch_age))
	if crossing:
		var pace:=deer.position.distance_to(old_position)/maxf(.001,delta)
		deer_play("Tread",clampf(pace/1.04,.18,2.16))
	hero.face_direction((aim_world if mode=="draw" and aim_world!=Vector3.ZERO else deer.position)-hero.position,delta,5.3)
	clear_view=cycle>=2.25 and cycle<=5.02
	if cycle<delta and delta>0: call.play()

func aim_axes() -> Vector3:
	return (RESTS[3]-hero.position).normalized().cross(Vector3.UP).normalized()

func aim_step(delta: float) -> void:
	var horizontal:=aim_axes()
	var axis:=input_walk if not use_qa_move else Vector2.ZERO
	if mode=="draw":
		if Input.get_connected_joypads().size()>0:
			var joy:=Input.get_connected_joypads()[0]
			var stick:=Vector2(Input.get_joy_axis(joy,JOY_AXIS_RIGHT_X),Input.get_joy_axis(joy,JOY_AXIS_RIGHT_Y))
			if stick.length()>.18: axis+=stick
		if axis.length()>.1:
			aim_offset+=Vector2(axis.x,-axis.y)*delta*1.35
			aim_recent=.42
		aim_recent=maxf(0.,aim_recent-delta)
		if director.hud.touch_active and aim_recent<=0. and aim_offset.length()<.58 and clear_view:
			aim_offset=aim_offset.lerp(Vector2.ZERO,1.-exp(-delta*1.35))
	aim_offset=aim_offset.clamp(Vector2(-2.2,-.85),Vector2(2.2,1.05))
	var tremor:=1.-smoothstep(.55,1.56,shot_time)
	var drift:=Vector2(.061*sin(time*2.),.047*cos(time*2.5))*tremor
	var center: Vector3=RESTS[3]+Vector3.UP*.96
	aim_world=center+horizontal*(aim_offset.x+drift.x)+Vector3.UP*(aim_offset.y+drift.y)
	var difference:=aim_world-(deer.position+Vector3.UP*.96)
	lung_error=Vector2(difference.dot(horizontal),difference.y)
	has_line=Vector2(lung_error.x/.52,lung_error.y/.27).length_squared()<=1.

func takes_pointer_aim() -> bool:
	return mode=="draw"

func update_camera(delta: float) -> void:
	var aim:=mode not in ["track","approach","read"]
	if aim:
		var dir: Vector3=(deer.position-hero.position).normalized()
		var side:=dir.cross(Vector3.UP).normalized()
		var blend:=smoothstep(.29,1.48,shot_time) if mode in ["draw","release","lower"] else 0.
		var open_eye: Vector3=hero.position-dir*2.25+side*2.65+Vector3.UP*1.15
		var close_eye: Vector3=hero.position-dir*1.78+side*1.82+Vector3.UP*(1.51+pitch*.12)
		var eye:=open_eye.lerp(close_eye,blend)
		var near_axis:=eye.direction_to(hero.position+Vector3.UP*1.45)
		var far_axis:=eye.direction_to(RESTS[3]+Vector3.UP*1.10)
		var framed:=near_axis.slerp(far_axis,.49)
		var interest: Vector3=(hero.position+dir*.84+Vector3.UP*.88).lerp(eye+framed*3.6,blend)
		camera.fov=lerpf(camera.fov,lerpf(44.,40.,blend),1.-exp(-delta*4.4))
		camera_to(eye,interest,delta,7.2)
	else:
		if Input.get_connected_joypads().size()>0:
			var device:=Input.get_connected_joypads()[0]
			var stick:=Vector2(Input.get_joy_axis(device,JOY_AXIS_RIGHT_X),Input.get_joy_axis(device,JOY_AXIS_RIGHT_Y))
			if stick.length()>.18: look(stick*delta*460.)
		var back:=Vector3(sin(yaw),0,cos(yaw))
		var side:=Vector3(cos(yaw),0,-sin(yaw))
		var eye: Vector3=hero.position+back*3.95+side*.62+Vector3.UP*(2.13+pitch)
		var interest: Vector3=hero.position-back*1.8+side*.21+Vector3.UP*(1.11+pitch*.19)
		if ears>0. and free_look<=0: interest=interest.lerp(SIGNS[mark]+Vector3.UP*.7,.25*minf(1.,ears))
		if mode=="read":
			var inspect:=smoothstep(0.,.49,sign_clock)*(1.-smoothstep(1.32,1.86,sign_clock))
			var handside:=read_heading.cross(Vector3.UP)
			var pivot: Vector3=read_point-read_heading*.19
			var wider: Vector3=eye-pivot
			var close: Vector3=handside*1.67+read_heading*.62
			var azimuth:=lerp_angle(atan2(wider.x,wider.z),atan2(close.x,close.z),inspect)
			var radius:=lerpf(Vector2(wider.x,wider.z).length(),close.length(),inspect)
			eye=pivot+Vector3(sin(azimuth)*radius,lerpf(wider.y,.68,inspect),cos(azimuth)*radius)
			interest=interest.lerp(pivot+Vector3.UP*.40,inspect)
		elif mark==0 and arrival_time<1.4:
			var arrive:=1.-smoothstep(0.,1.40,arrival_time)
			eye+=side*.38*arrive-Vector3.UP*.20*arrive
			interest=interest.lerp(deer.position+Vector3.UP,arrive*.32)
			arrival_time+=delta
		camera_to(eye,interest,delta,10. if mode=="read" else 6.)

func look(relative: Vector2) -> void:
	if mode in ["watch","draw"]:
		aim_offset+=Vector2(relative.x,-relative.y)*.0085
		aim_recent=.55
		return
	if mode!="track": return
	yaw-=relative.x*.005
	pitch=clampf(pitch+relative.y*.004,-.61,1.35)
	free_look=1.5

func action(pressed: bool) -> void:
	if mode=="track":
		if pressed: listen()
		return
	if mode=="watch" and pressed:
		mode="draw"
		held=true
		shot_time=.0
		director.audio.effect("bow-creak",-13.)
	elif mode=="draw" and not pressed:
		held=false
		if shot_time<1.34:
			mode="lower"
			if shot_time>.6: misses+=1
			director.audio.effect("bow-creak",-20.,.79)
		else:
			valid_release=clear_view and has_line and shot_time>=1.49
			mode="release"
			loose_time=0.
			arrow_released=false
			cry_started=false
			impacted=false
			arrow_end=aim_world if valid_release else aim_world+(aim_world-hero.position).normalized()*2.2+Vector3.DOWN*.46

func cancel_draw(message: String) -> void:
	mode="watch"
	shot_time=0.
	held=false
	hero.let_go()
	feedback=message
	feedback_left=2.15

func release_step(delta: float) -> void:
	loose_time+=delta
	var attached: Transform3D=hero.bow.arrow.global_transform
	shot_time=minf(2.63,shot_time+delta)
	hero.pose_at("WoodlandShot",shot_time)
	if shot_time>=hero.RELEASE and not arrow_released:
		arrow_released=true
		arrow_start=attached.origin
		arrow_forward=attached.basis.z.normalized()
		arrow.align_from(arrow_start,arrow_forward)
		arrow.show()
		director.audio.effect("loose",-4.)
	if arrow_released and not impacted:
		var t:=clampf((shot_time-hero.RELEASE)/.20,0.,1.)
		var direction:=(arrow_end-arrow_start).normalized()
		var nock:=arrow_start.lerp(arrow_end-direction*.79,t)+Vector3.UP*.09*sin(PI*t)
		var tangent: Vector3=(arrow_end-direction*.79-arrow_start+Vector3.UP*(.09*PI*cos(PI*t))).normalized()
		arrow.align_from(nock,arrow_forward.slerp(tangent,smoothstep(0.,.27,t)))
		if t>=1.:
			impacted=true
			arrow.hide()
			if valid_release:
				director.audio.effect("hoof",-9.,.75)
				deer_play("Fold",1.37)
			else:
				director.audio.effect("leaf-step",-12.)
				deer_play("Bound")
	if impacted and not valid_release:
		deer.position.x-=delta*2.8
	if valid_release and impacted and not cry_started and shot_time>=2.16:
		cry_started=true
		director.audio.speak("cry-0")
	if shot_time>=2.62:
		if valid_release:
			director.stage_complete()
		else:
			misses+=1
			cycle=.06
			cancel_draw("It circles back. Centre the sight and wait for the third beat.")

func update_hint() -> void:
	var text:=feedback if feedback_left>0. else ""
	if mode=="track":
		hint(CLUES[mark],text if text!="" else DETAILS[mark],"Listen", -1.,true)
	elif mode in ["approach","read"]: hint("",feedback)
	elif mode=="lower": hint("","[The string slackens.]")
	elif mode=="watch":
		hint("One clear shot",text if text!="" else ("It stands still." if clear_view else "Watch its crossing."),"Draw")
	elif mode=="draw":
		var detail:="Let the front foot settle."
		if shot_time>=.52: detail="Drag to aim." if director.hud.touch_active else "Mouse or arrows to aim."
		if shot_time>=1.49: detail=("Release now." if has_line else "Bring the sight over its shoulder.") if clear_view else "Listen for the pause."
		hint("Hold your breath",detail,"Release",minf(1.,shot_time/hero.FULL_DRAW))
	else: hint("","[The string sings.]" if arrow_released else "")

func clear_input() -> void:
	super.clear_input()
	if hero: motor.stop(hero)
	if mode=="draw": cancel_draw("")
	held=false
	velocity=Vector3.ZERO

func state_description() -> String:
	return "Panchavati · %s · sign %d" % [mode,mark+1]
