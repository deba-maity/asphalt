extends SceneTree

const ASSETS := preload("res://mithila/space/assets.gd")
const PERFORMER := preload("res://mithila/space/performer.gd")
const TAKES := [
	["chapter/RestRama", 0.12], ["chapter/RestRama", 1.65],
	["chapter/PaceRama", 0.13], ["chapter/PaceRama", 0.39], ["chapter/PaceRama", 0.74],
	["chapter/Answer", 0.86], ["chapter/Answer", 1.43],
	["road/Jog", 0.09], ["road/Jog", 0.30], ["road/Jog", 0.55],
]

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var actor := PERFORMER.new()
	root.add_child(actor)
	var cache: Dictionary = {}
	var wardrobe := ASSETS.files("rama", "road")
	var inputs := ["res://actors/rama.glb","res://actors/rama-head.glb","res://actors/portrait-skin.webp","res://actors/portrait-skin-normal.webp"]
	for i in wardrobe.size():
		cache[wardrobe[i]] = load(inputs[i] if i<inputs.size() else wardrobe[i])
	for path in [ASSETS.DIALOGUE, ASSETS.MOTION,ASSETS.ROAD_QUESTION,ASSETS.ROAD_STRIDE]:
		cache[path] = load(path)
	actor.assemble("rama", "road", cache)
	var poses: Array = []
	var performances: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	for cue in TAKES:
		# Let secondary motion and the transition from the preceding take settle.
		for step in 18:
			actor.pose(cue[0], cue[1], 0.)
			var answering: bool = cue[0] == "chapter/Answer"
			actor.spoken_line = 2 if answering else -1
			actor.finish_pose(1. / 48., cue[1], performances["road-2"] if answering else {}, cue[1], "warm", Vector3.INF)
		var bones: Dictionary = {}
		for i in actor.rig.get_bone_count():
			var transform := actor.rig.get_bone_global_pose(i) * actor.rig.get_bone_global_rest(i).affine_inverse()
			var columns: Array = []
			for v: Vector3 in [transform.basis.x, transform.basis.y, transform.basis.z, transform.origin]:
				columns.append([v.x, v.y, v.z])
			bones[str(actor.rig.get_bone_name(i))] = columns
		poses.append({"take": cue[0], "time": cue[1], "bones": bones})
	var destination := ProjectSettings.globalize_path("res://../tools/cache/ram-road/poses.json")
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
