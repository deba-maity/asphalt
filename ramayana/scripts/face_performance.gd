extends RefCounted

var face: MeshInstance3D
var rig: Skeleton3D
var head: int
var head_rest:=Basis.IDENTITY
var slots: Dictionary={}
var last:=PackedFloat32Array()
var mouth_slots:=PackedInt32Array()
var weights:=PackedFloat32Array()
var offset:=0.
var gaze:=Vector2.ZERO
var head_turn:=Vector2.ZERO
var saved_base:=Quaternion.IDENTITY
var saved_final:=Quaternion.IDENTITY
var was_adjusted:=false
var envelope:=0.
var previous_time:=-1.
var cursor:=0
var last_aim:=Vector2.ZERO
var refocus_age:=1.
var since_refocus:=2.

func bind(skeleton: Skeleton3D,mesh: MeshInstance3D,identity: String) -> void:
	rig=skeleton
	face=mesh
	head=rig.find_bone("Head")
	head_rest=rig.get_bone_global_rest(head).basis.orthonormalized()
	last.resize(mesh.get_blend_shape_count())
	last.fill(-1.)
	for i in last.size(): slots[str(mesh.mesh.get_blend_shape_name(i))]=i
	for i in range(15): mouth_slots.append(slots.get("Mouth%02d"%i,-1))
	weights.resize(15)
	offset=fposmod(float(identity.hash())*.0091,7.83)

func write_slot(index: int,value: float) -> void:
	if index<0 or absf(last[index]-value)<.0035: return
	last[index]=value
	face.set_blend_shape_value(index,value)

func shape(label: String,value: float) -> void:
	write_slot(slots.get(label,-1),value)

func cue() -> void:
	cursor=0
	previous_time=-1.
	envelope=0.

func eyelid(t: float) -> float:
	return smoothstep(0.,.050,t)*(1.-smoothstep(.057,.173,t))

func eyes_world() -> Vector3:
	var pose:=rig.get_bone_global_pose(head)
	return rig.to_global(pose.origin+pose.basis.orthonormalized()*head_rest.inverse()*Vector3(0.,.092,.070))

func look_at_mark(mark: Vector3,delta: float,head_weight: float,acting: String,scene_time: float,primary: bool) -> void:
	if not mark.is_finite(): return
	var raw:=rig.get_bone_pose_rotation(head)
	if was_adjusted and raw.is_equal_approx(saved_final): raw=saved_base
	rig.set_bone_pose_rotation(head,raw)
	var pose:=rig.get_bone_global_pose(head)
	var axes: Basis=rig.global_basis.orthonormalized()*pose.basis.orthonormalized()*head_rest.inverse()
	var direction: Vector3=axes.inverse()*(mark-eyes_world()).normalized()
	var yaw:=clampf(atan2(direction.x,direction.z),-.74,.74)
	var pitch:=clampf(atan2(direction.y,maxf(.001,Vector2(direction.x,direction.z).length())),-.61,.48)
	var aim:=Vector2(yaw,pitch)
	var next:=Vector2(clampf(yaw,-.29,.29),clampf(pitch,-.20,.16))*head_weight
	head_turn=head_turn.lerp(next,1.-exp(-delta*(5.5 if primary else 4.4)))
	var world_y:=rig.global_basis.orthonormalized().inverse()*Vector3.UP
	var local_x:=rig.global_basis.orthonormalized().inverse()*axes.x
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(head)).basis.get_rotation_quaternion()
	saved_base=raw
	saved_final=(parent.inverse()*Quaternion(world_y,head_turn.x)*Quaternion(local_x,-head_turn.y)*parent*raw).normalized()
	rig.set_bone_pose_rotation(head,saved_final)
	was_adjusted=true
	# Eyes find a mark before the head settles. Small refixations occur at breaks in attention.
	var cycle:=fposmod(scene_time+offset,3.73)
	var refix:=smoothstep(.16,.24,cycle)*(1.-smoothstep(.48,.61,cycle))
	aim-=head_turn
	aim.x+=.029*refix*(1. if primary else -1.)
	gaze=gaze.lerp(aim,1.-exp(-delta*21.))
	refocus_age+=delta
	since_refocus+=delta
	if (aim-last_aim).length_squared()>.077 and since_refocus>1.85:
		refocus_age=0.
		since_refocus=0.
	last_aim=aim
	var eye:=Vector2(clampf(gaze.x/.59,-.81,.81),clampf(gaze.y/.53,-.77,.63))
	shape("LookLeft",maxf(0.,eye.x)); shape("LookRight",maxf(0.,-eye.x))
	shape("LookUp",maxf(0.,eye.y)); shape("LookDown",maxf(0.,-eye.y))
	var at:=fposmod(scene_time+offset,8.31)
	var blink:=maxf(eyelid(at-.29),eyelid(at-4.83))
	blink=maxf(blink,.72*eyelid(refocus_age-.035))
	if acting=="alarm": blink=maxf(blink,eyelid(at-5.17)*.73)
	shape("Blink",blink)
	shape("Squint",(.12 if acting=="resolve" else .035)+.048*maxf(0.,-eye.y))

func speak(delta: float,scene_time: float,line_time: float,voice: Dictionary,acting: String,primary: bool) -> void:
	var mouth: Array=voice.get("mouth",[])
	var playhead:=maxf(0.,line_time*24.)
	var i:=floori(playhead)
	var amp:=0.
	if primary and i<mouth.size():
		amp=lerpf(float(mouth[i]),float(mouth[mini(i+1,mouth.size()-1)]),playhead-i)/255.
		amp=smoothstep(.12,.99,amp)
	envelope=lerpf(envelope,amp,1.-exp(-delta*(27. if amp>envelope else 15.)))
	var listen:=smoothstep(.14,.69,line_time)
	var breath:=.5+.5*sin(scene_time*1.62+offset)
	var receive:=smoothstep(.20,1.49,line_time+.15*sin(offset))
	var release:=1.-.38*envelope
	var warmth:=.0
	if acting=="vow": warmth=(.42+.38*smoothstep(1.28,3.31,line_time)+.036*breath)*release
	elif acting=="warm": warmth=(.17+.16*receive)*release
	elif acting=="tender": warmth=(.17+.09*receive)*release
	var loss:=(.49+.29*receive+.058*breath)*release if acting=="loss" else .0
	var resolute:=(.36+.22*receive)*release if acting=="resolve" else .0
	var startled:=(.37+.46*receive*(1.-.62*smoothstep(1.65,3.25,line_time))) if acting in ["alarm","wonder"] else .0
	shape("Welcome",warmth)
	shape("Loss",loss)
	shape("Steady",resolute)
	shape("Notice",startled)
	shape("Focus",(.22 if acting=="alarm" else (.14 if acting=="resolve" else .015))*(.77+.23*listen))
	shape("Concern",(.23 if acting=="alarm" else (.11 if acting in ["loss","tender"] else .045))*(.81+.19*envelope))
	shape("Smile",.10*warmth*release)
	var now:=line_time*1000.
	var keys: Array=voice.get("shapes",[])
	if line_time<previous_time: cursor=0
	previous_time=line_time
	while cursor+2<keys.size() and float(keys[cursor+1])<now-79.: cursor+=3
	weights.fill(0.)
	if primary:
		var k:=cursor
		while k+2<keys.size() and float(keys[k])<=now+87.:
			var start:=float(keys[k]); var end:=float(keys[k+1]); var id:=int(keys[k+2])
			if id>0 and id<15:
				var gate:=smoothstep(start-87.,start+10.,now)*(1.-smoothstep(end-18.,end+77.,now))
				weights[id]=maxf(weights[id],gate)
			k+=3
	var sum:=0.
	for id in range(1,15): sum+=weights[id]
	var strength:=(.31+.51*envelope)/maxf(1.,sum*.92)
	for id in range(1,15): write_slot(mouth_slots[id],weights[id]*strength)
	shape("Breath",.030+.020*sin(scene_time*1.77+offset)+(.29 if keys.is_empty() else .088)*envelope)
