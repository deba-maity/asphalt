extends Node3D

const Library = preload("res://mithila/space/company/library.gd")
const Motion = preload("res://mithila/space/company/motion.gd")
const Bow = preload("res://scripts/bow.gd")
var actor
var model: Node3D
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
	var transfer := Motion.new()
	var channels: Dictionary = {} if forest else actor.face_acting.slots
	if not transfer.bind(source, model, key, channels):
		model.queue_free()
		model = null
		push_error("Missing rig for " + key)
		return
	motion = transfer
	if key == "SitaQueen":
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
		if id.begins_with("hand_lFitting") or id.begins_with("hand_rFitting") or id in ["Drum suspension", "Drum clasps"]:
			fitting.hide()
	mask()

func set_crown(level: float) -> bool:
	crown_level = clampf(level, 0., 1.)
	if not diadem: return false
	diadem.visible = crown_level > .002
	diadem.position = diadem_origin + Vector3.UP * (1. - crown_level) * .42
	return true

func _process(dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(source): return
	var next := role()
	if next != key: costume(next)
	if not motion: return
	if forest:
		motion.apply(self, PackedFloat32Array(), actor.gesture in ["strike", "guard", "bow", "ready"], hands, dt)
		voice.tick(dt)
	else:
		var clip: String = actor.motion
		var contact := clip.begins_with("range/") or clip.get_file() in ["GiveHand", "GatherHands", "VowSita", "Reed", "Pulse", "BearSandals", "Lift", "Shoot"]
		motion.apply(self, actor.face_acting.last, contact, null, dt)
		if lap: lap.fit(motion.target,sitting)
