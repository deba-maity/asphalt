extends RefCounted

# All six birds share joint names. The flight path still belongs to the
# scene, down to the beat on which a shadow or a splash should appear.
const Library = preload("res://mithila/space/company/library.gd")
var model: Node3D
var back: Node3D
var gaze: Node3D
var toes: Node3D
var lids: MeshInstance3D
var beak: Node3D
var folded: Array[Node3D] = []
var flight: Array[Node3D] = []
var fans: Array[Node3D] = []
var perch := .0
var long_leg := false

func fit(parent: Node3D, role: String) -> bool:
	model = Library.create(role)
	if not model: return false
	back = model.get_node_or_null("Body/Back")
	if not back or not back.has_node("Flight 1"):
		model.free()
		model = null
		return false
	parent.add_child(model)
	model.add_to_group("campaign_creature")
	long_leg = role == "Waterbird"
	perch = back.position.y
	gaze = back.get_node("Gaze")
	toes = model.get_node("Body/Tarsus and folded toes")
	lids = gaze.get_node("Eye closure")
	beak = gaze.get_node("Bill hinge")
	for side in ["-1","1"]:
		folded.append(back.get_node("Wing "+side))
		var wing := back.get_node("Flight "+side) as Node3D
		flight.append(wing)
		fans.append(wing.get_node("Fan "+side))
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sample(.0,.0,.0)
	return true

func sample(t: float, lift: float, beat: float, look := Vector3.ZERO, pitch := .0, dip := .0) -> void:
	var open := smoothstep(.014,.92,lift)
	back.position.y = perch + .005*sin(5.1*t) - dip
	back.rotation.x = pitch
	gaze.rotation = look
	lids.set_blend_shape_value(0,smoothstep(.997,1.,sin(2.84*t)))
	beak.rotation.x = .177*smoothstep(.89,1.,sin(4.34*t))*maxf(.0,cos(2.12*t))
	# Swing the feet about the top of the shank, preserving toe height
	# on landing. Waders trail their legs instead of folding them up.
	var hinge := Vector3(0.,perch-.053,-.025)
	var foot := Basis(Vector3.RIGHT,(1.468 if long_leg else 1.21)*open)
	foot = foot.scaled_local(Vector3(1.,1.-(.0 if long_leg else .438)*open,1.))
	toes.transform = Transform3D(foot,hinge-foot*hinge)
	for i in 2:
		var side := 1. if i else -1.
		folded[i].visible = open < .48
		flight[i].visible = open > .02
		if not flight[i].visible: continue
		var upswing := .5+.5*cos(beat)
		var sweep := .058+.071*upswing+1.27*(1.-open)
		var stroke := (.093+.873*sin(beat))*open
		flight[i].rotation = Vector3(-.051,side*sweep,side*stroke)
		flight[i].scale.x = .46+.54*open
		fans[i].rotation = Vector3(-.147*upswing,side*upswing*.347,side*.433*sin(beat-1.26))
