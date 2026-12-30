extends SceneTree
# Run in the staged project. Only native Godot resources ship to players.
const Channels = preload("res://mithila/space/company/channels.gd")
var target := OS.get_environment("RAMAYANA_CAST_OUTPUT")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or target.is_empty():
		push_error("Expected one or more character GLBs.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(target)
	for source in args:
		if not bake(source):
			push_error("Cannot build " + source)
			quit(1)
			return
	quit()

func bake(source: String) -> bool:
	var start := Time.get_ticks_msec()
	var key := source.get_file().get_basename()
	var bytes := FileAccess.get_file_as_bytes(source)
	if bytes.size() < 24: return false
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	state.set_handle_binary_image(GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED)
	if doc.append_from_buffer(Channels.shading_stream(bytes), "", state) != OK:
		return false
	var body := doc.generate_scene(state)
	if not body: return false
	var packed := PackedScene.new()
	var ok := packed.pack(body) == OK
	body.free()
	if not ok: return false
	var path := target.path_join(key + ".scn")
	if ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS) != OK:
		return false
	print("Baked ", key, " in ", Time.get_ticks_msec() - start, " ms")
	return true
