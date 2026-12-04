extends "res://../tools/bake_chapter_performance.gd"

const POT:=preload("res://../ramayana/scripts/forest_pot.gd")

func bake() -> void:
	var figure:=load("res://assets/performance/rayan.glb").instantiate() as Node3D
	root.add_child(figure)
	rig=figure.find_children("*","Skeleton3D",true,false)[0]
	source=load("res://assets/performance/shore_motion.res")
	idle=source.get_animation("Idle")
	closed=source.get_animation("Sword_Idle")
	sample_rig(idle,0.)
	for side in ["l","r"]:
		feet_rest[side]=rig.get_bone_global_pose(rig.find_bone("foot_"+side)).basis.orthonormalized()
		feet_rest["toe_"+side]=rig.get_bone_pose_rotation(rig.find_bone("ball_"+side))
	var takes:=AnimationLibrary.new()
	add_take(takes,"LiftThePitcher",6.1,lift_pitcher)
	add_take(takes,"UnderTheEaves",5.25,look_at_roof)
	add_take(takes,"FiveBanyans",5.73,point_across_river)
	add_take(takes,"AtHome",6.1,listen_at_home)
	compact(takes)
	var result:=ResourceSaver.save(takes,"res://../ramayana/actors/forest_home.res",ResourceSaver.FLAG_COMPRESS)
	print("FOREST_YEARS ",takes.get_animation_list()," compression=",compression)
	quit(0 if result==OK else 1)

func lift_pitcher(t: float) -> void:
	var gather:=smoothstep(.14,.79,t)*(1.-smoothstep(1.01,2.33,t))
	var settle:=smoothstep(.62,2.13,t)
	var crouch:=1.-smoothstep(.47,1.90,t)
	court_stance(t,Vector3(.024+.038*settle,-.027-.042*gather-.077*crouch,.023+.051*gather+.037*crouch),-.16+.19*settle,.10+.131*gather-.074*settle+.092*crouch,1.22)
	global_turn("Head",Vector3.RIGHT,.17*(1.-smoothstep(1.45,2.62,t)))
	global_turn("spine_03",Vector3.BACK,-.075*settle)
	global_turn("Head",Vector3.UP,-.11+.23*smoothstep(1.36,3.09,t))
	var jar:=POT.jar_pose(t)
	var lower:=palm_frame("l",Vector3(-.58,.81,-.12),Vector3(-.61,-.30,.73))
	var neck:=palm_frame("r",Vector3(.96,-.13,-.21),Vector3(.17,-.96,.20))
	lower=Basis.from_euler(Vector3(-.95375,.02075,-.48210))*lower
	neck=Basis.from_euler(Vector3(-.48225,.21,-.23550))*neck
	hand("l",jar*POT.hand_mark(true),jar.basis*lower,Vector3(.72,-.66,.08),1.)
	hand("r",jar*POT.hand_mark(false),jar.basis*neck,Vector3(-.75,-.45,.13),1.)
	fingers("l",.195+.07*gather)
	fingers("r",.22+.08*gather)
	digit_closure("r","thumb",.18)

func listen_at_home(t: float) -> void:
	var answer:=smoothstep(1.30,2.36,t)*(1.-smoothstep(2.66,4.12,t))
	court_stance(t,Vector3(.015+.018*answer,-.015,.017+.014*answer),-.09+.065*answer,.031,.83)
	global_turn("Head",Vector3.RIGHT,.053*answer)
	hand("r",Vector3(-.158,.991,.157),palm_frame("r",Vector3(.83,.24,-.36),Vector3(.14,-.96,.20)),Vector3(-.69,-.43,-.14),.92)
	hand("l",Vector3(.191,.941,.119),palm_frame("l",Vector3(-.84,.14,-.33),Vector3(-.17,-.90,.14)),Vector3(.62,-.61,-.08),.88)
	fingers("r",.32)
	fingers("l",.30)

func look_at_roof(t: float) -> void:
	var look:=smoothstep(.20,1.24,t)*(1.-smoothstep(2.49,3.78,t))
	var turn:=smoothstep(2.72,4.02,t)
	var pat:=smoothstep(.73,1.66,t)*(1.-smoothstep(2.46,3.47,t))
	court_stance(t,Vector3(-.043*look+.028*turn,-.022*pat,-.024*look),-.16*look+.17*turn,-.115*look,.43)
	global_turn("Head",Vector3.RIGHT,-.22*look+.043*turn)
	global_turn("neck_01",Vector3.UP,.17*turn)
	var palm:=Vector3(.233,.98,.127).lerp(Vector3(.305,1.59,.397),pat)
	hand("l",palm,palm_frame("l",Vector3(-.18,.91,.37),Vector3(.24,-.32,.91)),Vector3(.75,-.57,.15),1.)
	fingers("l",.32-.22*pat)
	hand("r",Vector3(-.207,.963,.157),palm_frame("r",Vector3(.95,-.04,.18),Vector3(.12,-.9,.31)),Vector3(-.61,-.56,.08),.91)
	fingers("r",.29)

func point_across_river(t: float) -> void:
	var see:=smoothstep(.24,1.46,t)
	var rise:=smoothstep(.60,2.13,t)*(1.-smoothstep(3.50,5.11,t))
	court_stance(t,Vector3(-.016+.041*rise,-.017*see,.051*rise),-.34*rise,.079*rise,1.59)
	global_turn("Head",Vector3.UP,-.235*see+.188*smoothstep(3.75,5.31,t))
	global_turn("neck_01",Vector3.RIGHT,-.066*see)
	var palm:=Vector3(-.19,.951,.17).lerp(Vector3(-.338,1.345,.527),rise)
	hand("r",palm,palm_frame("r",Vector3(.09,.93,.34),Vector3(-.28,-.26,.93)),Vector3(-.69,-.55,-.11),1.)
	fingers("r",.32-.22*rise)
	hand("l",Vector3(.189,1.041,.157),palm_frame("l",Vector3(-.52,.13,-.84),Vector3(-.69,-.61,.36)),Vector3(.68,-.64,-.28),.85)
	fingers("l",.21)
