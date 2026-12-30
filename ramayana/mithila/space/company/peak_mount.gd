extends "res://mithila/space/company/hand_prop.gd"

var bearer:Node3D
var held:=.0
var from_point:=Vector3.ZERO
var arc:=.0
var support:=Vector3.ZERO

func lift(hero:Node3D, start:Vector3, weight:float, rise:=.0, under:=Vector3.ZERO) -> void:
	bearer=hero
	from_point=start
	held=weight
	arc=rise
	support=under

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(bearer):return
	var hand:=palm(bearer,false)
	var contact:=hand*Vector3(-.044,.082,-.008)
	position=from_point.lerp(get_parent().to_local(contact)-basis*support,held)+Vector3.UP*arc
