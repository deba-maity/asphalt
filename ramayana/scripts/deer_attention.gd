extends RefCounted

var skeleton: Skeleton3D
var bones:=PackedInt32Array()
var rest_pose: Array[Quaternion]=[]
var eyelids:=PackedInt32Array()
var lid_positions:=PackedVector3Array()
var aimed:=Vector2.ZERO
var age:=0.
var applied:=false

func bind(rig: Skeleton3D) -> void:
	skeleton=rig
	for label in ["Neck","Poll","EarL","EarR"]:
		bones.append(rig.find_bone(label))
		rest_pose.append(Quaternion.IDENTITY)
	for label in ["LidL","LidR"]:
		var id:=rig.find_bone(label)
		eyelids.append(id)
		lid_positions.append(rig.get_bone_pose_position(id))

func restore() -> void:
	if not applied: return
	for i in bones.size(): skeleton.set_bone_pose_rotation(bones[i],rest_pose[i])
	for i in eyelids.size(): skeleton.set_bone_pose_position(eyelids[i],lid_positions[i])
	applied=false

func observe(target: Vector3,weight: float,dt: float) -> void:
	var muzzle:=skeleton.get_bone_global_pose(bones[1]).origin
	var ray:=skeleton.to_local(target)-muzzle
	var desired:=Vector2(clampf(atan2(ray.x,ray.z),-1.05,1.05),clampf(-atan2(ray.y,Vector2(ray.x,ray.z).length()),-.33,.33))*weight
	aimed=aimed.lerp(desired,1.-exp(-6.5*dt))
	age+=dt
	for i in bones.size():
		rest_pose[i]=skeleton.get_bone_pose_rotation(bones[i])
		var rotation: Quaternion
		if i<2:
			var share:=.31 if i==0 else .56
			rotation=Quaternion(Vector3.UP,aimed.x*share)*Quaternion(Vector3.RIGHT,aimed.y*share)
		else: rotation=Quaternion(Vector3.UP,aimed.x*(.24 if i==2 else .30))
		skeleton.set_bone_pose_rotation(bones[i],rest_pose[i]*rotation)
	# The near lid leads the other by a few milliseconds. Short closure and slower reopening.
	for i in eyelids.size():
		var beat:=fposmod(age-.89-.011*i,3.81)
		var close:=smoothstep(0.,.056,beat)*(1.-smoothstep(.066,.181,beat))
		var lift:=Vector3((.0028 if i==0 else -.0028)*sin(PI*close),-.039*close,0)
		skeleton.set_bone_pose_position(eyelids[i],lid_positions[i]+lift)
	applied=true
