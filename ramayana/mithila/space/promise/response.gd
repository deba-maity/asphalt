extends RefCounted

# A line is delivered to the whole room, including the silent listeners.
var role:=""
var scene:=""
var line:=-1
var speaker:=""
var intent:=""
var time:=.0
var duration:=.0
var pending:=false
var rig:Skeleton3D
var joints:=PackedInt32Array()
var parents:=PackedInt32Array()
var saved:Array[Quaternion]=[]
var active:=false
var direction:=1.
var lag:=.0
var amplitude:=.0
var accents:=PackedFloat32Array()
var chest:=Vector3.ZERO
var neck:=Vector3.ZERO
var reach:=Vector2.ZERO
var eyes:=Vector2.ZERO
var expression:=Vector3.ZERO
var tension:=Vector3.ZERO
var lids:=.0
var ribs_pose:=Vector3.ZERO
var neck_pose:=Vector3.ZERO
var hands_pose:=Vector2.ZERO
var face_pose:=Vector3.ZERO
var previous_face:=Vector3.ZERO
var breath_pose:=Vector3.ZERO
var sight:=Vector2.ZERO
var closing:=.0
var weight:=.0
var subject:=false
var phrase_start:=.0
var phrase_end:=.0
var companion:=preload("res://mithila/space/promise/companion.gd").new()

# Each pair names the gesture and the time the thought begins in the
# recording. The next thought can interrupt the hand's return. Paired
# actions such as the blessing and the joining of hands keep their takes.
const DELIVERY:={
	"king":{
		0:[[.0,"promise/Father"]],
		1:[[.0,"promise/Answer"]],
		2:[[.0,"promise/GuideWater"],[1.88,"chapter/Welcome"]]},
	"manthara":{
		1:[[.0,"promise/GatherHands"],[1.673,"promise/Answer"]],
		2:[[.0,"promise/Indicate"],[3.11,"promise/Raise"]],
		3:[[.0,"chapter/SitaInCourt"]]},
	"boons":{
		0:[[.0,"promise/Father"],[2.16,"promise/Listen"]],
		1:[[.0,"promise/Promise"],[2.26,"promise/Raise"]],
		2:[[.0,"chapter/Answer"],[1.861,"chapter/Welcome"]],
		3:[[.0,"promise/Raise"]],
		4:[[.0,"promise/WitnessElder"]],
		5:[[.0,"promise/Indicate"],[2.643,"promise/River"]],
		6:[[.0,"promise/WitnessElder"]],7:[[.0,"promise/Father"]]},
	"word":{
		0:[[.0,"promise/Answer"]],1:[[.0,"promise/WitnessElder"]],
		2:[[.0,"promise/Raise"],[3.29,"promise/Indicate"]],
		3:[[.0,"promise/Listen"]],4:[[.0,"chapter/SitaInCourt"]],
		5:[[.0,"chapter/Answer"],[1.611,"chapter/Welcome"]]},
	"wife":{
		0:[[.0,"promise/Answer"],[2.26,"promise/River"]],
		1:[[.0,"promise/GatherHands"],[1.79,"promise/VowSita"]],
		2:[[.0,"chapter/Answer"]],
		3:[[.0,"promise/Protect"],[1.96,"promise/VowSita"]]},
	"arms":{
		0:[[.0,"promise/Listen"],[1.766,"chapter/Welcome"]],
		2:[[.0,"chapter/Answer"],[1.56,"promise/Indicate"]]},
	"farewell":{
		0:[[.0,"promise/Father"]],2:[[.0,"promise/Promise"]],
		3:[[.0,"promise/River"],[1.932,"promise/WitnessElder"]]},
	"watch":{
		0:[[.0,"promise/Father"]],1:[[.0,"promise/River"]],
		2:[[.0,"promise/Study"],[1.663,"chapter/Answer"]]},
	"plea":{0:[[.0,"promise/Promise"],[2.02,"promise/Father"]]},
	"counsel":{0:[[.0,"promise/Answer"]]}
}

func bind(skeleton:Skeleton3D)->void:
	rig=skeleton
	for key in ["spine_02","neck_01","clavicle_l","upperarm_l","lowerarm_l","hand_l","clavicle_r","upperarm_r","lowerarm_r","hand_r"]:
		var bone:=rig.find_bone(key)
		joints.append(bone)
		parents.append(rig.get_bone_parent(bone))
	saved.resize(joints.size())

func reset()->void:
	restore()
	companion.reset()
	pending=false
	line=-1
	weight=.0
	ribs_pose=Vector3.ZERO
	neck_pose=Vector3.ZERO
	hands_pose=Vector2.ZERO
	face_pose=Vector3.ZERO
	previous_face=Vector3.ZERO
	breath_pose=Vector3.ZERO
	sight=Vector2.ZERO
	closing=.0

func restore()->void:
	if not active:return
	for i in joints.size():rig.set_bone_pose_rotation(joints[i],saved[i])
	active=false

func cue(id:String,location:String,index:int,source:String,action:String,at:float,voice:Dictionary)->void:
	if index!=line or location!=scene or source!=speaker or id!=role:
		phrase_start=.0
		phrase_end=.0
		subject=id==source
		var seed:=absi((id+location+str(index)).hash())
		direction=1. if seed%2==0 else -1.
		lag=.158+.061*(seed%7)
		amplitude=.74+.049*(seed%8)
		if id in ["lakshmana","manthara","shatrughna"]:amplitude*=1.19
		if id in ["rama","vasishtha","vishvamitra"]:amplitude*=.86
		# A shared recording supplies the beat. Keep response timing local
		# to each listener so a room of people never nods in unison.
		accents=phrasing(voice.get("mouth",[]))
	role=id
	scene=location
	line=index
	speaker=source
	intent=action
	time=at
	duration=float(voice.get("seconds",.0))
	pending=true

# Find the strongest spoken attacks separated by pauses in the recorded
# loudness curve. One broad movement per thought, not one per syllable.
func phrasing(samples:Array)->PackedFloat32Array:
	var result:=PackedFloat32Array()
	var onset:=-1
	var last:=-1
	var centre:=-1
	var best:=.0
	for i in samples.size()+6:
		var sound:=float(samples[i])/255. if i<samples.size() else .0
		if sound>.42:
			if onset<0:onset=i
			last=i
			var value:=sound-.0038*(i-onset)
			if value>best:
				best=value
				centre=i
		elif onset>=0 and (i-last>4 or i-onset>39):
			if last-onset>=2 and best>.57 and (result.is_empty() or centre/24.-result[-1]>.84):
				result.append(centre/24.)
			onset=-1
			best=.0
	return result

func window(a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,time)*(1.-smoothstep(c,d,time))

func delivery(fallback:String)->String:
	phrase_start=.0
	phrase_end=.0
	if scene not in DELIVERY or line not in DELIVERY[scene]:return fallback
	var parts:Array=DELIVERY[scene][line]
	var clip:=fallback
	phrase_end=duration+.21
	for part:Array in parts:
		if time<float(part[0]):
			phrase_end=float(part[0])
			break
		phrase_start=float(part[0])
		clip=part[1]
	return clip

func delivery_phase(fraction:float)->float:
	if phrase_end<=.0:return fraction
	var u:=clampf((time-phrase_start)/maxf(.41,phrase_end-phrase_start),.0,1.)
	# Keep the arm engaged during a change of thought, and soften its
	# release across the breath at the end of a complete sentence.
	var cut:=phrase_end<duration
	return lerpf(.0,.754 if cut else 1.,u)

func listen(rest:String,addressed:bool)->String:
	# A warning has a single first responder. The rest of the company
	# hears it in their own time, without all raising an arm at once.
	if time<lag:return rest
	if scene=="boons" and role=="dasharatha" and line==5:return "promise/HearCall"
	if scene=="meeting" and line==2:
		if role=="lakshmana" and time>.73:return "promise/HearCall"
		if role=="sita" and time>1.27:return "promise/GatherHands"
		return rest
	if not addressed or (role=="kaikeyi" and scene in ["boons","word"]):return rest
	if scene=="wife" and role=="sita":return "promise/Listen"
	if intent=="grief" and role in ["kausalya","sita","bharata"]:return "promise/GatherHands"
	if intent in ["warn","alarm"] and role in ["lakshmana","shatrughna"]:return "promise/HearCall"
	return "promise/Listen"

func listen_time(length:float)->float:
	var start:=lag
	if scene=="meeting" and line==2:
		if role=="lakshmana":start=.73
		if role=="sita":start=1.27
	# Let the acknowledgement start from the first frame of its take.
	# A long speech holds the middle pose before the hand settles.
	var span:=maxf(length,duration-start+.16)
	var u:=clampf((time-start)/span,.0,1.)
	var hold:=smoothstep(.0,.44,u)*.5+smoothstep(.64,1.,u)*.5
	return length*lerpf(u,hold,smoothstep(length,2.*length,span)*.72)

func blink(at:float,hold:=.04)->void:
	lids=maxf(lids,window(at,at+.062,at+.062+hold,at+.206+hold))

func score(mood:String)->void:
	var onset:=.0
	var stress:=.0
	var reply:=.0
	for i in accents.size():
		var t:=accents[i]
		if absf(time-t)>1.4:continue
		var strength:=1. if i==0 else (.83 if i==accents.size()-1 else .49)
		onset+=window(t-.31,t-.108,t+.014,t+.204)*strength
		stress+=window(t-.151,t+.13,t+.231,t+.608)*strength
		reply+=window(t+lag,t+lag+.239,t+lag+.332,t+lag+.79)*strength
	var gap:=maxf(duration,.5)
	var begin:=smoothstep(.0,.48,time)
	var finish:=smoothstep(gap-.87,gap-.12,time)
	var sad:=mood=="loss" or intent in ["grief","loss","fall"]
	var question:=intent=="ask" or (scene=="road" and line in [0,2])
	var firm:=mood=="resolve" or intent in ["edict","firm","warn"]
	var warm:=intent in ["welcome","smile","assure","bless","tender"] or mood=="vow"
	if subject:
		var lift:=.58*onset-.81*stress
		var press:=begin*(1.-.72*finish)
		chest=Vector3(.041*stress+.03*press,.064*direction*press,.029*direction*stress)
		neck=Vector3(-.111*lift-.021*press,.056*direction*(onset-stress),-.065*direction*press)
		expression=Vector3(.19*onset,.096*stress,.09*stress if warm else .0)
		tension=Vector3(.11*stress,.0,.11*onset)
		if question:
			neck+=Vector3(-.114*finish,.0,.064*direction*finish)
			expression.x+=.218*finish
			chest.x+=.035*finish
		if firm:
			chest.x+=.038*stress
			neck.z*=.28
			tension.x+=.195*press
		if sad:
			chest.x+=.068*press
			neck.x+=.085*finish
			expression.y+=.164*begin
			tension.y+=.134*begin
		if warm:expression.z+=.168*finish
	else:
		var hear:=window(lag,lag+.381,gap-.28,gap+.27)
		var settle:=window(lag+.27,lag+.64,lag+.86,lag+1.49)
		var attentive:=.54+.46*amplitude
		chest=Vector3(.051*hear,.072*direction*settle,-.026*direction*hear)
		neck=Vector3(-.062*hear+.048*reply,-.048*direction*settle,.091*direction*hear)
		expression=Vector3(.18*settle,.082*hear,.0)
		tension=Vector3(.075*hear,.0,.115*settle)
		if sad:
			chest.x+=.048*finish
			neck.x+=.129*finish
			expression.y+=.228*hear
			tension.y+=.194*hear
		elif firm:
			chest.x-=.102*settle
			expression.y+=.106*hear
			tension.x+=.167*reply
		elif warm:
			neck.x+=.079*reply
			expression.z+=.217*hear
		eyes=Vector2(.043*direction,-.096)*settle*attentive
	# Extend the reaction past the speaker's last word.
	if scene in ["road","janaka","thunder","wedding"] or intent.is_empty():
		mithila()
	else:
		kosala()
	gesture(stress,reply)

# A turn of the palm leads the explanation. Use the free hand on takes
# with a named gesture, and let the leading wrist finish the phrase.
func gesture(stress:float,reply:float)->void:
	if scene not in ["road","janaka","blue","assembly","father","quiet","household","home","king","arms","mother","wife","boons","word","guard","watch","street","quay","flowers","plea","counselors","widows","welcome","traces","figs","counsel","forest","smoke","sage","hill"]:return
	if role in ["ketu","malini","vishvamitra","manthara","trijata","vasishtha","potter"]:return
	var active_hand:=window(.06,.568,maxf(.69,duration-.79),maxf(.91,duration))
	if not subject:
		if role=="rama" and scene=="road" and line==0:
			reach.y=.33*window(1.71,2.27,3.14,4.518)
		elif role=="dasharatha" and scene=="boons" and line in [3,5]:
			reach.x=.626*window(.59,.945,1.211,1.987)
		elif role=="rama" and scene=="wife" and line==4:
			reach.y=.47*window(2.178,2.731,3.13,3.986)
		elif role=="sita" and scene=="home" and line==2:
			reach.x=.278*reply
		return
	if scene in ["road","plea","janaka"] or phrase_end>.0:return
	match intent:
		"look","show","warn","map":
			reach.y=(.264+.27*stress)*active_hand
		"firm","ask","assure","smile","recall":
			reach.x=(.223+.277*stress)*active_hand
		"grief","vow","pray","offer","present","bless","kneel","help","fall":
			return
		_:
			if role=="rama":reach.x=.373*active_hand
	if scene=="home":
		if line==1:reach.x=.731*window(.043,.724,1.63,3.14)
		elif line==2:reach.y=.828*window(.183,.871,2.094,3.576)
		elif line==3:reach.y=.491*window(.141,.824,1.887,3.375)

func rotate(i:int,v:Vector3)->void:
	var parent:=rig.get_bone_global_pose(parents[i]).basis.get_rotation_quaternion()
	var swing:=Quaternion(Vector3.BACK,v.z)*Quaternion(Vector3.UP,v.y)*Quaternion(Vector3.RIGHT,v.x)
	rig.set_bone_pose_rotation(joints[i],(parent.inverse()*swing*parent*saved[i]).normalized())

func travelling_line(body,mark:Vector3)->void:
	# A partner can be on either side of the road. Lead with the eyes,
	# then turn the upper body and free the nearer hand from its stride.
	var look:Vector3=body.global_basis.orthonormalized().inverse()*(mark-body.eye_position())
	var glance:=clampf(atan2(look.x,look.z),-.92,.92)
	chest.y+=glance*(.29 if subject else .18)
	neck.y+=glance*(.237 if subject else .301)
	var first:=window(.24,.69,1.01,1.65)
	var late:=window(duration-1.41,duration-.84,duration-.27,duration+.34)
	var response:=window(.61+lag,1.12+lag,duration-.14,duration+.44)
	var lift:=.0
	match scene:
		"walk_flowers","walk_quay","walk_staff","walk_horses","walk_forest","walk_roof":
			# The answer to the story lands after the speaker's smile.
			expression.z+=(.26*late if subject else .32*response)
			neck.z+=.084*direction*late
			if line>0 and subject:lift=.61*first
		"walk_promise","walk_dust":
			if role=="lakshmana":
				neck.x-=.13*first
				eyes.y+=.127*first
				tension.x+=.36*response
				if subject:lift=.76*first
			elif subject:lift=.67*late
		"walk_summons","walk_lamp","walk_gate","walk_silence","walk_father","walk_water":
			var burden:=late if subject else response
			neck.x+=.189*burden
			eyes.y-=.19*burden
			tension.y+=.187*burden
			if subject:blink(maxf(.37,duration-1.03),.191)
		"walk_figs","walk_banyan","walk_deer":
			var trees:=scene!="walk_deer"
			neck.x+=(-.173 if trees else .13)*first
			eyes.y+=(.171 if trees else -.18)*first
			if subject and line>0:lift=.81*first
		"walk_market","walk_steps","walk_jars":
			if subject and role!="dipika":lift=.63*first
			if not subject:neck.x+=.17*late
	if lift>.0:
		# Keep the same hand through the end of the gesture even when
		# the glance has returned to the path.
		if absf(glance)>.21 and hands_pose.length()<.03:direction=signf(glance)
		reach[0 if direction>.0 else 1]=lift

func sample(body,dt:float,mood:String,mark:Vector3)->Vector3:
	var on:bool=pending and not body.rolling and body.motion!="range/Shoot"
	var roadside:bool=on and scene.begins_with("walk_")
	var observing:bool=companion.pending and not pending and not body.rolling and body.motion!="range/Shoot"
	pending=false
	companion.pending=false
	if not on and not observing and weight<.002:return mark
	chest=Vector3.ZERO
	neck=Vector3.ZERO
	reach=Vector2.ZERO
	eyes=Vector2.ZERO
	expression=Vector3.ZERO
	tension=Vector3.ZERO
	lids=.0
	if on:score(mood)
	elif observing:mark=companion.act(self,mark)
	if roadside:travelling_line(body,mark)
	var ease:=1.-exp(-dt*10.)
	var quick:=1.-exp(-dt*16.)
	weight=lerpf(weight,1. if on or observing else .0,ease)
	var paired:bool=body.motion in ["chapter/GiveHand","chapter/TakeHand","promise/Pulse","promise/Reed","chapter/ReturnTheBow"]
	var standing:bool=not body.travelling and body.motion!=body.pace_clip
	var free:float=(.0 if paired else (.52 if not standing else 1.))*(1. if observing else amplitude)
	var phrase:float=body.phrases.influence if body.phrases else .0
	free*=1.-.51*phrase
	if body.running:free*=.18
	if not observing and scene in ["sixth","breath","reeds","parents","lastwater","rites","ground","consecrate","sandals","parting","house","brothers","meeting"]:
		free*=.3
	ribs_pose=ribs_pose.lerp(chest.limit_length(.254)*free,ease)
	neck_pose=neck_pose.lerp(neck.limit_length(.329)*minf(1.,.54+.57*free),quick)
	hands_pose=hands_pose.lerp(reach*free,1.-exp(-dt*8.3))
	# Integrate across each audio interval, including both sampled ends.
	var average:=previous_face.lerp(expression,.5+minf(.22,dt*1.333))
	face_pose=face_pose.lerp(average,quick)
	previous_face=expression
	breath_pose=breath_pose.lerp(tension,ease)
	sight=sight.lerp(eyes,1.-exp(-dt*36.))
	closing=lerpf(closing,lids,1.-exp(-dt*45.))
	if body.rolling or body.motion=="range/Shoot":return mark
	for i in joints.size():saved[i]=rig.get_bone_pose_rotation(joints[i])
	active=true
	if not paired and not body.pilgrim:rotate(0,ribs_pose)
	if body.motion!="promise/Reed":rotate(1,neck_pose)
	if not paired:companion.arms(self,body,dt,observing)
	if not paired and (standing or roadside) and not body.pilgrim:
		for i in 2:
			var send:=minf(.89,hands_pose[i])
			if absf(send)<.002:continue
			var side:=1.-2.*i
			var start:=2+4*i
			rotate(start,Vector3(-.029,-.084*side,.091*side)*send)
			rotate(start+1,Vector3(-.408,-.171*side,.172*side)*send)
			rotate(start+2,Vector3(-.827,-.397*side,.0)*send)
			rotate(start+3,Vector3(.189,.28*side,.512*side)*send)
	var anchor:Vector3=body.eye_position()
	var ray:=mark-anchor
	var radius:=maxf(.32,ray.length())
	var sideward:=Vector3.UP.cross(ray).normalized()
	return mark+radius*(sideward*sight.x+Vector3.UP*sight.y)

func mithila()->void:
	match scene:
		"road":
			# Lakshmana compares yesterday's fire with tomorrow's. The
			# elder waits for Rama to turn before letting the joke land.
			if line==0 and role=="rama":
				var hear:=window(.43,.89,1.27,1.92)
				var enjoy:=window(2.93,3.81,4.57,5.46)
				neck+=Vector3(.106*hear,-.163*hear,.071*enjoy)
				chest.y-=.119*hear
				expression.z+=.357*enjoy
				blink(2.06)
			if line==1 and role in ["rama","lakshmana"]:
				var at:=4.19 if role=="rama" else 4.51
				var horizon:=window(at,at+.54,6.76,7.81)
				eyes+=Vector2(.179,.156)*horizon
				neck+=Vector3(-.126,.214,-.062)*horizon
				tension.x+=.23*horizon
			if line==2 and role=="rama":
				var ask:=window(.39,.76,1.36,2.2)
				neck+=Vector3(-.074,.109,.099)*ask
				chest+=Vector3(.035,.118,.0)*ask
			if line==3 and role!="rama":
				var smile:=window(.41+lag,1.87,2.92,3.73)
				expression.z+=smile*(.343 if subject else .217)
				if subject:neck.z+=.119*smile
		"janaka":
			if role=="rama" and line in [0,1]:
				var study:=window(1.01,1.49,6.87 if line==0 else 3.45,duration)
				eyes.y-=.215*study
				neck.x+=.165*study
				tension.x+=.226*study
			if role=="janaka" and line==1:
				var turn:=window(.81,1.36,2.95,4.42)
				neck+=Vector3(-.093,-.162,.072)*turn
				expression.x+=.24*turn
			if role=="rama" and line==2:
				blink(.089)
				chest.x+=.106*window(.13,.64,1.17,2.17)
				expression.x+=.228*window(.52,.798,1.446,2.236)
		"thunder":
			if line==0 and role!="rama":
				var recoil:=1.-smoothstep(.129,.79,time)
				chest.x-=.21*recoil
				neck.x+=.174*recoil
				blink(.021+lag*.115,.083)
				tension.z+=.286*window(.27,.61,1.06,1.93)
			elif role=="sita":
				expression.z+=.24*window(.67,1.96,3.67,5.49)
		"blue","assembly","father","household","quiet","home":
			if role in ["janaka","dasharatha"] and not subject:
				var listen:=window(.41,1.22,2.36,3.92)
				neck+=Vector3(.092,.072,-.12)*listen
				if scene=="assembly":expression.y+=.243*listen
				else:expression.z+=.287*listen
			if role=="rama" and scene=="father" and line==0:
				eyes.y-=.253*window(2.43,2.69,3.17,3.43)
				expression.z+=.336*window(2.78,3.707,4.89,6.14)
				blink(2.46)
		"wedding":
			if line==2 and role=="rama":
				var joy:=window(.63,1.27,2.58,3.81)
				var sorrow:=window(3.43,4.23,5.94,6.73)
				var vow:=window(5.21,5.68,5.8,6.39)
				expression+=Vector3(.089*joy,.26*sorrow,.273*joy-.218*sorrow)
				neck+=Vector3(.162*vow,.0,-.062*joy)
				blink(3.52,.093)
			if role in ["rama","sita"] and line==8:
				var warm:=window(1.7,3.24,4.59,5.58)
				expression.z+=.206*warm
				neck.z+=warm*(.101 if role=="rama" else -.085)
				if role=="rama":blink(1.38,.13)
			if line in [5,9]:
				# The shared steps have authored head and hand keys.
				chest=Vector3.ZERO
				neck=Vector3.ZERO
				eyes=Vector2.ZERO

func kosala()->void:
	match scene:
		"fabric":
			if role=="sita" and subject and intent=="smile":
				# Recall the bow, pause at his father's word, then hear the
				# bells. Her eyes leave the cloth ahead of the first smile.
				var glance:=window(.02,.38,.65,1.29)
				var bow:=window(.71,1.84,2.76,3.72)
				var bells:=window(4.33,5.29,6.43,6.94)
				eyes.y+=.036*bow+.044*bells-.156*glance
				neck.x+=.049*glance
				neck.z=.137*bow+.092*bells
				expression.z+=.293*bow+.311*bells
		"home","king":
			if intent in ["recall","smile"] or (scene=="king" and line==0):
				var recall:=window(.23,.699,1.13,1.69)
				var laugh:=window(1.37,2.17,3.56,4.86)
				expression.z+=.286*laugh
				neck.z+=.083*direction*recall
				if subject:
					eyes+=Vector2(.223,.102)*recall
					chest.y+=.14*recall
				elif role in ["rama","sita","dasharatha"]:
					blink(1.47+lag)
					neck.x+=.119*window(1.71,1.95,2.11,2.56)
		"manthara","boons","word":
			if role=="kaikeyi":
				var resolve:=window(.23,.74,duration-.33,duration+.22)
				if scene!="manthara" or line==3:
					neck.z*=.18
					neck.x-=.077*resolve
					tension.x+=.208*resolve
					expression.z-=.212*resolve
			if role=="dasharatha" and scene=="boons" and line in [3,5]:
				# The second demand does not land until Rama is named.
				var t:=.83 if line==3 else .29
				var shock:=window(t,t+.273,t+.62,t+1.53)
				var fall:=smoothstep(t+.66,t+1.83,time)
				chest+=Vector3(-.212*shock+.13*fall,-.117*shock,.093*fall)
				neck+=Vector3(-.184*shock+.266*fall,.123*fall,.053*fall)
				eyes.y-=.235*fall
				expression+=Vector3(.32*shock,.344*fall,-.39)
				tension+=Vector3(.0,.412*fall,.35*shock)
				blink(t+.83,.188)
			if role=="rama" and scene=="word" and line==4:
				var absorb:=window(.288,.745,.93,1.53)
				blink(.483,.217)
				neck.x+=.188*absorb
				expression.y+=.26*absorb
		"mother","farewell","watch","innocence":
			var heavy:=window(lag,lag+.62,duration-.39,duration+.28)
			if subject:
				var hesitate:=window(.31,.87,1.23,1.91)
				eyes.y-=.235*hesitate
				neck+=Vector3(.153,.111,.0)*hesitate
				blink(.535,.081)
			else:
				tension.y+=.26*heavy
				expression.z-=.17*heavy
		"wife":
			# Sita recalls the fire and asks to choose for herself.
			if role=="sita" and line==1:
				var hand:=window(.072,.463,1.246,1.876)
				eyes.y-=.281*hand
				neck.x+=.159*hand
				blink(1.468)
				expression.y+=.203*window(1.92,2.42,3.51,4.06)
			if role=="sita" and line in [3,4]:
				if line==3:
					var jewels:=window(.31,.689,1.225,1.614)
					eyes.y-=.213*jewels
					neck.x+=.082*jewels
				var press:=window(1.76,2.304,3.45,4.21)
				chest+=Vector3(.1,-.074,.023)*press
				neck.x-=.139*press
				expression+=Vector3(.137,.086,-.132)*press
			if role=="rama" and line in [1,4]:
				var answer:=window(2.02,2.74,2.94,3.65)
				neck+=Vector3(.19,.038,.075)*answer
				if line==4:expression.z+=.261*answer
				else:expression.y+=.236*answer
				blink(2.31,.074)
		"arms","standard":
			if role=="lakshmana":
				var rise:=window(.21,.524,1.12,1.681)
				neck+=Vector3(-.125,.146,-.088)*rise
				if scene=="arms" and line==0:expression.z+=.224*rise
				if scene=="standard" and line==2:
					eyes.y-=.24*rise
					neck.x+=.231*rise
					tension.y+=.211*rise
		"meeting":
			if role=="rama" and line in [2,3]:
				var shock:=window(.32,.58,.91,1.75) if line==2 else .0
				var loss:=smoothstep(.91,1.91,time) if line==2 else 1.
				neck+=Vector3(-.21*shock+.27*loss,-.098*loss,.151*loss)
				expression+=Vector3(.326*shock,.34*loss,-.43)
				tension+=Vector3(.0,.44*loss,.327*shock)
				eyes.y-=.22*loss
				if line==2:blink(1.713,.448)
		"plea","counselors","sandals","parting":
			var ask:=window(.59,1.31,duration-.76,duration+.13)
			if role=="bharata" and subject:
				neck.x-=.102*ask
				expression.y+=.231*ask
				if scene=="plea":reach=Vector2(.46,.76)*ask
			if role=="rama" and not subject:
				eyes.y-=.152*ask
				neck.x+=.131*ask
				blink(.854+lag,.128)
