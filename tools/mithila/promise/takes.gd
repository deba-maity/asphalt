extends "res://../tools/mithila/bake_gestures.gd"
# New Chapter I reactions. Hand and foot placements are in the performer's bind-space metres.
const LIBRARY := "res://../ramayana/mithila/space/promise-performance.res"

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
	road_walk=source.get_animation("Walk_Fwd")
	road_phase=JSON.parse_string(FileAccess.get_file_as_string("res://../ramayana/sets/footfalls.json")).Walk.phase
	for i in 2:
		var side: String=["l","r"][i]
		sample_road_gait(fposmod(.49267*i+.25,1.))
		road_anchors[side]=[sole(side,true),sole(side,false)]
	var library:=AnimationLibrary.new()
	for role in ["Elder","Piper","Drummer"]:
		add_take(library,"Pace"+role,ROAD.CYCLE,company.bind(role),true)
		add_take(library,"Rest"+role,REST_LENGTH,quiet.bind(role),true)
	add_take(library,"Pulse",2.44,beat,true)
	add_take(library,"Reed",3.66,reed,true)
	add_take(library,"River",4.35,point_water)
	add_take(library,"Salute",4.9,salute)
	add_take(library,"Call",4.9,call_out)
	add_take(library,"Answer",4.95,answer_soft)
	add_take(library,"Indicate",4.7,indicate)
	add_take(library,"Father",5.9,father)
	add_take(library,"Word",6.,vow.bind("rama"))
	add_take(library,"Promise",6.,vow.bind("sita"))
	add_take(library,"Blessing",6.,blessing)
	add_take(library,"Study",2.46,study)
	add_take(library,"Raise",2.18,raise_lamp)
	add_take(library,"Listen",5.2,listen,true)
	add_take(library,"Balance",ROAD.CYCLE,balance,true)
	add_take(library,"Carry",ROAD.CYCLE,lamp_walk,true)
	add_take(library,"Protect",REST_LENGTH,keep_lamp,true)
	add_take(library,"ShareLight",2.58,pass_light)
	add_take(library,"ChoosePetal",2.47,gather_flower)
	add_take(library,"GuideWater",3.59,spin_gear,true)
	add_take(library,"TieCord",3.22,tie_loop,true)
	add_take(library,"HearCall",2.72,catch_music)
	add_take(library,"GatherHands",3.48,fold_palms)
	add_take(library,"VowSita",5.37,sita_vow)
	add_take(library,"WitnessElder",REST_LENGTH,contented,true)
	compact(library)
	var code:=ResourceSaver.save(library,LIBRARY,ResourceSaver.FLAG_COMPRESS)
	print("NEW_PERFORMANCES ",library.get_animation_list()," ",error_string(code))
	body.free()
	quit(0 if code==OK else 1)

func hand_at(side: String,p: Vector3,normal: Vector3,forward: Vector3,amount: float,curl: float=.23) -> void:
	var direction:=1. if side=="l" else -1.
	hand(side,p,palm_frame(side,normal,forward),Vector3(direction*.54,-.63,-.35),amount)
	fingers(side,curl)
	digit_closure(side,"thumb",maxf(.04,curl*.57))

func company(t: float,role: String) -> void:
	procession(t,"lakshmana")
	var phase:=ROAD.phase(t,"lakshmana")
	var rock:=sin(TAU*phase)
	var rise:=.026*cos(TAU*phase*2.)
	if role=="Elder":
		global_turn("spine_02",Vector3.RIGHT,.093+.023*rock)
		global_turn("Head",Vector3.RIGHT,-.059)
		hand_at("r",Vector3(-.106,1.091+rise,.211),Vector3(.3,.32,-.85),Vector3(.90,-.34,.14),1.,.38)
	elif role=="Piper":
		global_turn("spine_02",Vector3.UP,-.055*rock)
		hand_at("l",Vector3(.123,.964+rise,.185),Vector3(-.54,.31,-.68),Vector3(-.7,-.50,.07),1.,.44)
	elif role=="Drummer":
		hands_on_drum(rise+.01,0.,0.)

func quiet(t: float,role: String) -> void:
	resting(t,"sita" if role=="Piper" else "janaka")
	var phase:=t*TAU/REST_LENGTH
	if role=="Drummer":
		hands_on_drum(.008*sin(phase),.026,.037)
	elif role=="Elder":
		global_turn("spine_03",Vector3.RIGHT,.08+.012*cos(phase))
		global_turn("Head",Vector3.RIGHT,-.054+.011*sin(phase))
		hand_at("r",Vector3(-.138,1.087+.009*cos(phase),.214),Vector3(.41,.19,-.92),Vector3(.75,-.42,.12),1.,.35)
	else:
		global_turn("Head",Vector3.UP,.078*cos(phase))
		global_turn("neck_01",Vector3.BACK,.053*sin(phase))

func hands_on_drum(rise: float,left: float,right: float) -> void:
	for side: String in ["l","r"]:
		var sign_x:=1. if side=="l" else -1.
		var height:=left if side=="l" else right
		var p:=Vector3(.04,.94+rise,.294)+Vector3(sign_x*(.285+height),-.067*sign_x+height*.43,-.04)
		hand_at(side,p,Vector3(-sign_x,.21*sign_x,-.13),Vector3(.13*sign_x,-.86,.47),1.,.13+height*1.35)

func beat(t: float) -> void:
	resting(t*REST_LENGTH/2.44,"rama")
	var beat_phase:=TAU*t/2.44
	var left:=pow(.5+.5*cos(beat_phase*4.),1.6)*.112
	var right:=pow(.5-.5*cos(beat_phase*4.),1.4)*.138
	global_turn("spine_03",Vector3.UP,-.042*sin(beat_phase*2.))
	global_turn("Head",Vector3.RIGHT,.088+.047*sin(beat_phase*4.))
	hands_on_drum(0.,left,right)

func reed(t: float) -> void:
	resting(t*REST_LENGTH/3.66,"sita")
	var breath:=sin(TAU*t/3.66)
	global_turn("spine_03",Vector3.UP,.075*breath)
	global_turn("neck_01",Vector3.RIGHT,.115)
	global_turn("Head",Vector3.UP,-.13+.044*breath)
	var start:=joint("Head")+Vector3(-.018,.002,.112)
	var axis:=Vector3(-.62,-.22,.63).normalized()
	for id: String in ["l","r"]:
		var left:=id=="l"
		var across:=1. if left else -1.
		hand_at(id,start+axis*(.132 if left else .314),Vector3(-across,.46,-.78),Vector3(.52,-.53,.67),1.,.48)
		digit_closure(id,"index",.44+.19*sin(6.*TAU*t/3.66))
		digit_closure(id,"ring",.36+.13*cos(4.*TAU*t/3.66))

func arc(t: float,a: float,b: float,c: float,d: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func point_water(t: float) -> void:
	resting(t,"lakshmana")
	var lead:=arc(t,.19,.95,2.64,4.2)
	var lift:=arc(t,.44,1.32,2.54,4.13)
	global_turn("spine_02",Vector3.UP,-.218*lead)
	global_turn("Head",Vector3.UP,-.19*lead)
	global_turn("Head",Vector3.RIGHT,.113*lead)
	hand_at("r",Vector3(-.49,1.24+.04*cos(t*3.),.46),Vector3(.12,-.97,.1),Vector3(-.39,-.18,.92),lift,.28)
	digit_closure("r","index",.28-.23*lift)

func salute(t: float) -> void:
	resting(t,"rama")
	var bow:=arc(t,.72,1.52,2.18,3.28)
	var lift:=arc(t,.15,1.10,3.11,4.8)
	global_turn("spine_01",Vector3.RIGHT,.105*bow)
	global_turn("spine_03",Vector3.RIGHT,.091*bow)
	global_turn("neck_01",Vector3.RIGHT,.14*bow)
	global_turn("Head",Vector3.RIGHT,.10*bow)
	for id: String in ["l","r"]:
		var a:=1. if id=="l" else -1.
		hand_at(id,Vector3(a*.022,1.338-.063*bow,.263+.053*bow),Vector3(-a,0.,0.),Vector3(0.,.965,.24),lift,.24-.187*lift)

func call_out(t: float) -> void:
	resting(t,"sita")
	var lift:=arc(t,.13,.93,2.17,3.98)
	var turn:=arc(t,.05,.67,2.28,4.26)
	global_turn("spine_03",Vector3.UP,-.20*turn)
	global_turn("Head",Vector3.RIGHT,-.076*turn)
	hand_at("r",Vector3(-.168,1.595+.028*sin(t*4.7),.176),Vector3(.75,.02,.62),Vector3(-.098,.69,.70),lift,.13)
	hand_at("l",Vector3(.23,1.26,.34),Vector3(-.58,.76,.21),Vector3(.26,.06,.94),lift*.68,.24)

func answer_soft(t: float) -> void:
	resting(t,"rama")
	var beat0:=arc(t,.24,.75,1.37,2.28)
	var beat1:=arc(t,1.73,2.57,3.43,4.66)
	global_turn("Head",Vector3.RIGHT,.074*beat0-.025*beat1)
	global_turn("spine_03",Vector3.UP,-.092*beat1)
	hand_at("l",Vector3(.183,1.08,.25),Vector3(-.86,.44,-.07),Vector3(-.34,-.095,.93),beat0,.26)
	hand_at("r",Vector3(-.264,1.16,.374),Vector3(.36,.89,.11),Vector3(-.17,-.18,.94),beat1,.18)

func indicate(t: float) -> void:
	resting(t,"lakshmana")
	var point:=arc(t,.52,1.59,2.41,4.17)
	var look:=arc(t,.16,1.03,2.16,3.55)
	global_turn("Head",Vector3.UP,.24*look)
	global_turn("spine_02",Vector3.UP,.24*point)
	global_turn("Head",Vector3.RIGHT,-.12*look)
	hand_at("l",Vector3(.54,1.36+.064*sin(t*1.8),.44),Vector3(-.27,.946,.17),Vector3(.52,-.04,.77),point,.16)

func father(t: float) -> void:
	quiet(fposmod(t,REST_LENGTH),"Elder")
	var hands:=arc(t,.52,1.72,3.62,5.45)
	global_turn("spine_03",Vector3.RIGHT,.073*arc(t,.08,1.41,2.56,4.07))
	global_turn("Head",Vector3.BACK,.082*arc(t,2.58,3.63,4.23,5.8))
	for side: String in ["l","r"]:
		var a:=1. if side=="l" else -1.
		hand_at(side,Vector3(.319*a,1.19+.04*sin(t*3.+a),.36),Vector3(-.45*a,.78,.26),Vector3(.28*a,-.19,.94),hands,.24-.14*hands)

func vow(t: float,id: String) -> void:
	resting(fposmod(t,REST_LENGTH),id)
	var listen_in:=arc(t,.0,1.4,3.62,5.24)
	var nod:=arc(t,.31,.86,1.08,1.77)
	var hold:=arc(t,.57,1.66,3.88,5.63)
	global_turn("spine_02",Vector3.RIGHT,.049*listen_in)
	global_turn("Head",Vector3.RIGHT,.098*nod-.034*listen_in)
	global_turn("neck_01",Vector3.BACK,.05*listen_in*(-1. if id=="sita" else 1.))
	hand_at("r",Vector3(-.074,1.316+.012*sin(t*1.7),.208),Vector3(.21,.12,-.93),Vector3(.91,.34,.02),hold,.08)
	if id=="sita":
		hand_at("l",Vector3(-.012,1.042,.185),Vector3(-.32,-.12,-.92),Vector3(-.98,.07,.14),hold,.27)

func blessing(t: float) -> void:
	resting(fposmod(t,REST_LENGTH),"janaka")
	var rise:=arc(t,.32,1.51,4.06,5.79)
	global_turn("spine_03",Vector3.UP,-.064*rise)
	global_turn("Head",Vector3.RIGHT,.105*arc(t,.89,1.53,2.63,3.7))
	hand_at("r",Vector3(-.271,1.523,.37),Vector3(.04,-.09,.96),Vector3(-.12,.98,.13),rise,.11)
	hand_at("l",Vector3(.044,1.076,.188),Vector3(-.32,.31,-.80),Vector3(-.86,-.43,.07),rise,.23)

func study(t: float) -> void:
	resting(t,"rama")
	var lean:=arc(t,.10,.83,1.53,2.33)
	var reach:=arc(t,.33,1.02,1.39,2.11)
	global_turn("spine_01",Vector3.RIGHT,.16*lean)
	global_turn("spine_03",Vector3.RIGHT,.16*lean)
	global_turn("Head",Vector3.RIGHT,.19*lean)
	hand_at("r",Vector3(-.074,.863,.591),Vector3(.27,-.94,.12),Vector3(.13,-.23,.88),reach,.14)
	hand_at("l",Vector3(.31,.82,.17),Vector3(-.79,-.37,.21),Vector3(-.08,-.71,.43),lean,.21)

func raise_lamp(t: float) -> void:
	resting(t,"rama")
	var raise_hand:=arc(t,.12,.93,1.34,2.12)
	global_turn("spine_03",Vector3.UP,.147*raise_hand)
	global_turn("Head",Vector3.RIGHT,-.08*raise_hand)
	hand_at("r",Vector3(-.062,1.41,.473),Vector3(.31,.92,.24),Vector3(.22,-.18,.87),raise_hand,.14)

func listen(t: float) -> void:
	resting(t,"lakshmana")
	var gaze:=arc(t,.05,.76,3.34,4.86)
	global_turn("neck_01",Vector3.UP,.102*gaze)
	global_turn("Head",Vector3.BACK,.081*gaze)
	hand_at("l",Vector3(.114,1.06,.19),Vector3(-.41,.28,-.75),Vector3(-.92,.10,.16),gaze,.22)

func balance(t: float) -> void:
	procession(t,"rama")
	var wave:=sin(TAU*ROAD.phase(t,"rama"))
	global_turn("spine_03",Vector3.BACK,-.052*wave)
	global_turn("Head",Vector3.RIGHT,.127)
	for id: String in ["l","r"]:
		var a:=1. if id=="l" else -1.
		hand_at(id,Vector3(a*.686,1.27+.105*a*wave,.124-.086*a*wave),Vector3(-a*.17,-.91,.11),Vector3(a*.94,-.09,.09),1.,.17)

func lamp_hands(lift: float,reach: float,breath: float) -> void:
	var mid:=Vector3(-.117+.108*reach,1.137+.177*lift+breath,.323+.249*reach)
	hand_at("r",mid,Vector3(.11,.98,-.06-.32*lift),Vector3(.34,.04,.95),1.,.16+.07*reach)
	# Shield the flame from the river breeze with the open left hand.
	var other:=mid+Vector3(.144+.064*reach,.092-.11*reach,.062-.153*reach)
	hand_at("l",other,Vector3(-.87,.04,-.41),Vector3(-.41,.19,.93),1.,.32-.15*lift)

func lamp_walk(t: float) -> void:
	procession(t,"rama")
	var stride:=TAU*ROAD.phase(t,"rama")
	global_turn("Head",Vector3.RIGHT,.056+.013*sin(2.*stride))
	lamp_hands(.11,0.,.019*cos(2.*stride))

func keep_lamp(t: float) -> void:
	resting(t,"rama")
	var phase:=TAU*t/REST_LENGTH
	global_turn("Head",Vector3.RIGHT,.093+.061*sin(phase))
	lamp_hands(.11,.0,.006*cos(phase))

func pass_light(t: float) -> void:
	resting(t,"rama")
	var reach:=arc(t,.12,.98,1.58,2.54)
	var lift:=arc(t,.02,.84,1.74,2.51)
	global_turn("spine_01",Vector3.RIGHT,.104*reach)
	global_turn("spine_03",Vector3.UP,.094*reach)
	global_turn("Head",Vector3.RIGHT,.136*reach)
	lamp_hands(lift,reach,.007*cos(8.*t))

func gather_flower(t: float) -> void:
	resting(t,"rama")
	var reach:=arc(t,.06,.86,1.19,2.21)
	var offer:=arc(t,1.03,1.67,1.98,2.4)
	global_turn("spine_01",Vector3.RIGHT,.175*reach)
	global_turn("spine_02",Vector3.UP,-.184*reach)
	global_turn("spine_03",Vector3.RIGHT,.17*reach)
	global_turn("Head",Vector3.RIGHT,.178*reach+.09*offer)
	hand_at("r",Vector3(-.05,.98+.28*offer,.57-.28*offer),Vector3(.14,-.92+.84*offer,-.45),Vector3(.21,-.32+.56*offer,.9),clampf(reach+offer,0.,1.),.2)
	digit_closure("r","index",.08+.45*arc(t,.83,1.18,1.87,2.02))
	digit_closure("r","thumb",.06+.34*arc(t,.80,1.09,1.76,2.15))
	hand_at("l",Vector3(.21,1.19,.32),Vector3(-.12,.98,.15),Vector3(-.80,-.15,.36),offer,.22)

func spin_gear(t: float) -> void:
	resting(t*REST_LENGTH/3.59,"rama")
	var angle:=t*TAU/3.59
	global_turn("spine_02",Vector3.UP,.076*sin(angle))
	global_turn("spine_03",Vector3.RIGHT,.077+.03*cos(angle*2.))
	global_turn("Head",Vector3.RIGHT,.12)
	for id in ["l","r"]:
		var sign_: float=1. if id=="l" else -1.
		var phase:=sign_*angle
		var contact:=Vector3(.15*sign_+.09*sin(phase),1.13+.178*sign_*cos(phase),.486)
		hand_at(id,contact,Vector3(-.24*sign_,.13,.96),Vector3(-.37*sign_,.92,-.06),1.,.45)

func tie_loop(t: float) -> void:
	resting(t*REST_LENGTH/3.22,"rama")
	var phase:=TAU*t/3.22
	global_turn("Head",Vector3.RIGHT,.17+.042*cos(phase))
	global_turn("spine_03",Vector3.RIGHT,.071)
	for id in ["l","r"]:
		var a:=1. if id=="l" else -1.
		var mark:=Vector3(a*(.133+.06*cos(phase)),1.116+a*.058*sin(phase),.412+.03*cos(phase))
		hand_at(id,mark,Vector3(-a*.74,.12,-.39),Vector3(-a*.64,.41,.85),1.,.44+.15*sin(phase))

func catch_music(t: float) -> void:
	resting(t,"rama")
	var lift:=arc(t,.1,.73,1.76,2.56)
	global_turn("spine_02",Vector3.UP,-.247*lift)
	global_turn("Head",Vector3.UP,-.112*lift)
	global_turn("Head",Vector3.BACK,-.072*lift)
	var ear:=joint("Head")+Vector3(-.133,.025,-.03)
	hand_at("r",ear,Vector3(.78,-.06,.3),Vector3(.11,.89,-.34),lift,.29)

func fold_palms(t: float) -> void:
	salute(t*4.9/3.48)
	global_turn("spine_01",Vector3.RIGHT,.048*arc(t,.63,1.28,1.89,2.46))

func sita_vow(t: float) -> void:
	resting(t,"sita")
	var offer:=arc(t,.2,1.42,3.67,5.21)
	var breathe:=arc(t,1.07,2.15,3.66,4.44)
	global_turn("spine_03",Vector3.RIGHT,.042*offer)
	global_turn("Head",Vector3.BACK,-.046*breathe)
	global_turn("Head",Vector3.RIGHT,-.04*offer)
	hand_at("r",Vector3(-.08,1.132+.06*breathe,.37+.088*breathe),Vector3(.19,.92,-.16),Vector3(.49,.36,.81),offer,.13+.061*breathe)
	hand_at("l",Vector3(.07,1.04,.21),Vector3(-.27,.39,-.82),Vector3(-.91,.19,.21),offer,.32)

func contented(t: float) -> void:
	resting(t,"janaka")
	var phase:=TAU*t/REST_LENGTH
	global_turn("spine_03",Vector3.RIGHT,.058)
	global_turn("Head",Vector3.RIGHT,.034+.016*sin(phase))
	for id in ["l","r"]:
		var a:=1. if id=="l" else -1.
		var center:=Vector3(a*.049,1.10+a*.028+.009*sin(phase),.239)
		hand_at(id,center,Vector3(-a*.174,-a,.02),Vector3(-a*.87,.11,-.22),1.,.28)
