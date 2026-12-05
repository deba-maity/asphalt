extends "res://../tools/bake_chapter_performance.gd"

const DEST:="res://../ramayana/mithila/space/mithila-performance.res"
const REST_LENGTH:=5.2
const AFTER:=preload("res://../ramayana/mithila/space/aftershock.gd")

func bake() -> void:
	var body: Node3D=load("res://assets/performance/rayan.glb").instantiate()
	root.add_child(body)
	rig=body.find_children("*","Skeleton3D",true,false)[0]
	source=load("res://assets/performance/shore_motion.res")
	idle=source.get_animation("Idle")
	closed=source.get_animation("Sword_Idle")
	sample_rig(idle,0.)
	for side in ["l","r"]:
		feet_rest[side]=rig.get_bone_global_pose(rig.find_bone("foot_"+side)).basis.orthonormalized()
		feet_rest["toe_"+side]=rig.get_bone_pose_rotation(rig.find_bone("ball_"+side))
	var bank:=AnimationLibrary.new()
	var old: AnimationLibrary=load("res://../ramayana/actors/chapter_motion.res")
	for id in old.get_animation_list():
		if id in ["GiveHand","TakeHand","KeepTheBow","HearTheReport"]:
			bank.add_animation(id,old.get_animation(id))
	road_walk=source.get_animation("Walk_Fwd")
	var footprints: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://../ramayana/sets/footfalls.json"))
	road_phase=footprints.Walk.phase
	for i in 2:
		var side: String=["l","r"][i]
		sample_road_gait(fposmod(.49267*i+.25,1.))
		road_anchors[side]=[sole(side,true),sole(side,false)]
	for id: String in ["rama","lakshmana","vishvamitra"]:
		add_take(bank,"Pace"+id.capitalize(),ROAD.CYCLE,procession.bind(id),true)
	for line in 4:
		var lead: String=["lakshmana","vishvamitra","rama","vishvamitra"][line]
		var name_:="RoadGesture"+str(line)
		add_take(bank,name_,ROAD.BEATS[line]+.3,road_pose.bind(lead,line))
		var clip:=bank.get_animation(name_)
		# The player controls stride length, timing and direction while these upper-body gestures play.
		for i in range(clip.get_track_count()-1,-1,-1):
			var joint:=str(clip.track_get_path(i).get_concatenated_subnames())
			var arm:=joint.get_slice("_",0) in ["upperarm","lowerarm","hand","thumb","index","middle","ring","pinky"]
			if clip.track_get_type(i)!=Animation.TYPE_ROTATION_3D or not arm or not joint.ends_with("_r") or "leaf" in joint:
				clip.remove_track(i)
	for degrees: int in TURN.ANGLES:
		for dir: float in [-1.,1.]:
			var step:=TURN.take(degrees,dir).get_file()
			add_take(bank,step,TURN.seconds(degrees),arriving_turn.bind(degrees,dir))
			add_take(bank,"Staff"+step,TURN.seconds(degrees),staff_turn.bind(degrees,dir))
	for id in ["rama","sita","janaka","vishvamitra","lakshmana"]:
		add_take(bank,"Rest"+id.capitalize(),REST_LENGTH,resting.bind(id),true)
	add_take(bank,"CeremonialLift",CEREMONY.END,ceremonial_draw)
	add_take(bank,"ReturnTheBow",3.48,replace_the_half)
	add_take(bank,"SitaInCourt",5.6,sita_speaks)
	for id: String in ["sita","janaka"]:
		add_take(bank,"Witness"+id.capitalize(),6.8,witness.bind(id))
	add_take(bank,"Welcome",5.2,greeting)
	add_take(bank,"Answer",4.7,answer)
	add_take(bank,"Jog",.86,jogging,true)
	compact(bank)
	var error:=ResourceSaver.save(bank,DEST,ResourceSaver.FLAG_COMPRESS)
	print("MITHILA_PERFORMANCES ",bank.get_animation_list()," ",error_string(error))
	body.free()
	quit(0 if error==OK else 1)

func relaxed_hand(side: String,mark: Vector3,forward: Vector3,curl: float) -> void:
	var sx:=1. if side=="l" else -1.
	var axes:=palm_frame(side,Vector3(-sx*.96,.035,.19),forward.normalized())
	hand(side,mark,axes,Vector3(sx*.36,-.34,-.76),1.)
	fingers(side,curl)
	digit_closure(side,"thumb",curl*.55)

func resting(t: float,id: String) -> void:
	var phase:=TAU*t/REST_LENGTH
	var breathe:=sin(phase)
	var settle:=cos(phase)
	var woman:=id=="sita"
	var elder:=id=="vishvamitra"
	var side:=1. if id in ["rama","janaka","vishvamitra"] else -1.
	court_stance(t,Vector3(.016*side+.008*breathe,.035+.002*settle,.004*breathe),side*.032,.009+.009*breathe,.3)
	pin_sole("l",Vector3(.120 if woman else .151,.004,.088))
	pin_sole("r",Vector3(-.129 if woman else -.153,.004,-.050))
	global_turn("spine_03",Vector3.BACK,-side*.024+.009*breathe)
	global_turn("neck_01",Vector3.UP,.045*sin(phase+.34))
	global_turn("Head",Vector3.RIGHT,.022+.013*breathe)
	var hang:=Vector3(.038,-.974,.188)
	relaxed_hand("l",Vector3(.269,.895+.012*breathe,.063+.011*settle),hang,.28)
	relaxed_hand("r",Vector3(-.266,.914-.009*breathe,.086+.017*settle),Vector3(-.04,-.945,.25),.30)
	if woman:
		hand("r",Vector3(-.064,1.034+.006*breathe,.188),palm_frame("r",Vector3(.035,.56,-.82),Vector3(.94,-.22,-.11)),Vector3(-.46,-.64,-.45),1.)
		hand("l",Vector3(.025,1.016+.006*breathe,.211),palm_frame("l",Vector3(0.,-.62,-.78),Vector3(-.94,-.24,.06)),Vector3(.42,-.68,-.41),1.)
		fingers("r",.21);fingers("l",.27)
	elif elder:
		var axes:=Basis.from_euler(Vector3(-.035,0.,.055))
		var toe:=Vector3(.35,-.009,.14)
		handle_hand(toe+axes*Vector3(0,ROAD.STAFF_GRIP,0),axes,Vector3(.58,-.62,-.28),.0205,1.,1.)
	elif id=="janaka":
		hand("l",Vector3(.159,1.028+.006*breathe,.146),palm_frame("l",Vector3(-.82,.02,-.56),Vector3(-.40,-.80,.44)),Vector3(.68,-.59,-.27),1.)
		fingers("l",.34)

func greeting(t: float) -> void:
	resting(fmod(t,REST_LENGTH),"janaka")
	var offer:=smoothstep(.38,1.43,t)*(1.-smoothstep(3.11,4.97,t))
	var turn:=smoothstep(.17,1.04,t)*(1.-smoothstep(2.9,4.65,t))
	global_turn("spine_03",Vector3.UP,-.16*turn)
	global_turn("neck_01",Vector3.UP,-.095*turn)
	global_turn("Head",Vector3.RIGHT,.095*smoothstep(.21,.63,t)*(1.-smoothstep(.7,1.12,t)))
	var mark:=Vector3(-.266,.914,.086).lerp(Vector3(-.338,1.172,.352),offer)
	var rest:=palm_frame("r",Vector3(.96,.03,.18),Vector3(-.04,-.94,.25))
	var open:=palm_frame("r",Vector3(.21,.90,.36),Vector3(-.28,-.16,.94))
	hand("r",mark,rest.slerp(open,offer),Vector3(-.45,-.75,-.45),1.)
	fingers("r",.29-.15*offer)
	digit_closure("r","thumb",.11)

func answer(t: float) -> void:
	resting(fmod(t,REST_LENGTH),"rama")
	var lift:=smoothstep(.34,1.35,t)*(1.-smoothstep(2.62,4.48,t))
	global_turn("spine_01",Vector3.RIGHT,.055*lift)
	global_turn("Head",Vector3.RIGHT,.10*smoothstep(.08,.61,t)*(1.-smoothstep(.77,1.28,t)))
	hand("r",Vector3(-.265,.912,.082).lerp(Vector3(-.044,1.314,.187),lift),palm_frame("r",Vector3(.91,.03,-.42),Vector3(.29,.85,.43)),Vector3(-.49,-.71,-.43),lift)
	fingers("r",.25-.09*lift)

func arriving_turn(t: float,degrees: int,dir: float) -> void:
	pivot_pose(t,degrees,dir)
	var phase:=t/TURN.seconds(degrees)
	var follow:=sin(PI*phase)
	for i in 2:
		var side: String=["l","r"][i]
		var sign_x:=1. if i==0 else -1.
		var lead:=dir*sign_x
		var mark:=Vector3(sign_x*(.263+.044*follow),.901+.071*follow,.077+.151*follow*lead)
		relaxed_hand(side,mark,Vector3(sign_x*.035,-.962,.22),.27+.07*follow)

func ceremonial_draw(t: float) -> void:
	ceremonial_pose(t)
	var tension:=smoothstep(1.76,2.96,t)*(1.-smoothstep(3.38,4.27,t))
	var wrist:=rig.get_bone_global_pose(rig.find_bone("hand_r"))
	var brace:=smoothstep(1.27,1.86,t)*(1.-smoothstep(2.33,3.03,t))
	var pinch:=wrist*RIGHT_CONTACT+Vector3(-.132,.005,.125)*brace+Vector3(-.061,-.015,-.021)*tension
	var close:=palm_frame("r",Vector3(.94,.24,.08),Vector3(.08,-.15,.98))
	hand("r",pinch,wrist.basis.orthonormalized().slerp(close,clampf(tension+.42*brace,0.,1.)),Vector3(-.8,-.26,-.74),1.)

func fit_elbow(upper: int,lower: int,wrist: int,goal: Transform3D,side: float,take: String) -> void:
	if take=="CeremonialLift" and side<0.:
		# Keep the drawing elbow outside the ribs as the anchor comes back beside the cheek.
		var raised:=smoothstep(1.09,1.49,goal.origin.y)
		var guide:=Vector3(-1.18,-.47,.68).lerp(Vector3(-.92,-.34,-.74),raised)
		solver.solve(rig,upper,lower,wrist,goal.origin,1.,guide)
	else: super.fit_elbow(upper,lower,wrist,goal,side,take)

func replace_the_half(t: float) -> void:
	var lower:=AFTER.lowering(t)
	var stand:=smoothstep(1.80,3.34,t)
	var reach:=lower*(1.-stand)
	var release:=smoothstep(1.63,1.95,t)
	ceremonial_pose(CEREMONY.END)
	translate_joint("pelvis",Vector3(.030*reach,-.22*reach,.072*reach))
	global_turn("spine_01",Vector3.RIGHT,.34*reach)
	global_turn("spine_02",Vector3.RIGHT,.22*reach)
	global_turn("Head",Vector3.RIGHT,.14*reach-.079*stand)
	pin_sole("l",Vector3(.191,.008,.249))
	pin_sole("r",Vector3(-.209,.008,-.150))
	var guide:=Vector3(.69,-.54,-.23)
	handle_hand(AFTER.grip(t),AFTER.cant(t),guide,FINGERS.COURT_RADIUS,1.,1.-release)
	if stand>0.:
		var axes:=palm_frame("l",Vector3(-.96,.03,.17),Vector3(.03,-.97,.19))
		hand("l",Vector3(.269,.909,.08),axes,guide,stand)
		fingers("l",.27*stand)
	var wrist:=rig.get_bone_global_pose(rig.find_bone("hand_r"))
	var target:=(wrist*RIGHT_CONTACT).lerp(Vector3(-.277,.886-.19*reach,.102+.08*reach),smoothstep(.16,1.08,t))
	hand("r",target,palm_frame("r",Vector3(.96,.025,.17),Vector3(-.04,-.96,.22)),Vector3(-.58,-.63,-.31),smoothstep(.08,1.08,t))
	fingers("r",.25)

func witness(t: float,id: String) -> void:
	resting(fposmod(t,REST_LENGTH),id)
	var hold:=smoothstep(.42,2.98,t)*(1.-smoothstep(3.28,5.64,t))
	var respond:=smoothstep(3.27,3.49,t)*(1.-smoothstep(3.67,5.76,t))
	var settle:=smoothstep(3.50,4.06,t)*(1.-smoothstep(4.76,6.54,t))
	if id=="sita":
		global_turn("spine_02",Vector3.RIGHT,.046*hold-.077*respond)
		global_turn("neck_01",Vector3.UP,.073*hold-.089*respond)
		global_turn("Head",Vector3.RIGHT,.078*hold-.092*respond+.032*settle)
		var up:=clampf(.38*hold+.92*respond+.27*settle,0.,1.)
		var mark:=Vector3(.05,1.05,.176).lerp(Vector3(-.108,1.405,.201),up)
		hand("r",mark,palm_frame("r",Vector3(.35,.18,-.92),Vector3(.47,.84,.27)),Vector3(-.63,-.58,-.33),smoothstep(.21,.95,t)*(1.-smoothstep(5.,6.7,t)))
		fingers("r",.22+.15*respond)
	else:
		translate_joint("pelvis",Vector3(-.025*respond,-.033*respond,-.044*settle))
		pin_sole("l",Vector3(.151,.004,.088))
		var step:=smoothstep(3.29,3.77,t)
		pin_sole("r",Vector3(-.153-.028*step,.004+.046*sin(PI*step),-.050-.084*step))
		global_turn("spine_01",Vector3.RIGHT,.056*hold-.115*respond)
		global_turn("Head",Vector3.RIGHT,-.063*hold-.078*respond+.038*settle)
		var urge:=clampf(.58*hold+.95*respond+.34*settle,0.,1.)
		hand("r",Vector3(-.31,1.192+.075*respond,.262),palm_frame("r",Vector3(.14,.42,.89),Vector3(.28,.84,-.46)),Vector3(-.55,-.72,-.22),urge)
		fingers("r",.32-.17*urge)

func sita_speaks(t: float) -> void:
	resting(fposmod(t,REST_LENGTH),"sita")
	var offer:=smoothstep(.44,1.62,t)*(1.-smoothstep(3.4,5.12,t))
	global_turn("spine_03",Vector3.UP,.073*offer)
	global_turn("neck_01",Vector3.UP,.086*offer)
	hand("r",Vector3(-.197,1.095,.274),palm_frame("r",Vector3(.14,.93,.33),Vector3(-.63,-.04,.76)),Vector3(-.67,-.64,-.30),offer)
	fingers("r",.23-.086*offer)

func procession(t: float,id: String) -> void:
	road_pose(t,id,-1)
	var phase:=ROAD.phase(t,id)
	var elder:=id=="vishvamitra"
	var reach:=.155 if elder else (.195 if id=="rama" else .214)
	for i in 2:
		if elder and i==0: continue
		var side: String=["l","r"][i]
		var sx:=1. if i==0 else -1.
		var wave:=-cos(TAU*(phase-.5*i+.045))
		var trailing:=maxf(-wave,0.)
		var palm:=Vector3(sx*(.263+.015*trailing),.908+.035*wave+.061*maxf(wave,0.),.084+reach*wave)
		var fingers_face:=Vector3(-sx*.032,-.96,.20+.18*wave)
		relaxed_hand(side,palm,fingers_face,.28+.055*maxf(wave,0.))

func staff_turn(t: float,degrees: int,dir: float) -> void:
	arriving_turn(t,degrees,dir)
	var p:=clampf(t/TURN.seconds(degrees),0.,1.)
	var root_yaw:=deg_to_rad(degrees)*dir*TURN.progress(p)
	var step:=smoothstep(.30,.84,p)
	# The staff holds the first transfer, then lifts and replants at the new heading.
	var sole_mark:=Vector3(.35,-.007,.14).rotated(Vector3.UP,deg_to_rad(degrees)*dir*step-root_yaw)
	sole_mark.y+=.13*sin(PI*step)
	var axes:=Basis.from_euler(Vector3(-.035+.075*sin(PI*step),0.,.055))
	handle_hand(sole_mark+axes*Vector3(0,ROAD.STAFF_GRIP,0),axes,Vector3(.58,-.62,-.28),.0205,1.,1.)

func jogging(t: float) -> void:
	var phase:=fposmod(t/.86,1.)
	sample_rig(source.get_animation("Jog_Fwd"),phase*source.get_animation("Jog_Fwd").length)
	var rise:=.5-.5*cos(TAU*(phase-.21)*2.)
	translate_joint("pelvis",Vector3(.019*sin(phase*TAU),.903+.058*rise-joint("pelvis").y,.025))
	global_turn("spine_02",Vector3.RIGHT,.077)
	global_turn("spine_03",Vector3.UP,-.054*sin(TAU*phase))
	global_turn("Head",Vector3.RIGHT,-.055)
	for i in 2:
		var tag: String=["l","r"][i]
		var sign_x:=1. if i==0 else -1.
		var p:=fposmod(phase-.5*i,1.)
		var stance:=.398
		var swing:=clampf((p-stance)/(1.-stance),0.,1.)
		var travel:=2.20
		var z:=travel*(.5*stance-p) if p<stance else lerpf(-travel*.5*stance,travel*.5*stance,smoothstep(0.,1.,swing))
		var step_height:=0. if p<stance else .202*pow(sin(PI*swing),1.52)
		var roll:=lerpf(.18,-.51,smoothstep(.035,stance,p)) if p<stance else lerpf(-.51,.18,smoothstep(.02,.84,swing))
		pin_sole(tag,Vector3(sign_x*(.125+.016*step_height),.006+step_height,.055+z),roll)
		var arm_wave:=-cos(TAU*(p+.02))
		var palm:=Vector3(sign_x*(.25-.025*arm_wave),1.089+.052*arm_wave,.094+.202*arm_wave)
		relaxed_hand(tag,palm,Vector3(-sign_x*.07,-.62,.78),.50)
