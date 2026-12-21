extends RefCounted
# A single action across the opening question. The hand runs along the
# leather strap while he listens, then falls back into the current take.
var rig:Skeleton3D
var ribs:int
var origin:Transform3D
var joints:Array[int]=[]
var rest:Array[Basis]=[]
var saved:Array[Quaternion]=[]
var active:=false
var time:=.0
var abort:=.0
var gaze:=1.
var done:=false

func _init(skeleton:Skeleton3D)->void:
	rig=skeleton
	ribs=rig.find_bone("spine_03")
	origin=rig.get_bone_global_rest(ribs).affine_inverse()
	for bone:String in ["upperarm_r","lowerarm_r","hand_r"]:
		var joint:=rig.find_bone(bone)
		joints.append(joint)
		rest.append(rig.get_bone_global_rest(joint).basis)
	for digit:String in ["index","middle","ring","pinky","thumb"]:
		for i in range(1,4):
			var joint:=rig.find_bone("%s_0%d_r"%[digit,i])
			joints.append(joint)
			rest.append(rig.get_bone_rest(joint).basis)
	saved.resize(joints.size())

func restore()->void:
	if not active:return
	for i in joints.size():rig.set_bone_pose_rotation(joints[i],saved[i])
	active=false

func cue(elapsed:float,dt:float,interrupt:bool)->void:
	time=elapsed
	if interrupt or abort>.0:abort=minf(1.,abort+dt/.364)
	done=time>=1.52 or abort>=1.

func align(i:int,basis:Basis,mix:float)->void:
	var joint:=joints[i]
	var parent:=rig.get_bone_parent(joint)
	var local:=rig.get_bone_global_pose(parent).basis.inverse()*basis
	rig.set_bone_pose_rotation(joint,saved[i].slerp(local.orthonormalized().get_rotation_quaternion(),mix))

func sample(actor:Node3D,mark:Vector3)->Vector3:
	if done or actor.rolling:
		gaze=.0
		done=true
		return mark
	for i in joints.size():saved[i]=rig.get_bone_pose_rotation(joints[i])
	active=true
	var leave:=smoothstep(.0,1.,abort)
	var tug:=smoothstep(.064,.532,time)-.19*smoothstep(.533,.781,time)
	var release:=smoothstep(.702,1.52,time)
	var amount:=(1.-release)*(1.-leave)
	var chest:=rig.get_bone_global_pose(ribs)*origin
	var wrist:=rig.get_bone_global_pose(joints[2])
	var grip:=Vector3(-.19-.043*tug,1.295+.063*tug,.205-.023*tug)
	# During release the wrist arcs out over the beads and the forearm
	# extends before the open fingers finish falling beside the hip.
	var lift:=sin(PI*amount)
	var target:=wrist.origin.lerp(chest*grip,amount)+chest.basis*Vector3(-.017,.014,.121)*lift
	var side:=chest.basis.orthonormalized()
	var fingers:=Vector3(.78-.128*tug,.808,-.102).normalized()
	var dorsal:=Vector3(-.21,.249,1.).slide(fingers).normalized()
	var palm:=side*Basis(dorsal,fingers,dorsal.cross(fingers))
	var shoulder:=rig.get_bone_global_pose(joints[0]).origin
	var upper:=rest[0]*rig.get_bone_pose_position(joints[1])
	var lower:=rest[1]*rig.get_bone_pose_position(joints[2])
	var axis:=(target-shoulder).normalized()
	var radius:=clampf(shoulder.distance_to(target),absf(upper.length()-lower.length())+.003,upper.length()+lower.length()-.003)
	var along:=(upper.length_squared()-lower.length_squared()+radius*radius)/(2.*radius)
	var pole:=side*Vector3(-.686,-.96,.241)
	var elbow:=shoulder+axis*along+pole.slide(axis).normalized()*sqrt(maxf(.0,upper.length_squared()-along*along))
	var u:=(elbow-shoulder).normalized()
	var v:=(shoulder+axis*radius-elbow).normalized()
	var root:=Basis(Quaternion(upper.normalized(),u))
	var twist:=palm*rest[2].inverse()
	var from_elbow:=Basis(Quaternion(root*lower.normalized(),v))*root
	var from_hand:=Basis(Quaternion(twist*lower.normalized(),v))*twist
	var blend:=smoothstep(.0,.5,amount)
	align(0,root*rest[0],blend)
	align(1,from_elbow.slerp(from_hand,.705)*rest[1],blend)
	align(2,palm,amount)
	# The knuckles spread at release. Use the finger rest axes so this
	# stays independent of the resting fist in a locomotion clip.
	for i in range(3,18):
		var segment:=(i-3)%3
		var digit:=(i-3)/3
		var curl:float=[.225,.286,.173][segment]+.006*digit
		var bend:=Basis(Vector3.RIGHT,curl)
		if digit==4:bend=Basis(Vector3.BACK,-.467 if segment==0 else -.15)
		var pose:=(rest[i]*bend).get_rotation_quaternion()
		rig.set_bone_pose_rotation(joints[i],saved[i].slerp(pose,smoothstep(.0,.883,amount)))
	gaze=(1.-smoothstep(.32,.874,time))*(1.-leave)
	return mark.lerp(rig.to_global(chest*Vector3(-.155,1.304,.359)),gaze)
