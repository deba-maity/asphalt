extends "res://mithila/space/company/hand_prop.gd"

var bearer:Node3D
var rim:=.0

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(bearer):return
	var hand:=palm(bearer,false)
	global_position=hand*Vector3(-.023,.091,-.009)+Vector3(rim,.013,.0)
