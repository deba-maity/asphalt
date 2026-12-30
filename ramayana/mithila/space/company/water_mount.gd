extends "res://mithila/space/company/hand_prop.gd"

# The cup has a flat base. Keep it level even when a carrier turns his wrist.
var messenger:Node
var brother:Node
var stand:=Vector3.ZERO
var raised:=.0
var share:=.0

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(messenger) or not is_instance_valid(brother):return
	var giving:=palm(messenger,true)*Vector3(.021,.075,.0)
	var taking:=palm(brother,true)*Vector3(.019,.081,.0)
	# During the handover there is a palm under each half of the bowl.
	giving+=Vector3(-.049*share,.025,-.029*share)
	taking+=Vector3(.051*(1.-share),.024,.029*(1.-share))
	global_position=stand.lerp(giving.lerp(taking,share),raised)
