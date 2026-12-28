extends RefCounted

# Use the same articulated bird who watched the river in Dandaka. The perch
# belongs to that location. Here the root can mark either air or ground.
const FEATHERS=preload("res://mithila/space/dandaka/plumage.gdshader")
const MODEL:="res://mithila/space/dandaka/dandaka-jatayu.glb"
var root:Node3D
var body:Node3D
var head:Node3D
var neck:Node3D
var jaw:Node3D
var legs:Node3D
var wings:Array[MeshInstance3D]=[]

var audio
var role:="Jatayu"

func opening(fallback:float) -> float:
	return audio.jaw_opening(role,fallback) if is_instance_valid(audio) else fallback

func build(parent:Node3D,identity:="Jatayu") -> Node3D:
	role=identity
	if parent.is_inside_tree():audio=parent.get_tree().get_first_node_in_group("campaign_audio")
	root=Node3D.new()
	parent.add_child(root)
	body=load(MODEL).instantiate()
	root.add_child(body)
	var coat:=ShaderMaterial.new()
	coat.shader=FEATHERS
	for part:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		part.material_override=coat
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		match part.name:
			"Ruff":neck=part
			"Gaze":head=part
			"Mandible":jaw=part
			"Talons":legs=part
			"West","East":wings.append(part)
			"Perch":part.hide()
	preload("res://mithila/space/ensemble/companions.gd").raptor(body,role)
	return root

func eye_position() -> Vector3:
	return head.to_global(Vector3(.0,.071,.107))

func flight(age:float,beat:float,effort:float,turn:float,look:Vector3,fold:=.0) -> void:
	body.position=Vector3.UP*(.087*effort*sin(beat))
	body.rotation=Vector3(.173+.043*effort*cos(beat),.0,.0)
	var direction:=root.to_local(look).normalized()
	head.rotation.y=clampf(atan2(direction.x,direction.z),-.62,.62)
	head.rotation.x=.137-clampf(direction.y,-.32,.46)
	neck.rotation=Vector3(.31+.055*cos(beat),.133*turn,.0)
	legs.rotation.x=1.324-.938*fold
	jaw.rotation.x=.012+.302*opening(.06+.051*cos(age*3.7))
	for wing in wings:
		var side:=signf(wing.position.x)
		var stroke:=.094+sin(beat)*.687*effort+.053*cos(age*3.163)
		var fan:=(.98-.064*effort*maxf(.0,sin(beat)))*(1.-fold*.74)
		wing.set_blend_shape_value(0,fan)
		wing.rotation=Vector3(.11*cos(beat)*effort-.093,.0,side*stroke*(1.-fold)+turn*.146)

# Position root on the ground, with its local +Z facing the listener.
# Optional third argument lets Rama remain beside the bird after the line.
func testimony(age:float,speaking:bool,still:=false) -> void:
	var energy:=.0 if still else 1.
	var inhale:=energy*sin(age*2.342)
	var strain:=energy*opening(absf(sin(11.24*age)*.73+.27*sin(16.32*age)) if speaking else .0)
	body.position=Vector3(.0,.463+.011*inhale,.0)
	body.rotation=Vector3(.113,.0,-.296)
	legs.rotation.x=1.07
	head.rotation=Vector3(.17-.247*energy+.049*inhale+.045*strain,.151+.022*inhale,.092)
	neck.rotation=Vector3(.473-.319*energy+.073*inhale,.12,.043)
	jaw.rotation.x=.012+.271*strain
	for wing in wings:
		var side:=signf(wing.position.x)
		wing.set_blend_shape_value(0,.525+side*.178+.006*inhale)
		wing.rotation=Vector3(.035,.0,.185-side*.184)

func end() -> void:
	if is_instance_valid(root):root.queue_free()
