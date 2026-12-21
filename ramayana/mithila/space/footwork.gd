extends RefCounted

# All targets are in metres. The heel and metatarsal use markers calibrated to the bare-foot mesh.
var rig: Skeleton3D
var legs: Array[PackedInt32Array]=[]
var heel_origin: Array[Vector3]=[Vector3.INF,Vector3.INF]
var toe_origin: Array[Vector3]=[Vector3.INF,Vector3.INF]
var stopping_from: Array[Vector3]=[]
var support:=0
var stop_time:=0.
var hip_joint: int=-1
var pelvis_base:=Vector3.ZERO
var lowered:=false
var jog_support:=.394
var hip_parent: int=-1
const SETTLE:=.54
var ankle_rest:Array[Quaternion]=[]
var cut_pose:Array[Quaternion]=[]
var cutting:=false
var cut_time:=0.
var cut_span:=0.
var cut_weight:=0.
var foot_anchor:=Vector3.ZERO
var lead:=0
var turning_in_place:=false
var resume_stride:=false
var departure:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var old_heading:=.0
var land_heading:=.0

func bind(skeleton: Skeleton3D) -> void:
	rig=skeleton
	hip_joint=rig.find_bone("pelvis")
	hip_parent=rig.get_bone_parent(hip_joint)
	for side in ["l","r"]:
		var joints:=PackedInt32Array()
		for name_text in ["thigh_","calf_","foot_","ball_"]:
			joints.append(rig.find_bone(name_text+side))
		legs.append(joints)

func stance()->void:
	for limb in legs:
		ankle_rest.append(rig.get_bone_global_pose(limb[2]).basis.get_rotation_quaternion())
	cut_pose.resize(6)

# An abrupt reversal at speed needs one outside step independent of the
# cadence of the outgoing sprint. Plan the landing near the braking point.
func turn_step(body,dt:float)->void:
	var arc:float=absf(body.steering)
	var v:Vector3=body.velocity
	if cut_time>=cut_span and arc>1.34 and dt>.0:
		cut_time=.0
		cut_span=clampf(arc/body.turn_speed+.103,.27,.443)
		lead=1 if body.steering>.0 else 0
		var runout:=v.normalized()*(v.length_squared()/48.-.5*v.length()*dt)
		turning_in_place=v.length()<3.16
		resume_stride=turning_in_place
		if turning_in_place:
			# Load the foot already on the ground. Move the freer foot
			# round to receive the weight midway through the pivot.
			for i in 2:departure[i]=midpoint(i)
			if absf(departure[0].y-departure[1].y)>.023:
				lead=0 if departure[0].y>departure[1].y else 1
			old_heading=body.global_rotation.y
			land_heading=old_heading+.67*body.steering
			var offset:=Vector3(.173 if lead==0 else -.173,.0,.084)
			foot_anchor=body.global_position+runout+offset.rotated(Vector3.UP,land_heading)
		else:
			var side:=Vector3.UP.cross(v.normalized())
			foot_anchor=body.global_position+runout+v.normalized()*.216
			foot_anchor+=side*signf(body.steering)*.22*(1.-smoothstep(1.52,3.10,arc))
	if cut_time<cut_span:
		cut_time=minf(cut_span,cut_time+dt)
		cut_weight=smoothstep(.0,.394*cut_span,cut_time)*(1.-smoothstep(.747*cut_span,cut_span,cut_time))

func release_cut()->void:
	if not cutting:return
	for i in 2:
		for j in 3:rig.set_bone_pose_rotation(legs[i][j],cut_pose[3*i+j])
	cutting=false

func pivot_step(body:Node3D,i:int,plant:Vector3)->void:
	var t:=cut_time/cut_span
	var lead_foot:=i==lead
	var rise:=smoothstep(.0,.33,t) if lead_foot else .0
	var release:=smoothstep(.655,1.,t) if lead_foot else smoothstep(.247,.782,t)
	if release>=1.:return
	var start:=midpoint(i)
	var target:=departure[i].lerp(plant,rise)
	# A change of input can abandon either mark. Let the heel turn
	# and keep the legs on their own sides of the new direction.
	var local:=rig.to_local(target)
	var side:=1. if i==0 else -1.
	local.x=side*clampf(side*local.x,.069,.351)
	local.z=clampf(local.z,-.348,.363)
	target=rig.to_global(local).lerp(start,release)
	target.y+=.094*4.*(rise*(1.-rise)+release*(1.-release))
	var angle:=lerp_angle(old_heading,land_heading,rise)
	var yaw:=clampf(angle_difference(body.global_rotation.y,angle),-.618,.618)
	var parent:=rig.get_bone_global_pose(legs[i][1]).basis.get_rotation_quaternion()
	var flat:=parent.inverse()*Quaternion(Vector3.UP,yaw)*ankle_rest[i]
	var roll:=smoothstep(.0,.29,t)*(1.-release)
	rig.set_bone_pose_rotation(legs[i][2],cut_pose[3*i+2].slerp(flat,roll))
	translate_sole(i,target-midpoint(i))

func plant_cut(body:Node3D)->void:
	if cut_weight<.0001:return
	cutting=true
	var pivot:=foot_anchor
	pivot.y=body.global_position.y+.004
	var local:=rig.to_local(pivot)
	# Ease the mark out of the way if the player releases or changes the
	# input mid-turn, or if a solid wall interrupts the stopping distance.
	var sign_x:=1. if lead==0 else -1.
	local.x=sign_x*clampf(sign_x*local.x,.091,.395)
	local.z=clampf(local.z,-.289,.378)
	var plant:=rig.to_global(local)
	var swing:=smoothstep(.22,.91,cut_time/cut_span)
	var free:=rig.to_global(Vector3(-sign_x*.165,.102+.057*sin(PI*swing),lerpf(-.215,.224,swing)))
	for i in 2:
		var limb:=legs[i]
		for j in 3:cut_pose[3*i+j]=rig.get_bone_pose_rotation(limb[j])
		if turning_in_place:
			pivot_step(body,i,pivot)
			continue
		var start:=midpoint(i)
		var goal:=plant if i==lead else free
		var parent:=rig.get_bone_global_pose(limb[1]).basis.get_rotation_quaternion()
		var flat:=parent.inverse()*ankle_rest[i]
		var roll:=cut_weight if i==lead else cut_weight*.41
		rig.set_bone_pose_rotation(limb[2],cut_pose[3*i+2].slerp(flat,roll))
		var target:=start.lerp(goal,cut_weight)
		if i==lead:
			# Pick up the outgoing foot, drive it round the planted knee
			# and lift the heel again on departure instead of sliding it.
			target.y+=4.*cut_weight*(1.-cut_weight)*minf(.125,start.distance_to(goal)*.39)
		translate_sole(i,target-midpoint(i))

var bridal_soles:=false

func mark(i: int,heel: bool) -> Vector3:
	var side:=1. if i==0 else -1.
	var local:=Vector3(.01033*side,.095269,.040624) if heel else Vector3(.011429*side,.067844,-.020277)
	var frame:=rig.global_transform*rig.get_bone_global_pose(legs[i][2 if heel else 3])
	var p:=frame*local
	if bridal_soles:
		# Keep the calibrated horizontal contact marks and follow the
		# lowest part of the moving heel pad and big toe under load.
		if heel:
			var a:=frame*Vector3(.024218*side,.018252,.067996)
			var b:=frame*Vector3(-.00231*side,.01227,.06916)
			p.y=minf(a.y,b.y)
		else:
			var a:=frame*Vector3(.019119*side,.06518,-.024584)
			var b:=frame*Vector3(.021998*side,.050941,-.023205)
			var c:=frame*Vector3(.022452*side,.046772,-.022348)
			p.y=minf(a.y,minf(b.y,c.y))
	return p

func midpoint(i: int) -> Vector3:
	var heel:=mark(i,true)
	var toe:=mark(i,false)
	var p:=(heel+toe)*.5
	p.y=minf(heel.y,toe.y)
	return p

func reset(keep_turn:=false) -> void:
	if not keep_turn:
		cut_weight=.0
		cut_span=.0
		cut_time=.0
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
	# Carry the existing knee pole across a cut. Using the displaced
	# ankle as the pole can fold a nearly straight leg the wrong way.
	var forward:=(knee-hip).slide(hip.direction_to(ankle.origin)).slide(direction)
	if forward.length_squared()<.00001: forward=Vector3(0,0,1).slide(direction)
	var bend:=hip+direction*along+forward.normalized()*sqrt(maxf(0.,upper*upper-along*along))
	turn_link(limb[0],knee-hip,bend-hip)
	knee=rig.get_bone_global_pose(limb[1]).origin
	turn_link(limb[1],rig.get_bone_global_pose(limb[2]).origin-knee,foot-knee)
	var parent:=rig.get_bone_global_pose(limb[1]).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(limb[2],(parent.inverse()*ankle.basis.get_rotation_quaternion()).normalized())

# The contact line turns with the floor while the rest of the body rounds
# a corner. Distribute the change over heel contact and toe-off.
func hold_heading(i: int,phase: float,end: float,grip: float) -> void:
	var planted:=toe_origin[i]-heel_origin[i]
	var current:=mark(i,false)-mark(i,true)
	var desired:=angle_difference(atan2(current.x,current.z),atan2(planted.x,planted.z))
	var weight:=smoothstep(.018,.072,phase)*(1.-smoothstep(end*.61,end,phase))
	var yaw:=clampf(desired,-.41,.41)*weight*grip
	if absf(yaw)<.001:return
	var ankle:=legs[i][2]
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(ankle)).basis.get_rotation_quaternion()
	var up:=rig.global_basis.inverse()*Vector3.UP
	var rotate:=Quaternion(up.normalized(),yaw)
	rig.set_bone_pose_rotation(ankle,(parent.inverse()*rotate*parent*rig.get_bone_pose_rotation(ankle)).normalized())

func stride(phase: float,running: bool,grip:=.0,hip_shift:=Vector3.ZERO) -> void:
	stopping_from.clear()
	if turning_in_place and cut_time<cut_span*.58:
		# Neither landing was keyed in this stride. Do not carry a stale
		# heel target across the pivot and back into the new direction.
		heel_origin[0]=Vector3.INF
		heel_origin[1]=Vector3.INF
		return
	for i in 2:
		var p:=fposmod(phase-(.5 if running else .49267)*i,1.)
		var end:=jog_support if running else .590
		if p>=end:
			heel_origin[i]=Vector3.INF
			# Lower the hips into a turn without dragging the swinging foot
			# down early. Let it follow the body at the top of the arc.
			var recover:=smoothstep(end,end+.137,p)*(1.-smoothstep(.841,1.,p))
			translate_sole(i,-hip_shift*(1.-recover))
			continue
		var heel:=mark(i,true)-hip_shift
		var toe:=mark(i,false)-hip_shift
		if not heel_origin[i].is_finite():
			heel_origin[i]=heel;toe_origin[i]=toe
		if grip>0.:
			hold_heading(i,p,end,grip)
			heel=mark(i,true)-hip_shift
			toe=mark(i,false)-hip_shift
		var roll:=smoothstep(.07,end*.58,p)
		var delta:=heel_origin[i].lerp(toe_origin[i],roll)-heel.lerp(toe,roll)
		delta.y=rig.global_position.y+.004-minf(heel.y,toe.y)
		var weight:=smoothstep(0.,.038,p)*(1.-smoothstep(end-.073,end,p))
		translate_sole(i,delta.limit_length(lerpf(.13,.211,grip))*weight-hip_shift)

func settle(dt: float,hip_shift:=Vector3.ZERO) -> void:
	if stopping_from.is_empty(): return
	stop_time=minf(SETTLE,stop_time+dt)
	for i in 2:
		var current:=midpoint(i)
		# The baked rest pose provides the anatomical stance independent of the outgoing gait.
		var local:=Vector3(.151 if i==0 else -.153,.005,.088 if i==0 else -.050)
		# Once the outgoing blend resolves the live rest stance is the landing
		# target. This also accounts for differences in body size and footwear.
		var goal:=rig.to_global(local).lerp(current-hip_shift,smoothstep(.145,.267,stop_time))
		var lifted:=i!=support
		var progress:=clampf((stop_time-(0. if lifted else .274))/(.276 if lifted else .266),0.,1.)
		var from:=stopping_from[i]
		var desired:=from.lerp(goal,smoothstep(0.,1.,progress))
		var height:=minf(.058,Vector2(from.x-goal.x,from.z-goal.z).length()*.22)
		desired.y=lerpf(from.y,goal.y,smoothstep(0.,1.,progress))+height*sin(PI*progress)
		var fade:=1.-smoothstep(.399,SETTLE,stop_time)
		translate_sole(i,(desired-current)*fade)
	if stop_time>=SETTLE: stopping_from.clear()

# Bring the supporting leg down instead of stretching the foot over a long step.
# Ground here is the local horizontal plane at the actor's mark. Lower the centre
# of mass only for a walking stride. A run must retain the airborne phase.
func restore_height() -> void:
	if lowered:
		rig.set_bone_pose_position(hip_joint,pelvis_base)
		lowered=false

func keep_contact(person: Node3D,walking: bool) -> void:
	var low:=INF
	for i in 2:
		var bottom:=minf(mark(i,true).y,mark(i,false).y)-person.position.y
		if bottom<.002:
			translate_sole(i,Vector3.UP*(.003-bottom))
			bottom=minf(mark(i,true).y,mark(i,false).y)-person.position.y
		low=minf(low,bottom)
	if walking and low>.006:
		var distance:=minf(.051,low-.005)
		pelvis_base=rig.get_bone_pose_position(hip_joint)
		var basis:=rig.global_basis
		if hip_parent>=0: basis=basis*rig.get_bone_global_pose(hip_parent).basis
		rig.set_bone_pose_position(hip_joint,pelvis_base+basis.inverse()*Vector3.DOWN*distance)
		lowered=true
