extends RefCounted

# Keep the live hoof solver, the chariot's rein anchors and its projected
# shadow in one frame. The studio's Watch clip has its own resting stance.
const Library = preload("res://mithila/space/company/library.gd")
var crest: MeshInstance3D
var tail: MeshInstance3D
var lids: MeshInstance3D
var ears: Array[Node3D] = []
var legs: Array[Node3D] = []
var shanks: Array[Node3D] = []
var soles: Array[Node3D] = []
var shoulders: Array[ShaderMaterial] = []
var withers: Array[ShaderMaterial] = []
var jaw: ShaderMaterial

func attach(mare, role: String) -> bool:
	var model := Library.create(role)
	if not model: return false
	var body := model.find_child("Body", true, false) as Node3D
	# Size comes from the yoke. A larger breadth or height also moves the
	# bit off the reins and the shoulder out of the traces.
	model.transform = Transform3D.IDENTITY
	body.transform = Transform3D.IDENTITY
	body.get_node("Gaze").transform = Transform3D.IDENTITY
	crest = body.get_node("Gaze/crest")
	lids = crest.get_node("Blink and lashes")
	jaw = crest.get_surface_override_material(0)
	tail = body.get_node("switch")
	ears.assign([crest.get_node("pinna"), crest.get_node("pinna2")])
	var coat := body.get_node("mare") as MeshInstance3D
	coat.extra_cull_margin = 1.31
	withers.append(coat.get_surface_override_material(0))
	var mane := body.get_node("Flowing mane") as MeshInstance3D
	mane.extra_cull_margin = 1.31
	for i in mane.get_surface_override_material_count():
		var strand := mane.get_surface_override_material(i) as ShaderMaterial
		if strand:
			strand.set_shader_parameter("mane", true)
			withers.append(strand)
	for key in ["fore", "fore2", "hind", "hind2"]:
		var upper := body.get_node(key) as MeshInstance3D
		var lower := upper.find_child("hoof*", false, false) as Node3D
		upper.extra_cull_margin = .42
		legs.append(upper)
		shanks.append(lower)
		soles.append(lower.find_child("shoe*", false, false))
		shoulders.append(upper.get_surface_override_material(0))
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in [mare.body, mare.neck, mare.tail] + mare.legs + mare.shanks + mare.soles + mare.ears:
		part.layers = 0
	mare.horse.add_child(model)
	model.add_to_group("campaign_creature")
	return true

func stride(mare, turn: Vector4, flex: float, rhythm: Vector3, blink: float) -> void:
	crest.transform = mare.neck.transform
	tail.transform = mare.tail.transform
	lids.set_blend_shape_value(0, blink)
	jaw.set_shader_parameter("grazing", rhythm.z)
	jaw.set_shader_parameter("rhythm", Vector2(rhythm.x, rhythm.y))
	for mat in withers:
		mat.set_shader_parameter("arch", turn)
		mat.set_shader_parameter("flex", flex)
		mat.set_shader_parameter("rhythm", Vector2(rhythm.x, rhythm.y))
	for i in 2:
		# Each ear is already mirrored in the mesh.
		ears[i].rotation = mare.ears[i].rotation
	for i in 4:
		legs[i].transform = mare.legs[i].transform
		shanks[i].transform = mare.shanks[i].transform
		soles[i].transform = mare.soles[i].transform
		shoulders[i].set_shader_parameter("shoulder", legs[i].transform.affine_inverse() * mare.anchors[i])
