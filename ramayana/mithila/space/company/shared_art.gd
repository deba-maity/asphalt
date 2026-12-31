extends RefCounted

# The offline scan compares pixel buffers and image metadata. During a
# download only the matching slot IDs are needed. Leave all material
# parameters, rig state, face blend shapes and animation players private.
const INDEX := "res://mithila/space/company/texture-index.json"
var keys: Dictionary = {}
var live: Dictionary = {}
var initialized := false

static func visit(scene: PackedScene, consumer: Callable) -> void:
	var state := scene.get_state()
	var seen := {}
	for node in state.get_node_count():
		for prop in state.get_node_property_count(node):
			if state.get_node_property_name(node, prop) != &"mesh": continue
			var mesh := state.get_node_property_value(node, prop) as ArrayMesh
			if not mesh: continue
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i) as StandardMaterial3D
				if not mat or mat.resource_local_to_scene or seen.has(mat): continue
				seen[mat] = true
				for slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL]:
					var image := mat.get_texture(slot) as ImageTexture
					if not image or image.resource_local_to_scene or image.resource_scene_unique_id.is_empty(): continue
					consumer.call(mat, slot, image, str(slot, "/", image.resource_scene_unique_id))

func apply(part: String, scene: PackedScene) -> void:
	if not initialized:
		initialized = true
		if FileAccess.file_exists(INDEX):
			var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
			if data is Dictionary: keys = data.slots
	if not keys.has(part): return
	visit(scene, reuse.bind(keys[part]))

func reuse(mat: StandardMaterial3D, slot: int, image: ImageTexture, id: String, slots: Dictionary) -> void:
	if not slots.has(id): return
	var key := int(slots[id])
	var ref := live.get(key) as WeakRef
	var shared := ref.get_ref() as ImageTexture if ref else null
	if not shared:
		live[key] = weakref(image)
	elif shared != image and shared.get_size() == image.get_size() and shared.get_format() == image.get_format():
		mat.set_texture(slot, shared)
