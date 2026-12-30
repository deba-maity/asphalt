extends RefCounted

# Several roles share the travelling drummer or piper as their driver.
# During an unoccupied pause, sample the courtier's own shoulder and arm
# performance. Foot placement, dialogue and gaze stay on the live actor.
var clip: Animation
var channels := PackedInt32Array()
var joints := PackedInt32Array()
var side := PackedInt32Array()
var mix := [0.,0.]
var phase := 0.
var start := true
var thumb := -1
var middle := -1
var seated_queen := false
var prayer := false
var sockets := PackedInt32Array()
var translations := PackedInt32Array()

func bind(model: Node3D, rig: Skeleton3D, key: String) -> void:
	seated_queen = key == "Kaikeyi"
	prayer = key in ["BharataRegent","Sumitra"]
	if key in ["Manthara","Kaikeyi"]: thumb = rig.find_bone("thumb_02_r")
	if key == "Manthara": middle = rig.find_bone("middle_02_r")
	var player := model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if not player or not player.has_animation("Watch"): return
	clip = player.get_animation("Watch")
	phase = .001*(key.hash()%3000)
	for i in clip.get_track_count():
		var kind := clip.track_get_type(i)
		if kind != Animation.TYPE_ROTATION_3D and not (prayer and kind == Animation.TYPE_POSITION_3D): continue
		var path := clip.track_get_path(i)
		if not path.get_subname_count(): continue
		var bone := String(path.get_subname(0))
		if not bone.ends_with("_l") and not bone.ends_with("_r"): continue
		if bone.get_slice("_",0) not in ["clavicle","upperarm","lowerarm","hand","index","middle","ring","pinky","thumb"]: continue
		var id := rig.find_bone(bone)
		if id == -1: continue
		if kind == Animation.TYPE_POSITION_3D:
			if bone.begins_with("clavicle_"):
				sockets.append(id)
				translations.append(i)
			continue
		channels.append(i)
		joints.append(id)
		side.append(0 if bone.ends_with("_l") else 1)

func blend(actor, rig: Skeleton3D, free: bool, dt: float) -> void:
	if not clip: return
	var listening: bool = free and actor.motion in ["promise/RestDrummer","promise/RestPiper"]
	var step := 1. if start else dt*(5. if listening else 11.)
	start = false
	phase = fposmod(phase+dt*.75,clip.length*2.)
	for j in 2:
		var held: float = actor.rig.get_meta(&"contact_l" if j == 0 else &"contact_r",.0)
		mix[j] = minf(1.-held,move_toward(mix[j],1. if listening else .0,step)) if free else .0
	if mix[0]+mix[1] <= .0: return
	# The travelling driver has a different shoulder span. Put the
	# clavicles back on the fitted sockets before bringing palms together.
	var t := clip.length*(.5-.495*cos(PI*phase/clip.length))
	for i in sockets.size():
		var socket := sockets[i]
		var base := clip.position_track_interpolate(translations[i],t)
		var weight := power(rig.get_bone_name(socket).ends_with("_l"))
		rig.set_bone_pose_position(socket,rig.get_bone_pose_position(socket).lerp(base,weight))
	for i in channels.size():
		var amount := smoothstep(.0,1.,mix[side[i]])
		if amount <= .0: continue
		var turn := clip.rotation_track_interpolate(channels[i],t)
		var joint := joints[i]
		rig.set_bone_pose_rotation(joint,rig.get_bone_pose_rotation(joint).slerp(turn,amount).normalized())

func power(left: bool) -> float:
	return smoothstep(.0,1.,mix[0 if left else 1])

func resting_palm(rig: Skeleton3D, arm) -> Transform3D:
	var palm := rig.get_bone_global_pose(arm.wrist)
	if seated_queen and arm.left:
		# Stay above the gathered sari at the hip until her knees unfold.
		var lap := 1. - smoothstep(.74,.972,palm.origin.y)
		palm.origin += Vector3(.009,.032,.041)*lap
	return palm

func fingers(rig: Skeleton3D) -> void:
	# Ease the thumb web when the piper's original pinch is handed to
	# the railing and bangle poses. Manthara's fist opens on her walk.
	if thumb >= 0:
		var turn := rig.get_bone_pose_rotation(thumb)
		var weight := smoothstep(.061,.133,-turn.z*signf(turn.w))
		var release := Quaternion(.042,.028,-.067,.996).normalized()
		rig.set_bone_pose_rotation(thumb,turn.slerp(release,weight).normalized())
	if middle >= 0:
		var turn := rig.get_bone_pose_rotation(middle)
		var flex := 2.*acos(clampf(absf(turn.w),.0,1.))
		if flex > .656:
			rig.set_bone_pose_rotation(middle,Quaternion.IDENTITY.slerp(turn,.656/flex).normalized())
