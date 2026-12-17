extends RefCounted
# Keep relaxed fingertips outside the moving hem in a walk, brake or turn.
# The right flap follows its silk joint. The other side follows the thigh.
# A few cross-sections of the fitted costume are enough to steer the arm.
var rig:Skeleton3D
var spine:int
var chest_rest:Transform3D
var arms:Array[ArmRig]=[]

class ArmRig:
	var sign_x:float
	var mount:int
	var shoulder:int
	var elbow:int
	var hand:int
	var cloth:int
	var limb_rest:Transform3D
	var cloth_rest:Transform3D
	var tips:=PackedInt32Array()
	var shoulder_key:Quaternion
	var elbow_key:Quaternion
	var wrist_key:Quaternion
	var angle:=0.
	var set_pose:=false
	var extra:=.0
	var tied:=false
	var court:=false
	var speaking:=.0

	func bind(rig:Skeleton3D,suffix:String) -> void:
		sign_x=1. if suffix=="_l" else -1.
		mount=rig.find_bone("clavicle"+suffix)
		shoulder=rig.find_bone("upperarm"+suffix)
		elbow=rig.find_bone("lowerarm"+suffix)
		hand=rig.find_bone("hand"+suffix)
		cloth=rig.find_bone("RoadSilkThigh") if sign_x<0. else -1
		if cloth<0:cloth=rig.find_bone("thigh"+suffix)
		limb_rest=rig.get_bone_global_rest(shoulder).affine_inverse()
		cloth_rest=rig.get_bone_global_rest(cloth)
		for key in ["index","middle","ring","pinky","thumb"]:
			tips.append(rig.find_bone(key+"_04_leaf"+suffix))

	func restore(rig:Skeleton3D) -> void:
		if not set_pose:return
		rig.set_bone_pose_rotation(shoulder,shoulder_key)
		rig.set_bone_pose_rotation(elbow,elbow_key)
		rig.set_bone_pose_rotation(hand,wrist_key)
		set_pose=false

	func overlap(p:Vector3,r:float) -> float:
		if p.y>1.108 or absf(p.z)>.225:return .0
		var right:=sign_x<0.
		var z:=p.z+(.003 if right else .024)
		var hem:float=(.251 if right else .222)+(.90-p.y)*.344
		hem-=maxf(.0,p.y-.951)*.38
		hem-=absf(z)*(.391 if right else .088)+z*z*(1.91 if right else 3.59)
		# At the front the diagonal wrap stands clear of the lower silk.
		hem+=(.0062 if right else .0046)+(.013 if right else .005)*smoothstep(.036,.118,z)
		if court:
			# While an elder starts walking the fingertips pass a raised
			# fold of the outer silk. Let the bend go at waist height.
			if p.y>1.053:return .0
			var lower:=1.-smoothstep(.86,1.053,p.y)
			var front:=smoothstep(.012,.096,p.z)*(1.-smoothstep(.173,.238,p.z))
			hem+=(.036+.071*front)*lower
		if tied:
			# The tied red ends ride over the green pleats. On the opposite
			# side the single apron angles back into the waist at the top.
			var flare:=1.-smoothstep(.835,1.026,p.y)
			var border:=smoothstep(-.01,.115,z)
			hem+=.012+flare*(.017+.023*border) if right else .016+.015*flare
			if right:
				# The folded end stands proud of the thigh as the knee
				# rises under it. Round the fingertip path over this crest.
				var crest:=smoothstep(.049,.133,z)*(1.-smoothstep(.159,.212,z))
				hem+=crest*(.010+.039*flare)
			else:
				# While settling from the last step the left fingertips sweep
				# over the raised edge of the pleats under the knotted apron.
				var crest:=smoothstep(.057,.119,z)*(1.-smoothstep(.169,.225,z))
				hem+=.034*crest*(.86+.14*speaking)*(1.-smoothstep(.927,1.011,p.y))
		return hem+r-sign_x*p.x

	func rotate(rig:Skeleton3D,id:int,parent:int,key:Quaternion,axis:Vector3,amount:float) -> void:
		var space:=rig.get_bone_global_pose(parent).basis
		var offset:=Quaternion((space.inverse()*axis).normalized(),amount)
		rig.set_bone_pose_rotation(id,(offset*key).normalized())

	func update(rig:Skeleton3D,chest:Transform3D,dt:float,free:bool,gesture:bool) -> void:
		shoulder_key=rig.get_bone_pose_rotation(shoulder)
		elbow_key=rig.get_bone_pose_rotation(elbow)
		wrist_key=rig.get_bone_pose_rotation(hand)
		var target:=0.
		var push:=0.
		var axis:=Vector3.BACK
		var hanging:=1.
		if gesture:
			var wrist:=chest*rig.get_bone_global_pose(hand).origin
			hanging=(1.-smoothstep(1.147,1.241,wrist.y))*smoothstep(.111,.18,sign_x*wrist.x)
			free=hanging>.00001
		if free:
			# During a tight pivot the upper arm can cross behind the ribs.
			# Guide the inside of the armlet away from the upper chest.
			var arm:=rig.get_bone_global_pose(shoulder)*limb_rest
			var anchor:=chest*arm*Vector3(.369*sign_x,1.445,-.012)
			var boundary:=.195-.18*absf(anchor.z)
			push=clampf((boundary-anchor.x*sign_x)*9.2,.0,.47)
			var cloth_inv:=cloth_rest*rig.get_bone_global_pose(cloth).affine_inverse()
			var potential:=.0
			for marker in tips:
				var p:=cloth_inv*rig.get_bone_global_pose(marker).origin
				var radius:=.014
				if not tied and not court and sign_x<0. and marker==tips[3]:
					# The little finger traces the embroidered edge of the
					# belt as the palm turns inwards during a reply.
					var trim:=smoothstep(.049,.114,p.z)*(1.-smoothstep(.157,.204,p.z))
					trim*=smoothstep(.72,.819,p.y)*(1.-smoothstep(1.,1.053,p.y))
					radius+=(.041 if gesture else .022)*trim
				potential=maxf(potential,overlap(p,radius))
			var mid:=(rig.get_bone_global_pose(tips[1]).origin+rig.get_bone_global_pose(hand).origin)*.5
			potential=maxf(potential,overlap(cloth_inv*mid,.026))
			var cap:=.15
			if tied and sign_x<.0:
				# Allow the low thumb past the raised pleat. Keep the arm
				# close when listening with a vertical shin.
				var thumb:=cloth_inv*rig.get_bone_global_pose(tips[4]).origin
				var across:=smoothstep(.048,.116,thumb.z)*(1.-smoothstep(.16,.238,thumb.z))
				var crease:=1.-smoothstep(.808,.939,thumb.y)
				cap=.141+.092*across*crease
			target=minf(cap,potential*1.955)*hanging
			push*=hanging
		var reset:=dt<=.0001 or dt>.15
		angle=target if reset else maxf(target,lerpf(angle,target,1.-exp(-15.*dt)))
		extra=push if reset else maxf(push,lerpf(extra,push,1.-exp(-21.*dt)))
		if angle+extra<.00012:return
		if extra>.00001:
			var chest_axis:=chest.basis.inverse()*Vector3.BACK
			var reach:=rig.get_bone_global_pose(elbow).origin-rig.get_bone_global_pose(shoulder).origin
			var side:=chest.basis.inverse()*Vector3.RIGHT
			axis=reach.cross(side).normalized()
			if axis.dot(chest_axis)<.0:axis=-axis
			rotate(rig,shoulder,mount,shoulder_key,axis,sign_x*extra)
		if angle>.00001:
			# Split the response between elbow and shoulder, preserving a
			# loose wrist and the distance between every pair of fingers.
			rotate(rig,shoulder,mount,rig.get_bone_pose_rotation(shoulder),Vector3.BACK,sign_x*angle*.63)
			rotate(rig,elbow,shoulder,elbow_key,Vector3.BACK,sign_x*angle*.59)
			rotate(rig,hand,elbow,wrist_key,Vector3.BACK,sign_x*angle*.29)
		set_pose=true

func bind(skeleton:Skeleton3D,tied:bool=false,court:bool=false,staff:bool=false) -> void:
	rig=skeleton
	spine=rig.find_bone("spine_03")
	chest_rest=rig.get_bone_global_rest(spine)
	for suffix in ["_l","_r"]:
		# The sage plants his staff with the left hand. Only the
		# unencumbered arm swings close to the side of his robe.
		if staff and suffix=="_l":continue
		var side:=ArmRig.new()
		side.tied=tied
		side.court=court
		side.bind(rig,suffix)
		arms.append(side)

func restore() -> void:
	for side in arms:side.restore(rig)

func reset() -> void:
	for side in arms:
		side.angle=.0
		side.extra=.0

func sample(dt:float,free:bool,speech_weight:float=.0,gesture:bool=false) -> void:
	var chest:=chest_rest*rig.get_bone_global_pose(spine).affine_inverse()
	for side in arms:
		side.speaking=speech_weight
		side.update(rig,chest,dt,free,gesture)
