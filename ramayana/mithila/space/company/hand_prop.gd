extends Node3D

# The source skeleton directs the performance. Use the final character's
# wrist after its shoulder, forearm twist and reach limits have been applied.
static func mount(item:Node3D, script:Script) -> void:
	item.set_script(script)
	item.process_priority = 74
	item.set_process(true)

func palm(person, left:bool) -> Transform3D:
	var cast = person.get_node_or_null("CampaignCast")
	var rig:Skeleton3D = cast.motion.target if cast and cast.motion else person.rig
	var i := rig.find_bone("hand_l" if left else "hand_r")
	return rig.global_transform * rig.get_bone_global_pose(i)
