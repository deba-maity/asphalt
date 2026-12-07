extends "res://scripts/film_actor.gd"

const ROAD_PORTRAIT := preload("res://mithila/space/road_portrait.gd")
const ROAD_RAMA := preload("res://mithila/space/road_rama_motion.gd")
const ASSETS:=preload("res://mithila/space/assets.gd")
const HAND:=preload("res://scripts/chapter_hand.gd")
const TURN:=preload("res://scripts/trail_turn.gd")
const ROAD:=preload("res://scripts/road_blocking.gd")
var blending:=preload("res://scripts/trail_pose_blend.gd").new()
const COURT_WALK:=preload("res://mithila/space/court_walk.gd")
var river_motion: ROAD_RAMA
var walk_clearance: COURT_WALK
var feet:=preload("res://mithila/space/footwork.gd").new()
var road_hands:=preload("res://mithila/space/road_gestures.gd").new()
var spoken_line:=-1
var gait_phase:=0.
var travelling:=false
var running:=false
var rest_clip:=""
var pace_clip:=""
var jog_clip:="chapter/Jog"
var pace_offset:=0.
var velocity:=Vector3.ZERO
var yaw_speed:=0.
var pivot_angle:=0.
var pivot_time:=0.
var pivot_start:=0.
var pivot_span:=0.
var motion:=""
var motion_time:=0.
var step_side:=""
var head_index: int
var wrist_l: int
var wrist_r: int
var torso: int
var torso_parent: int
var foot_l: int
var foot_r: int

func assemble(identity: String,scene: String,cache: Dictionary) -> void:
	var f:=ASSETS.files(identity,scene)
	dress(identity,cache[f[0]],cache[f[1]],cache[f[2]],cache[f[3]],cache[ASSETS.DIALOGUE])
	portrait.material_override.resource_name="Portrait"
	player.add_animation_library("chapter",cache[ASSETS.MOTION])
	for piece: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		piece.lod_bias=1.15 if piece==portrait else 1.0
	blending.bind(rig)
	if scene=="road" and identity=="rama":
		ROAD_PORTRAIT.fit(self, portrait)
		river_motion=ROAD_RAMA.new()
		var question: Animation=cache.get(ASSETS.ROAD_QUESTION)
		if question==null: question=load(ASSETS.ROAD_QUESTION)
		river_motion.bind(rig,question)
		var stride: AnimationLibrary=cache.get(ASSETS.ROAD_STRIDE)
		if stride==null: stride=load(ASSETS.ROAD_STRIDE)
		player.add_animation_library("road",stride)
		jog_clip="road/Jog"
	elif scene=="road": road_hands.bind(rig,cache[ASSETS.MOTION])
	feet.bind(rig)
	rest_clip="chapter/Rest"+identity.capitalize()
	pace_clip="chapter/Pace"+identity.capitalize()
	pace_offset=ROAD.PHASE.get(identity,0.)
	head_index=rig.find_bone("Head")
	wrist_l=rig.find_bone("hand_l")
	wrist_r=rig.find_bone("hand_r")
	foot_l=rig.find_bone("ball_l")
	foot_r=rig.find_bone("ball_r")
	torso=rig.find_bone("spine_02")
	torso_parent=rig.get_bone_parent(torso)
	pose(rest_clip,.17)
	finish_pose(0.,0.,{},0.,"warm",Vector3.INF)
	if river_motion:
		ROAD_PORTRAIT.seat_head(rig, head_index)

func choose(clip: String,fade: float=.18) -> void:
	if motion==clip: return
	if motion!="": blending.begin(fade)
	motion=clip
	motion_time=0.
	player.play(clip,0.)
	player.advance(0.)

func pose(clip: String,at: float,fade: float=.18) -> void:
	choose(clip,fade)
	blending.restore()
	player.seek(clampf(at,0.,maxf(0.,player.current_animation_length-.0001)),true)

func finish_pose(dt: float,scene_time: float,voice: Dictionary,speech_time: float,mood: String,focus: Vector3,ground_feet:=false) -> void:
	blending.sample(dt)
	if ground_feet:
		if travelling: feet.stride(gait_phase,running)
		else: feet.settle(dt)
	var attention:=focus if focus.is_finite() else to_global(Vector3(.06,1.46,4.2))
	if river_motion:
		river_motion.act(dt,spoken_line if not voice.is_empty() else -1,speech_time,.46 if running or pivot_span>0. else 1.)
		attention=river_motion.attend(dt,attention,velocity.length(),pivot_span>0.)
		river_motion.settle_silk(dt)
	elif not voice.is_empty(): road_hands.sample(spoken_line,speech_time,.46 if running or pivot_span>0. else 1.)
	bends.sample()
	if not river_motion: trimmings.sample(dt)
	travel_kit.sample(dt)
	face_acting.speak(dt,scene_time,speech_time,voice,mood,not voice.is_empty())
	face_acting.look_at_mark(attention,dt,.57,mood,scene_time,not voice.is_empty())
	if river_motion: trimmings.sample(dt,true)

func acting(clip: String,dt: float,at: float,scene_time: float,voice: Dictionary,speech_time: float,mood: String,focus: Vector3,loop: bool=false) -> void:
	choose(clip,.22)
	motion_time+=dt
	var t:=fposmod(at,player.current_animation_length) if loop and player.current_animation_length>.01 else at
	pose(clip,t)
	finish_pose(dt,scene_time,voice,speech_time,mood,focus)

func stop() -> void:
	velocity=Vector3.ZERO
	pivot_span=0.
	yaw_speed=0.
	step_side=""
	feet.reset()

func walk(wish: Vector3,dt: float,world_bounds: Rect2,clock: float,voice: Dictionary={},speech_time:=0.,focus:=Vector3.INF) -> void:
	var along:=wish.length()
	var difference:=angle_difference(rotation.y,atan2(wish.x,wish.z)) if along>.08 else 0.
	var braking:=along>.12 and absf(difference)>1.38
	step_side=""
	if pivot_span<=0. and braking and velocity.length()<.34:
		var degrees_i: int=TURN.ANGLES[clampi(roundi((absf(rad_to_deg(difference))-90.)/45.),0,2)]
		pivot_angle=deg_to_rad(degrees_i)*signf(difference)
		pivot_start=rotation.y
		pivot_span=TURN.seconds(degrees_i)
		pivot_time=0.
		travelling=false
		feet.reset()
		velocity=Vector3.ZERO
		var turn_take:=TURN.take(degrees_i,difference)
		if actor=="vishvamitra": turn_take="chapter/Staff"+turn_take.get_file()
		choose(turn_take,.12)
	if pivot_span>0.:
		pivot_time=minf(pivot_span,pivot_time+dt)
		rotation.y=pivot_start+pivot_angle*TURN.progress(pivot_time/pivot_span)
		pose(motion,pivot_time)
		finish_pose(dt,clock,voice,speech_time,"warm",focus)
		if pivot_time>=pivot_span:
			pivot_span=0.
			feet.reset()
		return
	var old:=position
	var speed_before:=velocity.length()
	velocity=velocity.move_toward(Vector3.ZERO if braking else wish,dt*(9.6 if braking or along<.1 else 5.0))
	if velocity.length()>.045:
		var d:=angle_difference(rotation.y,atan2(velocity.x,velocity.z))
		var turn:=clampf(d,-6.0*dt,6.0*dt)
		rotation.y+=turn
		yaw_speed=lerpf(yaw_speed,turn/maxf(.001,dt),1.-exp(-8.*dt))
	else: yaw_speed=lerpf(yaw_speed,0.,1.-exp(-8.*dt))
	var next:=position+velocity*dt
	if walk_clearance and next!=old: next=walk_clearance.slide(old,next)
	position=Vector3(clampf(next.x,world_bounds.position.x,world_bounds.end.x),old.y,clampf(next.z,world_bounds.position.y,world_bounds.end.y))
	var travel:=position.distance_to(old)
	var speed:=travel/maxf(.001,dt)
	if travel<.00001 and dt>0.: velocity=Vector3.ZERO
	var moving:=speed>.062
	if travelling and not moving: feet.begin_stop()
	running=speed>2.46 and actor!="vishvamitra"
	travelling=moving
	var clip: String=(jog_clip if running else pace_clip) if moving else rest_clip
	choose(clip,.17 if moving else .22)
	blending.restore()
	if not moving:
		player.advance(dt)
	else:
		var old_phase:=gait_phase
		var cycle: float=(2.20 if running else ROAD.CYCLE_METRES)*scale.x
		gait_phase=fposmod(gait_phase+travel/cycle,1.)
		var fraction:=gait_phase if running else fposmod(gait_phase-pace_offset,1.)
		player.seek(fraction*player.current_animation_length,true)
		for i in 2:
			var strike: float=i*(.50 if running else .49267)
			var left_to_strike:=fposmod(strike-old_phase,1.)
			if left_to_strike>.000001 and left_to_strike<=travel/cycle: step_side="l" if i==0 else "r"
		var parent:=rig.get_bone_global_pose(torso_parent).basis.get_rotation_quaternion()
		var lean:=Quaternion(Vector3.RIGHT,clampf((speed-speed_before)/maxf(.001,dt)*.008,-.055,.053))*Quaternion(Vector3.BACK,clampf(-yaw_speed*speed*.011,-.10,.10))
		rig.set_bone_pose_rotation(torso,(parent.inverse()*lean*parent*rig.get_bone_pose_rotation(torso)).normalized())
	finish_pose(dt,clock,voice,speech_time,"warm",focus,true)

func take_weight(amount: float,at: float) -> void:
	if amount<=0.: return
	# A restrained isometric load crosses the ribs and shoulder. It resolves as the stave fractures.
	var tremor:=amount*(.008*sin(at*14.1)+.003*sin(at*24.7))
	var parent:=rig.get_bone_global_pose(torso_parent).basis.get_rotation_quaternion()
	var twist:=Quaternion(Vector3.UP,tremor)*Quaternion(Vector3.RIGHT,-.011*amount)
	rig.set_bone_pose_rotation(torso,(parent.inverse()*twist*parent*rig.get_bone_pose_rotation(torso)).normalized())

func palm(left: bool,grip:=false) -> Vector3:
	var index:=wrist_l if left else wrist_r
	var marker:=HAND.marker(HAND.COURT_RADIUS) if left and grip else (Vector3(0,.073,.016) if left else Vector3(0,.084,.018))
	return rig.to_global(rig.get_bone_global_pose(index)*marker)

func eye_position() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(head_index).origin)+Vector3.UP*.085

func sole(left: bool) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(foot_l if left else foot_r).origin)
