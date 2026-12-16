extends RefCounted
# Secondary motion for jewellery and the wedding costume, after the final look and
# weight shift. Measure acceleration at each attachment in world metres.
var rig: Skeleton3D
var joints:=PackedInt32Array()
var labels:=PackedStringArray()
var previous: Array[Vector3]=[]
var velocity: Array[Vector3]=[]
var filtered: Array[Vector3]=[]
var sway: Array[Vector2]=[]
var speed: Array[Vector2]=[]
var warm:=false

func bind(skeleton: Skeleton3D) -> void:
	rig=skeleton
	for label in ["BellL","BellR","VeilL","VeilR","KundalaL","KundalaR","MalaInner","MalaOuter"]:
		var index:=rig.find_bone(label)
		if index<0:continue
		joints.append(index)
		labels.append(label)
		previous.append(Vector3.ZERO)
		velocity.append(Vector3.ZERO)
		filtered.append(Vector3.ZERO)
		sway.append(Vector2.ZERO)
		speed.append(Vector2.ZERO)

func tick(dt: float) -> void:
	if joints.is_empty():return
	var reset:=not warm or dt<=.001 or dt>.14
	for i in joints.size():
		var id:=joints[i]
		var base:=rig.get_bone_rest(id)
		var pose:=rig.global_transform*rig.get_bone_global_pose(rig.get_bone_parent(id))*base
		var point:=pose.origin
		var axes:=pose.basis.orthonormalized().inverse()
		var hoop:=labels[i].begins_with("Kundala")
		var beads:=labels[i].begins_with("Mala")
		var cloth_piece:=labels[i].begins_with("Veil")
		if reset or point.distance_squared_to(previous[i])>.49:
			previous[i]=point
			velocity[i]=Vector3.ZERO
			filtered[i]=Vector3.ZERO
			sway[i]=Vector2.ZERO
			speed[i]=Vector2.ZERO
			rig.set_bone_pose_rotation(id,base.basis.get_rotation_quaternion())
			if beads:rig.set_bone_pose_position(id,base.origin)
			continue
		var drift:=(point-previous[i])/dt
		var a:=(drift-velocity[i])/dt
		previous[i]=point
		velocity[i]=drift
		filtered[i]=filtered[i].lerp(a.limit_length(8.),1.-exp(-dt*18.))
		var local:=axes*(Vector3.DOWN*9.81-filtered[i]*.78)
		var wanted:=Vector2(atan2(-local.z,-local.y),atan2(local.x,-local.y)).limit_length(.39)
		var freq:=17.6
		var damping:=.41
		var side:=1. if labels[i].ends_with("L") else -1.
		if hoop:
			# A small rigid ring rotating about a point on its circumference.
			# Its hinge lets it hang forward but limits motion into the cheek.
			freq=20.1
			damping=.418
			wanted.x=clampf(wanted.x*.83,-.296,.316)
			wanted.y=side*clampf(wanted.y*.61*side,-.089,.214)
		elif beads:
			# The upper knots stay on the neck. Only the weight of the low
			# arc can lag a turn, and only the forward side can lift away.
			var long_strand:=labels[i]=="MalaOuter"
			var tangent:=axes*drift
			wanted=Vector2(clampf(local.x*.031-tangent.x*.024,-.19,.19),
				clampf(local.z*.039-tangent.z*.009,.0,.22))
			freq=9.4 if long_strand else 12.7
			damping=.61
		elif cloth_piece:
			var cloth:=axes*drift
			var outward:=maxf(.0,cloth.z)*.159+.01
			wanted=Vector2(clampf(outward+wanted.x*.089,.0,.228),clampf(-cloth.x*.139+wanted.y*.085,-.14,.14))
			freq=9.1
			damping=.67
		# Closed form of a driven, underdamped oscillator. It stays stable
		# through lower frame rates and converges to rest without drift.
		var f:=freq*sqrt(1.-damping*damping)
		var b:=freq*damping
		var delta:=sway[i]-wanted
		var c:=cos(f*dt)
		var s:=sin(f*dt)/f
		var loss:=exp(-b*dt)
		sway[i]=wanted+loss*(delta*c+(speed[i]+delta*b)*s)
		speed[i]=loss*(speed[i]*c-(speed[i]*b+delta*freq*freq)*s)
		if hoop:
			var limit:=Vector2(clampf(sway[i].x,-.34,.34),side*clampf(side*sway[i].y,-.108,.246))
			if limit.x!=sway[i].x:speed[i].x*=.12
			if limit.y!=sway[i].y:speed[i].y*=.12
			sway[i]=limit
		var along:=sway[i]
		if beads:
			var distance:=.078 if labels[i]=="MalaOuter" else .032
			var lift:=maxf(along.y,.0)
			var shift:=Vector3(along.x,along.x*along.x*.92+lift*.34,lift)*distance
			rig.set_bone_pose_position(id,base.origin+base.basis*shift)
			continue
		var swing:=Basis.from_euler(Vector3(along.x,along.y*(.32 if cloth_piece else .0),along.y))
		rig.set_bone_pose_rotation(id,(base.basis*swing).get_rotation_quaternion())
	warm=true
