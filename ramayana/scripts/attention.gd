extends RefCounted

var rig: Skeleton3D
var neck: int
var parent: int
var yaw:=0.
var pitch:=0.
var clean:=Quaternion.IDENTITY
var last:=Quaternion.IDENTITY
var applied:=false

func bind(skeleton: Skeleton3D) -> void:
	rig=skeleton
	neck=rig.find_bone("neck_01")
	if neck>=0: parent=rig.get_bone_parent(neck)

func look_at_point(target: Vector3,weight: float,delta: float) -> void:
	if neck<0 or (weight<=0. and not applied): return
	var base:=rig.get_bone_pose_rotation(neck)
	if applied and base.is_equal_approx(last): base=clean
	var at:=rig.get_bone_global_pose(neck).origin
	var direction:=rig.to_local(target)-at
	var horizontal:=Vector2(direction.x,direction.z).length()
	var aim_yaw:=clampf(atan2(direction.x,direction.z),-.71,.71)*weight
	var aim_pitch:=clampf(-atan2(direction.y,maxf(.01,horizontal)),-.26,.43)*weight
	var follow:=1.-exp(-delta*6.6)
	yaw=lerpf(yaw,aim_yaw,follow)
	pitch=lerpf(pitch,aim_pitch,follow)
	clean=base
	if weight<=0. and absf(yaw)+absf(pitch)<.001:
		rig.set_bone_pose_rotation(neck,base)
		yaw=0.
		pitch=0.
		applied=false
		return
	var axis:=rig.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	var turn:=Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)
	last=(axis.inverse()*turn*axis*base).normalized()
	rig.set_bone_pose_rotation(neck,last)
	applied=true
