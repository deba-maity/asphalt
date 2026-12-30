extends RefCounted

# Only the rendered actor changes here. Combat owns the distance,
# direction, clearance checks and timing of the dodge.
const Footwork = preload("res://mithila/space/footwork.gd")
var footwork := Footwork.new()
var target: Skeleton3D
var quiver: int
var sling: MeshInstance3D
var strap: Transform3D

func bind(rig: Skeleton3D) -> void:
	target = rig
	footwork.bind(target)
	quiver = target.find_bone("TravelQuiver")

func release() -> void:
	if is_instance_valid(sling): sling.transform = strap
	sling = null

func sample(actor) -> void:
	var phase: float = actor.roll_age / actor.ROLL_SECONDS
	# Drive off the trailing foot before lowering the shoulder. The
	# fitted trousers need space between the sit bone and the heel.
	var load := smoothstep(.135,.244,phase)*(1.-smoothstep(.244,.322,phase))
	var shoulder := smoothstep(.304,.393,phase)*(1.-smoothstep(.455,.514,phase))
	var lift := Vector3.UP*(.101*load+.013*shoulder)
	if lift.y > .0:
		var hip := footwork.hip_joint
		var parent := target.get_bone_global_pose(footwork.hip_parent).basis
		target.set_bone_pose_position(hip,target.get_bone_pose_position(hip)+parent.inverse()*lift)
	tuck(actor)
	var sweep := smoothstep(.343,.492,phase)*(1.-smoothstep(.61,.817,phase))
	if quiver >= 0 and sweep > .0: pivot_case(sweep)
	if not is_instance_valid(sling) and actor.rig.has_meta(&"slung_bow"):
		sling = actor.rig.get_meta(&"slung_bow",null)
		if sling: strap = sling.transform
	if sling: carry(actor.rig,lift,sweep)

func pivot_case(weight: float) -> void:
	# The leather suspension rolls onto the outside of the shoulder.
	# Tip the bottom of the case up as the archer takes weight on his back.
	var pose := target.get_bone_global_pose(quiver)
	pose.origin.x -= .113*weight
	var end := pose.basis*Vector3(.239,-.363,.093)
	var limit := .091-pose.origin.y
	if end.y < limit:
		var axis := end.cross(Vector3.UP)
		var pitch := asin(clampf(limit/end.length(),-1.,1.))-asin(end.normalized().y)
		if axis.length_squared()>.000001:
			pose.basis = Basis(axis.normalized(),pitch)*pose.basis
	target.set_bone_global_pose(quiver,pose)

func carry(source: Skeleton3D, lift: Vector3, sweep: float) -> void:
	# Ease the longbow around the strap, laying it across the outside
	# shoulder as that side passes the floor. A drawn bow has its own rig.
	if not sling.visible or (lift.is_zero_approx() and sweep <= .0):
		sling.transform = strap
		return
	var hook: BoneAttachment3D = sling.get_parent()
	var pivot := source.get_bone_global_pose(hook.bone_idx)
	var pose := pivot*strap
	var across := Vector3(-.675,.0,-.738).normalized()
	var flat := Basis(Vector3.UP,across,Vector3.UP.cross(across))
	pose.origin += lift + Vector3.LEFT*.197*sweep
	pose.basis = pose.basis.slerp(flat,sweep)
	var box := sling.get_aabb()
	var span := (Transform3D(pose.basis,Vector3.ZERO)*box).position.y
	pose.origin.y = maxf(pose.origin.y,.006-span)
	sling.transform = pivot.affine_inverse()*pose

func tuck(actor: Node3D) -> void:
	# Leave room for the calf and the trouser fold during the shoulder roll.
	# Ease into the bend so the ankle follows a continuous arc.
	for side in footwork.legs.size():
		var joints := footwork.legs[side]
		var knee := joints[1]
		var down := target.get_bone_pose_position(knee).normalized()
		var turn := target.get_bone_pose_rotation(knee)
		var shin := turn * target.get_bone_pose_position(joints[2]).normalized()
		var angle := down.angle_to(shin)
		var depth := maxf(.0,angle-deg_to_rad(116.))
		if depth > .0:
			var open := depth-deg_to_rad(16.)*tanh(depth/deg_to_rad(16.))
			var lift := Quaternion.IDENTITY.slerp(Quaternion(shin,down),open/angle)
			target.set_bone_pose_rotation(knee,(lift*turn).normalized())
		var low := minf(footwork.mark(side,true).y,footwork.mark(side,false).y)
		var rise := actor.global_position.y+.01-low
		if rise > .0: footwork.translate_sole(side,Vector3.UP*rise)
