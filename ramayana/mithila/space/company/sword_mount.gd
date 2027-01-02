extends "res://mithila/space/company/hand_prop.gd"

# Retain the choreographed blade angle while the grip changes ownership.
# Each hand has a separate place on the leather below the guard.
var soldier:Node3D
var hermit:Node3D
var transfer:=.0
var grip:=.015

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(hermit):return
	var axis:=global_basis.y.normalized()
	var taken:=palm(hermit,false)*Vector3(-.041,.087,-.009)-axis*grip
	if transfer>=1. or not is_instance_valid(soldier):
		global_position=taken
	else:
		var giving:=palm(soldier,true)*Vector3(.041,.087,-.009)+axis*.125
		global_position=giving.lerp(taken,transfer)
