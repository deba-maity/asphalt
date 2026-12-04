extends RefCounted

# Preserve the pose seen on the last frame of a run, turn, stop, or reach. The offset decays
# in pose space independently of stride distance, even when the actor brakes to a standstill.
const BONES:=["pelvis","spine_01","spine_02","spine_03","neck_01","Head","clavicle_l","clavicle_r",
	"upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","hand_l","hand_r","thigh_l","thigh_r",
	"calf_l","calf_r","foot_l","foot_r","ball_l","ball_r"]
var rig: Skeleton3D
var ids:=PackedInt32Array()
var start: Array[Quaternion]=[]
var offset: Array[Quaternion]=[]
var clean: Array[Quaternion]=[]
var pelvis_from:=Vector3.ZERO
var pelvis_offset:=Vector3.ZERO
var pelvis_clean:=Vector3.ZERO
var duration:=0.
var time:=0.
var pending:=false
var applied:=false

func bind(skeleton: Skeleton3D) -> void:
	rig=skeleton
	for label in BONES: ids.append(rig.find_bone(label))
	start.resize(ids.size())
	offset.resize(ids.size())
	clean.resize(ids.size())

func begin(seconds: float) -> void:
	for i in ids.size(): start[i]=rig.get_bone_pose_rotation(ids[i])
	pelvis_from=rig.get_bone_pose_position(ids[0])
	restore()
	duration=seconds
	time=0.
	pending=true

func restore() -> void:
	if not applied: return
	for i in ids.size(): rig.set_bone_pose_rotation(ids[i],clean[i])
	rig.set_bone_pose_position(ids[0],pelvis_clean)
	applied=false

func sample(delta: float) -> void:
	if duration<=0.: return
	if pending:
		for i in ids.size(): offset[i]=(start[i]*rig.get_bone_pose_rotation(ids[i]).inverse()).normalized()
		pelvis_offset=pelvis_from-rig.get_bone_pose_position(ids[0])
		pending=false
	var u:=clampf(time/duration,0.,1.)
	var weight:=1.-smoothstep(0.,1.,u)
	if weight<=.0001:
		duration=0.
		return
	for i in ids.size():
		clean[i]=rig.get_bone_pose_rotation(ids[i])
		rig.set_bone_pose_rotation(ids[i],(Quaternion.IDENTITY.slerp(offset[i],weight)*clean[i]).normalized())
	pelvis_clean=rig.get_bone_pose_position(ids[0])
	rig.set_bone_pose_position(ids[0],pelvis_clean+pelvis_offset*weight)
	applied=true
	time+=delta
