extends RefCounted

# All targets are in metres. The heel and metatarsal use markers calibrated to the bare-foot mesh.
var rig: Skeleton3D
var legs: Array[PackedInt32Array]=[]
var heel_origin: Array[Vector3]=[Vector3.INF,Vector3.INF]
var toe_origin: Array[Vector3]=[Vector3.INF,Vector3.INF]
var stopping_from: Array[Vector3]=[]
var support:=0
var stop_time:=0.
const SETTLE:=.54

func bind(skeleton: Skeleton3D) -> void:
	rig=skeleton
	for side in ["l","r"]:
		var joints:=PackedInt32Array()
		for name_text in ["thigh_","calf_","foot_","ball_"]:
			joints.append(rig.find_bone(name_text+side))
		legs.append(joints)

func mark(i: int,heel: bool) -> Vector3:
	var side:=1. if i==0 else -1.
	var local:=Vector3(.01033*side,.095269,.040624) if heel else Vector3(.011429*side,.067844,-.020277)
	return rig.to_global(rig.get_bone_global_pose(legs[i][2 if heel else 3])*local)

func midpoint(i: int) -> Vector3:
	var heel:=mark(i,true)
	var toe:=mark(i,false)
	var p:=(heel+toe)*.5
	p.y=minf(heel.y,toe.y)
	return p

func reset() -> void:
	heel_origin=[Vector3.INF,Vector3.INF]
	stopping_from.clear()

func begin_stop() -> void:
	reset()
	for i in 2: stopping_from.append(midpoint(i))
	support=0 if stopping_from[0].y<stopping_from[1].y else 1
	stop_time=0.

func turn_link(id: int,old: Vector3,wanted: Vector3) -> void:
	if old.length_squared()<.000001 or wanted.length_squared()<.000001: return
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(id)).basis.get_rotation_quaternion()
	var rotate:=Quaternion(old.normalized(),wanted.normalized())
	rig.set_bone_pose_rotation(id,(parent.inverse()*rotate*parent*rig.get_bone_pose_rotation(id)).normalized())

func translate_sole(i: int,offset_world: Vector3) -> void:
	if offset_world.length_squared()<.0000004: return
	var limb:=legs[i]
	var hip:=rig.get_bone_global_pose(limb[0]).origin
	var knee:=rig.get_bone_global_pose(limb[1]).origin
	var ankle:=rig.get_bone_global_pose(limb[2])
	var foot:=ankle.origin+rig.global_basis.inverse()*offset_world
	var upper:=knee.distance_to(hip)
	var lower:=ankle.origin.distance_to(knee)
	var direction:=hip.direction_to(foot)
	var reach:=clampf(hip.distance_to(foot),absf(upper-lower)+.002,upper+lower-.002)
	var along:=(upper*upper+reach*reach-lower*lower)/(2.*reach)
	var forward:=(knee-hip).slide(direction)
	if forward.length_squared()<.00001: forward=Vector3(0,0,1).slide(direction)
	var bend:=hip+direction*along+forward.normalized()*sqrt(maxf(0.,upper*upper-along*along))
	turn_link(limb[0],knee-hip,bend-hip)
	knee=rig.get_bone_global_pose(limb[1]).origin
	turn_link(limb[1],rig.get_bone_global_pose(limb[2]).origin-knee,foot-knee)
	var parent:=rig.get_bone_global_pose(limb[1]).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(limb[2],(parent.inverse()*ankle.basis.get_rotation_quaternion()).normalized())

func stride(phase: float,running: bool) -> void:
	stopping_from.clear()
	for i in 2:
		var p:=fposmod(phase-(.5 if running else .49267)*i,1.)
		var end:=.394 if running else .590
		if p>=end:
			heel_origin[i]=Vector3.INF
			continue
		var heel:=mark(i,true)
		var toe:=mark(i,false)
		if not heel_origin[i].is_finite():
			heel_origin[i]=heel;toe_origin[i]=toe
		var roll:=smoothstep(.07,end*.58,p)
		var delta:=heel_origin[i].lerp(toe_origin[i],roll)-heel.lerp(toe,roll)
		delta.y=.004-minf(heel.y,toe.y)
		var weight:=smoothstep(0.,.038,p)*(1.-smoothstep(end-.073,end,p))
		translate_sole(i,delta.limit_length(.13)*weight)

func settle(dt: float) -> void:
	if stopping_from.is_empty(): return
	stop_time=minf(SETTLE,stop_time+dt)
	for i in 2:
		var current:=midpoint(i)
		# The baked rest pose provides the anatomical stance independent of the outgoing gait.
		var local:=Vector3(.151 if i==0 else -.153,.005,.088 if i==0 else -.050)
		var goal:=rig.to_global(local)
		var lifted:=i!=support
		var progress:=clampf((stop_time-(0. if lifted else .274))/(.276 if lifted else .266),0.,1.)
		var from:=stopping_from[i]
		var desired:=from.lerp(goal,smoothstep(0.,1.,progress))
		var height:=minf(.058,Vector2(from.x-goal.x,from.z-goal.z).length()*.22)
		desired.y=lerpf(from.y,goal.y,smoothstep(0.,1.,progress))+height*sin(PI*progress)
		var fade:=1.-smoothstep(.48,SETTLE,stop_time)
		translate_sole(i,(desired-current)*fade)
	if stop_time>=SETTLE: stopping_from.clear()
