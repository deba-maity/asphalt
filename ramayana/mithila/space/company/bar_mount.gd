extends "res://mithila/space/company/hand_prop.gd"

# A bar can slide a little through each fist, but its axis must pass through
# both of them even while the performer is recovering from a blow.
var holder:Node

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(holder):return
	var left:=palm(holder,true)*Vector3(.026,.082,-.009)
	var right:=palm(holder,false)*Vector3(-.026,.082,-.009)
	if left.distance_squared_to(right)<.0144:return
	var along:=right.direction_to(left)
	var up:=Vector3.UP.slide(along)
	if up.length_squared()<.001:up=Vector3.BACK.slide(along)
	up=up.normalized()
	global_transform=Transform3D(Basis(along,up,along.cross(up)),(left+right)*.5)
