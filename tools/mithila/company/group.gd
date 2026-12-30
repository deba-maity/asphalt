extends SceneTree

# Middle distance members of a crowd still wear their own costume, use the
# same bones, and keep their gaze and breathing. Let the engine choose edges
# on each material island before discarding the now unused vertices.
const EXPRESSIONS = ["Blink", "Focus", "Breath", "LookLeft", "LookRight",
	"LookUp", "LookDown", "Smile", "Welcome", "Settle", "Squint", "Draw"]
var original := 0
var reduced := 0

func _initialize() -> void:
	var output := OS.get_environment("RAMAYANA_CAST_OUTPUT")
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or output.is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	for path in args:
		if not build(path, output):
			push_error("Cannot fit group scene " + path)
			quit(1)
			return
	quit()

func build(path: String, output: String) -> bool:
	var source := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	if not source: return false
	var actor := source.instantiate()
	var start := Time.get_ticks_msec()
	original = 0
	reduced = 0
	var meshes := {}
	for item: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		if not item.mesh is ArrayMesh: continue
		if not meshes.has(item.mesh): meshes[item.mesh] = simplify(item.mesh)
		item.mesh = meshes[item.mesh]
	for player: AnimationPlayer in actor.find_children("*", "AnimationPlayer", true, false):
		for key in player.get_animation_list():
			var clip := player.get_animation(key)
			for track in range(clip.get_track_count() - 1, -1, -1):
				if clip.track_get_type(track) != Animation.TYPE_BLEND_SHAPE: continue
				var target := clip.track_get_path(track)
				if target.get_subname(0) not in EXPRESSIONS: clip.remove_track(track)
	var packed := PackedScene.new()
	var ok := packed.pack(actor) == OK
	actor.free()
	if not ok: return false
	var dest := output.path_join(path.get_file())
	if ResourceSaver.save(packed, dest, ResourceSaver.FLAG_COMPRESS) != OK: return false
	print("Group ", path.get_file(), " ", original, " to ", reduced, " triangles in ", Time.get_ticks_msec() - start, " ms")
	return true

func simplify(mesh: ArrayMesh) -> ArrayMesh:
	var result := ArrayMesh.new()
	result.resource_name = mesh.resource_name
	var channels := PackedInt32Array()
	for b in mesh.get_blend_shape_count():
		if mesh.get_blend_shape_name(b) in EXPRESSIONS:
			result.add_blend_shape(mesh.get_blend_shape_name(b))
			channels.append(b)
	result.blend_shape_mode = mesh.blend_shape_mode
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var material := mesh.surface_get_material(s)
		var label := material.resource_name if material else ""
		var vertices: int = a[Mesh.ARRAY_VERTEX].size()
		var flags := mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var shapes: Array[Array] = []
		if not channels.is_empty():
			var blend := mesh.surface_get_blend_shape_arrays(s)
			for channel in channels: shapes.append(blend[channel])
		var before := indices.size() / 3
		original += before
		if before > 390 and mesh.surface_get_primitive_type(s) == Mesh.PRIMITIVE_TRIANGLES:
			var opt := ImporterMesh.new()
			# Compute indices only. The chosen vertices keep their original
			# normals, UVs, tangents, bone weights and morph deltas together.
			opt.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", flags)
			opt.generate_lods(180., 180., [])
			var floor_count := maxi(125, int(before * .071))
			if label.contains("Skin") or label.contains("skin"): floor_count = clampi(int(before * .14), 2300, 9000)
			if label.begins_with("Court study"): floor_count = 4900
			if label.begins_with("Signature locks"): floor_count = clampi(int(before * .045), 205, 2430)
			for level in opt.get_surface_lod_count(0):
				var candidate := opt.get_surface_lod_indices(0, level)
				if candidate.size() < floor_count * 3: break
				if candidate.size() < indices.size(): indices = candidate
			if indices.size() < before * 3:
				var remap := PackedInt32Array()
				remap.resize(vertices)
				remap.fill(-1)
				var used := PackedInt32Array()
				for k in indices.size():
					var old := indices[k]
					if remap[old] < 0:
						remap[old] = used.size()
						used.append(old)
					indices[k] = remap[old]
				a[Mesh.ARRAY_INDEX] = indices
				reorder(a, used, vertices)
				for shape in shapes: reorder(shape, used, vertices)
		reduced += indices.size() / 3
		result.add_surface_from_arrays(mesh.surface_get_primitive_type(s), a, shapes, {}, flags)
		result.surface_set_material(s, material)
		result.surface_set_name(s, mesh.surface_get_name(s))
	return result

func reorder(arrays: Array, used: PackedInt32Array, vertices: int) -> void:
	for i in Mesh.ARRAY_INDEX:
		if arrays[i] == null: continue
		var src = arrays[i]
		var out = src.slice(0, 0)
		var stride: int = src.size() / vertices
		out.resize(stride * used.size())
		if stride == 1:
			for j in used.size(): out[j] = src[used[j]]
		else:
			for j in used.size():
				for k in stride: out[j * stride + k] = src[used[j] * stride + k]
		arrays[i] = out
