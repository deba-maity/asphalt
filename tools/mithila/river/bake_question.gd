extends "res://../tools/mithila/bake_gestures.gd"

const QUESTION := "res://../ramayana/mithila/space/art/road-rama-question.res"
const DIGITS := ["thumb","index","middle","ring","pinky"]

func bake() -> void:
	var model: Node3D=load("res://assets/performance/rayan.glb").instantiate()
	root.add_child(model)
	rig=model.find_children("*","Skeleton3D",true,false)[0]
	source=load("res://assets/performance/shore_motion.res")
	idle=source.get_animation("Idle")
	closed=source.get_animation("Sword_Idle")
	sample_rig(idle,0.)
	for side in ["l","r"]:
		feet_rest[side]=rig.get_bone_global_pose(rig.find_bone("foot_"+side)).basis.orthonormalized()
		feet_rest["toe_"+side]=rig.get_bone_pose_rotation(rig.find_bone("ball_"+side))
	var voice: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://../ramayana/voices/performances.json"))["road-2"]
	var clip:=Animation.new()
	clip.length=voice["seconds"]
	clip.resource_name="Rama asks Vishvamitra"
	var joints:=PackedInt32Array()
	for i in rig.get_bone_count():
		var label:=str(rig.get_bone_name(i))
		if not label.ends_with("_r") or "leaf" in label:
			continue
		var part:=label.get_slice("_",0)
		if part in DIGITS or part in ["clavicle","upperarm","lowerarm","hand"]:
			joints.append(i)
			var track:=clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track,NodePath("Skeleton3D:"+label))
	var count:=ceili(clip.length*48.)
	for frame in count+1:
		var t:=clip.length*frame/count
		question(t)
		fit_shoulders("RoadQuestionRama",t)
		for k in joints.size():
			clip.rotation_track_insert_key(k,t,rig.get_bone_pose_rotation(joints[k]))
	clip.optimize(.00025,.00035,4.)
	var error:=ResourceSaver.save(clip,QUESTION,ResourceSaver.FLAG_COMPRESS)
	print("Baked Rama's road question ",joints.size()," tracks over ",clip.length," seconds")
	model.free()
	quit(0 if error==OK else 1)

func question(t: float) -> void:
	resting(t+.44,"rama")
	# The shoulder prepares before the hand opens. The palm settles inward as the
	# voice falls on "spoke of", with the outer fingers closing last.
	var gather:=smoothstep(.04,.56,t)*(1.-smoothstep(1.50,2.28,t))
	var offer:=smoothstep(.29,.84,t)*(1.-smoothstep(1.25,1.98,t))
	var settle:=smoothstep(1.03,1.46,t)*(1.-smoothstep(1.68,2.20,t))
	global_turn("clavicle_r",Vector3.BACK,-.047*gather)
	global_turn("clavicle_r",Vector3.UP,-.034*offer)
	var rest_mark: Vector3=rig.get_bone_global_pose(rig.find_bone("hand_r"))*RIGHT_CONTACT
	var mark:=rest_mark.lerp(Vector3(-.206,1.135,.164),gather)
	mark+=Vector3(-.087,.102,.131)*offer+Vector3(.025,.029,.024)*settle
	var neutral:=palm_frame("r",Vector3(.94,.03,.23),Vector3(-.05,-.96,.24))
	var opened:=palm_frame("r",Vector3(.17,.88,.44),Vector3(-.82,-.095,.56))
	var axes:=neutral.slerp(opened,clampf(.51*gather+.49*offer,0.,1.))
	hand("r",mark,axes,Vector3(-.51,-.52,-.49),1.)
	for i in DIGITS.size():
		var finger: String=DIGITS[i]
		var open_at:=smoothstep(.27+i*.032,.72+i*.037,t)*(1.-smoothstep(1.37+i*.022,2.06+i*.046,t))
		var relaxed: float=[.15,.31,.35,.42,.48][i]
		var stretch: float=[.105,.065,.10,.19,.26][i]
		digit_closure("r",finger,lerpf(relaxed,stretch,open_at))
