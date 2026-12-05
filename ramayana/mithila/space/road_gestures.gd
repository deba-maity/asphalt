extends RefCounted

var skeleton: Skeleton3D
var takes: Array[Animation]=[]
var bindings: Array[PackedInt32Array]=[]

func bind(rig: Skeleton3D,source: AnimationLibrary) -> void:
	skeleton=rig
	for line in 4:
		var take:=source.get_animation("RoadGesture"+str(line))
		takes.append(take)
		var joints:=PackedInt32Array()
		for track in take.get_track_count():
			joints.append(rig.find_bone(take.track_get_path(track).get_concatenated_subnames()))
		bindings.append(joints)

func sample(line: int,t: float,weight: float) -> void:
	if line<0 or takes.is_empty(): return
	var clip:=takes[line]
	var mix:=smoothstep(.16,.82,t)*(1.-smoothstep(clip.length-.93,clip.length-.12,t))*weight
	if mix<.002: return
	var joints:=bindings[line]
	for i in joints.size():
		var joint:=joints[i]
		if joint<0: continue
		var pose:=clip.rotation_track_interpolate(i,t)
		skeleton.set_bone_pose_rotation(joint,skeleton.get_bone_pose_rotation(joint).slerp(pose,mix))
