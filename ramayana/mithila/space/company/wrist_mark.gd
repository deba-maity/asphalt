extends "res://mithila/space/company/hand_prop.gd"

# The source pose controls the reach. Mount the welt after the visible
# forearm has been retargeted, including the final wrist twist.
var wearer: Node3D

func _process(_dt: float) -> void:
	if not visible or not is_instance_valid(wearer): return
	var cast = wearer.get_node_or_null("CampaignCast")
	var rig: Skeleton3D = cast.motion.target if cast and cast.motion else wearer.rig
	var hinge := rig.find_bone("lowerarm_l")
	if hinge < 0: return
	var elbow := rig.to_global(rig.get_bone_global_pose(hinge).origin)
	var joint := palm(wearer, true).origin
	var axis := joint.direction_to(elbow)
	if axis.is_zero_approx(): return
	global_transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), joint.lerp(elbow, .126))
