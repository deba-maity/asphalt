extends SceneTree
# Scan the exact embedded textures in the same native scenes the browser
# receives. No GPU readbacks or image hashing are performed during play.
const Art = preload("res://mithila/space/company/shared_art.gd")
var slots := {}
var fingerprints := {}
var failure := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		quit(1)
		return
	var directory := args[0]
	var target := args[1]
	var index := directory.path_join("streamed/index.json")
	var revision := FileAccess.get_sha256(index)
	var script := FileAccess.get_sha256(get_script().resource_path)
	var layout := FileAccess.get_sha256("res://mithila/space/company/shared_art.gd")
	if revision.is_empty() or script.is_empty() or layout.is_empty():
		push_error("Incomplete cast or texture scanner")
		quit(1)
		return
	if FileAccess.file_exists(target):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(target))
		if saved is Dictionary and saved.get("revision") == revision and saved.get("scanner") == script and saved.get("layout") == layout:
			print("Current texture index covers ", saved.slots.size(), " scenes.")
			quit()
			return
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(index))
	var order: Array = manifest.assets.keys()
	order.sort()
	for part in order:
		var file := directory.path_join(str(part).replace("-", "/") + ".scn")
		var packed := ResourceLoader.load(file, "PackedScene") as PackedScene
		if not packed:
			failure = "Unable to scan " + file
			break
		fingerprints.clear()
		Art.visit(packed, scan.bind(part))
		fingerprints.clear()
		if not failure.is_empty(): break
	if not failure.is_empty():
		push_error(failure)
		quit(1)
		return
	var ids := {}
	var keys: Array = slots.keys()
	keys.sort()
	var count := 0
	for key in keys:
		var owners: Dictionary = slots[key]
		if owners.size() < 2: continue
		for part in owners:
			if not ids.has(part): ids[part] = {}
			for id in owners[part]:
				if ids[part].has(id):
					push_error("Ambiguous texture in " + part)
					quit(1)
					return
				ids[part][id] = count
		count += 1
	if count == 0:
		push_error("No shared textures found in this cast")
		quit(1)
		return
	var file := FileAccess.open(target, FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_string(JSON.stringify({revision=revision, scanner=script, layout=layout, slots=ids}))
	file.close()
	print("Verified ", count, " shared images across ", ids.size(), " scenes.")
	quit()

func scan(_mat: StandardMaterial3D, slot: int, texture: ImageTexture, id: String, part: String) -> void:
	if not fingerprints.has(texture):
		var image := texture.get_image()
		if not image:
			failure = "No image for " + texture.resource_path
			return
		var data := image.get_data()
		if data.size() < 65536: return
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(data)
		fingerprints[texture] = str(texture.get_size(), "/", image.get_size(), "/", image.get_format(), "/", image.get_mipmap_count(), "/", hash.finish().hex_encode())
	var key := str(slot, "/", fingerprints[texture])
	if not slots.has(key): slots[key] = {}
	if not slots[key].has(part): slots[key][part] = {}
	slots[key][part][id] = true
