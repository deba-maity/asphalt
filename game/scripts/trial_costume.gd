class_name TrialCostume
extends RefCounted

const SOCKETS := {
	"TravelCollar": "spine_03", "TutorWrap": "spine_03", "WardGorget": "spine_03", "WardVisor": "Head",
	"WardLeftLames": "clavicle_l", "WardRightLames": "clavicle_r"
}
static var finish: ShaderMaterial
static var shadow_shapes: Dictionary = {}

static var blades: Dictionary = {}

static func fit_shadow(model: Node3D, traveler: bool) -> void:
	if shadow_shapes.is_empty():
		var study := load("res://assets/performance/trial_shadows.glb").instantiate() as Node3D
		for part: MeshInstance3D in study.find_children("*","MeshInstance3D",true,false):
			shadow_shapes[String(part.name)] = part.mesh
		study.free()
	var armor := model.find_child("Knight_Armor",true,false) as MeshInstance3D
	var caster := MeshInstance3D.new()
	caster.name = "ArmorSilhouette"
	caster.mesh = shadow_shapes["WayfarerCast" if traveler else "WardenCast"]
	caster.skin = armor.skin
	caster.skeleton = armor.skeleton
	caster.transform = armor.transform
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	armor.get_parent().add_child(caster)
	armor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sleeves := model.find_child("TravelSleeves",true,false) as MeshInstance3D
	if sleeves: sleeves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func material() -> ShaderMaterial:
	if finish == null:
		finish = ShaderMaterial.new()
		finish.shader = preload("res://assets/performance/fitted_costume.gdshader")
		finish.set_shader_parameter("brocade",load("res://assets/performance/textures/wayfarer-mantle.webp"))
		finish.set_shader_parameter("saddle",load("res://assets/performance/textures/pilgrim-leather.webp"))
		finish.set_shader_parameter("etched_iron",load("res://assets/performance/textures/custodian-iron.webp"))
		finish.set_shader_parameter("tool_marks",preload("res://assets/surfaces/steel.png"))
		finish.set_shader_parameter("steel_normal",preload("res://assets/surfaces/steel_normal.png"))
		finish.set_shader_parameter("linen_normal",preload("res://assets/surfaces/cloth_normal.png"))
		finish.set_shader_parameter("leather_normal",preload("res://assets/surfaces/leather_normal.png"))
	return finish

static func sword(traveler: bool) -> Dictionary:
	if blades.has(traveler): return blades[traveler]
	var scene := (load("res://assets/performance/wayfarer_sword.glb") if traveler else load("res://assets/performance/warden_sword.glb")) as PackedScene
	var rack := scene.instantiate()
	var pieces: Dictionary = {}
	for part: MeshInstance3D in rack.find_children("*","MeshInstance3D",true,false):
		pieces[String(part.name)] = part.mesh
	rack.free()
	blades[traveler] = pieces
	return pieces

static func mount(parent: Node3D, shape: Mesh, label: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = shape
	part.material_override = material()
	parent.add_child(part)
	return part

static func dress(rig: Skeleton3D, oath: int) -> void:
	var file := "warden_fittings"
	if oath < 0: file = "wayfarer_fittings"
	elif oath == 0: file = "tutor_fittings"
	var pattern := load("res://assets/performance/%s.glb" % file) as PackedScene
	var workshop := pattern.instantiate()
	for piece: MeshInstance3D in workshop.find_children("*","MeshInstance3D",true,false):
		# The guard tutor carries one plated shoulder. The third tutor adds the
		# other. The masked Warden completes the ceremonial harness.
		if (oath in [1,2] and piece.name == "WardVisor") or (oath == 1 and piece.name == "WardRightLames"): continue
		var bone: String = SOCKETS[String(piece.name)]
		var socket := BoneAttachment3D.new()
		socket.bone_name = bone
		rig.add_child(socket)
		piece.owner = null
		workshop.remove_child(piece)
		socket.add_child(piece)
		piece.transform = rig.get_bone_global_rest(rig.find_bone(bone)).affine_inverse()
		piece.material_override = material()
	workshop.free()
