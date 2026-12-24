extends RefCounted

# Additive layer for Rama. It runs after the authored take and before hand
# clearance and secondary motion. Remove it before the next blend samples.
const BONES := ["spine_02","spine_03","neck_01",
	"clavicle_l","lowerarm_l","hand_l","clavicle_r","lowerarm_r","hand_r"]
const ANCHORED := ["chapter/Answer","promise/Word","promise/Listen","promise/Answer",
	"promise/River","promise/Indicate","Speak","Listen","Breathe"]
const FREE_GESTURE := ["chapter/Answer","promise/Word","promise/Answer"]
const CURL := [.173,.282,.142]
var rig:Skeleton3D
var hips:int
var parent_hips:int
var ids:=PackedInt32Array()
var parents:=PackedInt32Array()
var fingers:=PackedInt32Array()
var rest:Array[Quaternion]=[]
var saved:Array[Quaternion]=[]
var leg_pose:Array[Quaternion]=[]
var leg_ids:=PackedInt32Array()
var targets:=[Vector3.INF,Vector3.INF]
var active:=false
var planted:=false
var used_fingers:=false
var chest_base:=Vector3.ZERO
var pelvis_base:=Vector3.ZERO
var clock:=.0
var stance_age:=.0
var hip_weight:=.0
var breath:=.0
var recovering:=.0

func bind(skeleton:Skeleton3D)->void:
	rig=skeleton
	hips=rig.find_bone("pelvis")
	parent_hips=rig.get_bone_parent(hips)
	for name in BONES:
		var id:=rig.find_bone(name)
		ids.append(id)
		parents.append(rig.get_bone_parent(id))
	for side in ["_l","_r"]:
		for key in ["thigh","calf","foot"]:
			leg_ids.append(rig.find_bone(key+side))
		for digit in ["index","middle","ring","pinky","thumb"]:
			for segment in range(1,4):
				var joint:=rig.find_bone("%s_0%d%s"%[digit,segment,side])
				fingers.append(joint)
				rest.append(rig.get_bone_rest(joint).basis.get_rotation_quaternion())
	saved.resize(ids.size()+fingers.size())
	leg_pose.resize(leg_ids.size())

func restore()->void:
	if not active:return
	rig.set_bone_pose_position(ids[0],chest_base)
	for i in ids.size():rig.set_bone_pose_rotation(ids[i],saved[i])
	if used_fingers:
		for i in fingers.size():rig.set_bone_pose_rotation(fingers[i],saved[ids.size()+i])
	if planted:
		rig.set_bone_pose_position(hips,pelvis_base)
		for i in leg_ids.size():rig.set_bone_pose_rotation(leg_ids[i],leg_pose[i])
	active=false

func reset_stance()->void:
	stance_age=.0
	hip_weight=.0
	targets[0]=Vector3.INF
	targets[1]=Vector3.INF

func turn(i:int,pitch:float,yaw:float,roll:float)->void:
	var parent:=rig.get_bone_global_pose(parents[i]).basis.get_rotation_quaternion()
	var swing:=Quaternion(Vector3.BACK,roll)*Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)
	rig.set_bone_pose_rotation(ids[i],(parent.inverse()*swing*parent*saved[i]).normalized())

func arc(t:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func shift(body,dt:float)->void:
	# Let authored footfalls and the traversal solver take over on a turn,
	# after braking, or on a clip that actually travels.
	if body.travelling or body.pivot_span>.0 or body.feet.cut_weight>.001 or not body.feet.stopping_from.is_empty():
		reset_stance()
		return
	for i in 2:
		var mark:Vector3=body.feet.midpoint(i)
		if absf(mark.y-rig.global_position.y)>.026:
			reset_stance()
			return
		if not targets[i].is_finite() or targets[i].distance_squared_to(mark)>.0025:
			targets[i]=mark
			targets[i].y=rig.global_position.y+.004
	stance_age+=dt
	var blend:=smoothstep(.0,.51,stance_age)
	var t:=fposmod(clock,13.6)
	hip_weight=blend*(arc(t,.42,2.31,3.88,5.59)-arc(t,7.32,8.82,10.76,12.93))
	var move:=Vector3(.019*hip_weight,-.0056*absf(hip_weight),.003*hip_weight)
	pelvis_base=rig.get_bone_pose_position(hips)
	for i in leg_ids.size():leg_pose[i]=rig.get_bone_pose_rotation(leg_ids[i])
	var axes:=rig.get_bone_global_pose(parent_hips).basis
	rig.set_bone_pose_position(hips,pelvis_base+axes.inverse()*move)
	for i in 2:
		body.feet.translate_sole(i,(targets[i]-body.feet.midpoint(i))*blend)
	planted=true

# The standing-to-roll blend can carry the big toe below ground. Use
# samples of Rama's heel pad and toe in the corresponding joint frames.
func roll_contact(body,dt:float)->void:
	if body.motion=="agile/Roll":recovering=.27
	elif body.motion==body.rest_clip:recovering=maxf(.0,recovering-dt)
	else:recovering=.0
	if recovering<=.0:return
	for i in 2:
		var side:=1.-2.*i
		var heel:=rig.to_global(rig.get_bone_global_pose(body.feet.legs[i][2])*Vector3(.010753*side,.012616,.070442))
		var ball:=rig.global_transform*rig.get_bone_global_pose(body.feet.legs[i][3])
		var toe:=ball*Vector3(.020297*side,.067641,-.025213)
		var tip:=ball*Vector3(-.001782*side,.070598,-.022338)
		var lift:float=(rig.global_position.y+.001-minf(heel.y,minf(toe.y,tip.y)))*smoothstep(.0,.18,recovering)
		if lift<=.0:continue
		if not planted:
			pelvis_base=rig.get_bone_pose_position(hips)
			for j in leg_ids.size():leg_pose[j]=rig.get_bone_pose_rotation(leg_ids[j])
			planted=true
		body.feet.translate_sole(i,Vector3.UP*lift)

func hand(side:int,sign_x:float,low:float,rise:float,settle:float)->void:
	var start:=3+side*3
	# Open a little on the way up. The last knuckle bends on the way back.
	var elbow:=-low*(.048+.021*breath)+.04*settle-.068*rise
	turn(start,.0,-.022*sign_x*rise,sign_x*(.025*breath+.016*rise))
	turn(start+1,elbow,-.052*sign_x*rise,.018*sign_x*low)
	turn(start+2,.021*breath+.096*rise-.067*settle,.048*sign_x*rise,.059*sign_x*(rise-settle))
	for digit in 5:
		for joint in 3:
			var index:=15*side+3*digit+joint
			var bone:=fingers[index]
			var base:=rig.get_bone_pose_rotation(bone)
			saved[ids.size()+index]=base
			var weight:=clampf(.28+.42*low+.11*rise,.0,.79)
			var axis:=Vector3.RIGHT
			var angle:float=CURL[joint]+.026*digit+.024*breath-.07*rise+.074*settle
			if digit==4:
				axis=Vector3.BACK
				angle=sign_x*(.145 if joint==0 else .057)
			var loose:=rest[index]*Quaternion(axis,angle)
			rig.set_bone_pose_rotation(bone,base.slerp(loose,weight).normalized())

func sample(body,dt:float,voice:Dictionary,speech_time:float)->void:
	if not rig or dt<=.0:return
	clock+=dt
	var free:bool=body.motion==body.rest_clip or body.motion in ANCHORED
	var locked:bool=body.rolling or body.motion in ["chapter/TakeHand","chapter/ReturnTheBow","chapter/CeremonialLift","range/Shoot"]
	used_fingers=free and not locked and not body.travelling and not body.quiver
	planted=false
	if used_fingers:shift(body,dt)
	else:reset_stance()
	roll_contact(body,dt)
	var phase:=TAU*clock/4.55
	var cycle:=sin(phase)+.125*sin(2.*phase-.31)
	# Keep socketed actions close to their baked hand targets. The smaller
	# pulse through the upper chest stays present on a walk and a bow hold.
	breath=cycle*(.14 if locked else (1. if free else .38))
	for i in ids.size():saved[i]=rig.get_bone_pose_rotation(ids[i])
	chest_base=rig.get_bone_pose_position(ids[0])
	var axes:=rig.get_bone_global_pose(parents[0]).basis
	var lift:=Vector3(.0,.0047*breath,.0013*breath)
	rig.set_bone_pose_position(ids[0],chest_base+axes.inverse()*lift)
	turn(0,-.011*breath,.015*hip_weight,.021*hip_weight)
	turn(1,-.012*breath,-.008*hip_weight,.011*hip_weight)
	turn(2,.016*breath,-.004*hip_weight,-.023*hip_weight)
	active=true
	if not used_fingers:return
	# A single, restrained arc on the free hand. Delay the wrist settle
	# and finger release until the leading forearm has started to return.
	var rise:=.0
	var settle:=.0
	if not voice.is_empty() and body.motion in FREE_GESTURE:
		var t:=clampf(speech_time/maxf(1.,float(voice.get("seconds",1.))),.0,1.)
		var prepare:=arc(t,.0,.062,.089,.175)
		rise=arc(t,.092,.293,.468,.851)-.29*prepare
		settle=arc(t,.566,.783,.845,.991)
	for side in 2:
		var wrist:=rig.get_bone_global_pose(ids[5+3*side]).origin
		var low:=1.-smoothstep(1.024,1.183,wrist.y)
		hand(side,1.-2.*side,low,rise*side,settle*side)
