extends "res://mithila/space/promise/acting.gd"
# Rama's native portrait has explicit visemes. On web the first 28 channels
# include the same deformations, in the original speech order.
const VISEMES := ["sil","PP","FF","TH","DD","kk","CH","SS","nn","RR","aa","E","I","O","U"]
const MOUTH_RATE := 24.
const AA := 10
const PP := 1
const MAX_OPEN := .505
# Change of central lip gap in millimetres from the measured Rama targets.
# Bound mixed sounds as well as individual vowels.
const APERTURE := [0.,-1.35,2.49,7.41,11.10,4.91,8.94,2.96,6.69,.70,22.91,6.02,6.39,9.82,4.00]
const BLINK_TIME := .154
const HEAD_DELAY := .068
var random := RandomNumberGenerator.new()
var blink_due := .0
var blink_time := BLINK_TIME
var blink_request := false
var next_fixation := .0
var dart := Vector2.ZERO
var aim_previous := Vector2.ZERO
var delay_left := .0
var turn_rate := Vector2.ZERO
var cue_changed := true
var mood_before := Vector3.ZERO
var mood_goal := Vector3.ZERO
var emphasis_before := Vector2.ZERO
var emphasis_goal := Vector2.ZERO
var emphasis := Vector2.ZERO
var fade := .0
var last_mood := ""
var listener_cue := Vector3.ZERO
var lips := Vector3.ZERO
var focus_level := .0
var smile_level := .0
var closure := .0
var has_track := false

func prepare(library: Resource, identity: String = "") -> void:
	super.prepare(library,identity)
	# Keep a single active speech weight per sound. viseme_sil is the
	# neutral shape, so clearing all weights is sufficient on both targets.
	for i in range(1,VISEMES.size()):
		mouth_slots[i]=slots.get("viseme_"+VISEMES[i],mouth_slots[i])
	last.fill(.0)
	random.randomize()
	blink_due=random.randf_range(2.15,4.75)
	blink_age=.0

func write_slot(index: int, value: float) -> void:
	# Parent writes substitute a raw fitted sample for each Mouth key.
	# Apply the contact-constrained weights here instead, including exact
	# zeroes on a skip and full lid contact even with sparse mesh writes.
	if index<0:return
	value=clampf(value,.0,1.)
	if last[index]==value:return
	if value>.0 and value<1. and absf(last[index]-value)<.0025:return
	last[index]=value
	if not web_shapes:face.set_blend_shape_value(index,value)

func cue() -> void:
	super.cue()
	cue_changed=true
	beats=[]
	has_track=false
	speaking=false
	for i in range(1,mouth_slots.size()):
		write_slot(mouth_slots[i],.0)
	if web_shapes:submit()

func voice_level(samples:Array,t:float) -> float:
	var u:=maxf(.0,t*MOUTH_RATE)
	var i:=floori(u)
	if i>=samples.size():return .0
	var j:=mini(i+1,samples.size()-1)
	return smoothstep(.12,.99,lerpf(float(samples[i]),float(samples[j]),u-i)/255.)

func articulation(voice:Dictionary,t:float) -> void:
	weights.fill(.0)
	closure=.0
	if not speaking:return
	if has_track:
		@warning_ignore("integer_division")
		var end:=fitted.size()/14-1
		var frame:=clampf(t*rate,.0,end)
		var first:=floori(frame)*14
		var second:=mini(end*14,first+14)
		for channel in 14:
			weights[channel+1]=lerpf(fitted[first+channel],fitted[second+channel],frame-floorf(frame))/255.
	# The original phoneme intervals come from the voice synthesis pass.
	# A labial gets its own brief seal ahead of the sound. Other recordings
	# without a fitted row use overlapping timed consonants and vowels.
	var keys:Array=voice.get("shapes",[])
	if t<previous_time:cursor=0
	previous_time=t
	var ms:=t*1000.
	while cursor+2<keys.size() and float(keys[cursor+1])<ms-90.:cursor+=3
	var k:=cursor
	while k+2<keys.size() and float(keys[k])<ms+119.:
		var start:=float(keys[k])
		var stop:=float(keys[k+1])
		var sound:=int(keys[k+2])
		k+=3
		if sound==PP:
			var centre:=.53*start+.47*stop-16.
			var hold:=maxf(26.,(stop-start)*.5-17.)
			var edge:=absf(ms-centre)-hold
			closure=maxf(closure,1.-smoothstep(.0,64. if ms<centre else 56.,edge))
		if not has_track and sound>0 and sound<weights.size():
			var lead:=88. if sound>=AA else 63.
			var follow:=71. if sound>=AA else 49.
			var mix:=smoothstep(start-lead,start+5.,ms)*(1.-smoothstep(stop-11.,stop+follow,ms))
			weights[sound]=maxf(weights[sound],mix)
	var strength:=1.
	if not has_track:
		var sum:=.0
		for v in weights:sum+=v
		strength=(.37+.5*envelope)/maxf(1.,sum)
		if keys.is_empty():
			weights[AA]=envelope*.63
	var amount:=.0
	var opening:=.0
	for i in range(1,weights.size()):
		# Keep AA under 11 mm at the lip centre. A newly fitted line can
		# have a high open-vowel weight on the last frame before contact.
		var value:=weights[i]*strength
		if i==AA:value=minf(MAX_OPEN,value)
		weights[i]=lerpf(value,.96 if i==PP else .0,closure)
		opening+=weights[i]*APERTURE[i]
		amount+=weights[i]
	var scale:=1./maxf(1.,maxf(amount,opening/11.4))
	if scale<1.:
		for i in range(1,weights.size()):weights[i]*=scale

func begin_line(signature:String,mood:String,primary:bool) -> void:
	current_signature=signature
	last_mood=mood
	cue_changed=false
	fitted=atlas.get(signature,PackedByteArray())
	has_track=fitted.size()>=14 and fitted.size()%14==0
	beats=RAMA.BEATS.get(signature,[])
	cursor=0
	fade=.0
	mood_before=line_emotion
	emphasis_before=emphasis
	# The line sets one expression, expressed as lift, concern, warmth,
	# then restraint and loss. Small timing accents come from its recording.
	mood_goal=Vector3(.054,.061,.055)
	emphasis_goal=Vector2.ZERO
	match mood:
		"vow":mood_goal=Vector3(.058,.095,.294)
		"tender":mood_goal=Vector3(.032,.092,.21)
		"warm":mood_goal=Vector3(.06,.045,.128)
		"loss":
			mood_goal=Vector3(.033,.185,.0)
			emphasis_goal.y=.47
		"resolve":
			mood_goal=Vector3(.0,.066,.0)
			emphasis_goal.x=.375
		"wonder","alarm":mood_goal=Vector3(.36,.145,.013)
	if not primary:
		mood_goal*=.82
		emphasis_goal*=.87

func speak(delta:float,_scene_time:float,line_time:float,voice:Dictionary,acting:String,primary:bool) -> void:
	clock+=delta
	primary=primary and not voice.is_empty() and str(voice.get("speaker","rama")).to_lower()=="rama"
	var signature:String=voice.get("key","") if primary else ""
	if cue_changed or signature!=current_signature or acting!=last_mood:
		begin_line(signature,acting,primary)
	speaking=primary and line_time>=.0 and line_time<float(voice.get("seconds",INF))
	var volume:=voice_level(voice.get("mouth",[]),line_time) if speaking else .0
	envelope=lerpf(envelope,volume,1.-exp(-delta*(28. if volume>envelope else 16.)))
	listening=lerpf(listening,.0 if speaking else 1.,1.-exp(-delta*8.))
	articulation(voice,line_time)
	for i in range(1,mouth_slots.size()):
		write_slot(mouth_slots[i],weights[i])
	# Breath opens the original lips even at rest. The chest and clavicles
	# now carry the breath, leaving the voice in charge of the jaw.
	shape("Breath",.0)
	fade=minf(.30,fade+delta)
	var ease:=smoothstep(.0,.30,fade)
	line_emotion=mood_before.lerp(mood_goal,ease)
	emphasis=emphasis_before.lerp(emphasis_goal,ease)
	var accent:=RAMA.sample(beats,line_time)*ease if speaking else Vector3.ZERO
	shade=shade.lerp(accent,1.-exp(-delta*14.))
	lips=line_emotion+shade*.62+listener_cue*.51
	var open:=1.-.49*envelope
	shape("Notice",clampf(lips.x,.0,.435)*(1.-.85*closure))
	shape("Concern",clampf(lips.y,.0,.34))
	shape("Loss",emphasis.y*open)
	shape("Steady",emphasis.x*open)
	smile_level=clampf(lips.z,.0,.52)*open*(1.-closure)
	shape("Welcome",smile_level)
	shape("Smile",smile_level*.41)
	focus_level=.028+emphasis.x*.28+envelope*.036
	shape("Focus",focus_level)
	# Let the listening accent invite one normal blink, respecting recovery.
	if signature==RAMA.LISTEN and line_time>=.63 and line_time<.74:
		blink_request=true

func respond(response) -> void:
	# Read the listener's keyed response for the next sample. A blink
	# request shares the same refractory period as a spontaneous blink.
	listener_cue=response.face_pose*response.weight
	blink_request=response.closing>.28 and blink_age>2.12

func blink_weight(delta:float) -> float:
	blink_age+=delta
	if blink_age>=blink_due or (blink_request and blink_age>=2.12):
		blink_time=.0
		blink_age=.0
		blink_due=random.randf_range(2.24,5.76)
	blink_request=false
	var last_time:=blink_time
	blink_time=minf(BLINK_TIME,blink_time+delta)
	var blink:=phrase_shape(blink_time,.0,.046,.083,BLINK_TIME)
	# Include the contact instant on a low-rate tick that skipped the hold.
	if last_time<.046 and blink_time>.083:blink=1.
	return blink

func aim_head(target:Vector2,delta:float,primary:bool) -> void:
	# Hold the previous turn briefly on a fresh target. A critically damped
	# rotation brings the chin around after the faster eye movement.
	var span:=maxf(.0,delta-delay_left)
	delay_left=maxf(.0,delay_left-delta)
	if span<=.0:return
	var w:=12.4 if primary else 10.9
	var offset_turn:=head_turn-target
	var force:=turn_rate+w*offset_turn
	var decay:=exp(-w*span)
	var next:=target+(offset_turn+span*force)*decay
	turn_rate=((turn_rate-w*span*force)*decay).limit_length(3.14)
	head_turn=head_turn.move_toward(next,3.14*span)

func look_at_mark(mark:Vector3,delta:float,head_weight:float,acting:String,_scene_time:float,primary:bool) -> void:
	var raw:=rig.get_bone_pose_rotation(head)
	if was_adjusted and raw.is_equal_approx(saved_final):
		raw=saved_base
		rig.set_bone_pose_rotation(head,raw)
	var active:=mark.is_finite() and head_weight>.001 and mark.distance_squared_to(eyes_world())>.0001
	# Stage marks sit 70 mm forward of the head pivot. Aim from the
	# corneas, and settle on the lower lid of a nearby, shorter listener.
	# Keep distant targets and the glance at joined hands unchanged.
	var target:=mark
	if active:
		var sight:=mark-eyes_world()
		var near_face:=attention*(1.-smoothstep(.95,1.62,sight.length()))
		var below:=smoothstep(.012,.064,-sight.y)*(1.-smoothstep(.22,.36,-sight.y))
		target.y-=.016*near_face*below
	var aim:=eye_line(target) if active else Vector2.ZERO
	if absf(aim.x)>2.87 and absf(head_turn.x)>.05:aim.x=signf(head_turn.x)*absf(aim.x)
	if aim.distance_squared_to(aim_previous)>.038 and active:
		delay_left=HEAD_DELAY
	aim_previous=aim
	var turn:=Vector2.ZERO
	if active:
		var share:=clampf(.48+.24*head_weight+.05*attention,.0,.82)
		var yaw_limit:=lerpf(.405,.714,head_weight)
		turn.x=clampf(aim.x*share,-yaw_limit,yaw_limit)
		turn.y=clampf(aim.y*(share-.025),-.404,.32)
	aim_head(turn,delta,primary)
	var local:=rig.get_bone_global_pose(head).basis.orthonormalized()*head_rest.inverse()
	# The answer take bows through the eyeline in its first second. Let
	# the nod continue at the neck and keep a small head arc centred on
	# a close partner. Looking down at an object retains the complete arc.
	var pitch:=head_turn.y
	if active and attention>.01:
		var from_eye:=target-eyes_world()
		var elevation:=atan2(from_eye.y,Vector2(from_eye.x,from_eye.z).length())
		var near:=1.-smoothstep(1.37,2.42,from_eye.length())
		var contact:=near*attention*(1.-smoothstep(.28,.52,absf(elevation)))
		var forward:=rig.global_basis.orthonormalized()*local.z
		var present:=asin(clampf(forward.y,-1.,1.))
		var centre:=.72*elevation
		var arc:=centre+.086*tanh((present+pitch-centre)/.086)
		pitch+=clampf(arc-present-pitch,-.24,.24)*.91*contact
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(head)).basis.get_rotation_quaternion()
	var swivel:=Quaternion(Vector3.UP,head_turn.x)*Quaternion(local.x,-pitch)
	saved_base=raw
	saved_final=(parent.inverse()*swivel*parent*raw).normalized()
	rig.set_bone_pose_rotation(head,saved_final)
	was_adjusted=true
	# Actual head-space residual, after the neck, torso and clip have all
	# contributed. A small refixation stays inside the listener's face.
	next_fixation-=delta
	if next_fixation<=.0:
		next_fixation=random.randf_range(.44,1.63)
		dart=Vector2(random.randf_range(-.013,.013),random.randf_range(-.008,.007))
	var residual:=Vector2.ZERO
	if active:
		var ray:=eye_line(target)
		var distance:=target.distance_to(eyes_world())
		var origin_factor:=distance/maxf(.2,distance-.034)
		residual=ray*clampf(origin_factor,1.,1.09)+dart
	gaze=gaze.lerp(residual,1.-exp(-delta*53.))
	fixation=Vector2(clampf(gaze.x/.33,-.806,.806),clampf(gaze.y/(.22 if gaze.y>.0 else .23),-.746,.688))
	var blink:=blink_weight(delta)
	var awake:=1.-blink
	shape("LookLeft",maxf(.0,fixation.x))
	shape("LookRight",maxf(.0,-fixation.x))
	# The vertical gaze shapes already move the lid margins with the iris.
	# Release them and the cheek tension as both lids close.
	shape("LookUp",maxf(.0,fixation.y)*awake)
	shape("LookDown",maxf(.0,-fixation.y)*awake)
	shape("Squint",(.028+.046*maxf(.0,-fixation.y)+(.074 if acting=="resolve" else .0))*awake)
	shape("Blink",blink)
	if blink>.0:
		shape("Smile",smile_level*.41*awake)
		shape("Focus",last[slots.Focus]*awake)
