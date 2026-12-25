extends "res://mithila/space/promise/rama_acting.gd"

# The two portrait rigs share the timed viseme rows, contact windows and
# blink clock. Her own phrase tracks supply the listener's silent response.
const TURN_RANGE:=.322
const RISE_RANGE:=.201
const FALL_RANGE:=.214
const VOWEL_E:=11
var feeling:=Vector3.ZERO
var cheeks:=.0
var offering:=.0
var reminiscence:=.0

func speak(delta:float,_scene_time:float,line_time:float,voice:Dictionary,acting:String,primary:bool)->void:
	clock+=delta
	var reaching:=str(voice.get("key",""))==INVITATION
	offering=lerpf(offering,(phrase_shape(line_time,.0,.59,1.94,2.72) if reaching else .0),1.-exp(-delta*13.))
	primary=primary and not voice.is_empty() and str(voice.get("speaker","sita")).to_lower()=="sita"
	var signature:String=voice.get("key","") if primary else ""
	# Her eyes soften as she remembers the court, then the thought
	# lingers through the last pause before the following line.
	var memory_weight:=.0
	if signature==CHILDHOOD:
		memory_weight=.34+.66*smoothstep(1.68,3.21,line_time)
	reminiscence=lerpf(reminiscence,memory_weight,1.-exp(-delta*9.6))
	if cue_changed or signature!=current_signature or acting!=last_mood:
		begin_line(signature,acting,primary)
		mood_before=feeling
		# Keep serene warmth in vows and tenderness without forcing a grin.
		mood_goal.z=.22 if acting in ["warm","tender","vow"] else .0
	speaking=primary and line_time>=.0 and line_time<float(voice.get("seconds",INF))
	var level:=voice_level(voice.get("mouth",[]),line_time) if speaking else .0
	envelope=lerpf(envelope,level,1.-exp(-delta*(32. if level>envelope else 17.)))
	articulation(voice,line_time)
	if reaching and speaking:
		# The fitted invitation opens more narrowly on this portrait.
		# Give the main vowel room while preserving consonant closure.
		var room:=1.
		for value in weights:room-=value
		weights[VOWEL_E]+=clampf(.072*weights[VOWEL_E]*(1.-closure),.0,maxf(.0,room))
	for i in range(1,mouth_slots.size()):write_slot(mouth_slots[i],weights[i])
	shape("Breath",.0)

	fade=minf(.30,fade+delta)
	var ease:=smoothstep(.0,.30,fade)
	feeling=mood_before.lerp(mood_goal,ease)
	emphasis=emphasis_before.lerp(emphasis_goal,ease)
	var accent:=line_emotion*.77+listener_cue*.47
	var t:=line_time
	if speaking:
		match signature:
			PROMISE:
				# The first lift relaxes as she names sorrow.
				accent.z+=.29*phrase_shape(t,.29,1.17,1.92,2.73)-.27*phrase_shape(t,2.69,3.4,4.83,5.69)
				accent.y+=.184*phrase_shape(t,2.79,3.66,4.55,5.52)
			INVITATION:
				accent.x+=.154*phrase_shape(t,.05,.32,.5,.91)
				accent.z+=.41*phrase_shape(t,.27,.68,1.55,2.052)
			REMEMBER:
				accent.x+=.194*phrase_shape(t,.06,.47,1.02,1.81)
				accent.z+=.237*phrase_shape(t,.51,1.69,2.22,3.47)
			DISCOVERY:
				accent.x+=.24*phrase_shape(t,.04,.41,.93,1.55)
				accent.z+=.21*phrase_shape(t,3.02,3.89,4.78,5.36)
			QUIET:
				accent.y+=.138*phrase_shape(t,.54,1.08,1.73,2.32)
				accent.z-=.118*smoothstep(.98,1.94,t)
	accent.z+=.419*reminiscence
	shade=shade.lerp(accent,1.-exp(-delta*10.7))
	lips=feeling+shade
	# Smile and Welcome both affect the lips. Carry a softer accent into
	# the cheeks, then let a complete labial seal take precedence.
	cheeks=clampf(lips.z+.24,.0,.66)
	var release:=(1.-closure)*(1.-.58*envelope)
	smile_level=cheeks*release
	shape("Welcome",smile_level*.68)
	shape("Smile",.48*smile_level)
	shape("Notice",clampf(lips.x,.0,.26)*(1.-closure))
	shape("Concern",clampf(lips.y,.0,.39))
	shape("Loss",emphasis.y*release)
	shape("Steady",emphasis.x*release)
	focus_level=.018+.037*level+emphasis.x*.21
	shape("Focus",focus_level)
	# Intentional eye closure on "with my eyes shut".
	remembering=phrase_shape(t,2.98,3.106,3.431,3.624) if speaking and signature==CHILDHOOD else .0

func eyes_world()->Vector3:
	var pose:=rig.get_bone_global_pose(head)
	return rig.to_global(pose.origin+pose.basis.orthonormalized()*head_rest.inverse()*Vector3(.0,.04426,.10711))

func look_at_mark(mark:Vector3,delta:float,head_weight:float,acting:String,_scene_time:float,primary:bool)->void:
	var raw:=rig.get_bone_pose_rotation(head)
	if was_adjusted and raw.is_equal_approx(saved_final):
		raw=saved_base
		rig.set_bone_pose_rotation(head,raw)
	var active:=mark.is_finite() and head_weight>.001 and mark.distance_squared_to(eyes_world())>.0001
	var aim:=eye_line(mark) if active else Vector2.ZERO
	if absf(aim.x)>2.87 and absf(head_turn.x)>.05:aim.x=signf(head_turn.x)*absf(aim.x)
	if aim.distance_squared_to(aim_previous)>.038 and active:delay_left=.054
	aim_previous=aim
	var goal:=Vector2.ZERO
	var yaw_limit:=lerpf(.439,.736,head_weight)
	if active:
		# Let the eyes do the last few degrees of a glance. Larger head
		# movements still settle on the mark when the authored chin dips.
		var share:=.52+.216*head_weight+.034*attention
		goal.x=clampf(aim.x-clampf((1.-share)*aim.x,-.157,.157),-yaw_limit,yaw_limit)
		goal.y=clampf(aim.y-clampf((1.-share)*aim.y,-.104,.093),-.465,.444)
	# Keep her face turned warmly toward Rama as her eyes meet his.
	goal.x-=.14*offering+(.06 if acting=="vow" else .0)*(1.-offering)
	goal.y-=.02*offering+(.025 if acting=="vow" else .0)*(1.-offering)
	goal.x+=.041*reminiscence
	goal.y-=.003*reminiscence
	if active and current_signature==INVITATION:
		# Leave the last few degrees to the eyes without pushing them
		# beyond the horizontal and vertical reach of the fitted gaze.
		goal.x=clampf(aim.x-clampf(aim.x-goal.x,-.237,.237),-yaw_limit,yaw_limit)
		goal.y=clampf(aim.y-clampf(aim.y-goal.y,-.094,.094),-.465,.444)
	aim_head(goal,delta,primary)
	var axes:=rig.get_bone_global_pose(head).basis.orthonormalized()*head_rest.inverse()
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(head)).basis.get_rotation_quaternion()
	# A slight inclination as she accepts the vow. Ease out of
	# it as the hands rise and she returns to her partner's eyes.
	var incline:=(.006+.021*cheeks+.013*attention)*(1.-offering) if acting=="vow" else (-.077*reminiscence)
	var swivel:=Quaternion(Vector3.UP,head_turn.x)*Quaternion(axes.x,-head_turn.y)*Quaternion(axes.z,incline*.95)
	saved_base=raw
	saved_final=(parent.inverse()*swivel*parent*raw).normalized()
	rig.set_bone_pose_rotation(head,saved_final)
	was_adjusted=true

	next_fixation-=delta
	if next_fixation<=.0:
		next_fixation=random.randf_range(.32,1.24)
		dart=Vector2(random.randf_range(-.016,.016),random.randf_range(-.006,.005))
	var remaining:=eye_line(mark)+dart if active else Vector2.ZERO
	if active:
		remaining.y+=.013-.035*offering if acting=="vow" else .004
	if rig.is_inside_tree():
		var focus_at:=eyes_world()-Vector3.UP*.062
		for pane in rig.get_tree().get_nodes_in_group(&"face_contact_receivers"):
			if pane.get_viewport()!=rig.get_viewport():continue
			var receiver:ShaderMaterial=pane.material_override as ShaderMaterial
			if receiver:receiver.set_shader_parameter("bride_head",Vector4(focus_at.x,focus_at.y,focus_at.z,1.))
	gaze=gaze.lerp(remaining,1.-exp(-delta*64.))
	# A rigid end stop freezes the pupils through small head turns.
	# Keep the gaze responsive as it approaches the inner canthus.
	var horizontal:=gaze.x/TURN_RANGE
	if absf(horizontal)>.604:
		horizontal=signf(horizontal)*(.604+.204*tanh((absf(horizontal)-.604)/.24))
	fixation=Vector2(horizontal,clampf(gaze.y/(RISE_RANGE if gaze.y>.0 else FALL_RANGE),-.83,.79))
	var blink:=maxf(remembering,blink_weight(delta))
	var awake:=1.-blink
	shape("LookLeft",maxf(.0,fixation.x)*awake)
	shape("LookRight",maxf(.0,-fixation.x)*awake)
	shape("LookUp",maxf(.0,fixation.y)*awake)
	shape("LookDown",maxf(.0,-fixation.y)*awake)
	# Luminous calm eyes — gentle warm lower-lid poise, zero permanent squint!
	shape("Squint",(.04+.10*cheeks+.03*maxf(.0,-fixation.y)+(.03 if acting=="resolve" else (.02+.04*reminiscence if current_signature==CHILDHOOD else .0)))*awake)
	shape("Blink",blink)
	if face and face.material_override is ShaderMaterial:
		face.material_override.set_shader_parameter("close_lid",blink)
	if blink>.0:
		shape("Smile",smile_level*.562*awake)
		shape("Focus",focus_level*awake)
