extends "res://../tools/bake_ramayana_motion.gd"

const CEREMONY:=preload("res://../ramayana/scripts/ceremonial_bow.gd")
const PAIR:=preload("res://../ramayana/scripts/paired_performance.gd")
const TURN:=preload("res://../ramayana/scripts/trail_turn.gd")
const FINGERS:=preload("res://../ramayana/scripts/chapter_hand.gd")
const CHARIOT:=preload("res://../ramayana/scripts/flight_chariot.gd")
const ROAD:=preload("res://../ramayana/scripts/road_blocking.gd")
const VOW:=preload("res://../ramayana/scripts/nandigrama_blocking.gd")
var road_phase: Array=[]
var road_walk: Animation
var road_anchors: Dictionary={}
const OUTPUT:="res://../ramayana/actors/chapter_motion.res"
var idle: Animation
var closed: Animation
var feet_rest: Dictionary
var max_hand_shift:=0.
var worst_reach: Array=[]

func bake() -> void:
	var body:=load("res://assets/performance/rayan.glb").instantiate() as Node3D
	root.add_child(body)
	rig=body.find_children("*","Skeleton3D",true,false)[0]
	source=load("res://assets/performance/shore_motion.res")
	idle=source.get_animation("Idle")
	closed=source.get_animation("Sword_Idle")
	sample_rig(idle,0.)
	for side in ["l","r"]:
		feet_rest[side]=rig.get_bone_global_pose(rig.find_bone("foot_"+side)).basis.orthonormalized()
		feet_rest["toe_"+side]=rig.get_bone_pose_rotation(rig.find_bone("ball_"+side))
	var chapters:=AnimationLibrary.new()
	add_take(chapters,"CeremonialLift",CEREMONY.END,ceremonial_pose)
	if "--ceremony-only" in OS.get_cmdline_user_args():
		compact(chapters)
		var collection:=load(OUTPUT) as AnimationLibrary
		collection.remove_animation("CeremonialLift")
		collection.add_animation("CeremonialLift",chapters.get_animation("CeremonialLift"))
		quit(0 if ResourceSaver.save(collection,OUTPUT,ResourceSaver.FLAG_COMPRESS)==OK else 1)
		return
	add_take(chapters,"GiveHand",5.6,paired_pose.bind("sita",true))
	add_take(chapters,"TakeHand",5.6,paired_pose.bind("rama",true))
	add_take(chapters,"CarryPromise",6.2,paired_pose.bind("bharata",false))
	add_take(chapters,"BlessPromise",6.2,paired_pose.bind("rama",false))
	add_take(chapters,"AttendJatayu",6.8,attend_jatayu)
	add_take(chapters,"KeepTheBow",6.8,king_of_videha)
	add_take(chapters,"HearTheReport",3.8,court_report)
	add_take(chapters,"NameTheWishes",6.5,two_wishes)
	add_take(chapters,"AskForHisSon",5.2,ask_for_his_son)
	add_take(chapters,"AcceptExile",5.4,accept_exile)
	add_take(chapters,"RevealTheKing",5.6,reveal_the_king)
	add_take(chapters,"AtTheDoorway",5.2,at_the_doorway)
	add_take(chapters,"CallToTheWings",5.2,call_to_the_wings)
	add_take(chapters,"FollowTheEagle",5.1,airborne_pose.bind(true,false))
	add_take(chapters,"GuardTheChariot",5.1,airborne_pose.bind(false,false))
	add_take(chapters,"BraceInFlight",4.1,airborne_pose.bind(true,true))
	add_take(chapters,"LoseFooting",4.1,airborne_pose.bind(false,true))
	add_take(chapters,"SeatTheSandals",6.74,install_regent)
	add_take(chapters,"KeepTheSeat",5.9,bharata_waits)
	var jog:=author_run(source.get_animation("Jog_Fwd"))
	var stroll:=source.get_animation("Walk_Fwd")
	road_walk=stroll
	var footprints: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://../ramayana/sets/footfalls.json"))
	road_phase=footprints.Walk.phase
	for side: String in ["l","r"]:
		var strike:=0. if side=="l" else .49267
		sample_road_gait(fposmod(strike+.25,1.))
		road_anchors[side]=[sole(side,true),sole(side,false)]
	for id in ["rama","lakshmana","vishvamitra"]:
		add_take(chapters,"Pace"+str(id).capitalize(),ROAD.CYCLE,road_pose.bind(id,-1),true)
	for line in ROAD.LEADS.size():
		var speaker: String=["lakshmana","vishvamitra","rama","vishvamitra"][line]
		add_take(chapters,ROAD.LEADS[line],ROAD.BEATS[line]+.9,road_pose.bind(speaker,line))
	add_take(chapters,"TrailWalk",stroll.length,travel_pose.bind(stroll,false),true)
	add_take(chapters,"TrailRun",jog.length,travel_pose.bind(jog,true),true)
	add_take(chapters,"TrailWait",4.4,waiting_pose,true)
	add_take(chapters,"HearTheGrove",3.85,listen_in_grove,true)
	add_take(chapters,"ReadTheGrove",1.86,read_the_grove)
	add_take(chapters,"ForestShot",2.63,forest_shot)
	add_take(chapters,"HoldInTheGrove",3.8,forest_anchor,true)
	for degrees: int in TURN.ANGLES:
		for orientation: float in [-1.,1.]:
			add_take(chapters,TURN.take(degrees,orientation).get_file(),TURN.seconds(degrees),pivot_pose.bind(degrees,orientation))
	compact(chapters)
	var result:=ResourceSaver.save(chapters,OUTPUT,ResourceSaver.FLAG_COMPRESS)
	var dialogue:=AnimationLibrary.new()
	var acted:=load("res://../ramayana/actors/court_motion.res") as AnimationLibrary
	var actor_player:=AnimationPlayer.new()
	rig.get_parent().add_child(actor_player)
	actor_player.root_node=actor_player.get_path_to(rig.get_parent())
	actor_player.add_animation_library("",acted)
	actor_player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id in acted.get_animation_list():
		var old:=acted.get_animation(id)
		actor_player.play(id,0.)
		actor_player.advance(0.)
		add_take(dialogue,id,old.length,func(t: float): actor_player.seek(t,true),old.loop_mode==Animation.LOOP_LINEAR)
	compact(dialogue)
	if ResourceSaver.save(dialogue,"res://../ramayana/actors/chapter_dialogue.res",ResourceSaver.FLAG_COMPRESS)!=OK: result=ERR_CANT_CREATE
	print("Maximum wrist centre change after cast fitting: ",max_hand_shift," m ",worst_reach)
	if result!=OK: push_error("Could not save chapter motion")
	print("CHAPTER_PERFORMANCE ",chapters.get_animation_list()," ",compression)
	quit(0 if result==OK else 1)

func add_take(bank: AnimationLibrary,id: String,length_s: float,sample: Callable,loop: bool=false) -> void:
	var take:=Animation.new()
	take.length=length_s
	take.loop_mode=Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var ids: Array[int]=[]
	for i in rig.get_bone_count():
		ids.append(i)
		for kind in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
			var track:=take.add_track(kind)
			take.track_set_path(track,NodePath("Skeleton3D:"+str(rig.get_bone_name(i))))
	var frames:=ceili(length_s*48.)
	var hips:=PackedVector3Array()
	var breast:=PackedFloat32Array()
	for k in frames+1:
		var t:=length_s*k/frames
		sample.call(t)
		fit_shoulders(id,t)
		if id=="ReadTheGrove": seat_reading_finger(t)
		hips.append(joint("pelvis"))
		var rib:=rig.get_bone_global_pose(rig.find_bone("spine_03")).basis*rig.get_bone_global_rest(rig.find_bone("spine_03")).basis.inverse()
		breast.append(atan2(rib.z.x,rib.z.z))
		for i in ids:
			take.rotation_track_insert_key(i*2,t,rig.get_bone_pose_rotation(i))
			take.position_track_insert_key(i*2+1,t,rig.get_bone_pose_position(i))
	drape_motion(take,id,hips,breast)
	bank.add_animation(id,take)

func fit_shoulders(take: String,t: float) -> void:
	# The source performance skeleton puts its shoulder pivots 49 cm apart. Move them into
	# the cast's narrower rib cage and solve the arm back onto its authored wrist mark.
	# The fitting lives in the baked keys, including during locomotion and dialogue.
	for side in ["l","r"]:
		var sign_x:=1. if side=="l" else -1.
		var upper:=rig.find_bone("upperarm_"+side)
		var lower:=rig.find_bone("lowerarm_"+side)
		var wrist:=rig.find_bone("hand_"+side)
		var parent:=rig.get_bone_parent(upper)
		var desired:=rig.get_bone_global_pose(wrist)
		var elbow:=rig.get_bone_global_pose(lower).origin
		var old_shoulder:=rig.get_bone_global_pose(upper).origin
		var shift:=Vector3(-sign_x*.056,.039,.008)
		var relative:=rig.get_bone_global_rest(parent).basis.inverse()*shift
		rig.set_bone_pose_position(upper,rig.get_bone_pose_position(upper)+relative)
		rig.set_bone_pose_position(lower,rig.get_bone_pose_position(lower)*1.045)
		rig.set_bone_pose_position(wrist,rig.get_bone_pose_position(wrist)*1.072)
		var shoulder:=rig.get_bone_global_pose(upper).origin
		var ray:=desired.origin-shoulder
		var upper_length:=rig.get_bone_global_pose(lower).origin.distance_to(shoulder)
		var lower_length:=rig.get_bone_global_pose(wrist).origin.distance_to(rig.get_bone_global_pose(lower).origin)
		var reach:=upper_length+lower_length
		if ray.length()>reach*.987:
			var extra:=ray.normalized()*(ray.length()-reach*.987)
			rig.set_bone_pose_position(upper,rig.get_bone_pose_position(upper)+rig.get_bone_global_pose(parent).basis.inverse()*extra)
			shoulder=rig.get_bone_global_pose(upper).origin
		elif ray.length()<absf(upper_length-lower_length)+.005:
			var withdraw:=(absf(upper_length-lower_length)+.005-ray.length())*ray.normalized()
			rig.set_bone_pose_position(upper,rig.get_bone_pose_position(upper)-rig.get_bone_global_pose(parent).basis.inverse()*withdraw)
			shoulder=rig.get_bone_global_pose(upper).origin
		var staff_arm: bool=side=="l" and take in ["SmileAtTheBoys","PointToMithila","PaceVishvamitra"]
		var tracking_arm:=take in ["TrailRun","TrailWalk","ForestShot","HoldInTheGrove","ReadTheGrove"] or take.begins_with("Pivot")
		var reaching_arm: bool=side=="r" and take in ["CeremonialLift","BlessPromise","GiveHand","BraceInFlight"]
		if staff_arm or tracking_arm or reaching_arm:
			fit_elbow(upper,lower,wrist,desired,sign_x,take)
		else:
			var pole:=elbow+(shoulder-old_shoulder)*.55-shoulder
			solver.solve(rig,upper,lower,wrist,desired.origin,1.,pole)
		rig.set_bone_pose_rotation(wrist,(rig.get_bone_global_pose(lower).basis.inverse()*desired.basis).orthonormalized().get_rotation_quaternion())
		var shift_error:=rig.get_bone_global_pose(wrist).origin.distance_to(desired.origin)
		if shift_error>max_hand_shift:
			max_hand_shift=shift_error
			worst_reach=[take,t,side,ray.length(),upper_length,lower_length]

func fit_elbow(upper: int,lower: int,wrist: int,goal: Transform3D,side: float,take: String) -> void:
	var shoulder:=rig.get_bone_global_pose(upper).origin
	var ray:=goal.origin-shoulder
	var direction:=ray.normalized()
	var upper_axis:=rig.get_bone_pose_position(lower)
	var fore_axis:=rig.get_bone_pose_position(wrist)
	var a:=upper_axis.length()
	var b:=fore_axis.length()
	var distance:=clampf(ray.length(),absf(a-b)+.001,a+b-.0001)
	var torso:=rig.find_bone("spine_03")
	var chest: Basis=(rig.get_bone_global_pose(torso).basis*rig.get_bone_global_rest(torso).basis.inverse()).orthonormalized()
	# Place the elbow in the same anatomical half-plane throughout the reach.
	# A previous IK elbow can cross the wrist ray as a running arm swings past the ribs.
	var neutral_ray:=Vector3(side*.94,-.19,.28).normalized()
	if side<0. and take in ["ForestShot","HoldInTheGrove","CeremonialLift"]:
		neutral_ray=Vector3(.52,.05,.85).normalized()
	elif take=="ReadTheGrove":
		neutral_ray=Vector3(side*.12,-.57,.81).normalized()
	var neutral_elbow:=Vector3(side*.36,-.61,-.68).slide(neutral_ray).normalized()
	var pole:=Basis(Quaternion((chest*neutral_ray).normalized(),direction))*chest*neutral_elbow
	var along:=(a*a+distance*distance-b*b)/(2.*distance)
	var elbow:=shoulder+direction*along+pole.normalized()*sqrt(maxf(0.,a*a-along*along))
	var upper_rest:=rig.get_bone_global_rest(upper).basis.orthonormalized()
	var local_ray:=upper_axis.normalized()
	var upper_direction:=(elbow-shoulder).normalized()
	var hinge:=pole.cross(direction).normalized()
	var rest_hinge: Vector3=upper_rest.inverse()*(upper_rest*local_ray).cross(Vector3.BACK).normalized()
	var socket:=Basis(local_ray,rest_hinge,local_ray.cross(rest_hinge))
	var upper_frame:=Basis(upper_direction,hinge,upper_direction.cross(hinge))*socket.transposed()
	var parent_frame:=rig.get_bone_global_pose(rig.get_bone_parent(upper)).basis.orthonormalized()
	rig.set_bone_pose_rotation(upper,(parent_frame.inverse()*upper_frame).get_rotation_quaternion().normalized())
	var lower_rest:=rig.get_bone_global_rest(lower).basis.orthonormalized()
	var fore_reference:=upper_frame*upper_rest.inverse()*lower_rest
	var fore_direction:=(goal.origin-elbow).normalized()
	var aligned:=Basis(Quaternion((fore_reference*fore_axis).normalized(),upper_direction))*fore_reference
	var flex:=acos(clampf(upper_direction.dot(fore_direction),-1.,1.))
	var fore_frame:=Basis(hinge,flex)*aligned
	# Share forearm pronation with the wrist without introducing an angle-wrap seam.
	var natural:=fore_frame*lower_rest.inverse()*rig.get_bone_global_rest(wrist).basis.orthonormalized()
	var from:=natural.x.slide(fore_direction)
	var to:=goal.basis.x.slide(fore_direction)
	var roll:=.32*fore_direction.dot(from.cross(to))
	var finish:=Basis(fore_direction,roll)*fore_frame
	rig.set_bone_pose_rotation(lower,(upper_frame.inverse()*finish).get_rotation_quaternion().normalized())

func drape_motion(take: Animation,id: String,hips: PackedVector3Array,breast: PackedFloat32Array) -> void:
	# Four damped links are integrated at authoring time. The driver is the motion of the waist
	# and rib cage in the actual take, including the direction change of a turning root.
	var axes:=rig.get_bone_global_rest(rig.find_bone("pelvis")).basis.orthonormalized().inverse()
	var frames:=hips.size()-1
	var dt:=take.length/frames
	var loop:=take.loop_mode==Animation.LOOP_LINEAR
	var turns:=0.
	if id.begins_with("Pivot"):
		for degrees: int in TURN.ANGLES:
			if id.ends_with(str(degrees)): turns=deg_to_rad(degrees)*(-1. if id.contains("Right") else 1.)
	var travel:=.125 if id=="TrailRun" else (.050 if id=="TrailWalk" else 0.)
	var angles: Array[Vector2]=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
	var rates:=angles.duplicate()
	var tracks: Array[int]=[]
	for joint_name in ["SashRoot","SashMiddle","SashFold","SashHem"]:
		var track:=take.add_track(Animation.TYPE_ROTATION_3D)
		take.track_set_path(track,NodePath("Skeleton3D:"+joint_name))
		tracks.append(track)
	for frame in range(-frames*3 if loop else 0,frames+1):
		var k:=posmod(frame,frames) if loop else frame
		var before:=posmod(k-1,frames) if loop else maxi(0,k-1)
		var after:=posmod(k+1,frames) if loop else mini(frames,k+1)
		var p:=float(k)/frames
		var acc: Vector3=(hips[after]+hips[before]-2.*hips[k])/(dt*dt)
		if not loop and k in [0,frames]: acc=Vector3.ZERO
		var spin:=angle_difference(breast[before],breast[after])/(2.*dt)
		spin+=turns*(TURN.progress(float(after)/frames)-TURN.progress(float(before)/frames))/(2.*dt)
		var wind:=Vector2(.006*sin(TAU*p),.004*cos(TAU*p))
		var driver:=Vector2(travel+.012*clampf(acc.z,-11.,11.)+.004*minf(15.,absf(acc.y)),-.013*clampf(acc.x,-9.,9.)+.023*clampf(spin,-9.,9.))+wind
		var upstream:=driver
		for i in 4:
			var frequency:=20.-i*2.7
			var desired:=upstream*(.47 if i==0 else .83)+driver*(.0 if i==0 else .14)
			var velocity: Vector2=rates[i]
			velocity+=((desired-angles[i])*frequency*frequency-velocity*frequency*1.44)*dt
			rates[i]=velocity
			angles[i]=(angles[i]+velocity*dt).clamp(Vector2(-.18,-.21),Vector2(.24,.21))
			upstream=angles[i]
			if frame>=0:
				var key:=Quaternion(axes*Vector3.RIGHT,angles[i].x)*Quaternion(axes*Vector3.BACK,angles[i].y)
				take.rotation_track_insert_key(tracks[i],frame*dt,key.normalized())

# Plant the fitted sole, including the toe joint. Ankle height alone leaves a bent foot floating.
func pin_sole(side: String,goal: Vector3,pitch: float=0.,yaw: float=0.) -> void:
	var ankle:=rig.find_bone("foot_"+side)
	var toe:=rig.find_bone("ball_"+side)
	var orient:=Basis(Vector3.UP,yaw)*Basis(feet_rest[side])
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(ankle)).basis.orthonormalized()
	rig.set_bone_pose_rotation(ankle,(parent.inverse()*orient).get_rotation_quaternion())
	rig.set_bone_pose_rotation(toe,feet_rest["toe_"+side])
	var direction: Vector3=sole(side,false)-sole(side,true)
	var flat:=direction.slide(Vector3.UP).normalized()
	var axis:=Vector3.UP.cross(flat)
	global_turn("foot_"+side,axis,atan2(direction.y,direction.slide(Vector3.UP).length())-pitch)
	var heel:=sole(side,true)
	var tip:=sole(side,false)
	var under:=(heel+tip)*.5
	under.y=minf(heel.y,tip.y)
	var desired:=rig.get_bone_global_pose(ankle).origin+goal-under
	var pole:=Vector3(.31 if side=="l" else -.31,-.24,.93).rotated(Vector3.UP,yaw)
	solver.solve(rig,rig.find_bone("thigh_"+side),rig.find_bone("calf_"+side),ankle,desired,1.,pole)

func fingers(side: String,amount: float,pinch: bool=false) -> void:
	for i in rig.get_bone_count():
		var label:=str(rig.get_bone_name(i))
		if not label.ends_with("_"+side): continue
		var digit:=label.get_slice("_",0)
		if digit not in ["thumb","index","middle","ring","pinky"]: continue
		var close:=amount
		if pinch and digit in ["ring","pinky"]: close*=.61
		var neutral:=rig.get_bone_rest(i).basis.get_rotation_quaternion()
		rig.set_bone_pose_rotation(i,neutral.slerp(closed.rotation_track_interpolate(i*2,.28),clampf(close,0.,1.)))

func ceremonial_pose(t: float) -> void:
	var sink:=smoothstep(.11,.77,t)*(1.-smoothstep(1.01,1.84,t))
	var press:=smoothstep(.70,.94,t)*(1.-smoothstep(1.01,1.34,t))
	var brace:=smoothstep(1.05,1.97,t)
	var draw:=smoothstep(1.94,3.18,t)
	var release:=smoothstep(3.22,3.38,t)
	var resolve:=smoothstep(3.63,4.88,t)
	var flinch:=release*(1.-smoothstep(3.41,4.04,t))
	sample_rig(idle,fposmod(.49+t*.58,idle.length))
	translate_joint("pelvis",Vector3(-.032*sink-.022*draw,-.087-.254*sink-.035*press-.041*flinch,.067*sink-.040*flinch))
	global_turn("spine_01",Vector3.RIGHT,.38*sink-.088*flinch)
	global_turn("spine_02",Vector3.RIGHT,.31*sink+.049*resolve)
	global_turn("pelvis",Vector3.UP,-.13*brace-.07*draw)
	global_turn("spine_02",Vector3.UP,-.22*brace-.17*draw+.22*resolve)
	global_turn("spine_03",Vector3.UP,-.14*brace-.14*draw+.16*resolve)
	global_turn("neck_01",Vector3.UP,.22*brace+.12*draw-.25*resolve)
	global_turn("Head",Vector3.UP,.18*brace+.12*draw-.13*resolve)
	global_turn("Head",Vector3.RIGHT,.145*(1.-brace)-.22*sink-.085*flinch+.16*resolve)
	global_turn("clavicle_l",Vector3.UP,-.16*draw+.08*resolve)
	global_turn("clavicle_r",Vector3.UP,-.20*draw+.15*resolve)
	pin_sole("l",Vector3(.191,.008,.249))
	pin_sole("r",Vector3(-.209,.008,-.150))
	var cant:=CEREMONY.orientation(t)
	var hold:=smoothstep(.06,.68,t)
	var palm:=Basis.from_euler(Vector3(1.35,-.42,.36))
	handle_hand(CEREMONY.grip(t),cant,Vector3(.79,-.44,-.16),FINGERS.COURT_RADIUS,hold,smoothstep(.40,.66,t))
	hand("r",CEREMONY.draw_hand(t),cant*palm,Vector3(-.79,-.20,-.07).lerp(Vector3(-.82,.20,-.70),draw),smoothstep(.15,.77,t))
	fingers("r",.16+.69*smoothstep(.58,.88,t)-.73*release,true)

func palm_frame(side: String,normal: Vector3,fingers_forward: Vector3) -> Basis:
	var x:=normal.normalized()*(1. if side=="l" else -1.)
	var y:=fingers_forward.slide(x).normalized()
	return Basis(x,y,x.cross(y)).orthonormalized()

func grip_at(point: Vector3,amount: float) -> void:
	handle_hand(point,FINGERS.field_cant(0.),Vector3(.71,-.57,-.33),FINGERS.FIELD_RADIUS,amount,1.)

func point_phalanx(joint_id: int,child: int,target: Vector3,weight: float) -> void:
	var pose:=rig.get_bone_global_pose(joint_id)
	var ray:=rig.get_bone_global_pose(child).origin-pose.origin
	var desired:=target-pose.origin
	if ray.length_squared()<.000001 or desired.length_squared()<.000001: return
	var arc:=Quaternion(ray.normalized(),desired.normalized())
	var rotation:=Quaternion.IDENTITY.slerp(arc,weight)*pose.basis.get_rotation_quaternion()
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(joint_id)).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(joint_id,(parent.inverse()*rotation).normalized())

func handle_hand(point: Vector3,cant: Basis,pole: Vector3,radius: float,weight: float,closure: float) -> void:
	var axes:=FINGERS.on_handle(cant)
	var mark:=FINGERS.marker(radius)
	hand("l",point+axes*(LEFT_CONTACT-mark),axes,pole,weight)
	fingers("l",.08)
	var wrist:=rig.get_bone_global_pose(rig.find_bone("hand_l"))
	for digit in ["index","middle","ring","pinky"]:
		var padding: float={"index":.0126,"middle":.0131,"ring":.0119,"pinky":.0098}[digit]
		for segment in [1,2,3]:
			var id:=rig.find_bone("%s_%02d_l"%[digit,segment])
			var child:=rig.find_bone(("%s_%02d_l"%[digit,segment+1]) if segment<3 else (digit+"_04_leaf_l"))
			var start:=wrist.affine_inverse()*joint(str(rig.get_bone_name(id)))
			var end:=wrist.affine_inverse()*joint(str(rig.get_bone_name(child)))
			var origin:=Vector2(mark.x,mark.y)
			var spoke:=Vector2(start.x,start.y)-origin
			var distance:=maxf(.001,spoke.length())
			var reach:=start.distance_to(end)
			var ring:=radius+padding
			var theta:=acos(clampf((distance*distance+ring*ring-reach*reach)/(2.*distance*ring),-1.,1.))
			var tip:=origin+spoke.normalized().rotated(-theta)*ring
			point_phalanx(id,child,wrist*Vector3(tip.x,tip.y,start.z),closure)
	# The thumb counterposes across the index side. Its last two segments meet the far side
	# of the handle at a higher level than the index, leaving that digit free to close.
	var targets: Array[Vector3]=[Vector3(mark.x+.002,.032,.045),Vector3(mark.x+radius+.013,.057,.043),Vector3(mark.x+radius+.013,.086,.030)]
	for i in 3:
		var from:=rig.find_bone("thumb_%02d_l"%(i+1))
		var to:=rig.find_bone("thumb_%02d_l"%(i+2) if i<2 else "thumb_04_leaf_l")
		point_phalanx(from,to,wrist*targets[i],closure)

func waiting_pose(t: float) -> void:
	var cycle:=t/4.4*TAU
	sample_rig(idle,fposmod(t/4.4,1.)*idle.length)
	translate_joint("pelvis",Vector3(.010*sin(cycle),-.064,.013))
	global_turn("spine_01",Vector3.RIGHT,.045)
	global_turn("spine_03",Vector3.UP,-.10+.024*sin(cycle))
	global_turn("neck_01",Vector3.UP,.076+.041*sin(cycle+.34))
	global_turn("Head",Vector3.RIGHT,-.044+.025*cos(cycle))
	for side in ["l","r"]:
		pin_sole(side,TURN.step_at(side,0.,0.))
	grip_at(Vector3(.275,.944+.009*cos(cycle),.161+.012*sin(cycle)),1.)
	fingers("r",.26)

func travel_pose(t: float,source_clip: Animation,running: bool) -> void:
	var loop:=fposmod(t,source_clip.length)
	sample_rig(source_clip,loop)
	var phi:=TAU*t/source_clip.length
	var tilt:=.078 if running else .048
	global_turn("spine_02",Vector3.RIGHT,tilt)
	global_turn("spine_03",Vector3.UP,-.09+.032*sin(phi))
	global_turn("neck_01",Vector3.RIGHT,-tilt*.70)
	global_turn("Head",Vector3.UP,.048)
	var left:=rig.get_bone_global_pose(rig.find_bone("hand_l"))*LEFT_CONTACT
	var carry:=Vector3(.29+.021*sin(phi),(.99 if running else .933)+.026*cos(2.*phi),.138+.088*sin(phi))
	grip_at(left.lerp(carry,.78 if running else .68),1.)
	# The loose hand counterbalances the carried bow. A bounded wrist arc survives acceleration
	# through the uneven distance-to-footfall map without whipping past the character's face.
	var arm:=Vector3(-.258-.023*cos(phi),(.994 if running else .917)+(.042 if running else .018)*cos(phi),.093-(.162 if running else .131)*sin(phi-.16))
	var wrist:=palm_frame("r",Vector3(.93,-.07,.23),Vector3(.11,-.84,.47))
	hand("r",arm,wrist,Vector3(-.48,-.42,-.68),1.)
	fingers("r",.36 if running else .23)

func listen_in_grove(t: float) -> void:
	var phase:=t/3.85*TAU
	waiting_pose(t*4.4/3.85)
	var heed:=.5-.5*cos(phase)
	global_turn("spine_03",Vector3.UP,.085*heed)
	global_turn("neck_01",Vector3.UP,.15*heed)
	global_turn("Head",Vector3.RIGHT,-.068*heed)
	global_turn("Head",Vector3.BACK,.072*heed)
	hand("r",Vector3(-.23,.948+.075*heed,.164+.081*heed),palm_frame("r",Vector3(.91,.04,.40),Vector3(-.20,-.88,.40)),Vector3(-.53,-.56,-.30),.85)
	fingers("r",.27-.08*heed)

func read_the_grove(t: float) -> void:
	var sink:=smoothstep(.03,.80,t)*(1.-smoothstep(1.16,1.86,t))
	var reach:=smoothstep(.26,.84,t)*(1.-smoothstep(1.16,1.70,t))
	var scan:=smoothstep(.82,1.16,t)
	sample_rig(idle,fposmod(.62+t*.55,idle.length))
	translate_joint("pelvis",Vector3(-.043*sink,-.064-.466*sink,.197*sink))
	global_turn("pelvis",Vector3.RIGHT,.282*sink)
	global_turn("spine_01",Vector3.RIGHT,.62*sink)
	global_turn("spine_02",Vector3.RIGHT,.53*sink)
	global_turn("spine_03",Vector3.BACK,.202*sink)
	global_turn("spine_03",Vector3.UP,-.15*sink)
	global_turn("neck_01",Vector3.RIGHT,-.25*sink)
	global_turn("Head",Vector3.UP,-.18*sink+.072*scan*sink)
	global_turn("Head",Vector3.RIGHT,.065*reach)
	for side in ["l","r"]:
		var step:=smoothstep(.03,.41,t)*(1.-smoothstep(1.51,1.85,t)) if side=="l" else smoothstep(.17,.62,t)*(1.-smoothstep(1.31,1.72,t))
		var end:=Vector3(.219,.008,.342) if side=="l" else Vector3(-.155,.012,-.494)
		var plant:=TURN.step_at(side,0.,0.).lerp(end,step)
		plant.y+=.035*sin(PI*step)
		pin_sole(side,plant,-.78*sink if side=="r" else .0)
	var grip:=Vector3(.275,.942,.161).lerp(Vector3(.363,.499,.223),sink)
	var cant:=FINGERS.field_cant(0.).slerp(Basis.from_euler(Vector3(1.29,-.14,-.15)),smoothstep(.03,.73,t)*(1.-smoothstep(1.08,1.85,t)))
	handle_hand(grip,cant,Vector3(.65,-.27,-.34),FINGERS.FIELD_RADIUS,1.,1.)
	var mark:=Vector3(-.192-.010*scan,.011,.381+.014*scan)
	var palm:=palm_frame("r",Vector3(.18,-.43,-.88),Vector3(-.19,-.87,.45))
	fingers("r",.41*reach)
	digit_closure("r","index",.04)
	hand("r",Vector3(-.222,.942,.159).lerp(mark+Vector3(.004,.105,-.053),reach),palm,Vector3(-.68,-.14,.23),1.)
	var correction_weight:=reach*smoothstep(.12,.74,reach)
	if correction_weight>.00001:
		var current:=rig.get_bone_global_pose(rig.find_bone("hand_r"))*RIGHT_CONTACT
		var error:=mark-joint("index_04_leaf_r")
		hand("r",current+error*correction_weight,palm,Vector3(-.68,-.14,.23),1.)

func pivot_pose(t: float,degrees: int,orientation: float) -> void:
	var p:=t/TURN.seconds(degrees)
	var angle:=deg_to_rad(degrees)*orientation
	var load:=sin(PI*smoothstep(.01,.95,p))
	var transfer:=sin(TAU*smoothstep(.01,.92,p))
	sample_rig(idle,.37+t*.51)
	translate_joint("pelvis",Vector3(.057*orientation*transfer,-.064-.061*load,.024*load))
	global_turn("spine_01",Vector3.RIGHT,.052+.080*load)
	global_turn("spine_02",Vector3.BACK,.10*transfer*orientation)
	global_turn("spine_03",Vector3.UP,orientation*.22*load-.075)
	global_turn("neck_01",Vector3.UP,.32*orientation*load)
	global_turn("Head",Vector3.UP,.25*orientation*load)
	for side in ["l","r"]:
		pin_sole(side,TURN.step_at(side,angle,p),.0,TURN.sole_yaw(side,angle,p))
	grip_at(Vector3(.28+.058*load,.944+.060*load,.158-.058*orientation*transfer),1.)
	fingers("r",.31)

func forest_anchor(t: float) -> void:
	forest_shot(FULL,t)

func forest_shot(t: float,held: float=0.) -> void:
	var place:=smoothstep(.035,.445,t)
	var raise:=smoothstep(.07,.83,t)
	var tension:=smoothstep(.72,FULL,t)
	var loose:=smoothstep(RELEASE,RELEASE+.104,t)
	var settle:=smoothstep(1.99,2.63,t)
	var close:=1.-settle
	var push:=sin(PI*smoothstep(.08,.69,t))
	var slip:=sin(PI*smoothstep(RELEASE,2.10,t))
	var breathing:=sin(TAU*held/3.8)
	var clock:=lerpf(.37+t,.37+FULL,tension*close)
	sample_rig(idle,fposmod(clock,idle.length))
	var weight:=Vector3(.043*place-.022*settle,-.064-.046*push-.021*tension+.012*settle,.049*place-.025*settle)
	translate_joint("pelvis",weight)
	var open:=raise*(1.-.59*settle)
	global_turn("pelvis",Vector3.UP,-.23*open)
	global_turn("spine_01",Vector3.UP,-.23*open)
	global_turn("spine_02",Vector3.UP,-.25*open-.071*tension*close)
	global_turn("spine_03",Vector3.UP,-.20*open-.092*tension*close-.044*slip)
	global_turn("spine_01",Vector3.RIGHT,.057+.048*push)
	global_turn("spine_03",Vector3.RIGHT,-.039*tension+.009*breathing)
	global_turn("neck_01",Vector3.UP,.45*open+.052*tension*close)
	global_turn("Head",Vector3.UP,.39*open+.062*tension*close)
	global_turn("Head",Vector3.RIGHT,-.064*tension*close+.067*settle)
	global_turn("clavicle_l",Vector3.UP,-.16*tension*close)
	global_turn("clavicle_r",Vector3.UP,-.20*tension*close-.062*slip)
	pin_sole("r",TURN.step_at("r",0.,0.))
	var sole_mark: Vector3=TURN.step_at("l",0.,0.)+Vector3(.046*place,.040*sin(PI*place),.120*place)
	pin_sole("l",sole_mark,.11*sin(TAU*place))
	var rest:=Vector3(.27,.94,.164)
	var lifted:=Vector3(.144,1.20,.32)
	var reach:=lifted.lerp(Vector3(.081,1.426,.592),tension)
	var bow_hand:=rest.lerp(reach,raise).lerp(Vector3(.205,1.015,.263),settle)
	bow_hand+=Vector3(.016,-.021,.025)*slip+Vector3(0.,.0033,.0027)*breathing
	var guide:=smoothstep(.05,.72,t)*(1.-smoothstep(RELEASE+.17,2.63,t))
	handle_hand(bow_hand,FINGERS.field_cant(guide),Vector3(.80,-.38,-.26),FINGERS.FIELD_RADIUS,1.,1.)
	var offered:=lifted+Vector3(-.030,-.017,-.175)
	var seated:=offered.lerp(Vector3(-.105,1.492,.077),tension)
	var torso_joint:=rig.find_bone("spine_03")
	var rack:=rig.get_bone_global_pose(torso_joint)*rig.get_bone_global_rest(torso_joint).affine_inverse()*Vector3(-.309,1.705,-.164)
	var retrieve:=smoothstep(.035,.32,t)
	var pass_face:=smoothstep(.34,.57,t)
	var seat:=smoothstep(.53,.79,t)
	# Draw the fingers around the shoulder before reaching back for the nock.
	var outside:=Vector3(-.20,.028,.19)*sin(PI*retrieve)
	var lifted_hand:=Vector3(-.244,.942,.159).lerp(rack,retrieve)+outside
	var free:=lifted_hand.lerp(Vector3(-.291,1.601,.228),pass_face).lerp(seated,seat)
	free+=Vector3(-.042,.012,-.089)*loose+Vector3(.0,.002,.0018)*breathing
	free=free.lerp(Vector3(-.14,1.17,.250),settle)
	var reach_basis:=Basis.from_euler(Vector3(.22,-.67,.64))
	var hold_basis:=Basis.from_euler(Vector3(1.36,-.52,.38))
	var wrist:=palm_frame("r",Vector3(.96,-.02,.26),Vector3(-.033,-.87,.49)).slerp(reach_basis,retrieve).slerp(hold_basis,seat)
	hand("r",free,wrist,Vector3(-.78,.05,-.59).lerp(Vector3(-.87,.20,-.69),tension),1.)
	fingers("r",.25+.53*retrieve-.65*loose+.16*settle,true)

func attend_jatayu(t: float) -> void:
	var listen:=smoothstep(.13,1.54,t)*(1.-.44*smoothstep(3.59,4.58,t))
	var lower:=smoothstep(4.56,6.43,t)
	sample_rig(idle,fposmod(.36+t*.49,idle.length))
	translate_joint("pelvis",Vector3(-.031,-.478-.032*listen,.094))
	global_turn("pelvis",Vector3.RIGHT,.14)
	global_turn("spine_01",Vector3.RIGHT,.26+.14*listen)
	global_turn("spine_02",Vector3.RIGHT,.24+.068*listen)
	global_turn("spine_03",Vector3.UP,-.15)
	global_turn("neck_01",Vector3.RIGHT,.17+.047*lower)
	global_turn("Head",Vector3.UP,-.15-.24*smoothstep(3.44,4.52,t)*(1.-lower))
	global_turn("Head",Vector3.RIGHT,.094+.13*lower)
	pin_sole("l",Vector3(.20,.009,.315))
	pin_sole("r",Vector3(-.165,.010,-.359),-.91)
	hand("l",Vector3(.178,.452,.304),palm_frame("l",Vector3.DOWN,Vector3(.16,0.,.98)),Vector3(.62,-.20,.18),1.)
	var reach:=smoothstep(.05,1.62,t)
	var palm:=Vector3(-.18,.45,.31).lerp(Vector3(-.013,.35+.003*sin(t*2.2),.495),reach)
	hand("r",palm,palm_frame("r",Vector3.DOWN,Vector3(-.25,-.05,.96)),Vector3(-.74,-.39,-.12),1.)
	fingers("l",.24)
	fingers("r",.15+.055*reach)

func paired_pose(t: float,identity: String,wedding: bool) -> void:
	var mark:=PAIR.mark(identity,wedding)
	var facing:=mark.basis.orthonormalized()
	var left:=identity!="rama"
	var tender:=smoothstep(.14,1.17,t)*(1.-.74*smoothstep(2.98,4.51,t))
	var lean:=smoothstep(.30,1.54,t)*(1.-.49*smoothstep(3.28,4.92,t))
	sample_rig(idle,fposmod((.72 if left else 1.93)+t*(.64 if wedding else .55),idle.length))
	translate_joint("pelvis",Vector3((.012 if left else -.009)*lean,-.056-.026*lean,.030*lean))
	global_turn("spine_01",Vector3.RIGHT,(.081 if left else .113)*lean)
	global_turn("spine_03",Vector3.UP,(-.125 if left else .14)*lean)
	global_turn("neck_01",Vector3.RIGHT,.115*tender)
	global_turn("Head",Vector3.RIGHT,(.17 if left else .20)*tender-.038*smoothstep(3.,4.29,t))
	global_turn("Head",Vector3.UP,(.20 if left else -.22)*smoothstep(2.57,3.80,t))
	pin_sole("l",Vector3(.164,.008,.133))
	pin_sole("r",Vector3(-.166,.008,-.091))
	if wedding:
		var join:=smoothstep(.26,1.51,t) if left else smoothstep(.08,.93,t)
		var end:=PAIR.vow(t)+(Vector3(-.004,.031,.0) if left else Vector3(.004,-.032,.006))
		var local:=mark.affine_inverse()*end
		var axis:=Vector3(.884,.026,.467).normalized() if left else Vector3(-.953,.014,-.303).normalized()
		var palm_up:=Vector3.DOWN if left else Vector3.UP
		var palm_basis:=palm_frame("r",palm_up,axis)
		hand("r",local,facing.inverse()*palm_basis,Vector3(-.20,-.97,-.12),join)
		hand("l",Vector3(.111,1.28,.215),palm_frame("l",Vector3.FORWARD,Vector3(-.76,.54,.09)),Vector3(.40,-.89,-.09),.82+.16*tender)
		fingers("r",.046+.047*smoothstep(1.49,1.94,t),false)
		digit_closure("r","thumb",.06)
		fingers("l",.28)
	elif left:
		for side in ["l","r"]:
			var positive: bool=side=="l"
			var palm:=Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT) if positive else Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT)
			hand(side,PAIR.offering(t,side),palm,Vector3(.60 if positive else -.60,-.46,.09),1.)
			fingers(side,.135)
	else:
		var touch:=smoothstep(.97,2.24,t)*(1.-smoothstep(3.47,4.91,t))
		var target:=mark.affine_inverse()*(PAIR.teak(t)+Vector3.UP*.059*(1.-touch))
		var wrist:=palm_frame("r",Vector3.DOWN,Vector3(-.13,0,.99))
		# Solve for the fingertip itself. Its offset changes as the wrist and other fingers settle.
		fingers("r",.12)
		hand("r",target+Vector3.UP*.09,wrist,Vector3(-.25,-.89,.08),touch)
		if touch>.001:
			var placed:=rig.get_bone_global_pose(rig.find_bone("hand_r"))
			var palm:=placed*RIGHT_CONTACT
			var correction:=target-joint("index_04_leaf_r")
			hand("r",palm+correction*touch,placed.basis,Vector3(-.25,-.89,.08),1.)
		hand("l",Vector3(.14,1.25,.229),palm_frame("l",Vector3.FORWARD,Vector3(-.85,.32,.1)),Vector3(.38,-.88,-.08),.87*lean)
		fingers("l",.26)

# Directed dialogue has a fixed floor and a changing centre of gravity. Hands travel in
# arcs through a wrist mark in metres. Finger closures are posed from the same cast hand.
func court_stance(t: float,shift: Vector3,turn: float,lean: float,phase: float=0.) -> void:
	sample_rig(idle,fposmod(.26+phase+t*.52,idle.length))
	translate_joint("pelvis",Vector3(0.,-.066,0.)+shift)
	global_turn("pelvis",Vector3.UP,turn*.25)
	global_turn("spine_01",Vector3.RIGHT,lean*.51)
	global_turn("spine_02",Vector3.RIGHT,lean*.49)
	global_turn("spine_02",Vector3.UP,turn*.38)
	global_turn("spine_03",Vector3.UP,turn*.37)
	pin_sole("l",Vector3(.158,.008,.145))
	pin_sole("r",Vector3(-.161,.008,-.106))

func digit_closure(side: String,digit: String,amount: float) -> void:
	for segment in ["01","02","03"]:
		var id:=rig.find_bone(digit+"_"+segment+"_"+side)
		if id<0: continue
		var neutral:=rig.get_bone_rest(id).basis.get_rotation_quaternion()
		rig.set_bone_pose_rotation(id,neutral.slerp(closed.rotation_track_interpolate(id*2,.28),amount))

func king_of_videha(t: float) -> void:
	var begin:=smoothstep(.22,1.40,t)
	var carry:=begin*(1.-smoothstep(3.89,5.70,t))
	var regard:=smoothstep(3.48,5.04,t)
	court_stance(t,Vector3(.037*carry,-.014*carry,.025*carry),.27*carry,.063*carry,.9)
	global_turn("neck_01",Vector3.UP,.22*carry-.18*regard)
	global_turn("Head",Vector3.RIGHT,.064*carry-.046*regard)
	var palm:=Vector3(.21,.92,.17).lerp(Vector3(.397,1.20,.385),carry)+Vector3.UP*.071*sin(PI*carry)
	hand("l",palm,palm_frame("l",Vector3(-.19,.90,-.25),Vector3(.25,.16,.94)),Vector3(.73,-.50,-.14),1.)
	hand("r",Vector3(-.124,1.00,.222),palm_frame("r",Vector3(.16,.87,.24),Vector3(.89,-.15,.31)),Vector3(-.53,-.63,.07),.94)
	fingers("l",.30-.14*carry)
	fingers("r",.30)

func court_report(t: float) -> void:
	var start:=smoothstep(0.,.21,t)
	var recoil:=start*(1.-smoothstep(.28,1.31,t))
	var recover:=smoothstep(.69,2.37,t)
	var gaze:=smoothstep(1.34,2.95,t)
	court_stance(t,Vector3(-.023*recoil,-.074*recoil,-.075*recoil),-.18*recoil+.12*gaze,-.102*recoil+.036*recover,1.7)
	global_turn("neck_01",Vector3.RIGHT,.15*recoil)
	global_turn("Head",Vector3.UP,-.27*recoil+.33*gaze)
	global_turn("clavicle_r",Vector3.BACK,-.084*recoil)
	global_turn("clavicle_l",Vector3.BACK,.10*recoil)
	var linger:=start*(1.-smoothstep(.46,2.67,t))
	hand("r",Vector3(-.20,.948,.19).lerp(Vector3(-.286,1.32,.305),linger),palm_frame("r",Vector3(.11,.16,.98),Vector3(-.17,.98,-.14)),Vector3(-.71,-.54,-.17),1.)
	hand("l",Vector3(.205,.931,.11).lerp(Vector3(.33,1.24,.24),recoil),palm_frame("l",Vector3(-.17,.36,.91),Vector3(.46,.85,-.23)),Vector3(.79,-.39,-.06),1.)
	fingers("l",.29-.20*recoil)
	fingers("r",.30-.20*linger)

func two_wishes(t: float) -> void:
	var lift:=smoothstep(.17,1.15,t)*(1.-smoothstep(4.52,6.12,t))
	var first:=smoothstep(.60,1.14,t)
	var second:=smoothstep(1.82,2.43,t)
	var beat:=second*(1.-smoothstep(2.45,3.25,t))
	court_stance(t,Vector3(-.024*lift,-.015*beat,.033*second),-.17*lift,.058*beat,1.3)
	global_turn("Head",Vector3.RIGHT,.075*beat-.034*first)
	global_turn("neck_01",Vector3.UP,-.056*first)
	var up:=Vector3(-.225,.94,.175).lerp(Vector3(-.229,1.385,.274),lift)+Vector3(-.015,.018,.040)*beat
	hand("r",up,palm_frame("r",Vector3(.34,.065,.938),Vector3(-.21,.973,-.043)),Vector3(-.55,-.85,-.10),1.)
	hand("l",Vector3(.142,1.056,.225),palm_frame("l",Vector3(-.37,.39,-.84),Vector3(-.79,.26,.41)),Vector3(.52,-.77,-.19),.92)
	fingers("r",.32+.60*lift)
	digit_closure("r","index",lerpf(.34,.04,first*lift))
	digit_closure("r","middle",lerpf(.32+.62*lift,.07,second*lift))
	fingers("l",.31)

func ask_for_his_son(t: float) -> void:
	var rise:=smoothstep(.08,1.28,t)
	var stop:=smoothstep(1.68,3.34,t)
	var weight:=smoothstep(2.04,4.53,t)
	court_stance(t,Vector3(.029*rise-.056*weight,-.041*rise-.052*weight,.065*rise-.043*weight),.205*rise-.105*weight,.15*rise+.036*weight,.21)
	global_turn("Head",Vector3.RIGHT,-.083*rise+.238*weight)
	global_turn("neck_01",Vector3.UP,.12*rise-.13*weight)
	var reach:=Vector3(.19,1.01,.185).lerp(Vector3(.10,1.34,.516),rise).lerp(Vector3(.082,1.26,.249),stop)
	hand("l",reach,palm_frame("l",Vector3(-.85,.44,.26),Vector3(.29,.08,.95)),Vector3(.56,-.55,-.28),1.)
	hand("r",Vector3(-.20,1.02,.18).lerp(Vector3(-.094,1.12,.236),weight),palm_frame("r",Vector3(.14,.50,-.86),Vector3(.84,.38,.25)),Vector3(-.53,-.58,-.20),.91)
	fingers("l",.32-.20*rise+.37*stop)
	fingers("r",.34+.19*weight)

func accept_exile(t: float) -> void:
	var hear:=smoothstep(.15,1.06,t)
	var bow:=hear*(1.-smoothstep(2.79,4.12,t))
	var depart:=smoothstep(3.16,5.05,t)
	court_stance(t,Vector3(.025*hear-.065*depart,-.033*bow,.041*bow+.023*depart),.31*depart,.19*bow,.38)
	global_turn("neck_01",Vector3.RIGHT,.120*bow)
	global_turn("Head",Vector3.RIGHT,.122*bow-.039*depart)
	global_turn("Head",Vector3.UP,.15*depart)
	hand("r",Vector3(-.206,.908,.16).lerp(Vector3(-.008,1.312,.199),bow),palm_frame("r",Vector3(.30,.065,-.95),Vector3(.79,.55,.26)),Vector3(-.53,-.78,.03),1.)
	hand("l",Vector3(.191,.908,.173),palm_frame("l",Vector3(-.89,.12,-.36),Vector3(.10,-.93,.31)),Vector3(.56,-.66,-.18),.88)
	fingers("r",.28-.11*bow)
	fingers("l",.30)

func reveal_the_king(t: float) -> void:
	var offer:=smoothstep(.08,1.34,t)*(1.-smoothstep(3.73,5.11,t))
	var declare:=smoothstep(.47,2.13,t)
	court_stance(t,Vector3(.050*offer,-.022*offer,.033*offer),.27*offer,-.067*declare,.95)
	global_turn("Head",Vector3.RIGHT,-.081*declare+.052*offer)
	global_turn("neck_01",Vector3.UP,-.081*declare)
	var mark:=Vector3(.19,.982,.20).lerp(Vector3(.348,1.365,.35),offer)
	hand("l",mark,palm_frame("l",Vector3(-.22,.92,.32),Vector3(.38,-.15,.92)),Vector3(.81,-.38,-.21),1.)
	hand("r",Vector3(-.108,1.083,.225),palm_frame("r",Vector3(.35,.38,-.85),Vector3(.84,-.39,.35)),Vector3(-.68,-.37,-.17),.96)
	fingers("l",.35-.20*offer)
	fingers("r",.52)

func at_the_doorway(t: float) -> void:
	var brace:=smoothstep(.17,1.13,t)
	var refuse:=smoothstep(1.65,2.61,t)*(1.-.58*smoothstep(3.70,4.99,t))
	court_stance(t,Vector3(-.044*brace,-.041*brace,-.033*brace),-.20*refuse,.047*brace,.48)
	global_turn("neck_01",Vector3.UP,.22*refuse)
	global_turn("Head",Vector3.RIGHT,-.093*brace)
	var hand_up:=Vector3(-.15,1.14,.202).lerp(Vector3(-.227,1.33,.392),refuse)
	hand("r",hand_up,palm_frame("r",Vector3(.11,.14,.985),Vector3(-.16,.98,-.13)),Vector3(-.56,-.82,-.10),1.)
	hand("l",Vector3(.139,1.06,.217),palm_frame("l",Vector3(-.23,.36,-.90),Vector3(-.86,-.38,.11)),Vector3(.50,-.72,-.19),.91)
	fingers("r",.25-.18*refuse)
	fingers("l",.33+.08*brace)

func call_to_the_wings(t: float) -> void:
	var spot:=smoothstep(.0,.76,t)
	var call_out:=smoothstep(.26,1.57,t)*(1.-.55*smoothstep(3.09,4.94,t))
	court_stance(t,Vector3(.061*call_out,-.056*spot,.063*call_out),.35*call_out,.13*call_out)
	global_turn("neck_01",Vector3.RIGHT,-.13*spot)
	global_turn("Head",Vector3.RIGHT,-.162*spot)
	global_turn("Head",Vector3.UP,.16*spot)
	hand("l",Vector3(.17,1.01,.16).lerp(Vector3(.40,1.66,.39),call_out),palm_frame("l",Vector3(-.25,.82,.51),Vector3(.42,-.26,.87)),Vector3(.86,.03,-.27),1.)
	hand("r",Vector3(-.202,.94,.186),palm_frame("r",Vector3(.96,.07,.27),Vector3(-.07,-.82,.57)),Vector3(-.73,-.35,-.18),1.)
	fingers("l",.27-.18*call_out)
	fingers("r",.53)

func airborne_pose(t: float,sita: bool,impact: bool) -> void:
	# The canopy rips at 1.84 s. Her gaze gets there first. He reacts only when
	# the frame moves under him, then catches his weight over his outside foot.
	var notice:=smoothstep(.40,1.55,t)
	var struck:=smoothstep(1.84,2.06,t) if impact else 0.
	var lurch:=struck*(1.-smoothstep(2.12,2.73,t))
	var recover:=smoothstep(2.19,3.66,t) if impact else 0.
	var side:=1. if sita else -1.
	var balance:=sin(t*1.71+.24)*.015
	var shift:=Vector3(side*(.022+.015*notice-.091*lurch+.031*recover)+balance,-.032-.075*struck-.079*lurch,.024*notice-.089*lurch)
	court_stance(t,shift,side*(.14*notice+.28*lurch),.034+.12*struck+.16*lurch,.64 if sita else .20)
	global_turn("spine_02",Vector3.BACK,side*(-.17*lurch+.075*recover)-balance*1.3)
	global_turn("neck_01",Vector3.UP,.16*notice-side*.12*lurch)
	global_turn("Head",Vector3.RIGHT,-.19*notice+.39*struck+.08*lurch)
	if sita:
		var axes:=CHARIOT.passenger_mark("sita").basis.orthonormalized().inverse()*Basis(Vector3.RIGHT,-PI*.5)
		handle_hand(CHARIOT.rail_grip("sita"),axes,Vector3(.72,-.52,-.34),.024/.934,1.,1.)
		var shield:=Vector3(-.155,1.17,.22).lerp(Vector3(-.27,1.64,.36),notice*(.46 if not impact else .64)).lerp(Vector3(-.24,1.68,.28),lurch)
		hand("r",shield,palm_frame("r",Vector3(-.27,.24,.96),Vector3(-.45,.86,-.17)),Vector3(-.65,-.63,-.08),1.)
		fingers("r",.23-.09*notice+.16*lurch)
	else:
		var grip:=CHARIOT.rail_grip("ravana")
		var axes:=palm_frame("r",Vector3(.61,-.77,-.14),Vector3(-.60,-.59,.31))
		hand("r",grip+Vector3(.014,.018,.002),axes,Vector3(-.73,-.50,-.24),1.)
		fingers("r",.69+.18*struck)
		var arm:=Vector3(.173,1.058,.205).lerp(Vector3(.341,1.276,.37),notice).lerp(Vector3(.61,1.25,.18),lurch)
		hand("l",arm,palm_frame("l",Vector3(-.14,-.62,.76),Vector3(.74,.45,.48)),Vector3(.75,-.38,-.33),1.)
		fingers("l",.36-.22*lurch)

func sample_road_gait(cycle: float) -> void:
	var sample_index:=cycle*(road_phase.size()-1)
	var j:=mini(road_phase.size()-2,floori(sample_index))
	var at:=lerpf(float(road_phase[j]),float(road_phase[j+1]),sample_index-j)
	sample_rig(road_walk,at*road_walk.length)

func roll_road_foot(side: String,cycle: float) -> float:
	var strike:=0. if side=="l" else .49267
	var phase:=fposmod(cycle-strike+.12,1.)-.12
	var contact:=smoothstep(-.087,.026,phase)*(1.-smoothstep(.566,.685,phase))
	if contact<=.0001: return 0.
	var ankle:=rig.find_bone("foot_"+side)
	var ball:=rig.find_bone("ball_"+side)
	var base:=rig.get_bone_global_pose(ankle).basis.orthonormalized()
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(ankle)).basis.orthonormalized()
	rig.set_bone_pose_rotation(ankle,(parent.transposed()*feet_rest[side]).get_rotation_quaternion())
	rig.set_bone_pose_rotation(ball,feet_rest["toe_"+side])
	var line: Vector3=sole(side,false)-sole(side,true)
	var horizontal:=line.slide(Vector3.UP)
	var pitch:=.255*(1.-smoothstep(.0,.115,phase))-.64*smoothstep(.327,.594,phase)
	global_turn("foot_"+side,Vector3.UP.cross(horizontal.normalized()),atan2(line.y,horizontal.length())-pitch)
	var rolled:=rig.get_bone_global_pose(ankle).basis.orthonormalized()
	rig.set_bone_pose_rotation(ankle,(parent.transposed()*base.slerp(rolled,contact)).get_rotation_quaternion())
	var roll:=smoothstep(.105,.295,phase)
	var landed: Vector3=sole(side,true).lerp(sole(side,false),roll)
	var anchor: Vector3=road_anchors[side][0].lerp(road_anchors[side][1],roll)
	anchor.z+=(.25-phase)*ROAD.CYCLE_METRES
	anchor.y=.004
	var desired:=joint("foot_"+side)+(anchor-landed)*contact
	solver.solve(rig,rig.find_bone("thigh_"+side),rig.find_bone("calf_"+side),ankle,desired,1.,Vector3(.23 if side=="l" else -.23,-.16,.97))
	return maxf(0.,minf(sole(side,true).y,sole(side,false).y)-.004)*contact

func road_pose(t: float,id: String,line: int) -> void:
	var cycle:=ROAD.phase(t,id)
	sample_road_gait(cycle)
	translate_joint("pelvis",Vector3(0.,-.019,0.))
	var left_clearance:=roll_road_foot("l",cycle)
	var right_clearance:=roll_road_foot("r",cycle)
	var settle:=maxf(left_clearance,right_clearance)
	if settle>.001:
		translate_joint("pelvis",Vector3.DOWN*minf(.087,settle*1.12))
		roll_road_foot("l",cycle)
		roll_road_foot("r",cycle)
	var elder:=id=="vishvamitra"
	var chest:=.055 if elder else .02
	var breath:=sin(cycle*TAU)
	var speak:=smoothstep(.22,1.11,t)*(1.-smoothstep(3.27,4.84,t)) if line>=0 else 0.
	var look:=smoothstep(.19,1.02,t)*(1.-smoothstep(2.71,4.08,t)) if line>=0 else 0.
	global_turn("spine_01",Vector3.RIGHT,chest)
	global_turn("spine_03",Vector3.UP,(-.135 if line==1 else .10)*speak)
	global_turn("neck_01",Vector3.UP,(-.14 if id=="rama" else .16)*look)
	global_turn("Head",Vector3.RIGHT,-.020-.048*speak+.013*breath)
	if elder:
		var cane:=ROAD.staff(t)
		handle_hand(cane*Vector3(0.,ROAD.STAFF_GRIP,0.),cane.basis,Vector3(.62,-.59,-.23),.0205,1.,1.)
	else:
		fingers("l",.27 if id=="rama" else .33)
	var palm:=rig.get_bone_global_pose(rig.find_bone("hand_r"))*RIGHT_CONTACT
	var rest:=Vector3(-.24,1.01,.121-.105*breath)
	palm=palm.lerp(rest,.62)
	var goal:=Vector3(-.237,1.22,.322)
	var facing:=Vector3(.28,.82,.42)
	if line==1:
		var point:=smoothstep(1.48,2.41,t)*(1.-smoothstep(4.19,5.49,t))
		goal=goal.lerp(Vector3(-.424,1.51,.455),point)
		facing=Vector3(.14,.68,.73).lerp(Vector3(.14,-.71,.62),point)
		speak=maxf(speak,point)
	elif line==3:
		goal=Vector3(-.093,1.30,.223)
		facing=Vector3(.13,.28,-.91)
	elif line==0: goal=Vector3(-.342,1.195,.314)
	var mark:=palm.lerp(goal,speak)
	var loose:=palm_frame("r",Vector3(.94,.0,.26),Vector3(-.06,-.88,.47))
	var directed:=palm_frame("r",facing,Vector3(-.67,.19,.74))
	hand("r",mark,loose.slerp(directed,speak),Vector3(-.55,-.71,-.23),1.)
	fingers("r",.33-.15*speak)
	if line==1:
		var indicate:=smoothstep(1.62,2.24,t)*(1.-smoothstep(4.26,5.43,t))
		for digit in ["middle","ring","pinky"]: digit_closure("r",digit,.31+.52*indicate)
		digit_closure("r","index",.28-.25*indicate)

func install_regent(t: float) -> void:
	var gather:=smoothstep(.26,2.27,t)
	var press:=gather*(1.-smoothstep(3.0,4.87,t))
	var step:=smoothstep(.21,.85,t)
	var rise:=smoothstep(3.02,4.85,t)
	court_stance(t,Vector3(.018*press,-.298*press,.116*press+.03*step),-.056*press,.65*press,.55)
	global_turn("pelvis",Vector3.RIGHT,.135*press)
	global_turn("Head",Vector3.RIGHT,.24*press+.072*rise)
	global_turn("neck_01",Vector3.RIGHT,.117*press)
	pin_sole("l",Vector3(.164,.008+.036*sin(PI*step),.096+.145*step))
	pin_sole("r",Vector3(-.16,.008,-.174))
	for side in ["l","r"]:
		var left: bool=side=="l"
		var sign_s:=1. if left else -1.
		var palm:=Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT) if left else Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT)
		var relax:=palm_frame(side,Vector3(-sign_s*.88,.13,-.35),Vector3(sign_s*.18,-.79,.56))
		hand(side,VOW.support(t,left),palm.slerp(relax,rise),Vector3(sign_s*.63,-.61,-.21),1.)
		fingers(side,.12+.18*rise)

func bharata_waits(t: float) -> void:
	var breathe:=.5-.5*cos(t*1.52)
	var touch:=smoothstep(.23,1.40,t)
	var head_bow:=smoothstep(.92,2.61,t)*(1.-.51*smoothstep(3.23,5.43,t))
	court_stance(t,Vector3(.014-.026*touch,-.037-.023*head_bow,.034*head_bow),-.062*touch,.103*head_bow,.46)
	global_turn("neck_01",Vector3.RIGHT,.20*head_bow)
	global_turn("Head",Vector3.RIGHT,.19*head_bow)
	for side in ["l","r"]:
		var sign_s:=1. if side=="l" else -1.
		var low:=Vector3(sign_s*.21,.99,.19)
		var meet:=Vector3(sign_s*.025,1.286+.0032*breathe,.236)
		var palm:=palm_frame(side,Vector3(-sign_s,.03,-.04),Vector3(-sign_s*.075,.94,.34))
		hand(side,low.lerp(meet,touch),palm,Vector3(sign_s*.72,-.55,-.13),1.)
		fingers(side,.18-.10*touch)

func seat_reading_finger(t: float) -> void:
	# The cast's measured forearm is fitted after posing the source rig. Solve the
	# final centimetres against the visible fingertip with those fitted limb lengths.
	var touch:=smoothstep(.63,.845,t)*(1.-smoothstep(1.16,1.40,t))
	if touch<=.001: return
	var slide:=smoothstep(.82,1.16,t)
	var goal:=Vector3(-.192-.010*slide,.011,.381+.014*slide)
	var hand_id:=rig.find_bone("hand_r")
	var forearm:=rig.find_bone("lowerarm_r")
	var wrist:=rig.get_bone_global_pose(hand_id)
	wrist.origin+=(goal-joint("index_04_leaf_r"))*touch
	fit_elbow(rig.find_bone("upperarm_r"),forearm,hand_id,wrist,-1.,"ReadTheGrove")
	rig.set_bone_pose_rotation(hand_id,(rig.get_bone_global_pose(forearm).basis.inverse()*wrist.basis).orthonormalized().get_rotation_quaternion())
