extends RefCounted

# One keeper, reins and elephant for every member of the marching column.
# Sway the entire pair with the chest. The feet remain in the road frame.
const Library = preload("res://mithila/space/company/library.gd")
var model: Node3D
var player: AnimationPlayer
var rig: Skeleton3D
var upper: Array[Node3D] = []
var lower: Array[Node3D] = []
var chains := PackedInt32Array()
var inverse_size: Transform3D
var road: Transform3D
var length: float

func fit(parent: Node3D, role: String) -> bool:
	model = Library.create(role)
	if not model: return false
	parent.add_child(model)
	model.add_to_group("campaign_creature")
	# The seated keeper is built into the elephant scene. He shares
	# the animal's clock so both ends of each rein stay in the hands.
	var keeper := model.get_node_or_null("KnightRig")
	if keeper:
		keeper.set_meta("cast_key","Mahout")
		keeper.add_to_group("campaign_extra")
	var body := model.get_node("Body") as Node3D
	inverse_size = body.transform.affine_inverse()
	rig = body.get_node("Skeleton3D")
	for i in 14: chains.append(rig.find_bone("Proboscis %02d" % i))
	for key in ["gaja_shoulder", "gaja_shoulder2", "gaja_haunch", "gaja_haunch2"]:
		var leg: Node3D = body.get_node(key)
		upper.append(leg)
		lower.append(leg.get_child(0))
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player = model.get_node("AnimationPlayer")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Watch")
	player.advance(0.)
	length = player.current_animation_length
	return true

func sway(chest: Transform3D, rest: Transform3D, t: float, water: bool) -> Vector3:
	model.transform = chest * inverse_size
	road = chest.affine_inverse() * rest
	# Watch contains the keeper's grip, the two rein ends and the ear,
	# eyelid and trunk tracks. Sample it as a unit, even in paused shots.
	player.seek(length * (.5 - .499 * cos(t * PI / length)), true)
	for thigh in upper: thigh.visible = not water
	if water:
		# Keep the nostrils above the water. Lift first at the root, then
		# curl the free end up as a wave passes down the length of the trunk.
		for i in chains.size():
			var u := float(i) / 13.
			var arc := -.109 - .084 * cos(PI * u)
			if i == 0: arc = -.86
			arc += .016 * sin(t * 1.39 - u * 3.)
			rig.set_bone_pose_rotation(chains[i], Quaternion.from_euler(
					Vector3(arc, 0., .024 * cos(t * 1.31 + u * 2.))))
	return chest * rig.get_bone_global_pose(chains[13]).origin

func place_foot(index: int, hip: Transform3D, knee: Transform3D) -> void:
	upper[index].transform = road * hip
	lower[index].transform = hip.affine_inverse() * knee
