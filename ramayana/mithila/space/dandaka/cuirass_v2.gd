extends "res://mithila/space/dandaka/cuirass.gd"

# The four meshes share Rama's bind matrices. The armour is flexible while
# worn. After Khara cuts the ties, each piece becomes a rigid falling prop.
const FITTED := preload("res://mithila/space/art/rama-cuirass-v2.glb")
const PANELS := ["SunClasp", "TiedRight", "TiedLeft", "BackPlate"]
var worn: Array[MeshInstance3D] = []

func build(walk) -> void:
	w = walk
	rig = w.view.actors.rama.rig
	spine = BoneAttachment3D.new()
	rig.add_child(spine)
	spine.bone_name = "spine_03"
	inverse = rig.get_bone_global_rest(spine.bone_idx).affine_inverse()
	engraved = ShaderMaterial.new()
	engraved.shader = preload("res://mithila/space/dandaka/emboss.gdshader")
	engraved.set_shader_parameter("patina", preload("res://mithila/space/art/mango-bark.webp"))
	engraved.set_shader_parameter("dusk", w.view.pigments.sunset)
	var assembly: Node = FITTED.instantiate()
	for label: String in PANELS:
		var piece := assembly.find_child(label, true, false) as MeshInstance3D
		piece.owner = null
		piece.get_parent().remove_child(piece)
		piece.transform = Transform3D.IDENTITY
		piece.skeleton = NodePath("..")
		piece.material_override = engraved
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(piece)
		worn.append(piece)
		# A meshless target carries the existing trajectory and arrow marks.
		# The drawn geometry changes ownership only at the release event.
		var target := MeshInstance3D.new()
		target.name = label + "Released"
		target.skeleton = NodePath("")
		target.transform = inverse
		target.material_override = engraved
		target.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spine.add_child(target)
		plates.append(target)
	assembly.free()
	if w.area != "khara":
		return
	for j in 3:
		var arrow := ARROW.new()
		w.props.root.add_child(arrow)
		arrow.get_child(0).material_override = w.props.shafts
		arrow.hide()
		arrows.append(arrow)
		var shower := SPARK.new()
		shower.build(w.props.root, 22)
		sparks.append(shower)
	if w.leg >= 2:
		discard()

func shatter(f: float) -> void:
	if spent:
		return
	super.shatter(f)
	for i in worn.size():
		if broken[mini(i, 2)] and worn[i].visible:
			worn[i].hide()
			plates[i].mesh = worn[i].mesh

func discard() -> void:
	super.discard()
	for piece in worn:
		piece.hide()
