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
var arms := PackedInt32Array()
var hips: int
var chest: int
var pelvis_base: Vector3
var sinking := .0
var shifted := false
var depth := 1.
var sandals := false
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
	hips = rig.find_bone("pelvis")
	chest = rig.find_bone("spine_01")
	# Some costume fits change width and depth independently. The lane
	# phase is measured in units of height, even on the broader rigs.
	depth = rig.global_basis.y.length() / rig.global_basis.z.length()
	sandals = model.find_child("Bound sandals*", true, false) != null
	for side in ["_l", "_r"]:
		for bone in ["thigh", "calf", "foot"]:
			legs.append(rig.find_bone(bone + side))
		for bone in ["upperarm", "lowerarm", "hand"]:
			arms.append(rig.find_bone(bone + side))
	if legs.has(-1) or hips < 0 or chest < 0: legs.clear()
	if arms.has(-1): arms.clear()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return true

func play(at: Transform3D, t: float, phase := 0., stride := 0., nod := 0.) -> void:
	model.show()
	model.transform = at.scaled_local(Vector3.ONE / stature)
	# Ease through both ends of these non-looping performance studies.
	var position := length * (.5 - .496 * cos(t * PI / length))
	# Watch always keys rotations but omits constant pelvis positions.
	if shifted:
		rig.set_bone_pose_position(hips, pelvis_base)
		shifted = false
	player.seek(position, true)
	if neck >= 0 and nod > .001:
		var q := rig.get_bone_pose_rotation(neck)
		rig.set_bone_pose_rotation(neck, (q * Quaternion(Vector3.RIGHT, .091 * nod)).normalized())
	if stride < .001 or legs.is_empty(): return
	stride = minf(stride, 1.)
	transfer_weight(phase, stride)
	plant(0, fposmod(phase, 1.), stride)
	plant(3, fposmod(phase + .5, 1.), stride)

func transfer_weight(phase: float, weight: float) -> void:
	pelvis_base = rig.get_bone_pose_position(hips)
	shifted = true
	var angle := phase * TAU
	var across := sin(angle - .17)
	var reach := cos(angle - .09)
	var down := .5 + .5 * cos(2. * angle - .29)
	var pose := rig.get_bone_global_pose(hips)
	sinking = (.011 + .034 * down) * weight
	pose.origin += Vector3(weight * .028 * across, -sinking, weight * .006 * sin(2. * angle))
	pose.basis = Basis(Vector3.UP, -.079 * reach * weight) * pose.basis
	rig.set_bone_global_pose(hips, pose)
	# Turn the shoulders back over the travelling hip. The loaded hands
	# and their prop fittings stay together in the original Watch pose.
	var counter := Basis.from_euler(Vector3(.028, .136 * reach, .027 * across) * weight)
	orient(chest, counter * rig.get_bone_global_pose(chest).basis)
	if neck >= 0:
		var steady := Basis.from_euler(Vector3(-.021, -.045 * reach, -.02 * across) * weight)
		orient(neck, steady * rig.get_bone_global_pose(neck).basis)
	for j in range(0, arms.size(), 3):
		var hand := rig.get_bone_global_pose(arms[j + 2]).origin
		var free := weight * (1. - smoothstep(.99, 1.115, hand.y))
		if free < .001: continue
		var side := 1. if j == 0 else -1.
		var lead := .19 * side * cos(angle + .08) * free
		var elbow := (.075 * side * cos(angle - .44) - .053) * free
		orient(arms[j], Basis(Vector3.RIGHT, lead) * rig.get_bone_global_pose(arms[j]).basis)
		orient(arms[j + 1], Basis(Vector3.RIGHT, elbow) * rig.get_bone_global_pose(arms[j + 1]).basis)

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
	var swing := clampf((cycle - .555) / .445, 0., 1.)
	var lift := sin(PI * swing)
	var step := .27 - cycle + smoothstep(0., 1., swing)
	var tip := smoothstep(.325, .593, cycle) * (1. - smoothstep(.604, .84, cycle))
	var strike := 1. - smoothstep(.0, .118, cycle) + smoothstep(.845, .975, cycle)
	var turn := Basis(Vector3.RIGHT, .399 * tip - .117 * strike)
	var pivot := Vector3(.0, -.074, .24 if tip > .0 else -.008)
	if sandals: pivot = Vector3(.0, -.09, .26 if tip > .0 else -.014)
	var side := 1. if start == 0 else -1.
	var ankle_y := .17 if sandals else .152
	var landing := Vector3(side * (.101 + .014 * lift), ankle_y + lift * .049, step * depth - .09)
	landing += pivot - turn * pivot
	# The ankle has already moved with the hip. Blend from the unshifted
	# floor height when coming into or out of a walk.
	c.y += sinking
	var goal := c.lerp(landing, weight)
	var one := a.distance_to(b)
	var two := b.distance_to(ankle.origin)
	var reach := clampf(a.distance_to(goal), absf(one - two) + .001, one + two - .001)
	var axis := a.direction_to(goal)
	var forward := Vector3.BACK.slide(axis).normalized()
	var extension := (one * one - two * two + reach * reach) / (2. * reach)
	var bent := axis * extension + forward * sqrt(maxf(.0, one * one - extension * extension))
	var move := Quaternion((b - a).normalized(), bent.normalized())
	orient(hip, Basis(move) * rig.get_bone_global_pose(hip).basis)
	var lower := rig.get_bone_global_pose(knee)
	var from := lower.origin.direction_to(rig.get_bone_global_pose(foot).origin)
	var bend := Quaternion(from, (axis * reach - bent).normalized())
	orient(knee, Basis(bend) * lower.basis)
	var flat := Basis.from_euler(Vector3(-.20124 if sandals else -.209, side * .105, .0)) * rig.get_bone_global_rest(foot).basis
	orient(foot, ankle.basis.orthonormalized().slerp((turn * flat).orthonormalized(), weight))

func orient(index: int, target: Basis) -> void:
	var basis := rig.get_bone_global_pose(rig.get_bone_parent(index)).basis
	rig.set_bone_pose_rotation(index, (basis.inverse() * target).orthonormalized().get_rotation_quaternion())
