extends RefCounted
# Two-bone reach in skeleton space. Only frame-local offsets are applied.
# Release into the actual animation on the next sample, even after a cut.
class Arm:
	var skeleton:Skeleton3D
	var sign_x:=1.
	var upper:int
	var fore:int
	var palm:int
	var first:=.0
	var second:=.0
	var fingers:=PackedInt32Array()
	var joints:=[-1,-1,-1]
	var original:Array[Quaternion]=[]
	var busy:=false
	var marker:=Vector3.ZERO
	var residual:=.0
	var position:=Vector3.ZERO

	func bind(actor,left:bool) -> void:
		sign_x=1. if left else -1.
		marker=Vector3(.0,.073,.016) if left else Vector3(.0,.084,.018)
		var tail:="_l" if left else "_r"
		skeleton=actor.rig
		upper=skeleton.find_bone("upperarm"+tail)
		fore=skeleton.find_bone("lowerarm"+tail)
		palm=skeleton.find_bone("hand"+tail)
		var s:=skeleton.get_bone_global_rest(upper).origin
		var e:=skeleton.get_bone_global_rest(fore).origin
		var p:=skeleton.get_bone_global_rest(palm).origin
		first=s.distance_to(e)
		second=e.distance_to(p)
		joints=[upper,fore,palm]
		for digit in ["index","middle","ring","pinky"]:
			for part in ["01","02","03"]:
				var joint:=skeleton.find_bone(digit+"_"+part+tail)
				if joint<0:continue
				fingers.append(joint)
				joints.append(joint)
		original.resize(joints.size())

	func restore() -> void:
		if not busy:return
		if is_instance_valid(skeleton):
			for i in joints.size():skeleton.set_bone_pose_rotation(joints[i],original[i])
			skeleton.remove_meta(&"contact_l" if sign_x>0. else &"contact_r")
			var pole:=&"handle_l" if sign_x>0. else &"handle_r"
			if skeleton.has_meta(pole):skeleton.remove_meta(pole)
		busy=false

	func pose(joint:int,basis:Basis,weight:float) -> void:
		var parent:=skeleton.get_bone_parent(joint)
		var reference:=skeleton.get_bone_global_pose(parent).basis.orthonormalized()
		var desired:=(reference.transposed()*basis).orthonormalized().get_rotation_quaternion()
		var prior:=skeleton.get_bone_pose_rotation(joint)
		skeleton.set_bone_pose_rotation(joint,prior.slerp(desired,weight).normalized())

	func rotate(joint:int,start:Vector3,tip:Vector3,aim:Vector3,weight:float) -> void:
		var offset:=Quaternion((tip-start).normalized(),(aim-start).normalized())
		var basis:=skeleton.get_bone_global_pose(joint).basis
		pose(joint,Basis(offset)*basis,weight)

	func correction(point:Vector3,across:Vector3,straight:Vector3) -> Vector3:
		var inverse:=skeleton.global_basis.inverse()
		var x:Vector3=(inverse*across).normalized()*sign_x
		var y:Vector3=(inverse*straight).normalized()
		var z:=x.cross(y).normalized()
		if z.length_squared()<.65:z=Vector3.UP
		var grip:=Basis(x,z.cross(x).normalized(),z).orthonormalized()
		var start:=skeleton.get_bone_global_pose(upper).origin
		var hinge:=skeleton.get_bone_global_pose(fore).origin
		var reach:=hinge.distance_to(start)+hinge.distance_to(skeleton.get_bone_global_pose(palm).origin)-.005
		var ray:=skeleton.to_local(point)-grip*marker-start
		return skeleton.global_basis*(ray.limit_length(reach)-ray)

	func target(point:Vector3,across:Vector3,straight:Vector3,weight:float,grasp:float,elbow_hint:=Vector3.ZERO) -> float:
		if weight<=.001:return .0
		if busy:restore()
		busy=true
		skeleton.set_meta(&"contact_l" if sign_x>0. else &"contact_r",weight)
		for i in joints.size():original[i]=skeleton.get_bone_pose_rotation(joints[i])
		var inverse:=skeleton.global_basis.inverse()
		var x:Vector3=(inverse*across).normalized()*sign_x
		var y:Vector3=(inverse*straight).normalized()
		var z:=x.cross(y).normalized()
		if z.length_squared()<.65:z=Vector3.UP
		y=z.cross(x).normalized()
		var grip:=Basis(x,y,z).orthonormalized()
		var start:=skeleton.get_bone_global_pose(upper).origin
		var wrist:=skeleton.to_local(point)-grip*marker
		var ray:=wrist-start
		# Walking and breathing animate the clavicle, and some clips scale
		# a limb slightly. Measure the current reach before fitting the bend.
		var actual_elbow:=skeleton.get_bone_global_pose(fore).origin
		var actual_wrist:=skeleton.get_bone_global_pose(palm).origin
		first=actual_elbow.distance_to(start)
		second=actual_wrist.distance_to(actual_elbow)
		var distance:=clampf(ray.length(),absf(first-second)+.013,first+second-.0016)
		var axis:=ray.normalized()
		if axis.length_squared()<.65:axis=Vector3.BACK
		var pole:=(Vector3(sign_x*.69,-1.07,-.38) if elbow_hint.is_zero_approx() else inverse*elbow_hint).slide(axis).normalized()
		if pole.length_squared()<.72:pole=Vector3.DOWN.slide(axis).normalized()
		var u:=(first*first-second*second+distance*distance)/(2.*distance)
		var v:=sqrt(maxf(.0,first*first-u*u))
		var hinge:=start+axis*u+pole*v
		var end:=start+axis*distance
		var elbow:=skeleton.get_bone_global_pose(fore).origin
		rotate(upper,start,elbow,hinge,weight)
		elbow=skeleton.get_bone_global_pose(fore).origin
		rotate(fore,elbow,skeleton.get_bone_global_pose(palm).origin,end,weight)
		pose(palm,grip,weight)
		for i in fingers.size():
			var joint:=fingers[i]
			var resting:=skeleton.get_bone_rest(joint).basis.get_rotation_quaternion()
			var degrees:float=[42.,66.,41.][i%3]
			var bend:=resting*Quaternion(Vector3.RIGHT,deg_to_rad(degrees)*grasp)
			skeleton.set_bone_pose_rotation(joint,original[i+3].slerp(bend,weight).normalized())
		position=skeleton.to_global(skeleton.get_bone_global_pose(palm)*marker)
		residual=point.distance_to(position)
		return residual

var actors:Dictionary={}
var largest:=.0

func restore() -> void:
	for arms in actors.values():
		for arm:Arm in arms:arm.restore()

func slot(person,left:bool) -> Arm:
	var id:int=person.get_instance_id()
	if not actors.has(id):
		var pair:=[Arm.new(),Arm.new()]
		pair[0].bind(person,true)
		pair[1].bind(person,false)
		actors[id]=pair
	return actors[id][0 if left else 1]

func touch(person,left:bool,point:Vector3,normal:Vector3,direction:Vector3,strength:=1.,closure:=.32) -> float:
	var chosen:=slot(person,left)
	var error:=chosen.target(point,normal,direction,strength,closure)
	if strength>=.999:largest=maxf(largest,error)
	return error

# The axis of a round handle passes across the four fingers. Aim the
# wrist at the same offset used to fit those fingers to the wood.
func handle(person,left:bool,at:Vector3,axes:Basis,strength:=1.,closure:=.882) -> Vector3:
	var arm:=slot(person,left)
	if strength<=.001:return at
	var side:=1. if left else -1.
	var frame:Basis=person.rig.global_basis.inverse()*axes
	var wrist:=frame.orthonormalized()*Vector3(.045*side,.009,-.079)
	var turn:=frame.orthonormalized()*Basis(Vector3.LEFT,Vector3.BACK,Vector3.UP)
	var delta:Vector3=person.rig.global_basis*(wrist+turn*arm.marker)
	arm.target(at+delta,-axes.x*side,axes.z,strength,closure)
	arm.skeleton.set_meta(&"handle_l" if left else &"handle_r",strength)
	return arm.position-delta

func carry(person,centre:Vector3,span:float,strength:=1.,closure:=.24) -> float:
	var x:Vector3=person.global_basis.x.normalized()
	var y:Vector3=person.global_basis.y.normalized()
	var z:Vector3=person.global_basis.z.normalized()
	var level:=.0
	for side:float in [-1.,1.]:
		var normal:=(-x*side+y*.21+z*.12).normalized()
		var forwards:=z+y*.24
		level=maxf(level,touch(person,side>0.,centre+x*span*side,normal,forwards,strength,closure))
	return level

# Gripped on both sides, a rigid load has to lie within reach of both
# palms. Resolve its position before animating either elbow or the load.
func balance(person,centre:Vector3,span:float) -> Vector3:
	var x:Vector3=person.global_basis.x.normalized()
	var y:Vector3=person.global_basis.y.normalized()
	var z:Vector3=person.global_basis.z.normalized()
	var point:=centre
	for i in 3:
		var shift:=.0
		for side:float in [-1.,1.]:
			var normal:=(-x*side+y*.21+z*.12).normalized()
			var move:=slot(person,side>0.).correction(point+x*span*side,normal,z+y*.24)
			point+=move
			shift+=move.length_squared()
		if shift<.000001:break
	return point
