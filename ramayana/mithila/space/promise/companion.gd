extends RefCounted

# Small pieces of business along the route. The existing stride still
# owns the legs. Only the shoulders, arms and attention take a new cue.
const PAIRS:={"lakshmana":"sita","sita":"lakshmana","dasharatha":"janaka","janaka":"dasharatha",
	"rama":"sita","bharata":"shatrughna","shatrughna":"bharata"}
const PAUSE:={"lakshmana":"HearCall","sita":"GatherHands","rama":"Listen",
	"shatrughna":"Study","bharata":"WitnessElder","dasharatha":"Father","janaka":"Answer"}
const WAIT:={"lakshmana":.53,"sita":1.38,"rama":1.04,"shatrughna":.89,
	"bharata":1.94,"dasharatha":.86,"janaka":1.61}
var pending:=false
var identity:=""
var target:=""
var turn:=.0
var tilt:=.0
var age:=.0
var span:=.0
var delay:=.0
var resting:=.0
var sequence:=0
var answer:=false
var arriving:=false
var attention:=Vector3.ZERO
var clip:Animation
var hearing:=false
var tracks:=PackedInt32Array()
var amount:=.0
var gesture:=.0

func reset()->void:
	pending=false
	identity=""
	target=""
	age=.0
	span=.0
	gesture=.0
	resting=.0
	clip=null

func choose(body,key:String)->void:
	# Sita's resting performance already brings the hands together.
	# Keep her reply in the eyes and shoulders without a second clasp.
	if identity=="sita" and key=="GatherHands":return
	var id:="regent/"+key
	if not body.player.has_animation(id):id="promise/"+key
	if not body.player.has_animation(id):return
	clip=body.player.get_animation(id)
	hearing=key=="HearCall"
	tracks.clear()
	for i in range(2,body.response.joints.size()):
		var joint:String=body.rig.get_bone_name(body.response.joints[i])
		tracks.append(clip.find_track(NodePath("Skeleton3D:"+joint),Animation.TYPE_ROTATION_3D))

func notice(body,id:String,hero,cast:Dictionary,party:Array,hosts:Array,area:String,dt:float)->void:
	if id not in PAIRS or not body.walk_exchange.is_empty():return
	if identity!=id:
		identity=id
		delay=WAIT[id]
		sequence=0
	var pace:float=body.velocity.length()
	var moving:=pace>.37
	var before:=resting
	resting=.0 if moving else resting+dt
	delay-=dt
	age+=dt
	if age>=span and gesture<.01:
		target=""
		var companion:String=PAIRS[id]
		var together:bool=companion in party and cast[companion].visible
		# The second person waits for the first look before answering it.
		var other=cast[companion].response.companion if together else null
		answer=together and other.target==id and not other.answer and other.age>.38 and other.age<1.73
		var settled:bool=before<WAIT[id] and resting>=WAIT[id]
		if not answer and (delay>.0 or (moving and pace>3.2)) and not (settled and delay<1.65):return
		var near:=6.28
		arriving=false
		if not answer:
			for visitor:String in hosts:
				if not cast[visitor].visible:continue
				var gap:float=body.position.distance_to(cast[visitor].position)
				if gap<near:
					near=gap
					target=visitor
					arriving=true
		if target.is_empty():
			if answer or (together and not moving and sequence%2==0):target=companion
			else:target=cast.find_key(hero)
		age=.0
		sequence+=1
		span=(1.96 if answer else 2.42) if moving else (2.66 if answer else 3.44)
		delay=span+2.59+float((sequence*3+id.length())%7)*.386
		turn=.0
		clip=null
		var carrying:bool=(area=="paduka" and id=="lakshmana") or (area=="bereft" and id in ["bharata","shatrughna"])
		if not carrying and not moving:
			var key:String=PAUSE[id]
			if arriving:key="Indicate" if id in ["lakshmana","shatrughna"] else "Listen"
			elif answer:key="Listen" if id!="sita" else "GatherHands"
			elif sequence%2==0:key="Study" if id!="sita" else "ChoosePetal"
			choose(body,key)
	if target.is_empty() or target not in cast or not cast[target].visible:return
	var origin:Vector3=body.eye_position()
	var axis:Vector3=body.global_basis.orthonormalized().inverse()*(cast[target].eye_position()-origin)
	var yaw:=atan2(axis.x,axis.z)
	if absf(turn)>.7 and absf(yaw)>2.68:yaw=signf(turn)*absf(yaw)
	turn=lerpf(turn,clampf(yaw,-1.26,1.26),1.-exp(-dt*14.))
	tilt=atan2(axis.y,maxf(.27,Vector2(axis.x,axis.z).length()))
	var glance:=smoothstep(.0,.285,age)*(1.-smoothstep(span-.81,span-.23,age))
	amount=glance*(1.-.72*smoothstep(1.92,4.,pace))
	attention=origin+body.global_basis*Vector3(0.,clampf(tilt,-.24,.27),1.).rotated(Vector3.UP,turn)*2.
	pending=true

func act(response,mark:Vector3)->Vector3:
	var nod:=smoothstep(.41,.68,age)*(1.-smoothstep(.76,1.26,age))
	var guard:=identity in ["lakshmana","shatrughna"]
	var watch:=.87 if guard else .67
	response.chest=Vector3(.051*nod,.221*turn,-.046*turn)*amount
	response.neck=Vector3((.134 if answer else .062)*nod-.52*tilt,.31*turn,.061*turn)*amount
	response.expression=Vector3(.202 if arriving else .08,.0,.174 if answer else .0)*amount
	response.tension=Vector3(.241 if guard else .023,.0,.073*nod)*amount
	return mark.lerp(attention,amount*watch)

func arms(response,body,dt:float,engaged:bool)->void:
	if not clip:return
	var strength:=.0
	if engaged:
		var drive:=smoothstep(.056,.652,age)*(1.-smoothstep(span-.731,span,age))
		strength=drive*(1.-smoothstep(.26,1.29,body.velocity.length()))
		if answer:strength*=.78
	gesture=lerpf(gesture,strength,1.-exp(-dt*11.))
	if gesture<.002:return
	var at:=clip.length*clampf(age/span,.0,1.)
	for i in tracks.size():
		if tracks[i]<0:continue
		var joint:int=response.joints[i+2]
		var old:Quaternion=response.rig.get_bone_pose_rotation(joint)
		var sample:=at
		# The listening clip turns its right wrist through the back of
		# the hand on entry and exit. The elbow already leads the lift.
		# Ease the palm from its current pose to the cupped section and
		# release it by the same route when the arm drops.
		if hearing and response.rig.get_bone_name(joint)==&"hand_r":
			sample=clampf(at,clip.length*.258,clip.length*.592)
		var key:=clip.rotation_track_interpolate(tracks[i],sample)
		response.rig.set_bone_pose_rotation(joint,old.slerp(key,gesture))
