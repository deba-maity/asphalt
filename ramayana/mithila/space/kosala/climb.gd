extends RefCounted
# The sal uses the same forks as hillside.py. Keep the planted foot and
# supporting hand fixed in world space as the body passes each fork.
const TRUNK:=Vector3(-35.96,.0,-62.253)
const RISE:=.387
const STEPS:=15.
const VIEWPOINT:=TRUNK+Vector3(.851,7.487,.733)
const ROAD:=Vector3(24.,3.58,-70.)
const BASE:=TRUNK+Vector3(.0,.0,.96)
const RAMA:=TRUNK+Vector3(1.79,.0,1.528)
var w
var bow:MeshInstance3D
var contacts:=0
var hold:=.0
var feet:=.0
var last:=-1
var step:=.0
var lowered:=.0
var lowering:=false
var quiet_time:=.0
var next_breath:=.0
var grip_positions:=[Vector3.ZERO,Vector3.ZERO]
var sole_positions:=[Vector3.ZERO,Vector3.ZERO]

func make(journey) -> void:
	w=journey
	bow=w.props.part("river_bow",w.props.root,Vector3.ZERO,.0,false)
	bow.hide()

static func fork(j:int,left:bool,hand:bool) -> Vector3:
	if j<=0:return BASE+Vector3(-.158 if left else .158,.127,-.049)
	var n:=minf(19.,j)
	var x:=(-1. if left else 1.)*(.231+.043*sin(n*2.136))
	var z:=.639-.007*n+.016*sin(1.72*n)
	return TRUNK+Vector3(x,RISE*n,z)+(Vector3(.0,-.049,.026) if hand else Vector3(.0,.128,.149))

static func mark(f:float,left:bool,hand:bool) -> Vector3:
	var next:=floori(f)+1
	if (next%2==1)!=left:next+=1
	var prior:=fork(next-2,left,hand)
	if f<=float(next-1):return prior
	var q:=smoothstep(.0,1.,f-float(next-1))
	var high:=sin(q*PI)
	var aside:=-1. if left else 1.
	var lift:=Vector3(.051*aside,.023,.056) if hand else Vector3(.088*aside,.073,.251)
	return prior.lerp(fork(next,left,hand),q)+lift*high

func legs(who,left:bool,at:Vector3,pitch:float,weight:float) -> void:
	var kin=w.props.family.body(who)
	var rig:Skeleton3D=who.rig
	var id:=rig.find_bone("foot_l" if left else "foot_r")
	var original:=rig.get_bone_global_pose(id).origin
	kin.leg(left,original,pitch,rig.to_local(at),weight)
	if weight>.998:
		var point:=rig.to_global(rig.get_bone_global_pose(id).origin)
		feet=maxf(feet,point.distance_to(at))

func ladder(where:float,weight:float) -> void:
	var who=w.view.actors.lakshmana
	var kin=w.props.family.body(who)
	var rig:Skeleton3D=who.rig
	step=clampf(where,.0,STEPS)
	var u:=step
	var l:=mark(u,true,false)
	var r:=mark(u,false,false)
	var mid:=(l.y+r.y)*.5-.128
	who.position=BASE+Vector3(-.059*sin(PI*u),mid,.097*(1.-smoothstep(.0,1.44,u))-.007*u)
	who.rotation.y=PI
	var strength:=weight
	if strength>.001:
		var pelvis:int=kin.preserve("pelvis")
		var seat:=rig.get_bone_global_pose(pelvis).origin
		var offset:=Vector3(.0,.701,.021)
		var world:=seat.lerp(offset,strength)
		var parent:=rig.get_bone_parent(pelvis)
		rig.set_bone_pose_position(pelvis,rig.get_bone_global_pose(parent).affine_inverse()*world)
		kin.rotation("pelvis",kin.rest.pelvis.basis,strength)
		legs(who,true,l,.167,strength)
		legs(who,false,r,.167,strength)
		kin.bow(.154*strength)
		kin.bend("neck_01",-.293*strength)
		kin.bend("Head",-.271*strength)
	for j in 2:
		var side:=j==0
		var point:=mark(u+3.944,side,true)
		var axis:=Vector3.LEFT
		var shoulder:Vector3=w.props.family.bind_point(who,"upperarm_l" if side else "upperarm_r",Vector3.ZERO)
		var f:Vector3=(point-shoulder).normalized()
		var error:float=w.props.hands.touch(who,side,point,axis,f,strength,.516)
		if strength>.998:
			hold=maxf(hold,error)
		grip_positions[j]=point
		sole_positions[j]=l if side else r
	who.bends.sample()
	if floori(step)!=last:
		last=floori(step)
		if step>=1. and step<STEPS:
			contacts+=1
			if last%2:w.foley.play("leaves",-24.6 if last%3 else -20.8)
			elif last%4==0:w.foley.play("timber",-25.)
	w.view.shadow_planes.lakshmana.hide()

func above(rotate:float,weapon:float) -> void:
	var who=w.view.actors.lakshmana
	var kin=w.props.family.body(who)
	var mark_on_branch:=TRUNK+Vector3(.491,5.814,.779)
	var arrival:=BASE+Vector3(.0,5.612,-.105)
	who.position=arrival.lerp(mark_on_branch,rotate)
	who.rotation.y=lerp_angle(PI,1.719,rotate)
	kin.bow(.143-.057*rotate)
	kin.bend("neck_01",.074)
	if weapon>.0:
		bow.show()
		w.props.armoury.carried[1].hide()
		var arm:Vector3=w.props.family.bind_point(who,"upperarm_l",Vector3(.047,-.428+.411*weapon,.252+.181*weapon))
		var offset:=Vector3(.017,.029,-.013)
		bow.position=arm+offset
		bow.rotation=Vector3(.163+.699*(1.-weapon),1.509,-.249-.261*(1.-weapon))
		var center:=bow.to_global(Vector3(.0,-.028,.0))
		var reach:float=w.props.hands.touch(who,true,center,bow.global_basis.y,who.global_basis.z.normalized(),1.,.913)
		hold=maxf(hold,reach)
		who.bends.sample()
	w.view.shadow_planes.lakshmana.hide()

func rise(line:int,f:float) -> void:
	var a=w.view.actors
	var who=a.lakshmana
	a.rama.position=RAMA
	a.rama.rotation.y=-1.922
	a.sita.position=RAMA+Vector3(-.497,.0,.896)
	a.sita.rotation.y=-2.469
	if line==0:
		var walk:=smoothstep(.13,.778,f)
		who.position=BASE+Vector3(-1.42,.0,2.976)*(1.-walk)
		who.rotation.y=lerp_angle(2.703,PI,walk)
		if f>.778:ladder(.0,.821*smoothstep(.778,.997,f))
	elif line==1:
		var time:=clampf((f-.027)/.876,.0,1.)
		var n:=STEPS*(time-.431*sin(TAU*time)/TAU)
		if f<.893:ladder(n,.821+.179*smoothstep(.0,.076,f))
		else:above(smoothstep(.893,1.,f),.0)
	else:above(1.,.0)
	for id in ["rama","sita"]:w.view.sync_shadow(id)

func hear(line:int,f:float) -> void:
	var a=w.view.actors
	a.rama.position=RAMA
	a.rama.rotation.y=-1.851
	var watch:=1.-smoothstep(.386,.818,f) if line==4 else 1.
	var neck=w.props.family.body(a.rama)
	neck.bend("neck_01",-.394*watch)
	neck.bend("Head",-.351*watch)
	a.rama.bends.sample()
	# The princes leave the banner on the chariot, entering the next
	# stretch of forest on foot from exactly these marks.
	for j in 2:
		var brother=a.shatrughna if j else a.bharata
		var walk:=clampf(f*1.139-.127*j,.0,1.) if line==3 else 1. if line>3 else .0
		var tier:float=1.062 if j else .0
		brother.position=Vector3(25.+tier,.0,-68.019-.181*j+walk*(6.019-.68*j))
		brother.rotation.y=.0
		w.view.sync_shadow("shatrughna" if j else "bharata")
	var down:=.0 if line==0 else lowered if line==1 else 1.
	lowered=down
	if line<4:above(1.,1.-.949*down)
	else:
		if f<.26:above(1.,.051)
		elif f<.697:
			bow.hide()
			w.props.armoury.carried[1].show()
			ladder(STEPS*(1.-smoothstep(.26,.697,f)),1.)
		else:
			var turn:=smoothstep(.697,.94,f)
			var who=a.lakshmana
			who.position=BASE+Vector3(.491,.0,.36)*turn
			who.rotation.y=lerp_angle(PI,1.414,turn)
			w.props.family.body(who).bow(.231*sin(PI*turn)+.119*turn)
			w.view.sync_shadow("lakshmana")
	w.view.sync_shadow("rama")

# A deliberate choice after Rama's question, even when the conversation
# was skipped. Keep everyone in place and resume with the next reply.
func wait_for_bow() -> void:
	lowering=false
	lowered=.0
	quiet_time=.0
	next_breath=.12
	w.props.ridge.marching.halt()

func steady(dt:float) -> bool:
	quiet_time+=dt
	next_breath-=dt
	if lowering:
		lowered=smoothstep(.0,1.14,quiet_time)
		w.director.played_seconds+=dt
	if next_breath<=.0:
		w.director.audio.effect("kosala-breath",-18.-lowered*4.,1.092-.233*lowered)
		next_breath=2.39+lowered*.87
	w.acting_clock+=dt
	w.acting.while_speaking(dt)
	var actor=w.view.actors.lakshmana
	var centre:Vector3=actor.eye_position()+Vector3(.22,-.397-.103*lowered,.0)
	var sway:=.021*sin(quiet_time*2.57)*(1.-lowered)
	w.view.frame(centre+Vector3(2.043,.186+sway,1.967+.27*lowered),centre,35.96,dt,true)
	if lowering and quiet_time>=1.68:
		w.chosen.bow_lowered=true
		return true
	return false

func lower() -> void:
	if lowering:return
	lowering=true
	quiet_time=.0
	next_breath=.64
	w.foley.play("leaves",-24.)

func leave() -> void:
	bow.hide()
	w.props.armoury.carried[1].show()

func lens(scene:String,line:int,f:float) -> Array:
	var a=w.view.actors
	var who=a.lakshmana
	if scene=="sal":
		if line==0:
			var at:=BASE+Vector3(.443,1.369,.271)
			return [at+Vector3(-2.918+.874*f,.713,4.117),at,36.2,1]
		if line==1:
			var focus:Vector3=who.position+Vector3(.0,1.012,-.103)
			if f<.24:return [focus+Vector3(-2.846,.113,1.47),focus,37.,2]
			if f<.61:return [focus+Vector3(-1.973-f*1.38,-1.4,1.523),focus,38.,3]
			return [focus+Vector3(-1.446+f*.793,1.927-f,2.349+f),focus,38.,4]
		var eyes:Vector3=who.eye_position()
		return [eyes+Vector3(1.797+.51*f,.039,1.167),eyes+Vector3(.168,-.131,.0),27.37,2]
	if scene=="standard":
		if line==0:
			var at:Vector3=who.eye_position()+Vector3(.13,-.209,.0)
			return [at+Vector3(2.29-f*.352,.372,1.921),at,32.06,5]
		if line==1:
			var at:Vector3=a.rama.eye_position()+Vector3(.0,-.106,.0)
			return [at+Vector3(-1.79,1.423-.379*f,1.19),at,30.,6]
		if line==2:
			var at:Vector3=who.eye_position()+Vector3(-.079,-.132,.0)
			return [at+Vector3(1.732,-.284,1.203),at,25.,7]
		if line==3:
			var at:=ROAD+Vector3(.617,-1.555,4.85+f*.63)
			return [at+Vector3(-6.13+f*.446,1.16,13.813),at,31.23,8]
		if f<.488:
			var at:=Vector3(-19.478,2.503,-75.7)
			return [at+Vector3(-8.23,.659,7.27+f),at,33.74,9]
		if f<.736:
			var at:Vector3=a.rama.eye_position()+Vector3(.0,-.173,.0)
			return [at+Vector3(-1.306,.221,1.959),at,25.35,10]
		var at:=BASE+Vector3(1.064,1.248,.359)
		return [at+Vector3(1.206-f,.481,3.399-f),at,33.19,11]
	return []
