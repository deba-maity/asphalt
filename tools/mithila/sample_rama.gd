extends SceneTree

const ASSETS := preload("res://mithila/space/assets.gd")
const PERFORMER := preload("res://mithila/space/performer.gd")
const TAKES := [
	["chapter/RestRama", 0.76], ["chapter/PaceRama", 0.10], ["chapter/PaceRama", 0.57],
	["chapter/Answer", 1.30], ["chapter/CeremonialLift", 1.30],
	["chapter/CeremonialLift", 2.78], ["chapter/TakeHand", 2.15],
]

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var actor := PERFORMER.new()
	root.add_child(actor)
	var cache: Dictionary = {}
	for path in ASSETS.files("rama", "road") + [ASSETS.DIALOGUE, ASSETS.MOTION]:
		cache[path] = load(path)
	actor.assemble("rama", "road", cache)
	var poses: Array = []
	for cue in TAKES:
		# Let secondary motion and the transition from the preceding take settle.
		for step in 18:
			actor.pose(cue[0], cue[1], 0.)
			actor.finish_pose(1. / 48., cue[1], {}, 0., "warm", Vector3.INF)
		var bones: Dictionary = {}
		for i in actor.rig.get_bone_count():
			var transform := actor.rig.get_bone_global_pose(i) * actor.rig.get_bone_global_rest(i).affine_inverse()
			var columns: Array = []
			for v: Vector3 in [transform.basis.x, transform.basis.y, transform.basis.z, transform.origin]:
				columns.append([v.x, v.y, v.z])
			bones[str(actor.rig.get_bone_name(i))] = columns
		poses.append({"take": cue[0], "time": cue[1], "bones": bones})
	var destination := ProjectSettings.globalize_path("res://../tools/cache/rama-likeness/poses.json")
	DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
	var output := FileAccess.open(destination, FileAccess.WRITE)
	actor.free()
	if output == null:
		push_error("Could not write rig samples to " + destination)
		quit(1)
		return
	output.store_string(JSON.stringify(poses))
	output.close()
	quit()

