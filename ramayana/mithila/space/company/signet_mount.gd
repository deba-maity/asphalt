extends "res://mithila/space/company/hand_prop.gd"

# Follow the final skinned hand after the actor has posed. The seal stays
# the same physical size when Hanuman takes his smaller form in the grove.
const SIZE := .693
var giver:Node
var recipient:Node
var slide := .0
var inspection := false
var spin := .0

func pass_to(rama, hanuman, fraction:float) -> void:
	giver = rama
	recipient = hanuman
	slide = fraction

func rest_on(person, turn:=.0, inspect:=false) -> void:
	giver = person
	recipient = null
	spin = turn
	inspection = inspect

func place(frame:Transform3D, left:bool, offset:Vector3, angle:float, outward:=1.) -> Transform3D:
	var n := frame.basis.x.normalized() * (1. if left else -1.)
	var toward := frame.basis.z.normalized() * outward
	var up := n*cos(angle)+toward*sin(angle)
	var along := n.cross(toward).normalized()
	return Transform3D(Basis(along,up,along.cross(up)).orthonormalized(),frame*offset)

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(giver):return
	var hand := palm(giver,true)
	var at:Transform3D
	if is_instance_valid(recipient):
		var sending := place(hand,true,Vector3(.038,.073,-.007),1.04)
		var receiving := place(palm(recipient,false),false,Vector3(-.041,.111,-.012),1.04)
		at = sending.interpolate_with(receiving,slide)
		# Roll the signet off the fingers and settle it in the waiting hand.
		at.origin.y = lerpf(sending.origin.y,receiving.origin.y,smoothstep(.79,1.,slide))+.005*sin(slide*PI)
	elif inspection:
		var tilt := .963+spin
		var axis := cos(tilt)
		var outer := maxf(.0266*absf(axis),-.036*axis)
		var depth := maxf(outer+.0038*absf(sin(tilt)),.013*absf(sin(tilt))-.025*axis)
		var height := .032+depth*SIZE/hand.basis.x.length()
		at = place(hand,true,Vector3(height,.121,-.011),tilt,-1.)
	else:
		# Turn the seal toward Sita's fingertips so her thumb and bangles
		# frame the enamel without covering it in the reading close-up.
		at = place(hand,true,Vector3(.034,.072,-.011),1.14)
		at.basis = Basis(hand.basis.x.normalized(),-.82)*at.basis
	at.basis = at.basis.scaled(Vector3.ONE*SIZE)
	global_transform = at
