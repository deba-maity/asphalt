extends "res://mithila/space/promise/rama_posture.gd"

# The authored takes use the original arm bind. Retarget the wrist in
# skeleton space, preserving forearm length and the axis of the palm.
const FOLDED:=["chapter/RestSita","promise/Promise","promise/VowSita","chapter/GiveHand","chapter/SitaInCourt","promise/GatherHands"]
var shoulders:=PackedInt32Array()
var arm_base:Array[Quaternion]=[]
var arm_origin:Array[Vector3]=[]
var wrist_pose:Array[Transform3D]=[]
var offer:=.0
var neck_bones:=PackedInt32Array()
var neck_before:Array[Vector3]=[]

# Flexion in radians at each joint, from the first knuckle to the tip.
# Keep the index soft and the two outer fingers curved, with the thumb clear of the palm.
const OFFER_FLEX:=[Vector3(.041,.244,.117),Vector3(.026,.325,.112),Vector3(.021,.424,.207),Vector3(.091,.382,.197),Vector3(.136,.212,.188)]
const OFFER_FAN:=[.017,.003,-.052,-.093]
const SUPPORT_FLEX:=[Vector3(.146,.208,.113),Vector3(.159,.264,.125),Vector3(.186,.337,.179),Vector3(.224,.417,.247)]
const SUPPORT_FAN:=[-.046,-.009,.008,.014]


func bind(skeleton:Skeleton3D)->void:
	super.bind(skeleton)
	for side in 2:
		var shoulder:=rig.find_bone("upperarm_l" if side==0 else "upperarm_r")
		shoulders.append(shoulder)
	arm_base.resize(2)
	arm_origin.resize(2)
	wrist_pose.resize(2)
	neck_bones=PackedInt32Array([rig.find_bone("neck_01"),rig.find_bone("Head")])
	neck_before.resize(2)

func restore()->void:
	if active:
		for side in 2:
			rig.set_bone_pose_rotation(shoulders[side],arm_base[side])
			rig.set_bone_pose_position(shoulders[side],arm_origin[side])
			rig.set_bone_pose_position(neck_bones[side],neck_before[side])
	super.restore()

func swing(joint:int,before:Vector3,after:Vector3)->void:
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(joint)).basis.get_rotation_quaternion()
	var turn_by:=Quaternion(before.normalized(),after.normalized())
	rig.set_bone_pose_rotation(joint,(parent.inverse()*turn_by*parent*rig.get_bone_pose_rotation(joint)).normalized())

func place_hand(side:int,target:Transform3D,softness:float,roll:float=.0)->void:
	var shoulder:=shoulders[side]
	var elbow:=ids[4+3*side]
	var wrist:=ids[5+3*side]
	var start:=rig.get_bone_global_pose(shoulder).origin
	var middle:=rig.get_bone_global_pose(elbow).origin
	var end:=rig.get_bone_global_pose(wrist).origin
	var axis:=target.origin-start
	var a:=start.distance_to(middle)
	var b:=middle.distance_to(end)
	# Avoid a straight elbow at the outer edge of the reach.
	var reach:=clampf(axis.length(),absf(a-b)+.004,a+b-.008)
	axis=axis.normalized()
	var along:=(a*a+reach*reach-b*b)/(2.*reach)
	var pole:=(middle-start).slide(start.direction_to(end)).slide(axis)
	if pole.length_squared()<.000001:pole=Vector3.DOWN.slide(axis)
	var outside:=Vector3(.45 if side==0 else -.45,-1.,-.12).slide(axis)
	pole=pole.normalized().lerp(outside.normalized(),softness).normalized()
	var bend:=start+axis*along+pole*sqrt(maxf(.0,a*a-along*along))
	swing(shoulder,middle-start,bend-start)
	var pose:=rig.get_bone_global_pose(elbow)
	swing(elbow,rig.get_bone_global_pose(wrist).origin-pose.origin,start+axis*reach-pose.origin)
	if absf(roll)>.0001:
		# Let the radius follow the offered palm. Rotate around the actual
		# elbow-to-wrist axis, keeping the wrist centre and elbow fixed.
		var forearm:=rig.get_bone_pose_position(wrist).normalized()
		var rotated:=rig.get_bone_pose_rotation(elbow)*Quaternion(forearm,roll)
		rig.set_bone_pose_rotation(elbow,rotated.normalized())
	var mount:=rig.get_bone_global_pose(elbow).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(wrist,(mount.inverse()*target.basis.get_rotation_quaternion()).normalized())

func shape_fingers(side:int,inviting:bool,t:float)->void:
	# Slightly stagger the release, keeping the outer two fingers curled.
	var right:=side==1
	var opening:=arc(t,.19,.86,1.75,2.66) if inviting and right else .0
	for digit in 5:
		var lag:=.041*digit
		var unfold:=arc(t,.27+lag,.78+lag,1.65-lag,2.37-lag)*opening
		var flex:float=[.232,.286,.351,.411,.138][digit]
		flex-=unfold*[.116,.143,.149,.128,.047][digit]
		var spread:float=[-.039,-.009,.014,.055,.113][digit]
		if inviting and right:
			# The index opens into the invitation. The two outside digits
			# keep a smaller rounded cup after their delayed release.
			var rest_curl:float=[.029,.041,.007,-.078,.19][digit]
			var relax:=arc(t,1.08+lag,1.44+lag,1.78,2.16)
			flex+=opening*(rest_curl+relax*[.018,.033,.048,.038,.0][digit])
			spread*=.762 if digit!=4 else .47
		for j in 3:
			var index:=15*side+digit*3+j
			var joint:=fingers[index]
			var q:=rig.get_bone_pose_rotation(joint)
			saved[ids.size()+index]=q
			var curve:float=flex*[.74,1.34,.79][j]+.016*sin(clock*1.83-.44*digit)
			var fan:=spread*(.31+.69*opening)*(1. if right else -1.) if j==0 else .0
			# Ease the proximal joints out of the palm, with most of
			# the bend in the second phalanx. The thumb rotates inwards.
			if inviting and right:
				# Each knuckle reaches the cupped pose in sequence, avoiding
				# a rigid fan as the wrist settles into the partner's reach.
				var chord:float=[.421,1.43,1.018][j] if digit!=4 else [.71,.9,1.34][j]
				if digit<4:
					var release:=arc(t,.51+lag,.918+lag,1.31+lag,1.87+lag)
					var glide:float=[-.018,.01,-.003,.023][digit]
					curve+=glide*release*[.43,1.,.73][j]
				curve*=lerpf(1.,chord,opening)
			var pose:=rest[index]*Quaternion(Vector3.RIGHT,curve)*Quaternion(Vector3.BACK,fan)
			if inviting and right and digit==4:
				# The thumb opposes the fingers along an oblique axis.
				var fold:float=[.035,.142,.298][j]
				var fold_side:float=[.143,.038,.147][j]
				var contact:=rest[index]*Quaternion(Vector3.RIGHT,fold)*Quaternion(Vector3.BACK,fold_side)
				pose=pose.slerp(contact,opening).normalized()
			if inviting:
				# Let each finger settle on a slightly different arc. Leave the
				# return to the original clip and the paired grasp untouched.
				if right:
					var hold:=arc(t,.43+lag,.94+lag,1.73-lag*.4,2.38-lag)
					var curl:float=OFFER_FLEX[digit][j]
					if digit<4:curl+=.009*sin(clock*2.13-.37*digit)*[.4,1.,.61][j]
					var side_angle:=.0
					if digit==4:side_angle=[-.133,-.093,.472][j]
					elif j==0:side_angle=OFFER_FAN[digit]
					var offered:=rest[index]*Quaternion(Vector3.RIGHT,curl)*Quaternion(Vector3.BACK,side_angle)
					pose=pose.slerp(offered,hold).normalized()
				elif digit<4:
					var soften:=arc(t,.32,.94,1.96,2.58)
					var bend_angle:float=SUPPORT_FLEX[digit][j]
					var fan_angle:float=SUPPORT_FAN[digit] if j==0 else .0
					var supported:=rest[index]*Quaternion(Vector3.RIGHT,bend_angle)*Quaternion(Vector3.BACK,fan_angle)
					pose=pose.slerp(supported,soften).normalized()
				else:
					var inward:=arc(t,.24,.87,1.98,2.62)
					var close_angle:float=[.241,.272,.196][j]
					var thumb_fan:float=[-.087,-.095,-.121][j]
					var folded:=rest[index]*Quaternion(Vector3.RIGHT,close_angle)*Quaternion(Vector3.BACK,thumb_fan)
					pose=pose.slerp(folded,inward).normalized()
			var weight:=(.878 if inviting and not right else .40)+.59*opening
			if digit==4:weight=(.61+.29*arc(t,.24,.87,1.98,2.62) if inviting and not right else .17)+.82*opening
			rig.set_bone_pose_rotation(joint,q.slerp(pose,weight).normalized())

func invitation(target:Transform3D,t:float)->Transform3D:
	# Draw in, offer the hand, turn the open palm towards him, then soften
	# the wrist. The elbow trails the leading knuckle through the lift.
	var draw:=arc(t,.0,.181,.235,.61)
	var lift:=arc(t,.25,.93,1.01,1.67)
	var settle:=arc(t,.95,1.46,1.89,2.37)
	var turn_palm:=arc(t,.29,1.02,1.74,2.43)
	target.origin+=Vector3(-.058*lift-.023*settle,.069*lift+.031*settle-.009*draw,.051*offer-.018*draw)
	var forward:=target.basis.y.normalized()
	var pronation:=Basis(forward,.851*turn_palm-.065*draw-.068*settle)
	var up:=forward.cross(Vector3.UP).normalized()
	target.basis=Basis(up,.101*lift+.012*settle)*pronation*target.basis
	return target

# Use the opposite knee to time the arms. The jog take has a large
# counter-rotation through the chest and folds the wrists into the sari.
# Preserve the head's original direction for the subsequent gaze pass.
func jog()->void:
	var neck_frame:=rig.get_bone_global_pose(ids[2]).basis
	for i in [0,1,3,6]:
		var joint:=ids[i]
		var neutral:=rig.get_bone_rest(joint).basis.get_rotation_quaternion()
		rig.set_bone_pose_rotation(joint,neutral.slerp(saved[i],.24 if i<2 else .41).normalized())
	var parent:=rig.get_bone_global_pose(parents[2]).basis
	rig.set_bone_pose_rotation(ids[2],(parent.inverse()*neck_frame).orthonormalized().get_rotation_quaternion())
	var knees:=rig.get_bone_global_pose(leg_ids[4]).origin-rig.get_bone_global_pose(leg_ids[1]).origin
	for i in 2:
		var side:=1.-2.*i
		var lead:=clampf(knees.z*side/.402,-1.,1.)
		var swing_angle:=-.28+.505*lead
		var bend_angle:=swing_angle+1.71+.151*lead
		var upper:=Vector3(.205*side,-cos(swing_angle),sin(swing_angle)).normalized()
		var lower:=Vector3(-.135*side,-cos(bend_angle),sin(bend_angle)).normalized()
		var axis:=upper.cross(lower).normalized()
		var elbow:=ids[4+i*3]
		var wrist:=ids[5+i*3]
		var frame:=Basis(axis,upper,axis.cross(upper))
		var fore:=Basis(axis,lower,axis.cross(lower))
		var socket:=rig.get_bone_global_pose(ids[3+i*3]).basis
		rig.set_bone_pose_rotation(shoulders[i],(socket.inverse()*frame).orthonormalized().get_rotation_quaternion())
		rig.set_bone_pose_rotation(elbow,(frame.transposed()*fore).get_rotation_quaternion())
		rig.set_bone_pose_rotation(wrist,Quaternion(Vector3.UP,side*.29))

func sample(body,dt:float,_voice:Dictionary,_speech_time:float)->void:
	if not rig or dt<=.0:return
	clock+=dt
	var paired:bool=body.motion=="chapter/GiveHand"
	var inviting:bool=body.motion=="promise/VowSita"
	var still:bool=body.motion in FOLDED and not body.travelling and body.pivot_span<=.0
	var t:float=body.phrases.seconds if inviting else body.motion_time
	offer=arc(t,.11,.86,1.84,2.69) if inviting else .0
	for i in ids.size():saved[i]=rig.get_bone_pose_rotation(ids[i])
	for side in 2:
		arm_base[side]=rig.get_bone_pose_rotation(shoulders[side])
		wrist_pose[side]=rig.get_bone_global_pose(ids[5+side*3])
		arm_origin[side]=rig.get_bone_pose_position(shoulders[side])
		# The old clips also key shoulder translation, even in a walk.
		# Keep the new socket and take the wrist target from the recording.
		var mount:=rig.get_bone_rest(shoulders[side]).origin
		rig.set_bone_pose_position(shoulders[side],mount)
	chest_base=rig.get_bone_pose_position(ids[0])
	# Set the collar height before the final head turn and attachment update.
	for j in 2:
		var joint:=neck_bones[j]
		var axes:=rig.get_bone_global_pose(rig.get_bone_parent(joint)).basis
		neck_before[j]=rig.get_bone_pose_position(joint)
		rig.set_bone_pose_position(joint,neck_before[j]+axes.inverse()*(Vector3.DOWN*(.006 if j==0 else .013)))
	active=true
	planted=false
	used_fingers=still and not paired
	if body.motion==body.jog_clip:
		jog()
		return
	if still and not paired:
		shift(body,dt)
		# A landing can finish with the heel just below the floor before
		# the standing blend has reached full weight.
		if planted:
			for i in 2:
				var height:float=body.feet.midpoint(i).y-rig.global_position.y
				if height<.0015:body.feet.translate_sole(i,Vector3.UP*(.0015-height))
	else:reset_stance()
	var phase:=TAU*clock/4.22+.73
	breath=(sin(phase)+.143*sin(2.*phase-.4))*(1. if still else .39)
	var axes:=rig.get_bone_global_pose(parents[0]).basis
	var rise:=Vector3(.0,.0052*breath,.0017*breath)
	rig.set_bone_pose_position(ids[0],chest_base+axes.inverse()*rise)
	turn(0,-.013*breath,.019*hip_weight,.019*hip_weight)
	turn(1,-.014*breath,-.009*hip_weight,-.013*hip_weight)
	turn(2,.017*breath,-.004*hip_weight,-.015*hip_weight)
	for side in 2:
		var sign_x:=1.-2.*side
		var invitation_side:=inviting and side==1
		var a:=offer if invitation_side else .0
		turn(3+3*side,.0,-.026*sign_x*a,sign_x*(.019*breath-.04*a))
		var target:=wrist_pose[side]
		if still and not paired:
			# The folded hands move with the chest, below the collar.
			target.origin+=rise*.56+Vector3(.013*hip_weight,-.004*absf(hip_weight),.004*breath)
		# Let the supporting elbow open before the bangles reach the
		# upper arm. The offered right palm keeps its paired target.
		if paired and side==0:
			var root:=rig.get_bone_global_pose(shoulders[side]).origin
			var reach:=target.origin-root
			target.origin+=reach.normalized()*.048*(1.-smoothstep(.156,.234,reach.length()))
		if inviting and side==0:
			# Anchor her free hand below the other forearm as the offer opens.
			var curve:=arc(t,.01,.62,2.10,2.89)
			var anchor:=Vector3(.059,1.088,.150)
			target.origin=target.origin.lerp(anchor,.89*curve)
			var toward:=Vector3(-.957,.012,-.265).normalized()
			var adjust:=Quaternion(target.basis.y.normalized(),toward)
			target.basis=Basis(Quaternion.IDENTITY.slerp(adjust,curve*.9))*target.basis
			# Let the fingertips rest alongside the pallu as the thumb
			# turns toward the index and the little finger follows.
			target.basis=Basis(target.basis.y.normalized(),.154*curve)*target.basis
		if invitation_side:target=invitation(target,t)
		if inviting:
			# Carry the offered hand over her resting fingers on the way
			# out and back. Divide the clearance between both elbows.
			var pass_out:=arc(t,.025,.19,.32,.55)
			var pass_back:=arc(t,2.26,2.5,2.67,2.82)
			var clearance:=Vector3(-.026,.03,.0)*pass_out+Vector3(-.011,.023,.0)*pass_back
			target.origin+=clearance*(.53 if invitation_side else -.47)
		var roll:=1.019*arc(t,.24,.98,1.72,2.47) if invitation_side else .0
		place_hand(side,target,.078+.30*a,roll)
		if used_fingers:shape_fingers(side,inviting,t)
