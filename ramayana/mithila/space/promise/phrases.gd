extends RefCounted
# Perform an authored phrase over the existing walk or listening pose.
# The local joint keys do not take ownership of the legs or root.
var phrases:Dictionary
var rig:Skeleton3D
var spine:int
var neck:int
var head:int
var joints:=PackedInt32Array()
var clean:Array[Quaternion]=[]
var previous:=PackedInt32Array()
var held:=false
var take:Animation
var keys:=PackedFloat32Array()
var score:=PackedFloat32Array()
var gesture:=PackedFloat32Array()
var signature:=""
var at:=0.
var influence:=0.
var step_weight:=0.
var withdrawal:=-1.
var weight_out:=0.
var last_time:=0.
var attention:=Vector2.ZERO
var emotion:=Vector3.ZERO
var drum_arm:=-1
var drum_wrist:=-1

func bind(skeleton:Skeleton3D,library:Resource,drummer:bool=false) -> void:
	if drummer:
		drum_arm=skeleton.find_bone("upperarm_r")
		drum_wrist=skeleton.find_bone("hand_r")
	rig=skeleton
	phrases=library.get_meta("lines")
	spine=rig.find_bone("spine_03")
	neck=rig.find_bone("neck_01")
	head=rig.find_bone("Head")
	score.resize(8)

func available(voice:Dictionary) -> bool:
	return phrases.has(voice.get("key",""))

func restore() -> void:
	if not held:return
	for i in previous.size():rig.set_bone_pose_rotation(previous[i],clean[i])
	held=false

func begin(key:String) -> void:
	signature=key
	var row:Array=phrases[key]
	take=row[0]
	keys=row[1]
	gesture=row[2] if row.size()>2 else PackedFloat32Array()
	joints.resize(take.get_track_count())
	for i in joints.size():
		var name:=take.track_get_path(i).get_concatenated_subnames()
		joints[i]=rig.find_bone(name)
	previous=joints.duplicate()
	previous.append(spine)
	previous.append(neck)
	clean.resize(previous.size())
	influence=0.

func release() -> void:
	signature=""
	take=null
	influence=0.
	attention=Vector2.ZERO
	emotion=Vector3.ZERO

func lean(joint:int,turn:float,pitch:float,roll:float) -> void:
	var frame:=rig.get_bone_global_pose(rig.get_bone_parent(joint)).basis.get_rotation_quaternion()
	var tilt:=Quaternion(Vector3.UP,turn)*Quaternion(Vector3.RIGHT,pitch)*Quaternion(Vector3.BACK,roll)
	var base:=rig.get_bone_pose_rotation(joint)
	rig.set_bone_pose_rotation(joint,(frame.inverse()*tilt*frame*base).normalized())

func perform(delta:float,voice:Dictionary,stamp:float,mark:Vector3,moving:bool) -> Vector3:
	var key:String=voice.get("key","")
	var active:=phrases.has(key)
	if active and signature!=key:begin(key)
	if not take:return mark
	# Late arrival and line advance use the same curves. On an early skip
	# soften the reach at its current angle and return to the listener.
	if active:at=clampf(stamp,.0,take.length)
	step_weight=lerpf(step_weight,1. if moving else .0,1.-exp(-9.*delta))
	var target:=.0
	if active:
		target=smoothstep(.0,.21,at)*(1.-smoothstep(take.length-.58,take.length,at))
		target*=1.-.34*step_weight
	if active:
		withdrawal=-1.
		influence=lerpf(influence,target,1.-exp(-21.*delta))
	else:
		if withdrawal<.0:
			withdrawal=.0
			weight_out=influence
			last_time=at
		withdrawal+=delta
		at=minf(take.length,last_time+.079*(1.-exp(-withdrawal/.079)))
		influence=weight_out*(1.-smoothstep(.0,.472,withdrawal))
	if not active and influence<.001:
		release()
		return mark
	for i in previous.size():
		clean[i]=rig.get_bone_pose_rotation(previous[i])
	held=true
	# A folded hand follows its partner until the gesture departs. The
	# eye line and the rest of the body may anticipate the arm movement.
	var reach:=influence
	if gesture.size()==4:
		reach*=smoothstep(gesture[0],gesture[1],at)*(1.-smoothstep(gesture[2],gesture[3],at))
	for i in joints.size():
		var q:=take.rotation_track_interpolate(i,at)
		rig.set_bone_pose_rotation(joints[i],clean[i].slerp(q,reach))
	@warning_ignore("integer_division")
	var end:=keys.size()/8-1
	var sample_at:=at*float(end)/take.length
	var first:=mini(floori(sample_at),end)
	var second:=mini(first+1,end)
	for k in 8:
		score[k]=lerpf(keys[first*8+k],keys[second*8+k],sample_at-float(first))*influence
	emotion=Vector3(score[5],score[6],score[7])
	attention=Vector2(score[0],score[1])
	lean(spine,score[2],score[3]*.72,score[4]*.21)
	lean(neck,.0,score[3]*.46,score[4]*.86)
	# The drum sits between the low resting hand and some of the
	# gestures across the river. Carry the returning hand up and over
	# the rim, even if the line was cut short in mid-sentence.
	if drum_arm>=0 and not joints.is_empty() and reach>.0 and reach<1.:
		var arc:=4.*reach*(1.-reach)
		var pose:=rig.get_bone_global_pose(drum_arm)
		var wrist:=rig.get_bone_global_pose(drum_wrist).origin
		var axis:=(wrist-pose.origin).cross(Vector3(-.91,.41,.0)).normalized()
		var mount:=rig.get_bone_global_pose(rig.get_bone_parent(drum_arm)).basis.get_rotation_quaternion()
		var rot:=Quaternion(axis,.196*arc)
		rig.set_bone_pose_rotation(drum_arm,(mount.inverse()*rot*mount*rig.get_bone_pose_rotation(drum_arm)).normalized())
	if attention.length_squared()<.000001:return mark
	var origin:=rig.get_bone_global_pose(head).origin+Vector3(.0,.075,.074)
	var ray:=rig.to_local(mark)-origin
	var distance:=maxf(.21,ray.length())
	var yaw:=clampf(atan2(ray.x,ray.z)+attention.x,-.93,.93)
	var pitch:=clampf(asin(clampf(ray.y/distance,-1.,1.))+attention.y,-.43,.40)
	var dir:=Basis(Vector3.UP,yaw)*Vector3(0.,tan(pitch),1.)
	return rig.to_global(origin+dir.normalized()*distance)
