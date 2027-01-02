extends Node3D

const Library = preload("res://mithila/space/company/library.gd")
const Motion = preload("res://mithila/space/company/motion.gd")
const Bow = preload("res://scripts/bow.gd")
var actor
var model: Node3D
var travel_gear:Array[Node3D]=[]
var stowed:=false
var motion: Motion
var key := ""
var masked := {}
var source: Skeleton3D
var forest := false
var voice
var diadem: Node3D
var diadem_origin: Vector3
var crown_level := 0.
var hands
var sitting := .0
var lap

func bind(person, vanara := false) -> void:
	actor = person
	forest = vanara
	source = actor.rig
	name = "CampaignCast"
	# Wait for direction, IK, prop placement and the final dialogue sample.
	process_priority = 70
	actor.add_child(self)
	add_to_group("campaign_cast")

func role() -> String:
	var label: String
	if forest:
		label = actor.identity
	else:
		var outfit = actor.studio_fit
		label = "ravana" if outfit.royal else outfit.voice
		if label.is_empty(): label = actor.actor
	return Library.resolve(label)

func reveal() -> void:
	for item in masked:
		if is_instance_valid(item): item.layers = masked[item]
	masked.clear()

func live_prop(piece: Node) -> bool:
	# A bow can be attached before the first costume, on entering an
	# encounter or when a carried item changes hands. Preserve the whole
	# attachment, including the string segments and the nocked arrow.
	var parent := piece
	while parent and parent != source and parent != actor:
		if parent is Bow or parent.has_meta("campaign_prop"): return true
		parent = parent.get_parent()
	return false

func mask() -> void:
	# Leave the original joints, their shadow proxy and live prop anchors in
	# the tree. The former body can still perform without being drawn twice.
	for item: MeshInstance3D in source.get_parent().find_children("*", "MeshInstance3D", true, false):
		if item.layers == 0 or item.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		if forest and item == actor.garland: continue
		if live_prop(item): continue
		masked[item] = item.layers
		item.layers = 0

func costume(next: String) -> void:
	travel_gear.clear()
	stowed=false
	lap = null
	sitting = .0
	if model:
		model.hide()
		model.queue_free()
		model = null
	motion = null
	diadem = null
	hands = null
	voice = null
	key = next
	reveal()
	if not Library.available(key): return
	model = Library.create(key)
	if not model: return
	add_child(model)
	if actor.has_meta("wrestling") and key in ["Sugriva","Vali"]:wrestling_dress()
	var transfer := Motion.new()
	var channels: Dictionary = {} if forest else actor.face_acting.slots
	if not transfer.bind(source, model, key, channels):
		model.queue_free()
		model = null
		push_error("Missing rig for " + key)
		return
	motion = transfer
	if key in ["SitaQueen","SitaForest"]:
		lap = preload("res://mithila/space/company/lap.gd").new()
		lap.bind(motion.target)
	if forest:
		voice = preload("res://mithila/space/company/kin_voice.gd").new()
		voice.bind(actor, model, motion)
		hands = preload("res://mithila/space/company/appeal.gd").new()
		hands.bind(model, motion, key)
	if key in ["SitaQueen", "RamaKing"]:
		diadem = model.find_child("Court diadem", true, false)
		if diadem:
			diadem_origin = diadem.position
			set_crown(crown_level)
	# Only the live sword, arrow, offerings, etc. follow the action. These
	# fittings carried the study's props through its single authored clip.
	for piece in model.get_children():
		# Both surface controllers follow the moving rig even though they
		# are siblings of it. Hiding them would freeze the portrait, eyelids
		# and neck lighting at the studio origin.
		if piece is Library.Finish or piece is Library.Lead: continue
		if piece is Node3D and not piece.is_ancestor_of(motion.target) and piece != motion.target:
			piece.hide()
	for fitting: Node3D in model.find_children("*", "Node3D", true, false):
		var id := String(fitting.name)
		if id in ["RiverKit","Inlaid quiver","Harness setting"] or id.begins_with("Vaned reed "):
			travel_gear.append(fitting)
		if id.begins_with("hand_lFitting") or id.begins_with("hand_rFitting") or id in ["Drum suspension", "Drum clasps"]:
			fitting.hide()
	mask()

func wrestling_dress() -> void:
	var hidden:=StandardMaterial3D.new()
	hidden.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hidden.albedo_color=Color.TRANSPARENT
	var wrap:=ShaderMaterial.new()
	wrap.shader=preload("res://mithila/space/company/zari.gdshader")
	wrap.set_shader_parameter("colour",Color("9e4027"))
	wrap.set_shader_parameter("lining",Color("f2ae46"))
	wrap.set_shader_parameter("richness",.69)
	wrap.set_shader_parameter("cut",5)
	for piece:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if piece.name in ["Kishkindha coronet","Inlaid gada","Golden cincture"]:
			piece.hide()
		if piece.name!=key:continue
		var shoulder_plates:=false
		for i in piece.mesh.get_surface_count():
			var part:=piece.mesh.surface_get_material(i)
			if not part:continue
			if part.resource_name in ["CrimsonWrap","Folded silk"]:
				piece.set_surface_override_material(i,wrap)
			# Two consecutive pauldrons, each from bronze shell to centre stone.
			if part.resource_name=="Burnished bronze":shoulder_plates=true
			if shoulder_plates:
				piece.set_surface_override_material(i,hidden)
				if part.resource_name=="Crest | stone":shoulder_plates=false

func set_crown(level: float) -> bool:
	crown_level = clampf(level, 0., 1.)
	if not diadem: return false
	diadem.visible = crown_level > .002
	diadem.position = diadem_origin + Vector3.UP * (1. - crown_level) * .42
	return true

# The Ashoka grove uses the forest costume without the metalwork.
# Only override the instance. Its skin, hair and drape share this mesh.
var plain := false
var garment: MeshInstance3D
var ornament_slot := -1
var original_metal: Material

func grove_costume() -> void:
	var strip: bool = actor.has_meta("ashoka_grove") and key == "SitaForest"
	if plain == strip: return
	plain = strip
	if not strip:
		if is_instance_valid(garment) and ornament_slot >= 0:
			garment.set_surface_override_material(ornament_slot, original_metal)
		garment = null
		original_metal = null
		ornament_slot = -1
		return
	garment = model.find_child("Performer", true, false) as MeshInstance3D
	if not garment: return
	for i in garment.mesh.get_surface_count():
		var m := garment.mesh.surface_get_material(i)
		if m and m.resource_name == "Jewellery":
			ornament_slot = i
			original_metal = garment.get_surface_override_material(i)
			var hidden := StandardMaterial3D.new()
			hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			hidden.albedo_color = Color.TRANSPARENT
			garment.set_surface_override_material(i, hidden)
			break

func _process(dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(source): return
	var next := role()
	if next != key: costume(next)
	if not motion: return
	if plain or key == "SitaForest": grove_costume()
	var put_away:bool=actor.has_meta("carrying_timber") or actor.has_meta("laid_down_arms")
	if stowed!=put_away:
		stowed=put_away
		for piece in travel_gear:piece.visible=not stowed
	if forest:
		motion.apply(self, PackedFloat32Array(), actor.gesture in ["strike", "guard", "bow", "ready"], hands, dt)
		voice.tick(dt)
	else:
		var clip: String = actor.motion
		var contact := clip.begins_with("range/") or clip.get_file() in ["GiveHand", "GatherHands", "VowSita", "Reed", "Pulse", "BearSandals", "Lift", "Shoot"]
		motion.apply(self, actor.face_acting.last, contact, null, dt)
		if lap: lap.fit(motion.target,sitting)
