extends RefCounted
# Keep the sage's elbow low and the palm ahead of his forearm. The heel of
# the staff traces the road in units of distance travelled, like his feet.
const HAND:=preload("res://scripts/chapter_hand.gd")
const ROAD:=preload("res://scripts/road_blocking.gd")
var rig:Skeleton3D
var upper:int
var fore:int
var wrist:int
var humerus:float
var radius:float
var base:Basis
var bind:Basis
var carry:Basis
var up_axis:Vector3
var fore_axis:Vector3
var amount:=.0
var lift:=.0
var travel:=.0
var saved:Array[Quaternion]=[]
var active:=false
var walking_stick:Node3D

func bind_to(s:Skeleton3D) -> void:
	rig=s
	upper=rig.find_bone("upperarm_l")
	fore=rig.find_bone("lowerarm_l")
	wrist=rig.find_bone("hand_l")
	base=rig.get_bone_global_rest(upper).basis
	bind=rig.get_bone_global_rest(fore).basis
	carry=rig.get_bone_global_rest(wrist).basis
	saved.resize(3)

func restore() -> void:
	if not active:return
	rig.set_bone_pose_rotation(upper,saved[0])
	rig.set_bone_pose_rotation(fore,saved[1])
	rig.set_bone_pose_rotation(wrist,saved[2])
	active=false

func align(joint:int,axes:Basis) -> void:
	var parent:=rig.get_bone_parent(joint)
	var orient:=rig.get_bone_global_pose(parent).basis.inverse()*axes
	rig.set_bone_pose_rotation(joint,orient.orthonormalized().get_rotation_quaternion())

func pose(actor:Node3D,dt:float,phase:float,pace:bool,pivot:float) -> void:
	saved[0]=rig.get_bone_pose_rotation(upper)
	saved[1]=rig.get_bone_pose_rotation(fore)
	saved[2]=rig.get_bone_pose_rotation(wrist)
	active=true
	amount=lerpf(amount,1. if pace else .0,1.-exp(-dt*13.4))
	var swing:=clampf((phase-.516)/.484,.0,1.)
	var step:=ROAD.CYCLE_METRES*(.258-phase+smoothstep(.0,1.,swing))
	var arc:=sin(PI*swing)
	travel=lerpf(travel,step*amount,1.-exp(-dt*33.))
	lift=lerpf(lift,.083*arc*arc*amount+.085*sin(PI*pivot),1.-exp(-dt*29.))
	var lean:=Basis.from_euler(Vector3(.019-travel*.696,0.,.044+.019*amount*arc))
	var grip:=lean*HAND.on_handle(Basis(Vector3.UP,-.255))
	var scale:=actor.global_basis.get_scale().x
	# Account for the rounded cap and the different heights of the actors.
	var toe:=Vector3(.384+.034*arc*amount,-.0106+lift,.344+travel)
	var centre:=(toe+lean.y*ROAD.STAFF_GRIP)/scale
	var wrist_goal:=centre-grip*HAND.marker(.0205)
	var shoulder:=rig.get_bone_global_pose(upper).origin
	# The retargeted clips use a slightly longer arm than the skin's
	# reference pose. Solve with the current joint offsets.
	var arm:=base*rig.get_bone_pose_position(fore)
	var lower:=bind*rig.get_bone_pose_position(wrist)
	humerus=arm.length()
	radius=lower.length()
	up_axis=arm/humerus
	fore_axis=lower/radius
	var aim:=wrist_goal-shoulder
	var distance:=clampf(aim.length(),absf(humerus-radius)+.006,humerus+radius-.004)
	var axis:=aim.normalized()
	var pole:=Vector3(.234,-.92,-.62)
	var offset:=(humerus*humerus-radius*radius+distance*distance)/(2.*distance)
	var elbow:=shoulder+axis*offset+pole.slide(axis).normalized()*sqrt(maxf(.0,humerus*humerus-offset*offset))
	var u:=(elbow-shoulder).normalized()
	var f:=(shoulder+axis*distance-elbow).normalized()
	var shoulder_rot:=Basis(Quaternion(up_axis,u))
	var palm_rot:=grip*carry.inverse()
	# Share pronation between the elbow and the wrist. Blending the two
	# solutions about the forearm axis keeps its length and hand position.
	var from_shoulder:=Basis(Quaternion(shoulder_rot*fore_axis,f))*shoulder_rot
	var from_fingers:=Basis(Quaternion(palm_rot*fore_axis,f))*palm_rot
	var fore_rot:=from_shoulder.slerp(from_fingers,.81)
	align(upper,shoulder_rot*base)
	align(fore,fore_rot*bind)
	align(wrist,grip)
	if walking_stick:
		walking_stick.global_transform=staff_transform()

func staff_transform() -> Transform3D:
	var hand:=rig.global_transform*rig.get_bone_global_pose(wrist)
	var axes:=hand.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
	# The cane bends off its origin. Seat the knotted wrap against the
	# fingers, with less than one millimetre of pad compression.
	var seat:=Vector3(-.003474,-ROAD.STAFF_GRIP,.000919)
	var radial:=Basis.from_scale(Vector3(.88253,1.,.88253))
	return Transform3D(axes*radial,hand*HAND.marker(.0205)+axes*seat)

func seat_in_hand(hand: Transform3D) -> void:
	# The carved cane tapers inside the fitted fingers. Locate its wrap
	# from the visible wrist after the shoulder and forearm adjustments.
	var axes:=hand.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
	var seat:=Vector3(-.0017,-ROAD.STAFF_GRIP,.00624)
	var radial:=Basis.from_scale(Vector3(.77,1.,.77))
	walking_stick.global_transform=Transform3D(axes*radial,hand*HAND.marker(.0205)+axes*seat)
