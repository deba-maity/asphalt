extends RefCounted

var skeleton: Skeleton3D
var joints:=PackedInt32Array()
var supports:=PackedInt32Array()
var reference: Array[Quaternion]=[]

func bind(rig: Skeleton3D) -> void:
	skeleton=rig
	for side in ["l","r"]:
		for segment in ["upperarm_","lowerarm_","hand_"]:
			var name_: String=segment+side
			var support:=rig.find_bone("Bend_"+name_)
			if support<0: continue
			var joint:=rig.find_bone(name_)
			joints.append(joint)
			supports.append(support)
			reference.append(rig.get_bone_rest(joint).basis.get_rotation_quaternion())

func sample() -> void:
	for i in joints.size():
		var bend:=skeleton.get_bone_pose_rotation(joints[i])
		skeleton.set_bone_pose_rotation(supports[i],reference[i].slerp(bend,.5))
		skeleton.set_bone_pose_position(supports[i],skeleton.get_bone_pose_position(joints[i]))
