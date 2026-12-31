extends SceneTree
# Exercise the live weak-reference pool against each complete character scene.
# Keep just one owner per shared texture so validation fits on a laptop.
const Art = preload("res://mithila/space/company/shared_art.gd")
var pool := Art.new()
var owners := {}
var swaps := 0
var saved := 0
var failure := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not FileAccess.file_exists(Art.INDEX):
		push_error("Supply the cast directory and a project with texture-index.json")
		quit(1)
		return
	var directory := args[0]
	var index = JSON.parse_string(FileAccess.get_file_as_string(Art.INDEX))
	for part: String in index.slots:
		if not check_one(directory, part, index.slots[part]):
			push_error("Texture mismatch in " + part + ": " + failure)
			quit(1)
			return
	if swaps == 0:
		push_error("No matching images were reused")
		quit(1)
		return
	print("Verified ", swaps, " texture replacements in ", index.slots.size(), " scenes. ",
			owners.size(), " unique shared images, ", saved, " bytes of duplicate pixels across the library.")
	owners.clear()
	for ref: WeakRef in pool.live.values():
		if ref.get_ref() != null:
			push_error("Shared textures were retained after release")
			quit(1)
			return
	quit()

func check_one(directory: String, part: String, slots: Dictionary) -> bool:
	var file := directory.path_join(part.replace("-", "/") + ".scn")
	var scene := ResourceLoader.load(file, "PackedScene") as PackedScene
	if not scene: return false
	var originals := {}
	Art.visit(scene, func(mat, slot, texture, id):
		if not originals.has(id): originals[id] = []
		originals[id].append([mat, slot, texture]))
	pool.apply(part, scene)
	for id: String in slots:
		if not originals.has(id):
			failure = "unknown slot " + id
			return false
	for id: String in originals:
		var seen := {}
		for row: Array in originals[id]:
			var old := row[2] as ImageTexture
			var fresh := row[0].get_texture(row[1]) as ImageTexture
			if not slots.has(id):
				if fresh != old:
					failure = "unindexed material changed"
					return false
				continue
			var key := int(slots[id])
			if not owners.has(key): owners[key] = old
			if fresh != owners[key]:
				failure = "texture was not shared"
				return false
			if fresh == old or seen.has(old): continue
			seen[old] = true
			var a := old.get_image()
			var b := fresh.get_image()
			if old.get_size() != fresh.get_size() or a.get_size() != b.get_size() or a.get_format() != b.get_format() or a.get_mipmap_count() != b.get_mipmap_count() or a.get_data() != b.get_data():
				failure = "pixel data or mipmaps changed in " + id
				return false
			swaps += 1
			saved += a.get_data_size()
	return true
