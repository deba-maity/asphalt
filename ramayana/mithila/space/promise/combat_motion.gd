extends RefCounted

# Rig-space accents shared by the practice range, the forest hunt and
# Dasharatha's memory. The bow and its nock follow the resulting wrists.
var trial:=preload("res://mithila/space/promise/trial_motion.gd").new()
const BONES:=["spine_01","spine_02","neck_01","clavicle_l","clavicle_r","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r"]
const STEP_SECONDS:=.49
const BRACE_SECONDS:=.43
var rig:Skeleton3D
var ids:=PackedInt32Array()
var parents:=PackedInt32Array()
var base:Array[Quaternion]=[]
var loaded:=false
var stamp:=.0
var last_shot:=-1.
var elevation:=.0
var opening:=.0
var hip_origin:=Vector3.ZERO
var hip:=-1
var legs:Array[Quaternion]=[]
var joints:=PackedInt32Array()
var impact:=.0
var tension:=.0

func bind(skeleton:Skeleton3D)->void:
	rig=skeleton
	for label in BONES:
		var id:=rig.find_bone(label)
		ids.append(id)
		parents.append(rig.get_bone_parent(id))
	base.resize(ids.size())
	hip=rig.find_bone("pelvis")
	for side in ["l","r"]:
		for stem in ["thigh_","calf_","foot_"]:joints.append(rig.find_bone(stem+side))

func restore()->void:
	if not loaded:return
	for i in ids.size():rig.set_bone_pose_rotation(ids[i],base[i])
	if not legs.is_empty():
		rig.set_bone_pose_position(hip,hip_origin)
		for i in joints.size():rig.set_bone_pose_rotation(joints[i],legs[i])
		legs.clear()
	loaded=false

func begin()->void:
	for i in ids.size():base[i]=rig.get_bone_pose_rotation(ids[i])
	loaded=true

func turn(i:int,pitch:float,yaw:float,roll:float)->void:
	var basis:=rig.get_bone_global_pose(parents[i]).basis.get_rotation_quaternion()
	var offset:=Quaternion(Vector3.BACK,roll)*Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)
	rig.set_bone_pose_rotation(ids[i],(basis.inverse()*offset*basis*base[i]).normalized())

func sample(body,dt:float,time:float,focus:Vector3)->void:
	impact=.0
	tension=.0
	trial.sample(self,body,dt,time)
	if body.motion!="range/Shoot":
		last_shot=-1.
		elevation=.0
		opening=.0
	if body.mobility.airborne:
		vault(body)
		return
	if body.rolling and body.short_step:
		sidestep(body)
	elif body.brace_until>time:
		# Feet stay planted. A checked step gives no dodge or invulnerability.
		begin()
		var p:float=clampf(1.-(body.brace_until-time)/BRACE_SECONDS,.0,1.)
		var load:=smoothstep(.0,.29,p)*(1.-smoothstep(.46,1.,p))
		turn(0,.16*load,.13*load,.0)
		turn(1,.11*load,.19*load,.0)
		turn(2,-.11*load,-.32*load,.0)
		turn(5,-.41*load,.0,.26*load)
		turn(7,-.65*load,.0,.16*load)
		turn(8,-.36*load,.0,.0)
		transfer(body,Vector3.DOWN*(.129*load))
	elif body.motion=="range/Shoot":
		last_shot=stamp
		shoot(dt,time,focus)
	if body.mobility.low>.0:
		if not loaded:begin()
		var low:float=body.mobility.low
		turn(0,.33*low,.0,.0)
		turn(1,.152*low,.0,.0)
		turn(2,-.375*low,.0,.0)
		if legs.is_empty():transfer(body,Vector3(.0,-body.mobility.RISE*low,-.093*low))

func vault(body) -> void:
	begin()
	var motion=body.mobility
	var t:float=motion.stride()
	var lift:=sin(PI*t)
	var crouch:float=motion.compression()
	var tilt:=.217*lift+crouch*1.14
	turn(0,tilt,.0,.051*lift)
	turn(1,.67*tilt,.0,.0)
	turn(2,-tilt,.0,.0)
	turn(5,-.49*lift,.0,.37*lift)
	turn(6,.34*lift,.0,-.51*lift)
	turn(7,-.42*lift,.0,.0)
	if crouch>.0:transfer(body,Vector3.DOWN*crouch)
	else:
		hip_origin=rig.get_bone_pose_position(hip)
		for i in joints.size():legs.append(rig.get_bone_pose_rotation(joints[i]))
		for side in 2:
			var rear:bool=side==motion.foot
			var pull:float=(.23 if rear else .39)*lift
			var reach:float=(-.183 if rear else .164)*lift
			body.feet.translate_sole(side,rig.global_basis*Vector3(.0,pull,reach))

func shoot(dt:float,time:float,focus:Vector3)->void:
	begin()
	var ray:=rig.to_local(focus)-Vector3(.0,1.44,.0) if focus.is_finite() else Vector3.BACK
	var sight:=-atan2(ray.y,maxf(.01,Vector2(ray.x,ray.z).length()))
	elevation=lerpf(elevation,clampf(sight,-.246,.258),1.-exp(-19.*dt))
	var nocked:=smoothstep(.78,1.15,stamp)
	var brace:=smoothstep(.92,1.655,stamp)
	var after:=maxf(.0,stamp-1.76)
	var snap:=smoothstep(.0,.113,after)
	var settle:=1.-smoothstep(.122,.789,after)
	tension=brace*(1.-snap)
	impact=snap*settle
	opening=lerpf(opening,nocked,1.-exp(-dt*12.))
	var lift:=sin(time*2.22)*.023*(1.-.89*brace)*opening
	var kick:=.094*impact-.024*snap*sin(27.*after)*exp(-5.*after)
	var tip:=elevation*opening*(.55+.45*brace)*settle
	# Draw from the back. Keep both shoulders rotating as one at the
	# anchor, then let the drawing elbow fly behind the ribs on release.
	var twist:=.107*opening*(1.-brace)-.036*tension-.118*impact
	var pitch:=lift+tip+.039*opening*(1.-brace)-.039*tension-kick
	turn(0,.44*pitch,.47*twist,.037*tension)
	turn(1,.56*pitch,.53*twist,-.045*impact)
	turn(2,-.71*pitch+.045*tension,-.86*twist,-.082*tension+.044*impact)
	turn(3,-.041*tension,.051*impact,-.042*tension)
	turn(4,.038*impact,.052*tension+.12*impact,.068*tension)
	turn(5,.033*impact,.026*impact,.066*impact)
	turn(6,-.08*impact,-.13*impact,-.074*impact)
	turn(8,.047*impact,-.084*impact,.091*impact)

func transfer(body,offset:Vector3)->void:
	if offset.length_squared()<.000001:return
	hip_origin=rig.get_bone_pose_position(hip)
	for i in joints.size():legs.append(rig.get_bone_pose_rotation(joints[i]))
	var parent:=rig.get_bone_parent(hip)
	var axes:=rig.get_bone_global_pose(parent).basis if parent>=0 else Basis.IDENTITY
	rig.set_bone_pose_position(hip,hip_origin+axes.inverse()*offset)
	for i in 2:
		var step:=-(rig.global_basis*offset)
		if offset.y<-.35:
			# The walking clip lifts the heel high behind a straight hip.
			# Shorten that swing when crouched without lowering a planted toe.
			var thigh:=rig.get_bone_global_pose(joints[i*3]).origin
			var ankle:=rig.get_bone_global_pose(joints[i*3+2]).origin-offset
			var room:=maxf(.0,body.feet.midpoint(i).y+step.y-body.global_position.y-.018)
			var drop:=maxf(.0,.239-thigh.distance_to(ankle))
			step.y-=minf(room,drop*smoothstep(.35,.445,-offset.y))
		body.feet.translate_sole(i,step)
	body.feet.keep_contact(body,false)

func sidestep(body)->void:
	begin()
	var p:float=clampf(body.roll_age/STEP_SECONDS,.0,1.)
	var delta:Vector3=body.roll_vector
	var axis:Vector3=rig.global_basis.inverse()*delta.normalized()
	var lead:=1. if axis.x>.16 or (absf(axis.x)<=.16 and axis.z>=.0) else -1.
	var load:=smoothstep(.0,.237,p)*(1.-smoothstep(.31,.637,p))
	var land:=smoothstep(.419,.7,p)*(1.-smoothstep(.723,1.,p))
	var arc:=sin(PI*p)
	var brace:=.155*load+.109*land+.046*arc
	var bend:=-axis.x*(.31*load-.142*land)
	var twist:=lead*(.243*load-.253*land)
	var pitch:=.136*arc+axis.z*(.21*load-.138*land)
	turn(0,pitch*.57,twist*.34,bend*.61)
	turn(1,pitch*.43,twist*.66,bend*.39)
	turn(2,-.59*pitch,-twist,-.72*bend)
	for i in 2:
		var sign_x:=1.-2.*i
		var reach:=load if sign_x==lead else land
		turn(5+i,-.39*reach+.19*arc,-.16*arc*sign_x,sign_x*(.37*arc+.28*reach))
		turn(7+i,-.74*arc-.32*reach,-.23*sign_x*arc,.0)
	hip_origin=rig.get_bone_pose_position(hip)
	for i in joints.size():legs.append(rig.get_bone_pose_rotation(joints[i]))
	var parent:=rig.get_bone_parent(hip)
	var axes:=rig.get_bone_global_pose(parent).basis if parent>=0 else Basis.IDENTITY
	rig.set_bone_pose_position(hip,hip_origin+axes.inverse()*Vector3.DOWN*brace)
	for i in 2:
		var first:=lead==1.-2.*i
		var swing:=smoothstep(.073,.649,p) if first else smoothstep(.318,.963,p)
		var lift:=sin(PI*swing)*(.123 if first else .093)
		var drive:=delta*(swing-smoothstep(.103,.865,p))
		body.feet.translate_sole(i,drive+rig.global_basis.y*(lift+brace))
