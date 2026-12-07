extends RefCounted

var rig: Skeleton3D
var head: int
var ribs: int
var garland:=-1
var braid:=PackedInt32Array()
var hems:=PackedInt32Array()
var calves:=PackedInt32Array()
var calf_rest: Array[Basis]=[]
var previous_leg: Array[Vector2]=[]
var hem_angle: Array[Vector2]=[]
var hem_speed: Array[Vector2]=[]
var head_rest:=Basis.IDENTITY
var ribs_rest:=Basis.IDENTITY
var angles: Array[Vector2]=[]
var speed: Array[Vector2]=[]
var previous:=Vector2.ZERO
var previous_chest:=Vector3.ZERO
var chest_velocity:=Vector3.ZERO
var swung:=Vector2.ZERO
var swing_speed:=Vector2.ZERO
var warm:=false

func bind(target: Skeleton3D) -> void:
	rig=target
	head=rig.find_bone("Head")
	ribs=rig.find_bone("spine_03")
	head_rest=rig.get_bone_global_rest(head).basis.inverse()
	ribs_rest=rig.get_bone_global_rest(ribs).basis.inverse()
	garland=rig.find_bone("GarlandEnd")
	for name_ in ["BraidNape","BraidMiddle","BraidEnd"]:
		var i:=rig.find_bone(name_)
		if i>=0:
			braid.append(i)
			angles.append(Vector2.ZERO)
			speed.append(Vector2.ZERO)
	for side in ["L","R"]:
		var i:=rig.find_bone("TravelHem"+side)
		if i<0: continue
		hems.append(i)
		var calf:=rig.get_bone_parent(i)
		calves.append(calf)
		calf_rest.append(rig.get_bone_global_rest(calf).basis.inverse())
		previous_leg.append(Vector2.ZERO)
		hem_angle.append(Vector2.ZERO)
		hem_speed.append(Vector2.ZERO)

func reset() -> void:
	warm=false
	swung=Vector2.ZERO
	swing_speed=Vector2.ZERO
	for i in braid.size():
		angles[i]=Vector2.ZERO
		speed[i]=Vector2.ZERO
		rig.set_bone_pose_rotation(braid[i],rig.get_bone_rest(braid[i]).basis.get_rotation_quaternion())
	for i in hems.size():
		hem_angle[i]=Vector2.ZERO
		hem_speed[i]=Vector2.ZERO
		rig.set_bone_pose_rotation(hems[i],Quaternion.IDENTITY)
	if garland>=0: rig.set_bone_pose_rotation(garland,rig.get_bone_rest(garland).basis.get_rotation_quaternion())

func sample(dt: float, world_motion:=false) -> void:
	var reset_velocity:=not warm or dt<=.0001 or dt>.14
	if not hems.is_empty(): settle_hems(dt,reset_velocity)
	if braid.is_empty() and garland<0:
		warm=true
		return
	var skull:=rig.get_bone_global_pose(head)
	var torso:=rig.get_bone_global_pose(ribs)
	var skull_axes: Basis=skull.basis*head_rest
	var chest_axes: Basis=torso.basis*ribs_rest
	var relative: Vector3=chest_axes.inverse()*skull_axes.z
	var chest_position:=torso.origin
	if world_motion:
		# The loose ends lag the final look and the player's whole-body pivot.
		relative=rig.global_basis.orthonormalized()*skull_axes.z
		chest_position=rig.to_global(torso.origin)
	var gaze:=Vector2(atan2(relative.x,relative.z),asin(clampf(relative.y,-1.,1.)))
	if not warm or dt<=.0001 or dt>.14:
		previous=gaze
		previous_chest=chest_position
		chest_velocity=Vector3.ZERO
		warm=true
		return
	var movement:=(chest_position-previous_chest)/dt
	var accel:=(movement-chest_velocity)/dt
	if world_motion: accel=rig.global_basis.orthonormalized().inverse()*accel
	previous_chest=chest_position
	chest_velocity=movement
	var look_speed:=Vector2(angle_difference(previous.x,gaze.x),gaze.y-previous.y)/dt
	previous=gaze
	var drive:=Vector2(-.060*look_speed.x-.006*accel.x,.056*look_speed.y+.004*accel.z).limit_length(.20)
	for i in braid.size():
		var target:=drive*(.55 if i==0 else .77)
		var freq:=13.-i*2.2
		var difference:=angles[i]-target
		var term:=speed[i]+difference*freq
		var decay:=exp(-freq*dt)
		angles[i]=target+(difference+term*dt)*decay
		speed[i]=(speed[i]-term*freq*dt)*decay
		var pose:=angles[i]
		var bend:=Basis.from_euler(Vector3(clampf(pose.y,-.06,.11),pose.x*.48,pose.x*.79))
		rig.set_bone_pose_rotation(braid[i],(rig.get_bone_rest(braid[i]).basis*bend).get_rotation_quaternion())
		drive=pose+drive*.21
	if garland>=0:
		var desired:=Vector2(-.006*accel.x,.004*absf(accel.z)).limit_length(.087)
		var difference:=swung-desired
		var term:=swing_speed+difference*12.5
		var decay:=exp(-12.5*dt)
		swung=desired+(difference+term*dt)*decay
		swing_speed=(swing_speed-term*12.5*dt)*decay
		var bend:=Basis.from_euler(Vector3(-maxf(0.,swung.y),0.,swung.x))
		rig.set_bone_pose_rotation(garland,(rig.get_bone_rest(garland).basis*bend).get_rotation_quaternion())

func settle_hems(dt: float,first: bool) -> void:
	for i in hems.size():
		var basis:=rig.get_bone_global_pose(calves[i]).basis.orthonormalized()
		var shin:=basis*calf_rest[i]*Vector3.DOWN
		var leg:=Vector2(atan2(shin.z,-shin.y),atan2(shin.x,-shin.y))
		if first:
			previous_leg[i]=leg
			continue
		var velocity:=Vector2(angle_difference(previous_leg[i].x,leg.x),angle_difference(previous_leg[i].y,leg.y))/dt
		previous_leg[i]=leg
		var target:=(velocity*.073).limit_length(.20)
		var difference:=hem_angle[i]-target
		var term:=hem_speed[i]+difference*12.
		var decay:=exp(-12.*dt)
		hem_angle[i]=target+(difference+term*dt)*decay
		hem_speed[i]=(hem_speed[i]-term*12.*dt)*decay
		var bend:=Basis.from_euler(Vector3(hem_angle[i].x,0.,-hem_angle[i].y))
		rig.set_bone_pose_rotation(hems[i],(basis.transposed()*bend*basis).get_rotation_quaternion())
