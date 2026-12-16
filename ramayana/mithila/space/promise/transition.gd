extends "res://scripts/trail_pose_blend.gd"
# Chapter I keeps the original tracking of the planted foot and pelvis.
# Carry the upper body through the change of locomotion independently so
# starting to run doesn't close every knuckle in a single frame.
var hinges:=PackedInt32Array()
var last:Array[Quaternion]=[]
var spin:=PackedVector3Array()
var carry:=PackedVector3Array()
var seen:=false
var arm_span:=.0
var digit_start:=0
var moving_change:=false
# Hands in contact with an instrument must not continue into its surface.
var carry_weight:=1.
var lifting_pipe:=0
var thumb_axis:=Vector3.FORWARD

func bind(skeleton:Skeleton3D) -> void:
	super.bind(skeleton)
	var hand:=skeleton.find_bone("hand_l")
	if hand>=0:thumb_axis=(skeleton.get_bone_global_rest(hand).basis.inverse()*Vector3.FORWARD).normalized()
	digit_start=ids.size()
	for side in ["_l","_r"]:
		for finger in ["index","middle","ring","pinky","thumb"]:
			for knuckle in ["_01","_02","_03"]:
				var joint:=rig.find_bone(finger+knuckle+side)
				if joint>=0:ids.append(joint)
	for i in digit_start:
		if BONES[i].begins_with("clavicle") or BONES[i].begins_with("hand") or "arm" in BONES[i]:
			hinges.append(i)
	start.resize(ids.size())
	offset.resize(ids.size())
	clean.resize(ids.size())
	last.resize(ids.size())
	spin.resize(ids.size())
	carry.resize(ids.size())

func begin(seconds:float) -> void:
	super.begin(seconds)
	arm_span=seconds
	if seconds<.03 or not seen:return
	if moving_change:arm_span=clampf(seconds*1.47,.183,.285)
	for i in hinges:
		start[i]=last[i]
		carry[i]=spin[i].limit_length(6.9)*carry_weight

func sample(delta:float) -> void:
	if pending and duration>0.:
		for i in ids.size():offset[i]=(start[i]*rig.get_bone_pose_rotation(ids[i]).inverse()).normalized()
		pelvis_offset=pelvis_from-rig.get_bone_pose_position(ids[0])
		pending=false
	elif duration>0.:
		# Keep the first sample at the old pose. Each later sample covers
		# the time since that pose was shown, even when the frame rate changes.
		time+=maxf(.0,delta)
	var duration_out:=maxf(duration,arm_span)
	if duration>0. and time<duration_out:
		var weight:=1.-smoothstep(.0,duration,time)
		var grip:=.0
		var oppose:=.0
		if lifting_pipe!=0:
			# The left hand releases the holes before the pipe descends,
			# or closes over them once the wrist reaches the raised tube.
			var u:=clampf(time/duration,.0,1.)
			if lifting_pipe<0:u=1.-u
			oppose=.398*smoothstep(.18,.553,u)*(1.-smoothstep(.743,1.,u))
			var arms:=smoothstep(.0,.822,u)
			var fingers:=smoothstep(.651,1.,u)
			weight=1.-arms if lifting_pipe>0 else arms
			grip=fingers if lifting_pipe>0 else 1.-fingers
		# The new take progresses even while its visible weight is small.
		# Fade towards that moving target. Let the old shoulder swing carry
		# on for a fraction of the step and run out before the blend ends.
		var amount:=smoothstep(.0,arm_span,time) if lifting_pipe==0 else 1.-weight
		var distance:=.072*(1.-exp(-time/.072))
		for i in ids.size():
			var key:=rig.get_bone_pose_rotation(ids[i])
			clean[i]=key
			var output:=key
			if i>=digit_start:
				var finger_weight:=grip if lifting_pipe!=0 and i<digit_start+15 else amount
				output=start[i].slerp(key,finger_weight)
				if i==digit_start+12 and oppose>.0:
					output=Quaternion(thumb_axis,oppose)*output
			elif i in hinges:
				var delta_angle:=carry[i]*distance
				var speed:=delta_angle.length()
				var initial:=start[i]
				if speed>.00001:initial=(Quaternion(delta_angle/speed,speed)*initial).normalized()
				output=initial.slerp(key,amount)
			elif weight>.00001:
				output=Quaternion.IDENTITY.slerp(offset[i],weight)*key
			rig.set_bone_pose_rotation(ids[i],output.normalized())
		pelvis_clean=rig.get_bone_pose_position(ids[0])
		rig.set_bone_pose_position(ids[0],pelvis_clean+pelvis_offset*weight)
		applied=true
	else:
		duration=.0
	for i in hinges:
		var current:=rig.get_bone_pose_rotation(ids[i])
		if seen and delta>.00001 and delta<.125:
			var rotation:=(current*last[i].inverse()).normalized()
			if rotation.w<0.:rotation=-rotation
			var vector:=Vector3(rotation.x,rotation.y,rotation.z)
			# Angle around the shortest arc in the local parent frame.
			var norm:=vector.length()
			var velocity:=vector*(2.*atan2(norm,rotation.w)/(delta*maxf(.000001,norm)))
			spin[i]=spin[i].lerp(velocity,1.-exp(-62.*delta))
		else:
			spin[i]=Vector3.ZERO
		last[i]=current
	seen=true
