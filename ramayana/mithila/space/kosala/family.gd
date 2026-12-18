extends RefCounted
# Temporary body mechanics layered over dialogue. Keep the upper-body
# performance and eyes. Solve the feet against the floor as the hips drop.
class Body:
	var rig:Skeleton3D
	var saved:Dictionary={}
	var rest:Dictionary={}

	func bind(s:Skeleton3D) -> void:
		rig=s
		for name in ["pelvis","thigh_l","thigh_r","calf_l","calf_r","foot_l","foot_r","ball_l","ball_r","spine_01","spine_02","spine_03","neck_01","Head"]:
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

	func leg(left:bool,original:Vector3,pitch:float,ankle:Vector3,weight:float) -> void:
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
		var pole:=Vector3(side*.095,.0,1.).slide(axis).normalized()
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

	func lower(amount:float,lean:float,both:bool,seated:bool,settle:=.0) -> void:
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
		leg(true,left,.961 if both else .0,fold if both else stand,amount)
		leg(false,right,.0 if seated else .961,(stand if seated else fold)*Vector3(-1,1,1),amount)
		bow(lean*amount)
		bend("neck_01",-.116*amount)

	# Seated on the rushes, or leaning back in a brother's arms. The
	# pelvis is supported. Knees soften as the legs extend in front.
	func recline(faint:float,prop:float,resting_pitch:=.0) -> void:
		var i:=preserve("pelvis")
		var hip:=rig.get_bone_global_pose(i).origin
		var pitch:=-.231-.711*faint+.347*prop-resting_pitch
		var height:=.209-.072*faint+.018*prop
		var at:=Vector3(.0,height,.017-.031*faint)
		var parent:=rig.get_bone_parent(i)
		rig.set_bone_pose_position(i,rig.get_bone_global_pose(parent).affine_inverse()*at)
		rotation("pelvis",Basis(Vector3.RIGHT,pitch)*rest.pelvis.basis,1.)
		for k in 2:
			var s:=1. if k else -1.
			var leg_tip:=Vector3(s*(.259-.064*faint),.119,.628+.184*faint+.036*s)
			leg(k==1,hip,-.451-.364*faint,leg_tip,1.)
		bow(.311-.838*faint+.27*prop)
		bend("neck_01",-.126+.23*faint)
		bend("Head",.03+.127*faint)
	func bow(lean:float) -> void:
		bend("spine_01",.42*lean)
		bend("spine_02",.35*lean)
		bend("spine_03",.23*lean)
		bend("neck_01",lean*.163)
		bend("Head",lean*.126)

var bodies:Dictionary={}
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
		"word":
			var elder=actors.dasharatha
			var grief:=.343+.052*sin(w.acting_clock*2.)
			if line in [1,6]:grief*=.73-.32*sin(f*PI)
			body(elder).lower(1.,grief,false,true)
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

func lens(scene:String,line:int,f:float) -> Array:
	var actors:Dictionary=w.view.actors
	var rama=w.hero
	var anchor:Vector3=w.acting.take.anchor
	if scene=="shade":
		var focus:=anchor+Vector3(1.333,1.366,.313)
		if line==0:return [focus+Vector3(1.78-.991*f,.172,3.483-.822*f),focus,31.7,19]
		return [focus+Vector3(.084,.079-.118*f,1.884+.373*f),focus,32.,19]
	if scene=="king" and line==3:
		var focus:=anchor+Vector3(.0,1.392,.0)
		return [focus+Vector3(-.74+.39*f,.23,2.941-.38*f),focus,29.,8]
	if scene=="boons" and line==6:
		var p:Vector3=actors.dasharatha.eye_position()
		var focus:=p.lerp(anchor+Vector3(.0,1.,.0),.24)-Vector3.UP*.193
		return [focus+Vector3(1.029,.071+.284*f,2.23-.42*f),focus,30.,8]
	if scene=="word" and line==1:
		var p:Vector3=actors.dasharatha.eye_position()-Vector3.UP*.153
		return [p+Vector3(-.511,.232,1.723-.211*f),p,29.,8]
	if (scene=="mother" and line>0) or (scene=="farewell" and line==1):
		var head:Vector3=rama.eye_position()
		var focus:=anchor+Vector3(.095,1.061+.34*(head.y-1.232),.127)
		var x:=1.096-.511*f if line==2 else -.799+.51*f
		return [focus+Vector3(x,.246,3.274-.592*f),focus,32.,8]
	if scene=="wife" and line==5:
		var focus:=anchor+Vector3(.0,1.328,.071)
		return [focus+Vector3(.911-.464*f,.069,2.286-.173*f),focus,33.,8]
	return []
