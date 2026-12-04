extends RefCounted

# The articulated bag and its four exposed reeds use the existing skinned mesh in both LODs.
const SELECTED:=2
const NOCK_LOCAL:=Vector3(-.125683,.164726,-.010986)
const RESTING:=Vector3(.561044,-.827694,.012331)
var rig: Skeleton3D
var spine: int
var hinge:=-1
var hinge_rest:=Quaternion.IDENTITY
var reeds:=PackedInt32Array()
var tilt:=Vector2.ZERO
var velocity:=Vector2.ZERO
var last:=Vector3.INF
var last_speed:=Vector3.ZERO
var sway:=Vector2.ZERO
var response:=Vector2.ZERO
var removed:=false

func bind(skeleton: Skeleton3D) -> void:
	rig=skeleton
	hinge=rig.find_bone("TravelQuiver")
	if hinge<0: return
	spine=rig.get_bone_parent(hinge)
	hinge_rest=rig.get_bone_rest(hinge).basis.get_rotation_quaternion()
	for i in 4: reeds.append(rig.find_bone("TravelReed"+str(i)))

func reset() -> void:
	last=Vector3.INF
	last_speed=Vector3.ZERO
	tilt=Vector2.ZERO
	velocity=Vector2.ZERO
	sway=Vector2.ZERO
	response=Vector2.ZERO

func sample(dt: float) -> void:
	if hinge<0: return
	var socket:=rig.global_transform*rig.get_bone_global_pose(spine)
	var point:=socket.origin
	if not last.is_finite() or dt<=.001 or dt>.10 or last.distance_squared_to(point)>.16:
		reset()
		last=point
		return
	var speed:=(point-last)/dt
	var acceleration:=rig.global_basis.inverse()*((speed-last_speed)/dt)
	last=point
	last_speed=speed
	var force:=Vector2(-acceleration.z+.24*acceleration.y,acceleration.x+.17*acceleration.y)
	var target:=(force*.006).limit_length(.11)
	var d:=tilt-target
	var v:=velocity+11.5*d
	var falloff:=exp(-11.5*dt)
	tilt=target+(d+v*dt)*falloff
	velocity=(velocity-11.5*v*dt)*falloff
	# The narrow top of the bundle oscillates after the heavier case has settled.
	var flex:=(force*.013-tilt*.51).limit_length(.18)
	var step:=minf(dt,.036)
	response+=(flex-sway)*142.*step
	response*=exp(-7.8*step)
	sway+=response*step
	rig.set_bone_pose_rotation(hinge,hinge_rest*Quaternion(Vector3.RIGHT,tilt.x)*Quaternion(Vector3.BACK,tilt.y))
	for i in reeds.size():
		var flexion:=.71+.17*i
		rig.set_bone_pose_rotation(reeds[i],Quaternion(Vector3.RIGHT,sway.x*flexion)*Quaternion(Vector3.BACK,sway.y*(1.23-.08*i)))

func draw_from_bag(drawn: bool) -> void:
	if hinge<0 or removed==drawn: return
	removed=drawn
	rig.set_bone_pose_scale(reeds[SELECTED],Vector3.ONE*(.001 if drawn else 1.))

func carrying() -> Transform3D:
	var joint:=reeds[SELECTED]
	var reed:=Transform3D(Basis(rig.get_bone_pose_rotation(joint)),rig.get_bone_pose_position(joint))
	return rig.get_bone_global_pose(hinge)*reed
