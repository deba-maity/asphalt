extends "res://mithila/space/promise/phrases.gd"
# A listener has no voice key. Stage each silent reply against the
# current shot clock so skipping a sentence cannot replay it elsewhere.
var scene:=""
var beat:=-1
var seconds:=.0
var inclined:=false
var back:Quaternion
var nape:Quaternion
var response:=Vector3.ZERO
var chest:=Vector3.ZERO
var inclination:=Vector3.ZERO

var palm_left:=-1
var palm_right:=-1
var index_base:=-1
var small_base:=-1
var hand_keys:Array[int]=[]
var relaxed:Array[Quaternion]=[]

func bind(skeleton:Skeleton3D,library:Resource,drummer:bool=false) -> void:
	super.bind(skeleton,library,drummer)
	palm_left=rig.find_bone("hand_l")
	palm_right=rig.find_bone("hand_r")
	index_base=rig.find_bone("index_01_l")
	small_base=rig.find_bone("pinky_01_l")
	hand_keys=[palm_left,palm_right]
	for finger:String in ["index","middle","ring","pinky","thumb"]:
		for segment in range(1,4):
			hand_keys.append(rig.find_bone("%s_0%d_r"%[finger,segment]))

func invitation() -> void:
	var reach:=window(.23,.82,1.98,2.72)
	if reach<=.0:return
	for bone in hand_keys:relaxed.append(rig.get_bone_pose_rotation(bone))
	# Let the left hand settle in the direction of the forearm instead
	# of holding a hard bend while the right hand makes the invitation.
	var elbow:=rig.get_bone_parent(palm_left)
	var wrist:=rig.get_bone_global_pose(palm_left).origin
	var arm:=rig.get_bone_global_pose(elbow)
	var knuckles:=rig.get_bone_global_pose(index_base).origin.lerp(rig.get_bone_global_pose(small_base).origin,.5)
	var ease:=Quaternion((knuckles-wrist).normalized(),(wrist-arm.origin).normalized())
	var mount:=arm.basis.get_rotation_quaternion()
	var turn:=Quaternion.IDENTITY.slerp(ease,.45*reach)
	rig.set_bone_pose_rotation(palm_left,(mount.inverse()*turn*mount*relaxed[0]).normalized())
	# Open from index to little finger. The thumb stays turned away
	# from the palm, then releases as the wrist draws back.
	var release:=window(.71,1.14,1.62,2.23)
	lean(palm_right,.046*reach,-.01*release,-.037*reach)
	for digit in 5:
		var delay:=.044*digit
		var open:=window(.32+delay,.82+delay,1.82-delay,2.54-delay)
		var curl:float=[.112,.141,.182,.231,.146][digit]
		var spread:float=[-.05,-.012,.03,.083,.085][digit]
		for segment in 3:
			var index:=2+3*digit+segment
			var joint:=hand_keys[index]
			var rest:=rig.get_bone_rest(joint).basis
			var angle:float=curl*[.72,1.43,.86][segment]+.055*(1.-release)
			var side:=spread if segment==0 else .0
			var pose:=rest*Basis(Vector3.RIGHT,angle)*Basis(Vector3.BACK,side)
			rig.set_bone_pose_rotation(joint,relaxed[index].slerp(pose.get_rotation_quaternion(),open))

func cue(location:String,index:int,elapsed:float) -> void:
	scene=location
	beat=index
	seconds=elapsed

func restore() -> void:
	# Remove the listening pose before the underlying spoken gesture.
	for i in relaxed.size():rig.set_bone_pose_rotation(hand_keys[i],relaxed[i])
	relaxed.clear()
	if inclined:
		rig.set_bone_pose_rotation(spine,back)
		rig.set_bone_pose_rotation(neck,nape)
		inclined=false
	super.restore()

func window(a:float,b:float,c:float,d:float) -> float:
	return smoothstep(a,b,seconds)*(1.-smoothstep(c,d,seconds))

func court() -> void:
	match beat:
		0:
			var visitor:=window(.94,1.51,2.11,2.88)
			# She notices the visitor before turning back to Janaka.
			response=Vector3(.19,.0,.14)*visitor
			inclination.z=-.046*visitor
			chest.y=.018*visitor
		1:
			var watchers:=window(1.51,1.97,2.61,3.18)
			var bow:=window(3.64,4.25,4.62,5.47)
			chest=Vector3(.023*watchers,.014*bow,-.012*watchers)
			inclination=Vector3(.0,.026*bow-.017*watchers,.041*watchers-.032*bow)
		2:
			var request:=window(.31,1.17,1.88,3.13)
			response=Vector3(.13,.04,.07)*request
			inclination.z=.047*request

func report() -> void:
	if beat==0:
		# The eyes move first. Hold a breath, release it through
		# the shoulders and settle towards the unhurt Rama.
		var draw:=window(.06,.39,.97,1.81)
		var ease:=window(1.27,2.18,2.46,3.46)
		chest=Vector3(.0,-.041*draw+.017*ease,-.009*draw)
		inclination=Vector3(.0,.018*draw+.033*ease,-.049*ease)
	elif beat==2:
		var relief:=window(2.89,3.71,4.21,5.23)
		response=Vector3(.0,.0,.28)*relief
		inclination.y=.048*relief

func daughter() -> void:
	# Her father remembers the steps. She remembers listening to the
	# wind, and turns a little towards it before correcting him.
	if scene=="blue":
		if beat==0:
			# Return her smile to Janaka as her eyes reopen on the
			# last word. Release it before he starts to answer.
			var warmth:=window(3.21,3.75,4.03,4.31)
			inclination.z=-.071*window(2.47,3.12,3.55,4.23)+.043*warmth
			response.z=.236*warmth
		elif beat==1:
			var memory:=window(.23,.78,1.36,2.22)
			response=Vector3(.08,.0,.21)*memory
			inclination.z=.054*memory
		elif beat==2:
			var silk:=window(.69,1.38,1.91,2.44)
			inclination.x=-.083*silk
			inclination.y=-.056*silk
			response.z=.11*window(2.06,2.9,3.1,3.95)
	elif scene=="assembly":
		if beat==1:
			var wait:=window(.24,.85,1.43,2.31)
			var hear:=window(1.88,2.69,3.01,3.9)
			inclination.y=-.041*wait+.056*hear
			response=Vector3(.162*wait,.15*hear,-.16*hear)
		elif beat==2:
			var quiet:=window(1.16,1.85,2.65,3.4)
			chest.y=.016*quiet
			inclination.z=.038*quiet
			response.z=-.127*quiet
	elif scene=="return":
		# Question, pause and decision. Hold her gaze on Janaka at
		# the end of her answer even after the hand has dropped.
		match beat:
			0:
				var ask:=window(.43,1.27,2.01,3.18)
				inclination.z=-.049*ask
				response=Vector3(.083,.051,-.103)*ask
			1:
				var pause:=window(1.05,1.74,2.34,3.55)
				inclination.y=.051*pause
				response=Vector3(.0,.125,-.104)*pause
			2:
				var decision:=window(1.76,2.65,3.68,4.41)
				inclination.y=-.034*decision
				chest.y=.011*decision
				response.z=.147*decision
			3:
				var joy:=window(.26,.96,1.97,2.85)
				response.z=.27*joy
				inclination.z=.051*joy

func ceremony() -> void:
	match beat:
		1:
			var blessing:=window(2.11,2.74,3.89,4.76)
			inclination.z=.041*blessing
			response=Vector3(.064,.0,.25)*blessing
		2:
			var joy:=window(.28,1.06,1.99,2.84)
			var sorrow:=window(3.02,3.86,4.57,5.54)
			var together:=window(4.86,5.53,5.87,6.78)
			chest=Vector3(.0,.013*joy-.011*sorrow+.018*together,.0)
			inclination=Vector3(.0,.023*sorrow-.024*together,.027*joy-.045*sorrow)
		3:
			# "I will listen for your voice." A small nod as her
			# eyes lower, then a smile on the return to eye contact.
			var nod:=window(1.46,1.83,1.89,2.34)
			var rise:=window(1.94,2.61,3.05,3.74)
			# Let her ear incline towards him as she listens, then
			# straighten ahead of the answering hand gesture.
			var listen:=window(1.31,2.52,3.08,3.81)
			chest.y=.018*nod
			var tilt:=.069*listen+.044*rise+.046*window(.0,.86,1.32,2.21)
			inclination=Vector3(.0,.039*nod-.016*rise,tilt)
			var answer:=window(.07,.74,1.18,1.89)
			response=Vector3(.083*window(.94,1.42,1.56,1.93),-.063*answer,.39*answer+.56*rise+.08*nod)
		4:
			var offer:=window(.0,.76,2.34,2.84)
			chest.y-=.072*offer
			inclination.y-=.109*offer
			inclination.z+=.036*offer
			response.z=.27*window(.11,.58,1.26,1.72)+.35*window(1.62,2.16,2.51,2.96)
		6:
			# Hold the smile a little past the memory of the noise.
			var smile:=window(.73,1.47,2.21,3.55)
			inclination=Vector3(.0,-.025*smile,-.049*smile)
			chest.y=.018*window(1.97,2.73,3.31,4.34)
			response.z=.186*smile
		7:
			var question:=window(.46,1.22,1.94,3.56)
			inclination.z=.05*question
			response=Vector3(.064,.0,.16)*question
		8:
			# Keep both arms and the shoulders on the paired hand keys.
			response.z=.23*window(3.13,4.39,4.89,5.49)

	# Balance over the hips before the reply. Retract the neck at the
	# root while the head bows slightly, keeping the hand free to offer.
	if beat in [2,3,4,6,7]:
		chest.y-=.036
		inclination.y-=.073

func perform(delta:float,voice:Dictionary,stamp:float,mark:Vector3,moving:bool) -> Vector3:
	emotion=Vector3.ZERO
	var target:=super.perform(delta,voice,stamp,mark,moving)
	if beat<0:return target
	chest=Vector3.ZERO
	inclination=Vector3.ZERO
	response=Vector3.ZERO
	match scene:
		"janaka":court()
		"thunder":report()
		"wedding":ceremony()
		"blue","assembly","return":daughter()
	var inviting:=scene=="wedding" and beat==4
	beat=-1
	if moving:return target
	emotion+=response
	if chest.is_zero_approx() and inclination.is_zero_approx():return target
	back=rig.get_bone_pose_rotation(spine)
	nape=rig.get_bone_pose_rotation(neck)
	inclined=true
	if not chest.is_zero_approx():lean(spine,chest.x,chest.y,chest.z)
	lean(neck,inclination.x,inclination.y,inclination.z)
	if inviting:invitation()
	return target
