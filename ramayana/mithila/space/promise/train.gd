extends RefCounted
# Inertia of the loose back of the stole. The first fold is attached at
# the hip. The other folds follow with progressively longer settling time.
var rig:Skeleton3D
var anchors:=PackedInt32Array()
var base:Array[Quaternion]=[]
var angle:Array[Vector2]=[]
var speed:Array[Vector2]=[]
var former:=Vector3.ZERO
var velocity:=Vector3.ZERO
var inertia:=Vector3.ZERO
var forward:=Vector3.BACK
var warm:=false
var active:=false

func bind(skeleton:Skeleton3D) -> void:
	rig=skeleton
	for name in ["SashRoot","SashMiddle","SashFold","SashHem"]:
		var id:=rig.find_bone(name)
		if id<0:continue
		anchors.append(id)
		base.append(Quaternion.IDENTITY)
		angle.append(Vector2.ZERO)
		speed.append(Vector2.ZERO)

func restore()->void:
	if not active:return
	for k in anchors.size():
		rig.set_bone_pose_rotation(anchors[k],base[k])
	active=false

func sample(dt:float)->void:
	if anchors.is_empty():return
	var pos:=rig.to_global(rig.get_bone_global_pose(anchors[0]).origin)
	var axes:=rig.global_basis.orthonormalized()
	var reset:=not warm or dt<.001 or dt>.144 or (pos-former).length_squared()>.28
	var motion:=Vector3.ZERO if reset else (pos-former)/dt
	var spin:=.0 if reset else forward.signed_angle_to(axes.z,Vector3.UP)/dt
	former=pos
	forward=axes.z
	var acceleration:=Vector3.ZERO if reset else ((motion-velocity)/dt).limit_length(8.4)
	inertia=Vector3.ZERO if reset else inertia.lerp(acceleration,1.-exp(-13.*dt))
	velocity=motion
	warm=true
	var drag:=axes.transposed()*(motion*.162+inertia*.036)
	var load:=Vector2(clampf(drag.z+.024*absf(spin),-.054,.42),clampf(-drag.x+spin*.037,-.32,.32))
	for i in anchors.size():
		var joint:=anchors[i]
		base[i]=rig.get_bone_pose_rotation(joint)
		if reset:
			angle[i]=Vector2.ZERO
			speed[i]=Vector2.ZERO
			continue
		var drive:=load*(.52-.113*float(i))
		if i>0:drive+=angle[i-1]*.286
		var w:=13.1-1.27*i
		var decay:=w*.67
		var damped:=sqrt(w*w-decay*decay)
		var x:=angle[i]-drive
		var c:=cos(dt*damped)
		var s:=sin(dt*damped)/damped
		var fade:=exp(-decay*dt)
		angle[i]=drive+fade*(x*c+(speed[i]+decay*x)*s)
		speed[i]=fade*(speed[i]*c-(decay*speed[i]+w*w*x)*s)
		var deflection:=angle[i].limit_length(.238)
		var twist:=Quaternion(Vector3.RIGHT,deflection.x)*Quaternion(Vector3.BACK,deflection.y)
		rig.set_bone_pose_rotation(joint,(base[i]*twist).normalized())
	active=true
