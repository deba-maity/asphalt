extends RefCounted

const Library = preload("res://mithila/space/company/library.gd")
const MODEL = "res://mithila/space/dandaka/dandaka-jatayu.glb"
const SKIN = preload("res://mithila/space/dandaka/plumage.gdshader")
var face: MeshInstance3D
var body: Node3D
var fitted := false

func build(form, parent: Node3D, role: String, perched := false) -> Node3D:
	var key := "Garuda" if role.is_empty() else role
	if Library.available(key): body = Library.create(key)
	fitted = body != null
	if not fitted: body = load(MODEL).instantiate()
	parent.add_child(body)
	var mantle := body.find_child("Mantle", true, false) as Node3D
	if fitted:
		# The live director sizes the whole bird. Retain the new silhouette
		# without applying the study's height a second time.
		mantle.scale /= float(Library.profile(key).h)
		var stone := body.find_child("Weathered basalt", true, false) as Node3D
		if stone:
			# Jatayu can fly out of Dandaka and land back on this same rock.
			if perched:
				stone.reparent(body, true)
			else:
				stone.hide()
		face = body.find_child("Nictation", true, false)
		for label in ["West", "East"]:
			var pivot := body.find_child(label, true, false) as Node3D
			var pinion := pivot.get_child(0) as MeshInstance3D
			# Both the wingtip wind trails and the flight solver use the
			# shoulder as a pivot, and fan the feathers on its own mesh.
			pinion.reparent(mantle, false)
			pinion.transform = Transform3D(Basis.IDENTITY, pivot.position) * pinion.transform
			form.wings.append(pinion)
	else:
		var coat := ShaderMaterial.new()
		coat.shader = SKIN
		for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			part.material_override = coat
			if part.name in ["West", "East"]: form.wings.append(part)
		preload("res://mithila/space/ensemble/companions.gd").raptor(body,role)
	var seat := body.find_child("Perch", true, false)
	if seat and not perched: seat.hide()
	form.neck = body.find_child("Ruff", true, false)
	form.head = body.find_child("Gaze", true, false)
	form.jaw = body.find_child("Mandible", true, false)
	form.legs = body.find_child("Talons", true, false)
	assert(form.neck and form.head and form.jaw and form.legs and form.wings.size() == 2)
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if fitted: body.add_to_group("campaign_creature")
	return body

func blink(age: float, closed := false) -> void:
	if not face: return
	var t := fposmod(age + 1.31, 4.12)
	face.set_blend_shape_value(0, 1. if closed else smoothstep(.0,.071,t)*(1.-smoothstep(.08,.193,t)))
