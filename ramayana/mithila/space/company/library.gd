extends RefCounted

# Every instance owns its skeleton, facial blend weights and shader uniforms.
# Neither a test camera nor a looping gallery pose belongs to the campaign.
const Finish = preload("res://mithila/space/company/finish.gd")
const Lead = preload("res://mithila/space/company/lead.gd")
const INDEX = "res://mithila/space/company/roster.json"
const MODELS = "res://mithila/space/company/models/"
const GROUP = "res://mithila/space/company/group/"
const CAST_LIGHT := 8
static var roster: Dictionary = {}
static var names: Dictionary = {}
static var streamed: Dictionary = {}
static var art := preload("res://mithila/space/company/shared_art.gd").new()

# Only the streamed browser export writes these files. Load a single
# character at a time and return the transfer buffer to the browser before
# the next role is assembled. The old scene's live instances retain their
# own references until Godot finishes their exit frame.
static func receive(part: String) -> bool:
	var path := "/tmp/mithila-" + part + ".scn"
	var scene := ResourceLoader.load(path, "PackedScene") as PackedScene
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	if not scene: return false
	art.apply(part, scene)
	streamed[part] = scene
	return true

static func release(part: String) -> void:
	streamed.erase(part)

static func profile(key: String) -> Dictionary:
	if roster.is_empty():
		roster = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		for id in roster: names[id.to_lower()] = id
	return roster.get(key, {})

static func resolve(id: String) -> String:
	if names.is_empty(): profile("")
	return names.get(id.to_lower(), "")

static func available(key: String) -> bool:
	return not key.is_empty() and (streamed.has("models-" + key) or ResourceLoader.exists(MODELS + key + ".scn"))

static func create(key: String, group := false) -> Node3D:
	var row := profile(key)
	if row.is_empty():
		push_error("Unknown campaign character " + key)
		return null
	var packed := streamed.get(("group-" if group else "models-") + key) as PackedScene
	if not packed:
		var path := (GROUP if group else MODELS) + key + ".scn"
		if not ResourceLoader.exists(path):
			if OS.has_feature("web") and not streamed.is_empty():
				push_error("Area missing campaign character " + path)
			return null
		packed = load(path) as PackedScene
	if not packed: return null
	var body := packed.instantiate() as Node3D
	if not body: return null
	body.set_meta("cast_scene", packed)
	var surface
	if row.kind == "principal" or row.has("lead"):
		surface = Lead.new()
	else:
		surface = Finish.new()
	surface.name = "Costume"
	surface.fit(body, row)
	body.add_child(surface)
	# Keep the per-instance palette alive while the renderer releases the
	# meshes. A renderer may still inspect other surfaces during teardown.
	var palette: Array[Material] = []
	for piece: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		piece.layers |= CAST_LIGHT
		for i in piece.get_surface_override_material_count():
			var mat := piece.get_surface_override_material(i)
			if mat: palette.append(mat)
	body.set_meta("palette", palette)
	body.set_meta("cast_key", key)
	return body
