class_name PoseInterpolator
extends RefCounted

var previous_rot: Array[Quaternion]=[]
var current_rot: Array[Quaternion]=[]
var previous_pos: Array[Vector3]=[]
var current_pos: Array[Vector3]=[]
var ready: bool=false
# The shore rig moves only its pelvis in translation. Other callers can supply
# their moving joints or leave this empty to interpolate every joint.
var translation_bones := PackedInt32Array()
var moving_positions := PackedInt32Array()

func freeze() -> void:
	for i in current_rot.size():
		previous_rot[i]=current_rot[i]
		previous_pos[i]=current_pos[i]

func capture(rig: Skeleton3D, reset: bool=false) -> void:
	var count := rig.get_bone_count()
	if current_rot.size() != count:
		current_rot.resize(count)
		previous_rot.resize(count)
		current_pos.resize(count)
		previous_pos.resize(count)
		moving_positions=translation_bones.duplicate()
		if moving_positions.is_empty():
			for bone in count: moving_positions.append(bone)
		for bone in count:
			current_pos[bone]=rig.get_bone_pose_position(bone)
			previous_pos[bone]=current_pos[bone]
		reset=true
	var saved_rot := previous_rot
	var saved_pos := previous_pos
	previous_rot=current_rot
	previous_pos=current_pos
	current_rot=saved_rot
	current_pos=saved_pos
	for bone in count:
		current_rot[bone]=rig.get_bone_pose_rotation(bone)
	for bone in moving_positions:
		current_pos[bone]=rig.get_bone_pose_position(bone)
	if reset or not ready: freeze()
	ready=true
	sync_attachments(rig)

func display(rig: Skeleton3D, fraction: float) -> void:
	if not ready: return
	var weight=clampf(fraction,0,1)
	for bone in current_rot.size():
		rig.set_bone_pose_rotation(bone,previous_rot[bone].slerp(current_rot[bone],weight))
	for bone in moving_positions:
		rig.set_bone_pose_position(bone,previous_pos[bone].lerp(current_pos[bone],weight))
	rig.force_update_all_bone_transforms()
	sync_attachments(rig)

static func sync_attachments(rig: Skeleton3D) -> void:
	# Skeleton's normal attachment notification is deferred. Our custom pose
	# sampling is also used immediately by props and review/physics queries,
	# so keep attached armor and weapons coherent within this same pass.
	for child in rig.get_children():
		if child is BoneAttachment3D and not child.override_pose:
			child.on_skeleton_update()
