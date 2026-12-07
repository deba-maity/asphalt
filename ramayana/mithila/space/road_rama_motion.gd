extends RefCounted

var upper_chest: int
var neck: int
var head: int
var turn := Vector2.ZERO
var previous_base: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var previous_output: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var rig: Skeleton3D
var question: Animation
var arm := PackedInt32Array()
var gesture_time := 0.
var gesture_weight := 0.
var silk := PackedInt32Array()
var support := PackedInt32Array()
var silk_rest: Array[Quaternion] = []
var source_rest: Array[Basis] = []
var previous: Array[Vector2] = []
var bends: Array[Vector2] = []
var rates: Array[Vector2] = []
var warm := false

func bind(skeleton: Skeleton3D, take: Animation) -> void:
	rig=skeleton
	question=take
	upper_chest=rig.find_bone("spine_03")
	neck=rig.find_bone("neck_01")
	head=rig.find_bone("Head")
	for i in question.get_track_count():
		arm.append(rig.find_bone(question.track_get_path(i).get_concatenated_subnames()))
	for label in ["RoadSilkThigh","RoadSilkCalf"]:
		var joint:=rig.find_bone(label)
		if joint<0: continue
		var parent:=rig.get_bone_parent(joint)
		silk.append(joint)
		support.append(parent)
		silk_rest.append(rig.get_bone_rest(joint).basis.get_rotation_quaternion())
		source_rest.append(rig.get_bone_global_rest(parent).basis.inverse())
		previous.append(Vector2.ZERO)
		bends.append(Vector2.ZERO)
		rates.append(Vector2.ZERO)

func attend(dt: float, mark: Vector3, speed: float, pivoting: bool) -> Vector3:
	# Look towards the person who has the floor. While moving, keep the gaze within
	# sight of the route. Eyes change target first, then the neck, then the chest.
	var origin:=rig.get_bone_global_pose(head).origin + Vector3(0., .09, .065)
	var direction:=rig.to_local(mark)-origin
	if direction.length_squared()<.00001: direction=Vector3.BACK
	var yaw:=atan2(direction.x,direction.z)
	var pitch:=atan2(direction.y,maxf(.001,Vector2(direction.x,direction.z).length()))
	var moving:=smoothstep(.30,2.65,speed)
	var limit:=lerpf(1.05,.34,moving)
	if pivoting: limit=.20
	var desired:=clampf(yaw,-limit,limit)
	var target:=Vector2(desired*.14,desired*.19)
	var settle:=maxf(0.,dt)
	turn.x=lerpf(turn.x,target.x,1.-exp(-3.9*settle))
	turn.y=lerpf(turn.y,target.y,1.-exp(-7.4*settle))
	# The ribs carry the raised arm forward. His chin lifts slightly as he
	# finishes the question and both shoulders return with the hand.
	var offer:=gesture_weight*smoothstep(.26,.82,gesture_time)
	share_turn(upper_chest,turn.x+.058*offer,.027*offer,0)
	share_turn(neck,turn.y,-.021*offer,1)
	var ray:=Basis(Vector3.UP,desired)*Vector3(0.,tan(clampf(pitch,-.32,.30)),1.)
	return rig.to_global(origin+ray.normalized()*3.)

func share_turn(joint: int, yaw: float, pitch: float, slot: int) -> void:
	var base:=rig.get_bone_pose_rotation(joint)
	# Some takes omit the neck rotation. Remove the last additive pose on those frames.
	if base.is_equal_approx(previous_output[slot]): base=previous_base[slot]
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(joint)).basis.get_rotation_quaternion()
	var turn_in_rig:=Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)
	var result:=(parent.inverse()*turn_in_rig*parent*base).normalized()
	rig.set_bone_pose_rotation(joint,result)
	previous_output[slot]=result
	previous_base[slot]=base

func act(dt: float, line: int, speech_time: float, intensity: float) -> void:
	var target:=0.
	if line==2:
		gesture_time=clampf(speech_time,0.,question.length)
		target=smoothstep(.02,.36,gesture_time)*(1.-smoothstep(1.74,question.length-.025,gesture_time))*intensity
	else:
		gesture_time=minf(question.length,gesture_time+dt)
	# Blend out from the last sampled hand when a player advances the line early.
	gesture_weight=move_toward(gesture_weight,target,maxf(0.,dt)*(5.5 if target<gesture_weight else 8.))
	if gesture_weight<.0001: return
	for i in arm.size():
		var joint:=arm[i]
		var pose:=question.rotation_track_interpolate(i,gesture_time)
		rig.set_bone_pose_rotation(joint,rig.get_bone_pose_rotation(joint).slerp(pose,gesture_weight))

func settle_silk(dt: float) -> void:
	# Two short critically damped bends carry the thigh's acceleration into the free
	# hem. All the decoration moves with the same vertices as the brocade.
	var reset:=not warm or dt<=.0001 or dt>.14
	for k in silk.size():
		var axes:=rig.get_bone_global_pose(support[k]).basis*source_rest[k]
		var orientation:=Vector2(atan2(axes.y.z,axes.y.y),atan2(axes.y.x,axes.y.y))
		var angular_velocity:=Vector2.ZERO
		if not reset:
			angular_velocity=Vector2(angle_difference(previous[k].x,orientation.x),
				angle_difference(previous[k].y,orientation.y))/dt
		previous[k]=orientation
		var amount:=.048 if k==0 else .032
		var target:=(-angular_velocity*amount).limit_length(.087 if k==0 else .062)
		if reset:
			bends[k]=Vector2.ZERO
			rates[k]=Vector2.ZERO
		else:
			var frequency:=15. if k==0 else 12.
			var offset:=bends[k]-target
			var term:=rates[k]+frequency*offset
			var decay:=exp(-frequency*dt)
			bends[k]=target+(offset+term*dt)*decay
			rates[k]=(rates[k]-frequency*dt*term)*decay
		var pose:=Quaternion.from_euler(Vector3(bends[k].x,.14*bends[k].y,-bends[k].y))
		rig.set_bone_pose_rotation(silk[k],(silk_rest[k]*pose).normalized())
	warm=true
