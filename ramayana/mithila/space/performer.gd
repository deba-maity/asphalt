extends "res://scripts/film_actor.gd"

var dialogue
var speaking_as:=""
var studio_fit

const ROAD_PORTRAIT := preload("res://mithila/space/road_portrait.gd")
const ROAD_RAMA := preload("res://mithila/space/road_rama_motion.gd")
const ASSETS:=preload("res://mithila/space/assets.gd")
const RAMA_ACTING:=preload("res://mithila/space/promise/rama_acting.gd")
const RAMA_POSTURE:=preload("res://mithila/space/promise/rama_posture.gd")
var rama_posture:RAMA_POSTURE
const SITA_POSTURE:=preload("res://mithila/space/promise/sita_posture.gd")
var sita_posture:SITA_POSTURE
const PORTRAIT_ACTING:=preload("res://mithila/space/promise/acting.gd")
const HAND:=preload("res://scripts/chapter_hand.gd")
const TURN:=preload("res://scripts/trail_turn.gd")
const ROAD:=preload("res://scripts/road_blocking.gd")
var blending:=preload("res://mithila/space/promise/transition.gd").new()
const COURT_WALK:=preload("res://mithila/space/court_walk.gd")
const PHRASES:=preload("res://mithila/space/promise/phrases.gd")
var phrases:PHRASES
var river_motion: ROAD_RAMA
var cloth_motion:ROAD_RAMA
var walk_clearance: RefCounted
var feet:=preload("res://mithila/space/footwork.gd").new()
var road_hands:=preload("res://mithila/space/road_gestures.gd").new()
var spoken_line:=-1
var walk_exchange:Dictionary={}
var gait_phase:=0.
var walk_cycle:=.0
# Calibrated against heel contact and knee speed on four rigs at 20–60 Hz.
var takeoff:=.205
var stride_blend:=.277
var travelling:=false
var running:=false
var rest_clip:=""
var pace_clip:=""
const SPRINT:=5.65
var controlled:=false
var turn_speed:=10.8
const ROLL_SECONDS:=.82
var rolling:=false
var short_step:=false
var combat:=preload("res://mithila/space/promise/combat_motion.gd").new()
var response:=preload("res://mithila/space/promise/response.gd").new()
var roll_age:=0.
var roll_until:=0.
var brace_until:=-1.
var mobility:=preload("res://mithila/space/promise/woodland_step.gd").new()
var roll_start:=Vector3.ZERO
var roll_vector:=Vector3.ZERO
var jog_clip:="chapter/Jog"
var pace_offset:=0.
var velocity:=Vector3.ZERO
var yaw_speed:=0.
var steering:=.0
var balance:=preload("res://mithila/space/promise/balance.gd").new()
var pivot_angle:=0.
var pivot_time:=0.
var pivot_start:=0.
var pivot_span:=0.
var motion:=""
var stave:Node3D
var bearing:=Vector3.ZERO
var motion_time:=0.
var staging_point:=Vector3.INF
var staging_phase:=.0
var step_side:=""
var cautious:=false
var chaperone:=false
var head_index: int
var gaze_weight:=.57
var finery:=preload("res://mithila/space/promise/silk.gd").new()
const BODY_SHADOW:=preload("res://mithila/space/promise/occluders.gd")
var shadows:BODY_SHADOW
const LOCKS:=preload("res://mithila/space/promise/tresses.gd")
var curls:LOCKS
const GROOM:=preload("res://mithila/space/promise/groom.gd")
var facial_hair:GROOM
const PILGRIM:=preload("res://mithila/space/promise/pilgrim.gd")
var pilgrim:PILGRIM
const QUIVER:=preload("res://mithila/space/promise/quiver.gd")
var quiver:QUIVER
const TRAIN:=preload("res://mithila/space/promise/train.gd")
var train:TRAIN
const SARI:=preload("res://mithila/space/promise/sari.gd")
var sari:SARI
var delay_sari:=false
const REACH:=preload("res://mithila/space/promise/reach.gd")
var reach:REACH
var wrist_l: int
var wrist_r: int
var torso: int
var torso_parent: int
var foot_l: int
var foot_r: int

func assemble(identity: String,scene: String,cache: Dictionary,mithila:bool=true) -> void:
	stride_blend=.153 if identity=="rama" else .277
	travel_kit=preload("res://mithila/space/promise/archer_kit.gd").new()
	var f:=ASSETS.files(identity,scene)
	if identity=="rama":
		face_acting=RAMA_ACTING.new()
		rama_posture=RAMA_POSTURE.new()
	elif identity=="sita":
		face_acting=preload("res://mithila/space/promise/sita_acting.gd").new()
		sita_posture=SITA_POSTURE.new()
	elif f.has(ASSETS.SPEECH):face_acting=PORTRAIT_ACTING.new()
	dress(identity,cache[f[0]],cache[f[1]],cache[f[2]],cache[f[3]],cache[ASSETS.DIALOGUE])
	if face_acting is PORTRAIT_ACTING: face_acting.prepare(cache[ASSETS.SPEECH],identity)
	portrait.material_override.resource_name="Portrait"
	player.add_animation_library("chapter",cache[ASSETS.MOTION])
	if identity in ASSETS.REGENTS:
		var performance:=ASSETS.PERFORMANCE_DIR+identity+"-performance.res"
		player.add_animation_library("regent",ASSETS.library(cache,performance) as AnimationLibrary)
	var lines:Resource
	if identity in ASSETS.PHRASES:lines=ASSETS.library(cache,ASSETS.PERFORMANCE_DIR+identity+"-lines.res")
	player.add_animation_library("promise",preload("res://mithila/space/promise-performance.res"))
	for piece: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		piece.lod_bias=1.15 if piece==portrait else 1.0
	blending.bind(rig)
	combat.bind(rig)
	response.bind(rig)
	balance.bind(rig,identity)
	if identity in ["rama","lakshmana"]:
		ROAD_PORTRAIT.wardrobe(self,scene)
		ROAD_PORTRAIT.fit(self, portrait, cache, scene, identity)
		shadows=BODY_SHADOW.new()
		shadows.bind(self)
		curls=LOCKS.new()
		curls.bind(rig)
		reach=REACH.new()
		reach.bind(rig,identity=="lakshmana")
		if not curls.joints.is_empty():trimmings.braid.clear()
	if identity in ["vishvamitra","janaka","dasharatha","ketu"]:
		ROAD_PORTRAIT.fit(self,portrait,cache,scene,identity)
		if identity=="ketu":
			phrases=PHRASES.new()
			phrases.bind(rig,lines,true)
		if identity=="dasharatha":
			phrases=PHRASES.new()
			phrases.bind(rig,lines)
			reach=REACH.new()
			reach.bind(rig,false,true)
		if identity=="janaka":
			phrases=PHRASES.new()
			phrases.bind(rig,lines)
			train=TRAIN.new()
			train.bind(rig)
			reach=REACH.new()
			reach.bind(rig,false,true)
		if identity=="vishvamitra":
			phrases=PHRASES.new()
			phrases.bind(rig,lines)
			pilgrim=PILGRIM.new()
			pilgrim.bind_to(rig)
			reach=REACH.new()
			reach.bind(rig,false,false,true)
		facial_hair=GROOM.new()
		facial_hair.bind(portrait,cache[ASSETS.BASE+identity+"-groom.res"],cache[ASSETS.STRANDS])
		shadows=BODY_SHADOW.new()
		shadows.bind(self)
	if identity in ["sita","malini"]:
		preload("res://mithila/space/promise/videha.gd").fit(self,portrait,cache,scene,identity)
		curls=LOCKS.new()
		curls.bind(rig,true)
		sari=SARI.new()
		sari.bind(rig)
		sari.cut(("bride" if scene=="wedding" else "videha") if identity=="sita" else "malini")
		if identity=="sita":
			player.add_animation_library("videha",ASSETS.library(cache,ASSETS.PROCESSION) as AnimationLibrary)
			# On a long pursuit the procession step cannot cover the same
			# ground as the brothers. Give her the full flight phase too.
			player.add_animation_library("agile",preload("res://mithila/space/agility.res"))
			phrases=preload("res://mithila/space/promise/sita_phrases.gd").new()
			phrases.bind(rig,lines)
		else:
			phrases=PHRASES.new()
			phrases.bind(rig,lines)
		if not curls.joints.is_empty():trimmings.braid.clear()
		shadows=BODY_SHADOW.new()
		shadows.bind(self)
	if mithila and identity in ["malini","janaka","dasharatha","vishvamitra"]:
		preload("res://mithila/space/promise/court_attire.gd").fit(self,identity)
	if face_acting is PORTRAIT_ACTING:face_acting.install()
	if identity=="lakshmana":
		phrases=PHRASES.new()
		phrases.bind(rig,lines)
	if scene=="road" and identity=="rama":
		river_motion=ROAD_RAMA.new()
		var question: Animation=cache.get(ASSETS.ROAD_QUESTION)
		if question==null: question=load(ASSETS.ROAD_QUESTION)
		river_motion.bind(rig,question)
	elif scene=="road" and identity=="lakshmana":
		river_motion=ROAD_RAMA.new()
		river_motion.bind(rig,cache[ASSETS.MOTION].get_animation("RoadGesture0"),0)
	elif scene=="road" and not phrases: road_hands.bind(rig,cache[ASSETS.MOTION])
	cloth_motion=river_motion
	if not cloth_motion and identity in ["rama","lakshmana","ketu"]:
		cloth_motion=ROAD_RAMA.new()
		cloth_motion.bind_silk(rig)
	if scene=="road" and identity in ["rama","lakshmana"]:
		var stride: AnimationLibrary=cache.get(ASSETS.ROAD_STRIDE)
		if stride==null: stride=load(ASSETS.ROAD_STRIDE)
		player.add_animation_library("road",stride)
		player.add_animation_library("agile",preload("res://mithila/space/agility.res"))
		jog_clip="road/Jog"
	if rama_posture:rama_posture.bind(rig)
	if sita_posture:sita_posture.bind(rig)
	if identity=="rama": finery=preload("res://mithila/space/promise/rama_finery.gd").new()
	elif identity=="sita": finery=preload("res://mithila/space/promise/sita_finery.gd").new()
	finery.bind(rig)
	feet.bind(rig)
	feet.bridal_soles=sari!=null
	rest_clip="chapter/Rest"+identity.capitalize()
	pace_clip="chapter/Pace"+identity.capitalize()
	if identity=="dasharatha":
		rest_clip="promise/WitnessElder" if scene=="wedding" else "promise/RestElder"
		pace_clip="promise/PaceElder"
	if identity=="ketu":
		rest_clip="promise/RestDrummer"
		pace_clip="promise/PaceDrummer"
	if identity=="malini":
		rest_clip="promise/RestPiper"
		pace_clip="promise/PacePiper"
		chaperone=true
	if not player.has_animation(rest_clip): rest_clip="Breathe"
	if identity=="sita":pace_clip="videha/Procession"
	if not player.has_animation(pace_clip): pace_clip="chapter/PaceLakshmana"
	pace_offset=ROAD.PHASE.get(identity,0.)
	if pace_clip.begins_with("promise/Pace") or pace_clip=="chapter/PaceLakshmana":pace_offset=.37
	# In the procession the right heel lands at .07 of the clip and
	# the left at .57. Keep gait_phase zero on the left heel for IK.
	if identity=="sita":pace_offset=.43
	head_index=rig.find_bone("Head")
	wrist_l=rig.find_bone("hand_l")
	wrist_r=rig.find_bone("hand_r")
	foot_l=rig.find_bone("ball_l")
	foot_r=rig.find_bone("ball_r")
	torso=rig.find_bone("spine_02")
	torso_parent=rig.get_bone_parent(torso)
	studio_fit=preload("res://mithila/space/ensemble/cast_fit.gd").new()
	studio_fit.bind(self,scene)
	preload("res://mithila/space/company/perform.gd").new().bind(self)
	pose(rest_clip,.17)
	feet.stance()
	finish_pose(0.,0.,{},0.,"warm",Vector3.INF)
	if face_acting is PORTRAIT_ACTING:
		ROAD_PORTRAIT.seat_head(rig, head_index)

func choose(clip: String,fade: float=.18) -> void:
	if train:train.restore()
	if quiver:
		quiver.restore()
		if quiver.done:quiver=null
	if pilgrim:pilgrim.restore()
	if reach:reach.restore()
	if rama_posture:rama_posture.restore()
	if sita_posture:sita_posture.restore()
	response.restore()
	if face_acting.was_adjusted and rig.get_bone_pose_rotation(head_index).is_equal_approx(face_acting.saved_final):
		rig.set_bone_pose_rotation(head_index,face_acting.saved_base)
	if river_motion:river_motion.release_turn()
	if phrases:phrases.restore()
	combat.restore()
	feet.release_cut()
	feet.restore_height()
	balance.restore()
	if motion==clip: return
	# A hard edit starts a new performance. Leave the arm response
	# continuous when the character blends into a new take.
	if reach and fade<=.0001:reach.reset()
	if phrases and fade<=.0001:phrases.release()
	if motion!="":
		blending.moving_change=motion in [pace_clip,jog_clip,"agile/Sprint",rest_clip] and clip in [pace_clip,jog_clip,"agile/Sprint",rest_clip]
		if actor=="ketu":blending.carry_weight=.0 if motion=="promise/Pulse" else .16
		if actor=="malini":
			blending.lifting_pipe=1 if clip=="promise/Reed" else (-1 if motion=="promise/Reed" else 0)
			blending.carry_weight=.0 if blending.lifting_pipe!=0 else .11
			if blending.lifting_pipe!=0 and fade>.01:fade=.51
		blending.begin(fade)
		if response.pending and not blending.moving_change and fade>.08 and blending.lifting_pipe==0:
			blending.arm_span=maxf(blending.arm_span,.356)
	motion=clip
	motion_time=0.
	var personal:="regent/"+clip.get_file()
	player.play(personal if player.has_animation(personal) else clip,0.)
	player.advance(0.)

func pose(clip: String,at: float,fade: float=.18) -> void:
	choose(clip,fade)
	# A fresh arrow uses the same clip. Ease back to the ready stance
	# instead of snapping from the end of the previous follow-through.
	if clip=="range/Shoot" and combat.last_shot>2.17 and at<1.35:
		blending.moving_change=false
		blending.begin(.269)
	elif response.pending and not blending.pending and combat.stamp-at>.24 and clip!=pace_clip and clip!=rest_clip and clip.begins_with("promise/"):
		# Consecutive lines can use the same take. Carry the hands across
		# the rewind just as they would carry into a different gesture.
		blending.begin(.29)
	combat.stamp=at
	blending.restore()
	player.seek(clampf(at,0.,maxf(0.,player.current_animation_length-.0001)),true)

func finish_pose(dt: float,scene_time: float,voice: Dictionary,speech_time: float,mood: String,focus: Vector3,ground_feet:=false) -> void:
	blending.sample(dt)
	# The hips take the load before either leg solves for the ground.
	balance.sample(self,dt,ground_feet and (motion in [rest_clip,pace_clip,jog_clip,"agile/Sprint"]),not voice.is_empty())
	combat.sample(self,dt,scene_time,focus)
	if pivot_span>.0:
		feet.keep_contact(self,true)
	elif ground_feet:
		if travelling:
			var grip:=(.62 if running else .91)*smoothstep(.23,1.01,absf(yaw_speed))
			if walk_cycle>.0:
				feet.walk_step(gait_phase,walk_cycle,grip,dt)
			else:
				feet.stride(gait_phase,running,grip,balance.hip_shift)
			feet.plant_cut(self)
			var grounded:bool=not running and (feet.turning_in_place or feet.cut_weight<.014)
			feet.keep_contact(self,grounded or feet.cut_weight>.925,walk_cycle>.0 or running)
		elif feet.cut_weight>.0001:
			feet.plant_cut(self)
			feet.keep_contact(self,true)
		elif not feet.stopping_from.is_empty():
			feet.settle(dt,balance.hip_shift)
			feet.keep_contact(self,true,true)
	var attention:=focus if focus.is_finite() else to_global(Vector3(.06,1.46,4.2))
	if combat.trial.active:attention=attention.lerp(combat.trial.gaze,combat.trial.attention)
	if not focus.is_finite() and balance.survey.length_squared()>.00001:
		attention+=global_basis*Vector3(5.51*balance.survey.y,-4.5*balance.survey.x,.0)
	if phrases:
		attention=phrases.perform(dt,voice,speech_time,attention,travelling or pivot_span>0.)
		face_acting.line_emotion=phrases.emotion
	if river_motion and not rolling:
		river_motion.act(dt,spoken_line if not voice.is_empty() else -1,speech_time,.46 if running or pivot_span>0. else 1.)
		attention=river_motion.attend(dt,attention,velocity.length(),pivot_span>0.)
	elif not phrases and not voice.is_empty(): road_hands.sample(spoken_line,speech_time,.46 if running or pivot_span>0. else 1.)
	attention=response.sample(self,dt,mood,attention)
	if rama_posture:rama_posture.sample(self,dt,voice,speech_time)
	if sita_posture:sita_posture.sample(self,dt,voice,speech_time)
	if cloth_motion:
		var pace:=velocity.length() if travelling else .0
		if rolling:pace=roll_vector.length()/(combat.STEP_SECONDS if short_step else ROLL_SECONDS)
		cloth_motion.settle_silk(dt,pace,gait_phase,rolling)
	if reach and not rolling:
		var loose:=motion==rest_clip or motion==pace_clip or motion==jog_clip or motion.begins_with("chapter/Pivot") or motion=="promise/Balance"
		# Continue guiding the resting hand while a greeting or a reply
		# blends out of a walk. A raised hand has its own keyed gesture.
		var gesture:=actor in ["rama","lakshmana"] and motion in ["chapter/Answer","promise/Answer","promise/Word","promise/Listen","promise/River","promise/Indicate","promise/Salute"]
		if pilgrim:gesture=true
		reach.sample(dt,loose,phrases.influence if phrases else .0,gesture)
	if pilgrim:pilgrim.pose(self,dt,gait_phase,travelling,pivot_time/pivot_span if pivot_span>.0 else .0)
	if quiver:attention=quiver.sample(self,attention)
	bends.sample()
	if not river_motion: trimmings.sample(dt)
	travel_kit.sample(dt)
	if motion=="range/Shoot" and mood=="warm":mood="resolve"
	# Field and action scripts may pose the body without a conversation rig.
	# Only animate a known speaker. A reused body can play a different role.
	if voice.is_empty() and is_instance_valid(dialogue) and dialogue.speech.playing:
		var selected:Dictionary=dialogue.active_take
		if str(selected.get("speaker","")).to_lower()==speaking_as:
			voice=selected
			speech_time=dialogue.dialogue_seconds(.0)
	face_acting.speak(dt,scene_time,speech_time,voice,mood,not voice.is_empty())
	if combat.tension>.0 or combat.impact>.0:
		face_acting.shape("Focus",.139+.342*combat.tension+.14*combat.impact)
		face_acting.shape("Breath",.048+.27*combat.impact)
	# Her eyes can still follow the traveller, but her lips keep their
	# seal on the pipe while the breath and hand tracks play.
	var playing:=actor=="malini" and motion=="promise/Reed"
	if playing:
		face_acting.head_turn=Vector2.ZERO
		var breath:=.181+.043*sin(scene_time*3.29)
		face_acting.shape("Mouth14",smoothstep(.13,.392,motion_time)*breath)
	if face_acting is PORTRAIT_ACTING:
		var attendance:=.67 if travelling or pivot_span>.0 else 1.
		face_acting.attention=maxf(.814 if combat.trial.active else .0,response.weight*attendance)
		if quiver:face_acting.attention=maxf(face_acting.attention,quiver.gaze)
	face_acting.look_at_mark(attention,dt,.0 if playing or rolling else gaze_weight,mood,scene_time,not voice.is_empty())
	if combat.trial.active:combat.trial.face(face_acting)
	if face_acting is PORTRAIT_ACTING:
		face_acting.respond(response)
		face_acting.submit()
	if facial_hair:facial_hair.follow(face_acting.last,dt)
	if river_motion: trimmings.sample(dt,true)
	finery.tick(dt)
	if train:train.sample(dt)
	if curls:curls.sample(dt)
	if sari and not delay_sari:sari.tick(dt)
	if shadows:shadows.update(rig,head_index,palm(true),palm(false))
	if studio_fit:studio_fit.update(self)

func directed_stride(dt:float,length:float)->float:
	# Film blocking can take several strides during a single line. Follow
	# the actual mark instead of clamping to the final frame of one step.
	var stride:=(.928 if actor=="sita" else ROAD.CYCLE_METRES)*scale.z
	var travel:=global_position.distance_to(staging_point)
	if not staging_point.is_finite() or motion!=pace_clip or travel>.73:
		staging_phase=fposmod(takeoff-pace_offset,1.)
	else:
		staging_phase=fposmod(staging_phase+minf(travel,dt*3.23)/stride,1.)
	staging_point=global_position
	return length*staging_phase

func acting(clip: String,dt: float,at: float,scene_time: float,voice: Dictionary,speech_time: float,mood: String,focus: Vector3,loop: bool=false) -> void:
	choose(clip,.22)
	motion_time+=dt
	var t:=fposmod(at,player.current_animation_length) if loop and player.current_animation_length>.01 else at
	pose(clip,t)
	finish_pose(dt,scene_time,voice,speech_time,mood,focus)

func stop() -> void:
	if rama_posture:rama_posture.reset_stance()
	if sita_posture:sita_posture.reset_stance()
	response.reset()
	staging_point=Vector3.INF
	balance.reset()
	rolling=false
	short_step=false
	running=false
	travelling=false
	walk_cycle=.0
	velocity=Vector3.ZERO
	pivot_span=0.
	yaw_speed=0.
	steering=.0
	step_side=""
	feet.reset()

func start_roll(direction:Vector3,bounds:Rect2,clock:float)->bool:
	if rolling or mobility.airborne or mobility.low>.06 or cautious or clock<roll_until or not player.has_animation("agile/Roll"):return false
	var axis:=direction.normalized() if direction.length()>.1 else basis.z.normalized()
	# Check every part of the stride before committing. The ford stones
	# need deliberate foot placement, even when starting on dry ground.
	var length:=0.
	for i in range(1,43):
		var candidate:=position+axis*(i*.08)
		var p:=Vector2(candidate.x,candidate.z)
		if not bounds.has_point(p):break
		if walk_clearance:
			if not walk_clearance.can_stand(p):break
			if walk_clearance.area=="ford" and p.x>26. and p.y<40.55 and p.y>23.61:break
		length=i*.08
	if length<.64:
		brace_until=clock+combat.BRACE_SECONDS
		roll_until=brace_until+.08
		return false
	# Keep the ford's channel edges, stepping stones and sluice puzzles
	# on the original full-clearance rule.
	if length<2.4 and walk_clearance and walk_clearance.area=="ford":
		brace_until=clock+combat.BRACE_SECONDS
		roll_until=brace_until+.08
		return false
	stop()
	brace_until=-1.
	roll_start=position
	short_step=length<2.4
	roll_vector=axis*(minf(length-.104,.92) if short_step else length)
	if not short_step:rotation.y=atan2(axis.x,axis.z)
	roll_age=0.
	roll_until=clock+(combat.STEP_SECONDS if short_step else ROLL_SECONDS)+.21
	rolling=true
	travelling=false
	running=false
	return true

func advance_roll(dt:float,clock:float)->void:
	var duration:=combat.STEP_SECONDS if short_step else ROLL_SECONDS
	roll_age=minf(duration,roll_age+dt)
	var p:=roll_age/duration
	if short_step:
		position=roll_start+roll_vector*smoothstep(.103,.865,p)
		pose(rest_clip,.17+roll_age,.112)
	else:
		# Load, drive off the rear foot and slow into the staggered landing.
		position=roll_start+roll_vector*lerpf(p,smoothstep(.053,.926,p),.79)
		var turn:=p+.019*sin(TAU*p)
		pose("agile/Roll",turn*.94,.121)
	finish_pose(dt,clock,{},0.,"resolve",Vector3.INF)
	if p>=1.:
		rolling=false
		short_step=false
		feet.reset()

func pace_length(speed: float) -> float:
	# The staff and the careful balance take have their own marks.
	if pilgrim or cautious:return ROAD.CYCLE_METRES
	var metres:=.81+.558*smoothstep(.12,1.84,speed)
	metres-=.43*(1.-smoothstep(.04,.81,speed))
	if actor=="sita":metres*=.847
	elif actor=="lakshmana":metres*=.964
	return metres

func walk(wish: Vector3,dt: float,world_bounds: Rect2,clock: float,voice: Dictionary={},speech_time:=0.,focus:=Vector3.INF,face_load:=false) -> void:
	if mobility.airborne:
		mobility.advance(self,dt,clock)
		return
	if mobility.crouched or mobility.low>.0:
		mobility.lower(self,dt)
		wish=wish.limit_length(1.177)
	if rolling:
		advance_roll(dt,clock)
		return
	var feeling:="warm"
	if not walk_exchange.is_empty():
		voice=walk_exchange.voice
		speech_time=walk_exchange.time
		focus=walk_exchange.focus
		feeling=walk_exchange.mood
	var along:=wish.length()
	var difference:=angle_difference(rotation.y,atan2(wish.x,wish.z)) if along>.08 else 0.
	# A backward pull keeps the chest facing the load. Ordinary steering
	# brakes to a stop while turning into an opposing movement command.
	if face_load:difference=.0
	# Free movement can reverse while a turn is already under way. Steer
	# continuously and shorten the step until the pelvis faces the new line.
	var steer:=controlled or actor=="rama" or actor=="lakshmana"
	steering=difference if steer else .0
	if steer:feet.turn_step(self,dt)
	if steer and along>.08:
		var yaw_delta:=clampf(difference,-turn_speed*dt,turn_speed*dt)
		rotation.y+=yaw_delta
		yaw_speed=lerpf(yaw_speed,yaw_delta/maxf(.001,dt),1.-exp(-9.*dt))
		wish*=1.-smoothstep(.42,2.15,absf(difference-yaw_delta))
	var braking:=not steer and along>.12 and absf(difference)>1.38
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
		finish_pose(dt,clock,voice,speech_time,feeling,focus)
		if pivot_time>=pivot_span:
			pivot_span=0.
			feet.reset()
		return
	var old:=position
	var before_move:=global_position
	velocity=velocity.move_toward(Vector3.ZERO if braking else wish,dt*((24. if along<.1 or absf(difference)>1. else 16.) if steer else (9.6 if braking or along<.1 else 5.0)))
	if steer:
		if along<=.08: yaw_speed=lerpf(yaw_speed,0.,1.-exp(-9.*dt))
	elif velocity.length()>.045:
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
	var moving:=speed>.062 or (travelling and feet.cut_weight>.05)
	if travelling and not moving: feet.begin_stop()
	running=speed>(2.08 if running else 2.34) and actor!="vishvamitra" and not (cautious or chaperone)
	var walking:=moving and not (running or cautious or face_load)
	var entering:=walking and walk_cycle<=.0
	if walking:
		var length:=pace_length(speed)
		walk_cycle=length if entering else lerpf(walk_cycle,length,1.-exp(-13.*dt))
	else:walk_cycle=.0
	if moving and not travelling:
		var left: Vector3=feet.midpoint(0)
		var right: Vector3=feet.midpoint(1)
		# Enter on the foot already forward. The other leg can swing through
		# without forcing the planted foot back to the start of a cycle.
		gait_phase=fposmod(takeoff+(.49267 if (right-left).dot(global_basis.z)>.026 else .0),1.)
		feet.reset(true)
		if walking:feet.push_off(0 if gait_phase<.5 else 1,global_position-before_move)
	elif entering:
		feet.reset(true)
	travelling=moving
	if actor=="ketu" and name==&"Bharata" and not player.has_animation_library("agile"):
		player.add_animation_library("agile",preload("res://mithila/space/agility.res"))
	var sprint:=running and speed>(3.45 if motion=="agile/Sprint" else 3.85) and player.has_animation("agile/Sprint")
	feet.jog_support=.245 if sprint else .394
	var clip: String=(("agile/Sprint" if sprint else jog_clip) if running else ("promise/Balance" if cautious else pace_clip)) if moving else rest_clip
	choose(clip,.105 if sprint or motion.begins_with("agile/") else (stride_blend if moving else .22))
	if moving and feet.resume_stride and feet.cut_weight>.41 and along>.38:
		# Exit on the free foot. Leave enough of the approach in the
		# stride to carry its heel over the ground before contact.
		feet.resume_stride=false
		var remain:float=maxf(.0,feet.cut_span*.72-feet.cut_time+dt)
		var gap:=maxf(.0,along-speed)
		var distance:=maxf(.0,remain*along-gap*gap/36.)
		var cycle:float=(3.36 if along>3.85 else (2.20 if along>2.34 else pace_length(along)))*scale.x
		gait_phase=fposmod((1-feet.lead)*.493+.063-distance/cycle,1.)
		if not blending.pending:
			blending.moving_change=true
			blending.begin(.14)
	blending.restore()
	if not moving:
		player.advance(dt)
	else:
		var old_phase:=gait_phase
		var cycle:float=walk_cycle*scale.z if walking else ROAD.CYCLE_METRES*scale.x
		if running:cycle=(3.36 if sprint else 2.20)*scale.x
		var sign_step:=-1. if face_load and (position-old).dot(global_basis.z)<.0 else 1.
		gait_phase=fposmod(gait_phase+sign_step*travel/cycle,1.)
		var fraction:=gait_phase if running else fposmod(gait_phase-pace_offset,1.)
		player.seek(fraction*player.current_animation_length,true)
		for i in 2:
			var strike: float=i*(.50 if running else .49267)
			var left_to_strike:=fposmod((strike-old_phase)*sign_step,1.)
			if left_to_strike>.000001 and left_to_strike<=travel/cycle: step_side="l" if i==0 else "r"
	finish_pose(dt,clock,voice,speech_time,feeling,focus,true)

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
	return face_acting.eyes_world()

func sole(left: bool) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(foot_l if left else foot_r).origin)
