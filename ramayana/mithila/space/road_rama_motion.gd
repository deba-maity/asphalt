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
var gesture_rate := 0.
var silk := PackedInt32Array()
var support := PackedInt32Array()
var silk_rest: Array[Quaternion] = []
var source_rest: Array[Basis] = []
var previous: Array[Vector2] = []
var bends: Array[Vector2] = []
var rates: Array[Vector2] = []
var warm := false
var last_heading := 0.
var last_speed := 0.
var inclination := 0.

var cue:=2

func bind(skeleton: Skeleton3D, take: Animation, line_index:int=2) -> void:
	cue=line_index
	rig=skeleton
	question=take
	upper_chest=rig.find_bone("spine_03")
	neck=rig.find_bone("neck_01")
	head=rig.find_bone("Head")
	for i in question.get_track_count():
		arm.append(rig.find_bone(question.track_get_path(i).get_concatenated_subnames()))
	bind_silk(rig)

func bind_silk(skeleton:Skeleton3D)->void:
	rig=skeleton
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
	var turn_amount:=.058*offer
	var forward:=.027*offer
	var inquiry:=0.
	var tilt:=0.
	if cue==0:
		var breath:=smoothstep(1.72,2.21,gesture_time)*(1.-smoothstep(2.34,2.70,gesture_time))
		var ask:=smoothstep(2.31,2.84,gesture_time)*(1.-smoothstep(4.03,4.91,gesture_time))
		turn_amount=offer*(.042+.058*ask-.073*breath)
		forward=offer*(.019+.033*breath-.013*ask)
		inquiry=offer*(.057*breath-.071*ask)
		tilt=offer*(-.032+.103*ask)
	share_turn(upper_chest,turn.x+turn_amount,forward,0)
	# A small inclination follows the glance and releases through the neck.
	# Keep the head level for the running cycle and the fast pivot takes.
	var listen:=turn.y*.15*(1.-moving)*(0. if pivoting else 1.)
	inclination=lerpf(inclination,listen,1.-exp(-4.8*settle))
	share_turn(neck,turn.y,-.031*offer+inquiry,1,inclination+tilt)
	var ray:=Basis(Vector3.UP,desired)*Vector3(0.,tan(clampf(pitch,-.32,.30)),1.)
	return rig.to_global(origin+ray.normalized()*3.)

func share_turn(joint: int, yaw: float, pitch: float, slot: int, roll: float=0.) -> void:
	var base:=rig.get_bone_pose_rotation(joint)
	# Some takes omit the neck rotation. Remove the last additive pose on those frames.
	if base.is_equal_approx(previous_output[slot]): base=previous_base[slot]
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(joint)).basis.get_rotation_quaternion()
	var turn_in_rig:=Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)*Quaternion(Vector3.BACK,roll)
	var result:=(parent.inverse()*turn_in_rig*parent*base).normalized()
	rig.set_bone_pose_rotation(joint,result)
	previous_output[slot]=result
	previous_base[slot]=base

func release_turn() -> void:
	# Take the additive gaze out before the new pose blend records its
	# starting frame. Otherwise it gets added a second time on the cut.
	if rig.get_bone_pose_rotation(upper_chest).is_equal_approx(previous_output[0]):
		rig.set_bone_pose_rotation(upper_chest,previous_base[0])
	if rig.get_bone_pose_rotation(neck).is_equal_approx(previous_output[1]):
		rig.set_bone_pose_rotation(neck,previous_base[1])

func act(dt: float, line: int, speech_time: float, intensity: float) -> void:
	var target:=0.
	if line==cue:
		gesture_time=clampf(speech_time,0.,question.length)
		var settle:=4.46 if cue==0 else 1.74
		var end:=5.127 if cue==0 else question.length-.025
		target=smoothstep(.02,.36,gesture_time)*(1.-smoothstep(settle,end,gesture_time))*intensity
	else:
		gesture_time=minf(question.length,gesture_time+dt)
	# Blend out from the last sampled hand when a player advances the line early.
	# Let the visible arm continue through a speed change. The driving
	# intensity can change in one tick, but the hand has momentum.
	var w:=21. if target>gesture_weight else 15.75
	if dt>.18:
		gesture_rate=.0
		gesture_weight=target
	else:
		var error:=gesture_weight-target
		var gain:=gesture_rate+error*w
		var step:=maxf(.0,dt)
		var decay:=exp(-w*step)
		var value:=target+(error+step*gain)*decay
		gesture_rate=(gesture_rate-w*step*gain)*decay
		gesture_weight=clampf(value,gesture_weight-5.38*step,gesture_weight+7.95*step)
		gesture_weight=clampf(gesture_weight,.0,1.)
	if gesture_weight<.0001: return
	for i in arm.size():
		var joint:=arm[i]
		var pose:=question.rotation_track_interpolate(i,gesture_time)
		rig.set_bone_pose_rotation(joint,rig.get_bone_pose_rotation(joint).slerp(pose,gesture_weight))

func settle_silk(dt: float, speed: float,phase:=.0,rolling:=false) -> void:
	# The free edge hangs on the right. A pivot carries it forward or back
	# even when neither leg swings. Brake and let the hem continue forward.
	var reset:=not warm or dt<=.0001 or dt>.14
	var forward:=rig.global_basis.z
	var heading:=atan2(forward.x,forward.z)
	var carry:=Vector2.ZERO
	if not reset:
		var spin:=clampf(angle_difference(last_heading,heading)/dt,-7.,7.)
		var acceleration:=clampf((speed-last_speed)/dt,-13.,12.)
		var wake:=smoothstep(.34,5.51,speed)
		# Airflow lifts the free edge off the right thigh. The fold sags
		# through the next contact and peels outward on a sharp turn.
		var flutter:=wake*(.059*sin(TAU*phase-.391)+.029*sin(TAU*2.*phase+.617))
		carry=Vector2(.011*acceleration+.013*spin+.193*wake+flutter,
			.037*wake+.0022*spin*spin+.009*spin)
	last_heading=heading
	last_speed=speed
	# The calf is a separate child of the leg. Transfer part of the upper
	# fold's motion to it, sampled at the midpoint of this step.
	var upper:=Vector2.ZERO
	for k in silk.size():
		var axes:=rig.get_bone_global_pose(support[k]).basis*source_rest[k]
		var orientation:=Vector2(atan2(axes.y.z,axes.y.y),atan2(axes.y.x,axes.y.y))
		var angular_velocity:=Vector2.ZERO
		if not reset:
			angular_velocity=Vector2(angle_difference(previous[k].x,orientation.x),
				angle_difference(previous[k].y,orientation.y))/dt
		previous[k]=orientation
		var target:=(-angular_velocity*(.042 if k==0 else .026)).limit_length(.19)
		if k==0:
			upper=bends[k]
			target+=carry*.69
		else:
			target+=carry+.38*upper
		target=target.limit_length((.172 if k==0 else .272) if not rolling else .092)
		if reset:
			bends[k]=Vector2.ZERO
			rates[k]=Vector2.ZERO
		else:
			var frequency:=19.1 if k==0 else 15.6
			var damping:=.67 if k==0 else .536
			var decay:=damping*frequency
			var damped:=sqrt(frequency*frequency-decay*decay)
			var c:=cos(dt*damped)
			var s:=sin(dt*damped)/damped
			var offset:=bends[k]-target
			var loss:=exp(-decay*dt)
			bends[k]=target+loss*(offset*c+(rates[k]+offset*decay)*s)
			rates[k]=loss*(rates[k]*c-(rates[k]*decay+offset*frequency*frequency)*s)
		if k==0: upper=(upper+bends[k])*.5
		var pose:=Quaternion.from_euler(Vector3(bends[k].x,.14*bends[k].y,-bends[k].y))
		rig.set_bone_pose_rotation(silk[k],(silk_rest[k]*pose).normalized())
	warm=true
