extends "res://mithila/space/company/hand_prop.gd"

var healer: Node3D
var picked:=1.

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(healer):return
	var hand:=palm(healer,false)
	# The stem passes through the curled fingers with the flower above the thumb.
	var stem:=hand*Vector3(-.039,.087,-.008)-Vector3.UP*.043
	global_position=global_position.lerp(stem,picked)
