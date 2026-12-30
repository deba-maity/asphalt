extends RefCounted
# Temporary body mechanics layered over dialogue. Keep the upper-body
# performance and eyes. Solve the feet against the floor as the hips drop.
class Body:
	var rig:Skeleton3D
	var saved:Dictionary={}
	var rest:Dictionary={}

	func bind(s:Skeleton3D) -> void:
		rig=s
		for name in ["pelvis","thigh_l","thigh_r","calf_l","calf_r","foot_l","foot_r","ball_l","ball_r","spine_01","spine_02","spine_03","neck_01","Head","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","hand_l","hand_r"]:
			var j:=rig.find_bone(name)
			if j>=0:rest[name]=rig.get_bone_global_rest(j)

	func restore() -> void:
		if is_instance_valid(rig):
			for j:int in saved:rig.set_bone_pose(j,saved[j])
		saved.clear()

	func preserve(name:String) -> int:
		var j:=rig.find_bone(name)
		if j>=0 and not saved.has(j):saved[j]=rig.get_bone_pose(j)
		return j

	func rotation(name:String,target:Basis,weight:float) -> void:
		var j:=preserve(name)
		if j<0:return
		var parent:=rig.get_bone_parent(j)
		var frame:=rig.get_bone_global_pose(parent).basis.orthonormalized()
		var q:=(frame.transposed()*target).orthonormalized().get_rotation_quaternion()
		rig.set_bone_pose_rotation(j,rig.get_bone_pose_rotation(j).slerp(q,weight).normalized())

	func bend(name:String,angle:float) -> void:
		if absf(angle)<.0001:return
		var j:=preserve(name)
		if j<0:return
		rotation(name,Basis(Vector3.RIGHT,angle)*rig.get_bone_global_pose(j).basis,1.)

	func arc(name:String,child:String,target:Vector3,amount:=1.) -> void:
		var start:Transform3D=rest[name]
		var away:Vector3=rest[child].origin-start.origin
		var delta:=Quaternion(away.normalized(),target.normalized())
		rotation(name,Basis(delta)*start.basis,amount)

	func leg(left:bool,original:Vector3,pitch:float,ankle:Vector3,weight:float,resting:=.0) -> void:
		var suffix:="_l" if left else "_r"
		var side:=1. if left else -1.
		var thigh:="thigh"+suffix
		var shin:="calf"+suffix
		var foot:="foot"+suffix
		var base:=rig.get_bone_global_pose(rig.find_bone(thigh)).origin
		var knee:=rig.get_bone_global_pose(rig.find_bone(shin)).origin
		var heel:=rig.get_bone_global_pose(rig.find_bone(foot)).origin
		var a:=knee.distance_to(base)
		var b:=heel.distance_to(knee)
		var ray:=original.lerp(ankle,weight)-base
		var length:=clampf(ray.length(),absf(a-b)+.005,a+b-.0004)
		var axis:=ray.normalized()
		var pole:=Vector3(side*.095,.0,1.).lerp(Vector3(side*.427,1.,.0),resting).slide(axis).normalized()
		var u:=(a*a-b*b+length*length)/(2.*length)
		var v:=sqrt(maxf(.0,a*a-u*u))
		var top:=axis*u+pole*v
		var presence:=smoothstep(.0,.179,weight)
		arc(thigh,shin,top,presence)
		arc(shin,foot,axis*length-top,presence)
		var step:Basis=Basis(Vector3.UP,side*.116)*Basis(Vector3.RIGHT,pitch*weight)*rest[foot].basis
		rotation(foot,step,presence)
		if pitch>.1:bend("ball"+suffix,-.39*weight)

	# Place the actual bare-foot contact marks on a rigid surface. Use
	# the ankle and toe frames to orient the heel-to-ball line first.
	func plant(actor,index:int,centre:Vector3,pitch:float) -> float:
		var sole=actor.feet
		var left:=index==0
		var tail:="_l" if left else "_r"
		var ankle:="foot"+tail
		var ball:="ball"+tail
		var end:=preserve(ankle)
		preserve(ball)
		rotation(ankle,rest[ankle].basis,1.)
		rotation(ball,rest[ball].basis,1.)
		var heel:Vector3=sole.mark(index,true)
		var tip:Vector3=sole.mark(index,false)
		var forward:=Vector3.BACK.rotated(Vector3.RIGHT,pitch)
		var delta:=Basis(Quaternion((rig.global_basis.inverse()*(tip-heel)).normalized(),forward))
		var to_foot:Basis=delta*rest[ankle].basis
		var to_toe:Basis=delta*rest[ball].basis
		rotation(ankle,to_foot,1.)
		rotation(ball,to_toe,1.)
		var middle:Vector3=(sole.mark(index,true)+sole.mark(index,false))*.5
		var source:=rig.get_bone_global_pose(end).origin
		var heel_goal:=source+rig.global_basis.inverse()*(centre-middle)
		leg(left,source,.0,heel_goal,1.)
		rotation(ankle,to_foot,1.)
		rotation(ball,to_toe,1.)
		return centre.distance_to((sole.mark(index,true)+sole.mark(index,false))*.5)

	func lower(amount:float,lean:float,both:bool,seated:bool,settle:=.0,place_feet:=true) -> void:
		if amount<.0001:return
		var i:=preserve("pelvis")
		var left:=rig.get_bone_global_pose(rig.find_bone("foot_l")).origin
		var right:=rig.get_bone_global_pose(rig.find_bone("foot_r")).origin
		var parent:=rig.get_bone_parent(i)
		var pelvis:=rig.get_bone_global_pose(i)
		# The back leg trails with flexed toes. The front sole stays flat.
		var height:=.612 if seated else .491 if both else .528
		var dest:=Vector3(.0,height-settle,-.084 if seated else -.063)
		var point:=pelvis.origin.lerp(dest,amount)
		var to_parent:=rig.get_bone_global_pose(parent).affine_inverse()
		rig.set_bone_pose_position(i,to_parent*point)
		rotation("pelvis",rest.pelvis.basis,amount*.879)
		var fold:=Vector3(.17,.194,-.469)
		var stand:=Vector3(.177,.137,.363)
		if place_feet:
			leg(true,left,.961 if both else .0,fold if both else stand,amount)
			leg(false,right,.0 if seated else .961,(stand if seated else fold)*Vector3(-1,1,1),amount)
		bow(lean*amount)
		bend("neck_01",-.116*amount)

	# Seated on the rushes, or leaning back in a brother's arms. The
	# pelvis is supported. Knees soften as the legs extend in front.
	# A reclined dialogue pose starts at ground level. For a fall, lower
	# the hips from their animated height and carry both heels with them.
	func fall(progress:float, pitch:float) -> void:
		if progress>.0001:recline(1.,.0,pitch,progress,progress)

	func recline(faint:float,prop:float,resting_pitch:=.0,sleeping:=.0,weight:=1.) -> void:
		var i:=preserve("pelvis")
		var hip:=rig.get_bone_global_pose(i).origin
		var left:=rig.get_bone_global_pose(rig.find_bone("foot_l")).origin
		var right:=rig.get_bone_global_pose(rig.find_bone("foot_r")).origin
		var pitch:=-.231-.711*faint+.347*prop-resting_pitch
		var height:=.209-.072*faint+.018*prop-.054*sleeping
		var at:=hip.lerp(Vector3(.0,height,.017-.031*faint),weight)
		var parent:=rig.get_bone_parent(i)
		rig.set_bone_pose_position(i,rig.get_bone_global_pose(parent).affine_inverse()*at)
		rotation("pelvis",Basis(Vector3.RIGHT,pitch)*rest.pelvis.basis,weight)
		for k in 2:
			var s:=1. if k else -1.
			var leg_tip:=Vector3(s*(.259-.064*faint),.119,.628+.184*faint+.036*s)
			leg_tip=leg_tip.lerp(Vector3(s*.168,.065,.788+.02*s),sleeping)
			leg(k==1,left if k else right,-.451-.364*faint,leg_tip,weight,sleeping)
		bow((.311-.838*faint+.27*prop)*weight)
		bend("neck_01",(-.126+.23*faint)*weight)
		bend("Head",(.03+.127*faint)*weight)
		if sleeping>.001:
			for side:float in [-1.,1.]:resting_arm(side,sleeping)

	# Place the elbows on the reeds, then let each hand fall open. Solving
	# from the shoulder keeps a slow breath from lifting the forearm.
	func resting_arm(side:float,amount:float) -> void:
		var suffix:="_l" if side>.0 else "_r"
		var upper:="upperarm"+suffix
		var elbow:="lowerarm"+suffix
		var hand:="hand"+suffix
		var shoulder:=rig.get_bone_global_pose(rig.find_bone(upper)).origin
		var target:=Vector3(.313*side,.035,-.267 if side>.0 else -.246)
		arc(upper,elbow,target-shoulder,amount)
		var fore:=rig.get_bone_global_pose(rig.find_bone(elbow)).origin
		var wrist:=Vector3(.292*side,.031 if side>.0 else .021,fore.z+.211)
		arc(elbow,hand,wrist-fore,amount)
		var across:=Vector3(side,-.428,.0).normalized()
		var along:=Vector3(-side*.143,.086,1.).normalized()
		rotation(hand,Basis(across,along,across.cross(along)).orthonormalized(),amount)

	func bow(lean:float) -> void:
		bend("spine_01",.42*lean)
		bend("spine_02",.35*lean)
		bend("spine_03",.23*lean)
		bend("neck_01",lean*.163)
		bend("Head",lean*.126)

var bodies:Dictionary={}
var jewel=preload("res://mithila/space/kosala/pin.gd").new()
var w

func body(who) -> Body:
	var id:int=who.get_instance_id()
	if not bodies.has(id):
		var b:=Body.new()
		b.bind(who.rig)
		bodies[id]=b
	return bodies[id]

func restore() -> void:
	for b:Body in bodies.values():b.restore()

# Bharata opens the same palm to the silent market and later to
# the minister, asking him to let the petitioner finish.
func open_palm(person,amount:float,quiet:=false) -> void:
	if amount<.001:return
	var side:Vector3=-person.global_basis.x.normalized()
	var forward:Vector3=person.global_basis.z.normalized()
	var facing:=side if quiet else forward
	var across:=facing.cross(Vector3.UP).normalized()
	var upright:=Vector3.UP+side*.11+forward*.14
	var hand:Vector3=person.position+Vector3.UP*(1.352 if quiet else 1.589)
	hand+=side*(.563 if quiet else .345)+forward*(.192 if quiet else .429)
	var gap:Vector3=w.props.hands.slot(person,false).correction(hand,across,upright)
	w.props.hands.touch(person,false,hand+gap,across,upright,amount,.028)
	person.bends.sample()

func raise_hand(person,left:bool,spot:Vector3,strength:float,grasp:=.11) -> void:
	var axis:Vector3=person.global_basis.x.normalized()
	var facing:Vector3=person.global_basis.z.normalized()
	var side:=1. if left else -1.
	var wrist:=facing.rotated(Vector3.UP,-side*.19)
	w.props.hands.touch(person,left,spot,axis,wrist,strength,grasp)
	person.bends.sample()

func bind_point(who,mark:String,offset:Vector3) -> Vector3:
	var joint:int=who.rig.find_bone(mark)
	var at:Vector3=who.rig.get_bone_global_pose(joint).origin
	return who.rig.to_global(at+offset)

func namaste(person,amount:float,height:float=.0) -> void:
	if amount<=.001:return
	var axis:Vector3=person.global_basis.x.normalized()
	var forward:Vector3=person.global_basis.z.normalized()
	var chest:=bind_point(person,"spine_03",Vector3(.0,height,.276))
	for s:float in [-1.,1.]:
		var spot:=chest+axis*.019*s
		w.props.hands.touch(person,s>0.,spot,-s*axis,Vector3.UP+forward*.184,amount,.018)
	person.bends.sample()

func paired_hands(one,two,amount:float) -> void:
	var a:=bind_point(one,"upperarm_r",Vector3.ZERO)
	var b:=bind_point(two,"upperarm_l",Vector3.ZERO)
	var mark:Vector3=a.lerp(b,.51)-Vector3.UP*.22
	var ray:Vector3=(two.position-one.position).normalized()
	var open:=Vector3.UP
	w.props.hands.touch(one,false,mark-Vector3.UP*.015,open,ray+.04*open,amount,.29)
	w.props.hands.touch(two,true,mark+Vector3.UP*.013,-open,-ray-.04*open,amount,.31)
	one.bends.sample()
	two.bends.sample()

# His father's word. Look from one person to the next within a
# sentence. The king's seated eye level is below his standing rig.
func word_sight(id:String,line:int,t:float) -> Vector3:
	var party:Dictionary=w.view.actors
	var here:Vector3=w.acting.take.anchor
	var king:=here+Vector3(-.05,1.25,-1.906)
	var son:Vector3=party.rama.eye_position()
	var queen:Vector3=party.kaikeyi.eye_position()
	if id=="rama":
		if line<=1 or line==6:return king
		if line==2:return king.lerp(queen,smoothstep(.23,1.24,t))
		if line==4:queen.y-=.63*(smoothstep(.61,1.54,t)-smoothstep(2.,2.63,t))
		if line==5:return queen.lerp(king,smoothstep(3.08,4.61,t))
		return queen
	if id=="kaikeyi":
		if line==0:return son.lerp(king,smoothstep(1.58,2.64,t))
		if line==1:return king.lerp(son,smoothstep(.79,1.52,t))
		if line==5:return son.lerp(king,smoothstep(3.89,5.04,t))
		return king if line==6 else son
	var below:=here+Vector3(-.43,.78,-.87)
	match line:
		0:return below.lerp(son,smoothstep(1.76,3.57,t))
		1:return son.lerp(below,smoothstep(.81,1.65,t))
		2:return below.lerp(queen,.74*(smoothstep(.22,1.12,t)-smoothstep(1.92,3.12,t)))
		4:return below.lerp(son,.39*smoothstep(1.52,2.63,t))
		5:return below.lerp(son,.39+.21*sin(t*.62))
		6:return below.lerp(son,.39+.61*smoothstep(.36,1.57,t))
	return below

func word_grip(king,line:int,t:float) -> void:
	# He tries to call Rama closer. When the order comes, the
	# hand comes down on his knee and his fingers close on the cloth.
	var lift:=.0
	var clench:=.0
	var offer:=.0
	match line:
		0:
			lift=.64*smoothstep(1.86,3.6,t)
			var breath:=smoothstep(2.59,3.35,t)
			king.face_acting.shape("Mouth14",.135*breath)
			if king.face_acting.has_method("submit"):king.face_acting.submit()
		1:
			lift=.64+.36*smoothstep(.0,.48,t)-smoothstep(.9,1.68,t)
			offer=smoothstep(.06,.67,t)-smoothstep(.86,1.62,t)
		2:
			lift=.39*(smoothstep(.1,.94,t)-smoothstep(1.77,2.47,t))
			clench=smoothstep(2.07,2.93,t)
		3,4:clench=1.
		5:clench=1.-.51*smoothstep(.94,2.47,t)
		6:
			lift=smoothstep(.57,1.88,t)
			clench=.49*(1.-lift)
	var lean:=.26+.089*clench-.178*lift+.017*sin(w.acting_clock*2.2)
	var pose:=body(king)
	pose.lower(1.,lean,false,true)
	for i in 2:
		var sole:Vector3=king.feet.midpoint(i)
		sole.y=king.position.y
		pose.plant(king,i,sole,.0)
	pose.bend("neck_01",-.077-.175*lift)
	pose.bend("Head",-.055-.071*lift+.034*clench)
	var across:Vector3=king.global_basis.x.normalized()
	var forward:Vector3=king.global_basis.z.normalized()
	for s:float in [-1.,1.]:
		var reach:=offer if s<.0 else .0
		# The folded border builds up higher over his right leg.
		var fold:=Vector3(-.065,.202,-.027) if s>.0 else Vector3(.033,.207,.013)
		var knee:=bind_point(king,"calf_l" if s>.0 else "calf_r",fold)
		var palm:=knee+Vector3(-.113,.297,.149)*reach
		var normal:=Vector3.DOWN+across*(s*.114)-forward*.098
		var wrist:=forward+Vector3(.0,-.11+.66*reach,.0)
		normal=normal.rotated(forward,1.82*reach).slide(wrist.normalized())
		w.props.hands.touch(king,s>.0,palm,normal,wrist,1.,.16+.52*clench-.11*reach)
	king.bends.sample()

func shape(scene:String,line:int,f:float) -> void:
	var actors:Dictionary=w.view.actors
	var rama=w.hero
	match scene:
		"king":
			if line!=3:return
			var kindness:=smoothstep(.046,.33,f)*(1.-smoothstep(.78,1.,f))
			body(rama).bow(.235*kindness)
			var ruler=actors.dasharatha
			body(ruler).bow(.229*kindness)
			raise_hand(ruler,true,bind_point(rama,"upperarm_r",Vector3(-.037,-.044,.079)),kindness)
			raise_hand(ruler,false,bind_point(rama,"upperarm_l",Vector3(.048,-.036,.075)),kindness)
		"boons":
			if line<6:return
			var shock:=smoothstep(.14,.83,f) if line==6 else 1.
			var frail=actors.dasharatha
			body(frail).lower(shock,.43+.169*sin(PI*f),true,false)
			if line==6:body(actors.kaikeyi).bow(.086*sin(PI*f))
		"word":word_grip(actors.dasharatha,line,w.line_clock)
		"mother":
			if line<1:return
			var low:=smoothstep(.034,.441,f) if line==1 else (1.-smoothstep(.682,1.,f))
			var reach:=smoothstep(.043,.377,f)*(1.-smoothstep(.57,.749,f)) if line==2 else .0
			body(rama).lower(low,.315-.115*reach,false,false)
			var queen=actors.kausalya
			body(queen).bow(.151*reach)
			if reach>.001:
				var top:=bind_point(rama,"Head",Vector3(-.04,.184,.032))
				raise_hand(queen,true,top,reach)
		"wife":
			jewel.pose(w,line)
			if line>=4:
				var warmth:=smoothstep(.457,.936,f) if line==4 else 1.
				paired_hands(rama,actors.sita,warmth)
		"farewell":
			if line<1:return
			var low:=smoothstep(.073,.483,f) if line==1 else 1.-smoothstep(.051,.622,f) if line==2 else .0
			body(rama).lower(low,.298,false,false)
			var father=actors.dasharatha
			body(father).bow(.696*low)
			if low>.0:
				var hand:=bind_point(rama,"upperarm_l",Vector3(.051,.079,.068))
				raise_hand(father,false,hand,low)
		"blessing":
			if line==2:body(rama).bow(.261*sin(PI*smoothstep(.07,.964,f)))
		"shade":
			var sita=actors.sita
			sita.rotation.y=-1.669
			var close:=smoothstep(.277,.589,f) if line==0 else 1.-smoothstep(.0,.174,f)
			body(sita).bow(.136*close+(.171*sin(PI*f) if line==1 else .0))
			var point:=Vector3(-35.979,1.311,.0-41.67)
			w.props.hands.touch(sita,true,point,Vector3.RIGHT,Vector3.UP,close,.013)
			if sita.sari:sita.sari.sleeves()
			sita.bends.sample()

func word_lens(line:int,t:float) -> Array:
	var here:Vector3=w.acting.take.anchor
	var king:Vector3=w.view.actors.dasharatha.eye_position()
	var son:Vector3=w.view.actors.rama.eye_position()
	var queen:Vector3=w.view.actors.kaikeyi.eye_position()
	# Rama's question and his father's one-word answer share a slow push.
	if line<=1:
		var near:=smoothstep(.0,5.18,w.acting_clock)
		var centre:=king.lerp(here+Vector3(-.111,1.245,-1.89),.68)-Vector3.UP*(.165-.043*near)
		return [here+Vector3(.417-.28*near,1.34,.467-.828*near),centre,27.2,1]
	if line==2 and t<2.:
		return [here+Vector3(-.64,1.546,.885),queen+Vector3(-.14,-.121,-.067),26.8,2]
	# Hold the king's face and both hands together on "Bharata".
	if line==2 and t<3.73:
		return [here+Vector3(.636,1.111,.244),here+Vector3(-.06,.924,-1.963),32.6,3]
	if line<=3:
		return [here+Vector3(.332,1.636,1.222),son+Vector3(.169,-.126,-.017),25.1,4]
	if line==4 and t<1.14:
		return [here+Vector3(-.389,1.537,.726),queen+Vector3(-.115,-.098,-.05),25.,5]
	# Hear the end of "Fourteen years" on Rama. Stay for his answer.
	if line==4 or line==5 and t<3.11:
		var near:=smoothstep(.0,3.1,t) if line==5 else .0
		return [here+Vector3(.212+.141*near,1.579,1.123+.138*near),
			son+Vector3(.113,-.106-.022*near,.0),23.6+2.*near,6]
	if line==5 or t<1.363:
		return [here+Vector3(2.928,1.544,-.38),here+Vector3(-.449,1.292,-1.261),31.,7]
	return [here+Vector3(.254,1.413,-.297),king+Vector3(-.083,-.117,.0),25.6,8]

func lens(scene:String,line:int,f:float) -> Array:
	var actors:Dictionary=w.view.actors
	var rama=w.hero
	var anchor:Vector3=w.acting.take.anchor
	if scene=="shade":
		var focus:=anchor+Vector3(1.333,1.366,.313)
		if line==0:return [focus+Vector3(1.78-.991*f,.172,3.483-.822*f),focus,31.7,19]
		return [focus+Vector3(.084,.079-.118*f,1.884+.373*f),focus,32.,19]
	if scene=="king" and line<3:return w.props.palace.mango.frame(actors.dasharatha,f)
	if scene=="king" and line==3:
		var focus:=anchor+Vector3(.0,1.392,.0)
		return [focus+Vector3(-.74+.39*f,.23,2.941-.38*f),focus,29.,8]
	if scene=="boons" and line==6:
		var p:Vector3=actors.dasharatha.eye_position()
		var focus:=p.lerp(anchor+Vector3(.0,1.,.0),.24)-Vector3.UP*.193
		return [focus+Vector3(1.029,.071+.284*f,2.23-.42*f),focus,30.,8]
	if scene=="word":return word_lens(line,w.line_clock)
	if (scene=="mother" and line>0) or (scene=="farewell" and line==1):
		var head:Vector3=rama.eye_position()
		var focus:=anchor+Vector3(.095,1.061+.34*(head.y-1.232),.127)
		var x:=1.096-.511*f if line==2 else -.799+.51*f
		return [focus+Vector3(x,.246,3.274-.592*f),focus,32.,8]
	if scene=="wife" and line==3:return jewel.lens(w)
	if scene=="wife" and line==5:
		var focus:=anchor+Vector3(.0,1.328,.071)
		return [focus+Vector3(.911-.464*f,.069,2.286-.173*f),focus,33.,8]
	return []
