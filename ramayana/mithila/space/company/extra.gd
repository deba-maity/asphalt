extends RefCounted

# A background actor samples the same clock as the encounter and its
# MultiMesh substitute. Pausing or restoring a checkpoint does not desync
# shoulder motion, objects held in the hands, and the following stride.
const Library = preload("res://mithila/space/company/library.gd")
var model: Node3D
var player: AnimationPlayer
var rig: Skeleton3D
var neck: int
var legs := PackedInt32Array()
var length := 1.
var stature := 1.

func fit(root: Node3D, key: String, full := false) -> bool:
	model = Library.create(key, not full)
	if not model: return false
	var players := model.find_children("*", "AnimationPlayer", true, false)
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or rigs.is_empty() or not players.front().has_animation("Watch"):
		model.free()
		return false
	root.add_child(model)
	model.add_to_group("campaign_extra")
	player = players.front()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Watch")
	player.advance(0.)
	length = player.current_animation_length
	stature = Library.profile(key).h
	rig = rigs.front()
	model.set_meta(&"foot_rig",rig)
	neck = rig.find_bone("neck_01")
	for side in ["_l", "_r"]:
		for bone in ["thigh", "calf", "foot"]:
			legs.append(rig.find_bone(bone + side))
	if legs.has(-1): legs.clear()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return true

func play(at: Transform3D, t: float, phase := 0., stride := 0., nod := 0.) -> void:
	model.show()
	model.transform = at.scaled_local(Vector3.ONE / stature)
	# Ease through both ends of these non-looping performance studies.
	var position := length * (.5 - .496 * cos(t * PI / length))
	player.seek(position, true)
	if neck >= 0 and nod > .001:
		var q := rig.get_bone_pose_rotation(neck)
		rig.set_bone_pose_rotation(neck, (q * Quaternion(Vector3.RIGHT, .091 * nod)).normalized())
	if stride < .001 or legs.is_empty(): return
	plant(0, fposmod(phase, 1.), stride)
	plant(3, fposmod(phase + .5, 1.), stride)

func stand(at: Vector3, facing: Vector3, t: float, nod := 0.) -> void:
	var direction := facing-at
	var yaw := atan2(direction.x,direction.z)
	play(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*stature),at),t,0.,0.,nod)

func plant(start: int, cycle: float, weight: float) -> void:
	var hip := legs[start]
	var knee := legs[start + 1]
	var foot := legs[start + 2]
	var a := rig.get_bone_global_pose(hip).origin
	var b := rig.get_bone_global_pose(knee).origin
	var ankle := rig.get_bone_global_pose(foot)
	var c := ankle.origin
	# A stance phase moves back by exactly the distance covered on the
	# lane. Ease the toe through the return arc clear of the floor.
	var swing := clampf((cycle - .54) / .46, 0., 1.)
	var lift := sin(PI * swing)
	var step := .27 - cycle + smoothstep(0., 1., swing)
	var landing := Vector3(.113 if start == 0 else -.113, c.y + lift * .073, step - .055)
	var goal := c.lerp(landing, weight)
	var one := a.distance_to(b)
	var two := b.distance_to(c)
	var reach := clampf(a.distance_to(goal), absf(one - two) + .001, one + two - .001)
	var axis := a.direction_to(goal)
	var forward := Vector3.BACK.slide(axis).normalized()
	var extension := (one * one - two * two + reach * reach) / (2. * reach)
	var bent := axis * extension + forward * sqrt(maxf(.0, one * one - extension * extension))
	var move := Quaternion((b - a).normalized(), bent.normalized())
	orient(hip, Basis(move) * rig.get_bone_global_pose(hip).basis)
	var lower := rig.get_bone_global_pose(knee)
	var from := lower.origin.direction_to(rig.get_bone_global_pose(foot).origin)
	var turn := Quaternion(from, (axis * reach - bent).normalized())
	orient(knee, Basis(turn) * lower.basis)
	orient(foot, Basis(Vector3.RIGHT, .19 * lift * weight) * ankle.basis)

func orient(index: int, target: Basis) -> void:
	var basis := rig.get_bone_global_pose(rig.get_bone_parent(index)).basis
	rig.set_bone_pose_rotation(index, (basis.inverse() * target).orthonormalized().get_rotation_quaternion())
