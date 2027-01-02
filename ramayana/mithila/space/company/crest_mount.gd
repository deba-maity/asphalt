extends "res://mithila/space/company/hand_prop.gd"

# Sita's jewel sits in the cup of the hand, with its hanging pearls over
# the fingers. Let the player roll it around that point of support.
const SIZE := .587
var giver:Node
var receiver:Node
var left := false
var other_left := false
var share := .0
var yaw := .0

func offer(person, side:bool, recipient, arriving:bool, amount:float, angle:float) -> void:
	giver = person
	receiver = recipient
	left = side
	other_left = arriving
	share = amount
	yaw = angle

func seat(person, side:bool) -> Vector3:
	var pose := palm(person,side)
	var side_x := 1. if side else -1.
	var perch := pose * Vector3(.029*side_x,.086,-.011)
	# The messenger's thumb sits higher beside the cupped fingers, even
	# when he has taken a smaller form to enter the grove.
	if "identity" in person:
		return perch + Vector3.UP*(.071 if pose.basis.x.length()<.85 else .059)
	return perch + Vector3.UP*(.039 if side else .046)

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(giver):return
	var centre := seat(giver,left)
	if is_instance_valid(receiver):
		centre = centre.lerp(seat(receiver,other_left),share)
		centre += Vector3.UP*.014*sin(PI*share)
	var tilt:=1.076+.052*sin(yaw)
	if other_left:tilt+=share*.097
	var pose := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-tilt)
	global_transform = Transform3D(pose.scaled(Vector3.ONE*SIZE),centre)
