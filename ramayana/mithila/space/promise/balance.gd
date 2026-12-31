extends RefCounted
# The movement controller owns travel and time. Take the load in the hips,
# pass it through the spine and let the wrists and breath catch up last.
const BONES:=["spine_01","spine_02","neck_01",
	"clavicle_l","upperarm_l","lowerarm_l","hand_l",
	"clavicle_r","upperarm_r","lowerarm_r","hand_r"]
var rig:Skeleton3D
var ids:=PackedInt32Array()
var parents:=PackedInt32Array()
var before:Array[Quaternion]=[]
var written:Array[Quaternion]=[]
var pos:Vector3
var hips:int
var root:int
var pelvic_base:Vector3
var hip_shift:=Vector3.ZERO
var previous_hip:=Vector3.INF
var walked:=false
var release:=.0
var applied:=false
var archer:=false
var younger:=false
var timing:=.0
var carry:=.0
var pace:=.0
var dash:=.0
var bank:=.0
var glance:=.0
var lung:=.0
var effort:=.0
var brake:=.0
var last_speed:=.0
var coasting:=.0
var compression:=.0
var run:=.0
var inclination:=.0
var wind:=.0
var profile:=""
var still:=.0
var survey:=Vector3.ZERO

func bind(skeleton:Skeleton3D,id:String)->void:
	rig=skeleton
	profile=id
	hips=rig.find_bone("pelvis")
	root=rig.get_bone_parent(hips)
	archer=id in ["rama","lakshmana","bharata"]
	younger=id=="lakshmana"
	timing=fposmod(float(id.hash())*.0367,TAU)
	for key in BONES:
		var i:=rig.find_bone(key)
		if i<0:
			rig=null
			return
		ids.append(i)
		parents.append(rig.get_bone_parent(i))
	before.resize(ids.size())
	written.resize(ids.size())

func restore()->void:
	hip_shift=Vector3.ZERO
	if not applied:return
	for i in ids.size():
		if rig.get_bone_pose_rotation(ids[i]).is_equal_approx(written[i]):
			rig.set_bone_pose_rotation(ids[i],before[i])
	rig.set_bone_pose_position(ids[0],pos)
	rig.set_bone_pose_position(hips,pelvic_base)
	applied=false

func reset()->void:
	previous_hip=Vector3.INF
	walked=false
	release=.0
	carry=.0
	pace=.0
	dash=.0
	bank=.0
	glance=.0
	last_speed=.0
	brake=.0
	coasting=.0
	compression=.0
	inclination=.0
	wind=.0
	run=.0
	effort=.0
	still=.0
	survey=Vector3.ZERO

func watch(dt:float,available:bool)->void:
	var aim:=Vector3.ZERO
	if available:
		still+=dt
		var interval:=8.7 if younger else (12.41 if profile=="rama" else 14.74)
		var t:=fposmod(still+timing*.39,interval)
		var first:=smoothstep(2.73,3.37,t)*(1.-smoothstep(4.25,4.976,t))
		var second:=smoothstep(5.21,5.894,t)*(1.-smoothstep(6.628,7.553,t))
		var side:=-1. if younger else 1.
		var yaw:=side*(.421*first-.31*second)
		var pitch:=-.058*first+.133*second
		if profile=="sita":
			# Check the path before looking to the other side of the party.
			pitch=.161*first-.073*second
			yaw*=-.72
		if profile=="ketu":
			pitch+=.083*first
			yaw*=.63
		aim=Vector3(pitch,yaw,-.067*side*second)
	else:still=.0
	survey=survey.lerp(aim,1.-exp(-8.1*dt))

func turn(slot:int,pitch:float,yaw:float,tilt:float)->void:
	var frame:=rig.get_bone_global_pose(parents[slot]).basis.get_rotation_quaternion()
	var tilt_q:=Quaternion(Vector3.BACK,tilt)
	var delta:=tilt_q*Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)
	var value:Quaternion=(frame.inverse()*delta*frame*before[slot]).normalized()
	rig.set_bone_pose_rotation(ids[slot],value)
	written[slot]=value

func sample(body,dt:float,free:bool,talking:bool)->void:
	if not rig:return
	if not free or body.rolling or body.pivot_span>.0:
		reset()
		return
	if dt<=.000001:return
	# Bharata and the young prince share the drummer's base mesh in Kosala.
	var prince:bool=profile=="ketu" and (body.controlled or body.name==&"Bharata")
	var daughter:=profile=="sita"
	var trained:bool=archer or prince or daughter
	var speed:float=body.velocity.length() if body.travelling else .0
	watch(dt,trained and not talking and not body.response.pending and not body.response.companion.pending and speed<.026)
	var full:float=smoothstep(2.48,5.52,speed) if trained else .0
	var step:float=smoothstep(.08,1.31,speed)
	var roll_in:=1.-exp(-dt*13.)
	var ease:=1.-exp(-dt*9.4)
	carry=lerpf(carry,step,roll_in)
	pace=lerpf(pace,step*(1.-smoothstep(1.9,2.7,speed)),roll_in)
	dash=lerpf(dash,full,ease)
	run=lerpf(run,smoothstep(1.94,3.04,speed) if trained else .0,roll_in)
	var bend:float=clampf(body.yaw_speed,-5.4,5.4)
	var curve:=clampf(-bend*speed*.014,-.247,.247)
	bank=lerpf(bank,curve,1.-exp(-11.2*dt))
	# The eyes find the exit, shoulders follow, hips push across the
	# outside leg. Keep a turn during the braking step of a reversal.
	var lead:=clampf(.051*bend+.24*body.steering,-.395,.395)
	var swivel:float=body.feet.cut_weight if body.feet.turning_in_place else .0
	glance=lerpf(glance,lead*maxf(swivel,maxf(step,carry)),1.-exp(-18.6*dt))
	var load:float=clampf((speed-last_speed)/maxf(.002,dt),-16.,13.)
	brake=lerpf(brake,-load/16.,roll_in)
	coasting=lerpf(coasting,brake,1.-exp(-6.7*dt))
	wind=lerpf(wind,glance,1.-exp(-9.1*dt))
	var brace:=clampf(.68*absf(brake)+2.3*absf(bank)+.54*absf(wind)+.62*swivel,.0,1.)
	compression=lerpf(compression,brace,1.-exp(-dt*(19.2 if brace>compression else 7.6)))
	var thrust:float=-.148*brake+.056*coasting+.114*dash+.038*run
	inclination=lerpf(inclination,thrust,1.-exp(-16.8*dt))
	last_speed=speed
	effort=lerpf(effort,full,1.-exp(-dt*(1.86 if full>effort else .39)))
	lung=fposmod(lung+dt*(1.41+1.53*effort),TAU)
	var walking:bool=body.walk_cycle>.0
	if walked and not walking:release=.128
	walked=walking
	if not walking and release<=.0:
		previous_hip=Vector3.INF
		if not trained and carry<.008:return
		if carry<.003 and effort<.003 and compression<.003 and survey.length_squared()<.00001:return
	for i in ids.size():
		before[i]=rig.get_bone_pose_rotation(ids[i])
		written[i]=before[i]
	pos=rig.get_bone_pose_position(ids[0])
	pelvic_base=rig.get_bone_pose_position(hips)
	applied=true
	var phase:float=body.gait_phase*TAU
	var stride:=sin(phase)
	var swing:=cos(phase-.177)
	# The pelvis crests just before the airborne foot swings through.
	# Keep the eyes steadier than the belt. Spread the displacement over
	# a small amount of axial compliance and the changing spinal angle.
	var high:float=-cos(2.*phase-lerpf(-.155,1.542,dash))
	var breathe:=sin(timing+lung)+.127*sin(timing+2.*lung)
	var pulse:=effort*breathe*(1.-carry*.63)
	var weight:=1.16 if profile=="ketu" else (.87 if younger else 1.)
	var torso_load:=inclination/weight+.064*compression+.067*effort*(1.-carry)
	var pitch:=torso_load-.036*pulse+.047*dash*high-.033*pace
	var twist:float=(.052*pace+.042*run+.069*dash)*swing+.46*glance+.16*wind
	var sway:float=bank+(.033*pace+.021*run)*stride+.016*dash*swing
	if not daughter:sway+=.034*pace*swing
	if daughter:
		pitch-=.161*run*(1.-dash)+.084*dash
		twist*=.61
		sway*=.54
	elif prince:
		twist*=.74
		pitch+=.034*pace
	elif younger:
		pitch+=.047*run
		twist+=.024*swing*run
	pitch+=.31*survey.x
	twist+=.38*survey.y
	sway+=.29*survey.z
	if not trained:
		pitch*=.29
		twist*=.42
		sway*=.26
	var shift:=Vector3.ZERO
	if trained:
		# Anticipate first contact. The body sinks through braking before
		# pushing off again. Do not shift the controller or root collision.
		var land:=.5+.5*cos(2.*phase-1.41)
		shift=Vector3(
			.011*pace*stride+.009*run*cos(phase-.83)-.197*bank,
			-(.065*compression+.017*run*land+.008*pace*(.5-.5*high))*weight,
			.026*brake+.017*dash)
	if walking or release>.0:
		var hip_at:=rig.get_bone_global_pose(hips).origin
		# The original take snaps down to reach a heel and springs back
		# up twice per step. Carry weight across the whole support interval.
		if walking:
			var extent:=clampf((body.walk_cycle-.65)/.72,.0,1.)
			var rise:=.009+.008*extent
			var height:=.909-rise*(1.-high)
			var loading:=smoothstep(.0,.117,body.feet.leaving+dt)
			shift.y=(height-hip_at.y)*loading-.034*compression
			shift.x=((.029 if daughter else .039)*sin(phase-.25)-hip_at.x)*loading-.154*bank
			shift.z+=.009*sin(phase*2.-.6)*loading
		# Blend the outgoing weight shift even if the next clip is a
		# stationary pose, or a pivot has restarted the gait phase.
		if previous_hip.is_finite():
			var inertia:=maxf(smoothstep(.0,.128,release),body.feet.cut_weight)
			shift=shift.lerp(previous_hip-hip_at,exp(-dt*19.)*inertia)
		previous_hip=hip_at+shift
	if trained or walking or release>.0:
		var root_axes:=rig.get_bone_global_pose(root).basis if root>=0 else Basis.IDENTITY
		rig.set_bone_pose_position(hips,pelvic_base+root_axes.inverse()*shift)
		hip_shift=rig.global_basis*shift
	release=maxf(.0,release-dt)
	var lift:float=-high*(.006*pace+.0066*dash)+.0035*pulse
	var parent:=rig.get_bone_global_pose(parents[0]).basis
	rig.set_bone_pose_position(ids[0],pos+parent.inverse()*Vector3.UP*lift)
	turn(0,.53*pitch,.42*twist,.61*sway)
	turn(1,.47*pitch,.58*twist,.39*sway)
	turn(2,-pitch*.74+.019*brake+survey.x,-twist*.77+glance+survey.y,-sway*.79+survey.z)
	if not trained:return
	var drive:=1.-(.77 if talking else .0)
	for i in 2:
		var sign_x:=1.-2.*i
		var shoulder:=3+i*4
		var forward:float=-sign_x*cos(phase+.18)
		var cross_in:=smoothstep(-.33,.96,forward)
		var relaxed:float=drive*(.606*pace+run)
		var advance:float=dash*(.151 if younger else .198)+.068*pace
		# The upper arm leads, the bent elbow catches up, and the wrist
		# reverses last. Bring the advancing fist towards the sternum.
		var lag:=sign_x*sin(phase-.25)
		var walk_drive:=pace*drive
		var outside:=maxf(.0,sign_x*bank)
		var up:float=sign_x*(.077*pulse+.078*run*forward+.012*pace+.094*compression)
		var pull:=lag*run*.098-.128*coasting-.072*brake
		var elbow:float=.091*run*cross_in+(.197 if younger else .017)*run
		if daughter:
			# Shorten the arm swing, keeping one hand close to the front
			# of the drape while the other carries the turn.
			turn(shoulder,-.032*forward*run-.042*forward*walk_drive,-.052*sign_x*forward*run,.57*up)
			turn(shoulder+1,run*(.109*forward-.074-.023*lag),-.068*sign_x*cross_in*run,
				sign_x*(.106*run+.029*pace+.52*outside))
			turn(shoulder+2,-run*(.27 if i==0 else .121)-.057*lag*run+.042*lag*walk_drive,
				-sign_x*run*(.207 if i==0 else .082),.0)
			turn(shoulder+3,.114*lag*run,.081*sign_x*run,-.136*sign_x*run)
			continue
		if prince:
			# A restrained stride with low shoulders and a heavier landing.
			up-=sign_x*(.123*pace+.052*run)
			pull+=.13*pace+.079*run
			advance*=.69
			if i==0:elbow-=.189*pace
		turn(shoulder,-.048*forward*relaxed,-.078*sign_x*forward*relaxed,up)
		# Open the tight ready pose on a walk. The upper arm comes
		# forward as the forearm hangs down. Let a grip take priority.
		var hanging:=.0
		if archer and pace>.001:
			var held:float=rig.get_meta(&"contact_l" if i==0 else &"contact_r",.0)
			hanging=pace*(1.-held)
		var swing_back:float=(.036*forward-.051*lag-.202)*hanging
		turn(shoulder+1,drive*(.035*pace+.049*run+pull-.087*forward*run+swing_back),
			-sign_x*advance*cross_in*drive,-sign_x*(.029*pace+.031*run-.76*outside-.068*compression)*drive)
		var follow:float=(.495+.081*lag-.09*cross_in)*hanging
		turn(shoulder+2,drive*(-.062*pace-.056*run-.159*lag*run+.053*brake-elbow+follow),
			-sign_x*.057*dash*cross_in*drive,.0)
		turn(shoulder+3,.123*lag*relaxed-.094*coasting,.046*forward*relaxed,sign_x*.038*relaxed)
