extends "res://scripts/face_performance.gd"
# Chapter I only. Keep the text and audio as the source of time, including
# when a line is skipped, replayed or interrupted by a scene change.
var atlas: Dictionary
var rate:=60.
var fitted:=PackedByteArray()
var mouth_index:=PackedInt32Array()
var sample_a:=0
var sample_b:=0
var sample_t:=0.
var speaking:=false
var current_signature:=""
var quiet_time:=0.
var held_blink:=-1.
var blink_age:=2.34
var started_blink:=false
var allow_blink:=false
var pause_threshold:=2.80
var release_energy:=0.
var intent:=0.
var smile:=0.
var consider:=0.
var listening:=0.
var clock:=0.
var close_lids:=0.
var lifting:=0.
var corners:=0.
var attention:=.0
var orientation:=Vector2.ZERO
var fixation:=Vector2.ZERO

const RAMA=preload("res://mithila/space/promise/rama_cues.gd")
var beats:Array=[]
var role:=""
var line_emotion:=Vector3.ZERO
const DISCOVERY:="3dca0011ecc037de7e6aba68f7ddc8770cf994b8dd19ed033539eb4b4c7036d8"
const PROMISE:="7cf36f1f146e46cda510e971b5c4f0a18f1e83b582ffea78e05edd013a7d8c65"
const INVITATION:="60adb25eedc22083201d843af65e0b23dea560c836ca1499e229a37cfc438326"
const REMEMBER:="bcd0db5a2a8890f9189050a4a7a32f2b3f7b7a657b8d20a93b81fc31beb9cbe9"
const QUIET:="c1ec45ee9f31139d135d175dfb7c9e388e7ec8b18befdc6db2417aefc9a75d10"
var shade:=Vector3.ZERO
const CHILDHOOD:="72a2ae10946528aa2a4ac50abd6052cd277e5b2017af8ddd552353b507a6a821"
var remembering:=0.
var thought:=0.
var doubt:=0.

var shape_material:ShaderMaterial
var web_shapes:=false

func bind(skeleton: Skeleton3D,mesh: MeshInstance3D,identity: String) -> void:
	super.bind(skeleton,mesh,identity)
	if not mesh.mesh.has_meta("deltas"):return
	web_shapes=true
	var names:PackedStringArray=mesh.mesh.get_meta("channels")
	last.resize(names.size())
	last.fill(0.)
	for i in names.size():slots[names[i]]=i
	for i in mouth_slots.size():mouth_slots[i]=slots.get("Mouth%02d"%i,-1)

func install() -> void:
	if not web_shapes:return
	shape_material=face.material_override
	shape_material.set_shader_parameter("expression_rows",ImageTexture.create_from_image(face.mesh.get_meta("deltas")))
	shape_material.set_shader_parameter("expression_factor",1.0/float(face.mesh.get_meta("delta_scale",1.0)))
	shape_material.set_shader_parameter("has_expressions",true)
	submit()

func submit() -> void:
	if shape_material:shape_material.set_shader_parameter("speech_weights",last)

# The listening performance adds to the same expression channels as a
# spoken line. Leave the timed lips and tongue entirely with the voice.
func add_expression(label:String,value:float,limit:float)->void:
	var index:int=slots.get(label,-1)
	if index<0 or absf(value)<.002:return
	write_slot(index,clampf(last[index]+value,.0,limit))

func respond(response)->void:
	if response.weight<.002:return
	var brows:Vector3=response.face_pose
	var effort:Vector3=response.breath_pose
	var smile_shift:=brows.z*(1.-envelope*.42)
	add_expression("Notice",brows.x,.87)
	add_expression("Concern",brows.y,.76)
	add_expression("Welcome",smile_shift,.81)
	add_expression("Smile",smile_shift*.58,.48)
	add_expression("Squint",maxf(.0,smile_shift)*.32+effort.x*.29,.53)
	add_expression("Focus",effort.x,.63)
	add_expression("Loss",effort.y,.91)
	add_expression("Breath",effort.z*(1.-envelope*.82),.49)
	if response.closing>.003:
		add_expression("Blink",response.closing,1.)
		blink_age=.0

func prepare(library: Resource,identity:String="") -> void:
	role=identity
	atlas=library.get_meta("fitted")
	rate=float(library.get_meta("rate"))
	mouth_index.resize(last.size())
	mouth_index.fill(-1)
	for i in range(1,mouth_slots.size()):
		var index:=mouth_slots[i]
		if index>=0: mouth_index[index]=i-1

func cue() -> void:
	super.cue()
	quiet_time=0.
	current_signature=""
	fitted=PackedByteArray()

func write_slot(index: int,value: float) -> void:
	# Reuse the existing sparse slot writes. The original dialogue
	# implementation remains the fallback for a newly recorded line.
	if index>=0 and not fitted.is_empty() and mouth_index[index]>=0:
		var channel:=mouth_index[index]
		value=lerpf(float(fitted[sample_a+channel]),float(fitted[sample_b+channel]),sample_t)/255.
	if web_shapes:
		if index>=0 and absf(last[index]-value)>=.0035:last[index]=value
		return
	super.write_slot(index,value)

func speak(delta: float,scene_time: float,line_time: float,voice: Dictionary,acting: String,primary: bool) -> void:
	var signature: String=voice.get("key","") if primary else ""
	if current_signature!=signature:
		current_signature=signature
		if role=="rama":beats=RAMA.BEATS.get(signature,[])
		fitted=atlas.get(signature,PackedByteArray())
		quiet_time=0.
		release_energy=0.
		cursor=0
	if not fitted.is_empty():
		@warning_ignore("integer_division")
		var end:=fitted.size()/14-1
		var frame:=clampf(line_time*rate,0.,float(end))
		sample_a=floori(frame)*14
		sample_b=mini(end*14,sample_a+14)
		sample_t=frame-floorf(frame)
	var audible:=primary and not voice.is_empty()
	if speaking and not audible:
		# An interrupted word can end on a value below the sparse write
		# threshold. Clear the whole mouth once on the return to listening.
		for index in mouth_slots:
			if index<0 or last[index]==.0:continue
			last[index]=.0
			if not web_shapes:face.set_blend_shape_value(index,.0)
	speaking=audible
	# The short cached track overrides the raw tongue and lip weights. Let
	# the parent continue to drive the other expression slots from the audio.
	super.speak(delta,scene_time,line_time,voice,acting,primary)
	clock+=delta
	if held_blink>=0.:
		held_blink+=delta
		if held_blink>.32:held_blink=-1.
	var emphasising:=speaking and envelope>.23
	if emphasising:
		quiet_time=0.
		release_energy=maxf(envelope,release_energy)
	else:
		quiet_time+=delta
		if release_energy>.65 and quiet_time>.164 and held_blink<0.:
			if since_refocus>1.51 and blink_age>pause_threshold:
				held_blink=0.
				since_refocus=0.
			release_energy=0.
	var ease:=1.-exp(-delta*7.)
	listening=lerpf(listening,0. if speaking else 1.,ease)
	intent=lerpf(intent,envelope if speaking else .0,1.-exp(-delta*5.6))
	var gentle:=acting in ["tender","vow"]
	var open:=1.-smoothstep(.16,.82,intent)
	smile=lerpf(smile,(.32 if acting=="vow" else (.19 if gentle else .073))*(.68+.32*open),ease)
	consider=lerpf(consider,clampf(.046+.069*intent+.082*listening*(1. if gentle else .31),.0,.26),ease)
	corners=lerpf(corners,smile*(.89+.11*sin(clock*2.6+offset)),ease)
	lifting=lerpf(lifting,consider*(.80+.20*sin(clock*1.6)),ease)
	if acting in ["warm","vow","tender"]:
		shape("Concern",lifting)
		shape("Smile",corners*.49)
		shape("Welcome",clampf(smile*1.46+.068*open,.0,.56))

	if role=="rama":
		answer(signature,line_time,delta,acting,open)
	if role in ["sita","vishvamitra","janaka"]:
		measured_phrase(signature,line_time,delta,acting,open)
	if role=="sita" and acting=="wonder":
		# Let the surprise subside before she smiles. Keep the jaw quiet
		# here so the intake of breath is not read as another line.
		var recover:=smoothstep(1.23,2.87,line_time)
		shape("Notice",.66-.55*recover)
		shape("Concern",.255*(1.-recover))
		shape("Welcome",.43*recover)
		shape("Smile",.21*recover)
		shape("Breath",.32*phrase_shape(line_time,.16,.65,1.14,1.88))
		remembering=phrase_shape(line_time,1.51,1.595,1.634,1.763)
	if role=="lakshmana":
		# The brows anticipate the second line of thought. When he waits
		# for an answer let the sharper edge of the expression recede.
		var query:=.0
		var lift:=.0
		if signature=="4ad9b7b991d9db47581737cc61b7d0dedd32b67bd50f1caa55e790b7613e4c55":
			query=smoothstep(2.22,2.49,line_time)*(1.-smoothstep(2.94,3.43,line_time))
			lift=smoothstep(3.64,4.19,line_time)*(1.-smoothstep(4.63,5.16,line_time))
		thought=lerpf(thought,.061+.071*listening+.08*intent+.42*query+line_emotion.x,1.-exp(-11.8*delta))
		doubt=lerpf(doubt,.069*intent+.26*lift+line_emotion.y,1.-exp(-9.1*delta))
		shape("Notice",thought)
		shape("Concern",doubt+lifting)
		if acting in ["warm","vow","tender"]:
			shape("Welcome",clampf(smile*1.34+.025*open+.131*query+line_emotion.z,.0,.61))
			shape("Smile",clampf(corners*.49+.65*line_emotion.z,.0,.40))

func answer(key:String,t:float,dt:float,mood:String,soft:float) -> void:
	# The eyebrows lead a question. Let the corners of the mouth follow
	# after a short pause, softening them while the lips form a syllable.
	var goal:=RAMA.sample(beats,t) if not key.is_empty() else Vector3.ZERO
	shade.x=lerpf(shade.x,goal.x,1.-exp(-15.*dt))
	shade.y=lerpf(shade.y,goal.y,1.-exp(-11.4*dt))
	shade.z=lerpf(shade.z,goal.z,1.-exp(-8.27*dt))
	var closed:=phrase_shape(t,.63,.781,1.137,1.359) if key==RAMA.LISTEN else .0
	remembering=lerpf(remembering,closed,1.-exp(-dt*35.))
	if mood not in ["warm","vow","tender"]:return
	var warm:=shade.z*(1.-.31*envelope)
	shape("Notice",clampf(.024+.04*intent+shade.x,.0,.53))
	shape("Concern",clampf(lifting+shade.y,.0,.386))
	shape("Welcome",clampf(smile*1.28+.04*soft+warm,.0,.68))
	shape("Smile",clampf(corners*.43+.57*warm,.0,.315))
	shape("Steady",clampf(-.89*warm,.0,.116))

func phrase_shape(t:float,begin:float,peak:float,hold:float,end:float) -> float:
	return smoothstep(begin,peak,t)*(1.-smoothstep(hold,end,t))

func measured_phrase(key:String,t:float,dt:float,mood:String,soft:float) -> void:
	# Brows, concern and warmth. Let a gesture persist across a pause
	# and let an interrupted sentence return gently to listening.
	var goal:=Vector3.ZERO
	match key:
		DISCOVERY:
			goal.x=.34*phrase_shape(t,.08,.36,.91,1.44)+.16*phrase_shape(t,3.51,3.85,4.31,4.92)
			goal.y=.17*phrase_shape(t,1.46,1.89,2.51,3.17)
			goal.z=.245*phrase_shape(t,3.12,3.89,4.95,5.52)
		PROMISE:
			goal.x=.15*phrase_shape(t,.12,.47,.96,1.52)
			goal.y=.31*phrase_shape(t,3.07,3.71,4.67,5.81)
			goal.z=.14*phrase_shape(t,.52,1.43,2.36,3.33)-.32*phrase_shape(t,2.89,3.46,4.78,6.21)
		INVITATION:
			goal.x=.13*phrase_shape(t,.12,.34,.59,.97)
			goal.z=.22*phrase_shape(t,.24,.78,1.91,2.63)
		REMEMBER:
			goal.x=.27*phrase_shape(t,.24,.58,1.36,2.46)
			goal.z=.31*phrase_shape(t,.74,1.85,3.23,3.91)
		QUIET:
			goal.z=.14*phrase_shape(t,.11,.49,1.05,1.66)-.13*smoothstep(1.36,2.35,t)
			goal.y=.13*phrase_shape(t,.51,.9,1.45,2.38)
	# On "with my eyes shut", recall the sounds of the empty hall.
	var closed:=phrase_shape(t,2.98,3.106,3.431,3.624) if key==CHILDHOOD else .0
	remembering=lerpf(remembering,closed,1.-exp(-dt*38.))
	shade=shade.lerp(goal,1.-exp(-dt*10.2))
	if mood not in ["warm","vow","tender"]:return
	shape("Notice",clampf(.044+.059*intent+shade.x+line_emotion.x,.0,.69))
	shape("Concern",clampf(lifting+shade.y+line_emotion.y,.0,.57))
	var welcome:=smile*1.45+.051*soft+shade.z+line_emotion.z
	var expression:=corners*.45+.43*(shade.z+line_emotion.z)
	if role=="sita":
		# Her neutral mouth has a natural lift. Let the corners relax as
		# she shapes each vowel and bring them back when she listens.
		welcome*=.49-.21*envelope
		expression*=.44-.16*envelope
		if mood=="vow":
			# Carry the expression into her cheeks between syllables.
			# The vow track remains in charge of the lips during speech.
			var quiet:=listening*soft
			var warmth:=quiet*maxf(.0,line_emotion.z)
			welcome+=.03*quiet+.137*warmth
			expression+=.055*quiet+.106*warmth
	shape("Welcome",clampf(welcome,.0,.67))
	shape("Smile",clampf(expression,.0,.38))

func eye_line(mark:Vector3)->Vector2:
	var axes:=rig.global_basis.orthonormalized()*rig.get_bone_global_pose(head).basis.orthonormalized()*head_rest.inverse()
	var v:=axes.inverse()*(mark-eyes_world()).normalized()
	return Vector2(atan2(v.x,v.z),atan2(v.y,Vector2(v.x,v.z).length()))

func attend(mark:Vector3,dt:float,weight:float,acting:String)->void:
	if weight<.004:
		orientation=Vector2.ZERO
		fixation=Vector2.ZERO
		return
	# Read the actual head direction after the take, the listening pose
	# and the first head turn. Let the eyes find a new target first.
	var gap:=eye_line(mark)
	var yaw:=gap.x*.53+signf(gap.x)*maxf(.0,absf(gap.x)-.324)*.47
	var pitch:=gap.y*.62
	if role=="sita":
		# When Rama stands above her, allow the eyes to finish the
		# upward glance. Keep the head level through the spoken gesture.
		var look:=rig.global_basis.orthonormalized()*rig.get_bone_global_pose(head).basis.orthonormalized()*head_rest.inverse()
		var lift:=asin(clampf(look.z.y,-1.,1.))
		var upward:=smoothstep(-.094,.14,gap.y+lift)
		pitch-=upward*((.132 if acting=="vow" else .054)+.42*maxf(.0,lift))
	var desired:=Vector2(clampf(yaw,-.384,.384),clampf(pitch,-.231,.294))*weight
	var trail:=orientation.lerp(desired,1.-exp(-dt*8.4))
	orientation=orientation.move_toward(trail,2.67*dt)
	if orientation.length_squared()>.000002:
		var x:Vector3=(rig.get_bone_global_pose(head).basis.orthonormalized()*head_rest.inverse()).x
		var parent:=rig.get_bone_global_pose(rig.get_bone_parent(head)).basis.get_rotation_quaternion()
		var twist:=Quaternion(Vector3.UP,orientation.x)*Quaternion(x,-orientation.y)
		saved_final=(parent.inverse()*twist*parent*saved_final).normalized()
		rig.set_bone_pose_rotation(head,saved_final)
	var ray:=eye_line(mark)
	# Each painted dome turns .33 radians sideways, .22 up or .23 down
	# at full shape weight. Respect the usable aperture of the eyelids.
	var target:=Vector2(clampf(ray.x/.33,-.814,.814),clampf(ray.y/(.22 if ray.y>.0 else .23),-.776,.698))
	if role=="sita":
		# Her open upper lid leaves a smaller margin for a high gaze.
		# Above this arc the iris slips under the lid before the head turns.
		target.y=minf(target.y,.617 if acting=="vow" else .521)
	fixation=fixation.lerp(target,1.-exp(-dt*43.))
	var base:=Vector2(clampf(gaze.x/.59,-.81,.81),clampf(gaze.y/.53,-.77,.63))
	var eye:=base.lerp(fixation,weight*.953)
	shape("LookLeft",maxf(.0,eye.x))
	shape("LookRight",maxf(.0,-eye.x))
	shape("LookUp",maxf(.0,eye.y))
	shape("LookDown",maxf(.0,-eye.y))

func look_at_mark(mark: Vector3,delta: float,head_weight: float,acting: String,scene_time: float,primary: bool) -> void:
	if not mark.is_finite():return
	# A short glance to the listener's nearer eye or mouth returns to the
	# eye line before the next phrase. Limit the angle at gameplay distances.
	var ray:=mark-eyes_world()
	var distance:=ray.length()
	var near:=1.-smoothstep(2.04,4.34,distance)
	var side:=Vector3.UP.cross(ray).normalized()
	var cycle:=fposmod(clock+offset,4.87)
	var glance:=smoothstep(.61,.713,cycle)*(1.-smoothstep(1.15,1.26,cycle))
	var down:=smoothstep(2.84,2.939,cycle)*(1.-smoothstep(3.164,3.273,cycle))
	var hold:=.56+.44*listening
	var look:=mark+side*(.031*glance-.012)*near
	look.y-=.057*down*near*hold
	super.look_at_mark(look,delta,head_weight,acting,scene_time,primary)
	attend(look,delta,attention if head_weight>.001 else .0,acting)
	if role=="sita" and acting=="vow":
		# Raise the lower lid with the cheek after the base gaze has settled.
		add_expression("Squint",.189*listening*maxf(.0,line_emotion.z),.21)
	var blink_index: int=slots.get("Blink",-1)
	if blink_index<0:return
	var rest:=.029+.041*listening*near+.025*maxf(0.,-gaze.y)
	if role=="sita":rest*=.34
	close_lids=lerpf(close_lids,rest,1.-exp(-6.2*delta))
	var blink:=maxf(eyelid(held_blink),last[blink_index])
	blink_age+=delta
	if blink>.009 and not started_blink:
		started_blink=true
		allow_blink=blink_age>2.15 or (acting=="alarm" and blink_age>.28)
		if allow_blink:
			blink_age=0.
			pause_threshold=3.15+.48*sin(clock*1.293+offset)
	if blink<=.009:started_blink=false
	if not allow_blink:blink=0.
	if remembering>.001:
		blink=maxf(blink,remembering)
		blink_age=.0
	shape("Blink",lerpf(close_lids,1.,clampf(blink,0.,1.)))
