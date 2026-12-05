extends SceneTree

const FILES:=preload("res://mithila/space/assets.gd")
const PERFORMER:=preload("res://mithila/space/performer.gd")
const BOW:=preload("res://mithila/space/palace_stave.gd")
const MOTION:=preload("res://scripts/ceremonial_bow.gd")
const PAIR:=preload("res://scripts/paired_performance.gd")
var failures: Array[String]=[]

func _initialize() -> void: call_deferred("measure")

func performer(id: String,scene: String):
	var resources: Dictionary={}
	for path in FILES.files(id,scene)+[FILES.DIALOGUE,FILES.MOTION]: resources[path]=load(path)
	var actor:=PERFORMER.new()
	root.add_child(actor)
	actor.assemble(id,scene,resources)
	return actor

func check(ok: bool,message: String) -> void:
	if not ok: failures.append(message)

func measure() -> void:
	var actor=performer("rama","lift")
	var bow:=BOW.new()
	root.add_child(bow)
	var guide: Skeleton3D=actor.rig
	var shoulder:=guide.find_bone("upperarm_r")
	var elbow:=guide.find_bone("lowerarm_r")
	var min_clearance:=INF
	var last:=Vector3.ZERO
	var rest_drift:=0.
	for step in roundi(MOTION.END*60.)+1:
		var t:=step/60.
		actor.pose("chapter/CeremonialLift",t)
		actor.take_weight(MOTION.tension(t),t)
		actor.finish_pose(1./60.,t,{},0.,"resolve",Vector3.INF)
		bow.broken=t>=MOTION.BREAK
		bow.pose_with_load(actor.palm(true,true),actor.palm(false),t)
		if t>=2.15 and t<=3.16:
			var projected:=guide.get_bone_global_pose(shoulder).origin.x-guide.get_bone_global_pose(elbow).origin.x
			min_clearance=minf(min_clearance,projected)
		if t>4.75: rest_drift=maxf(rest_drift,last.distance_to(bow.wood[0].position))
		last=bow.wood[0].position
	check(min_clearance>.045,"Drawing elbow inside the rib cage")
	check(rest_drift<.0018,"Loose half is drifting after settling")
	var upper_before: Transform3D=bow.wood[0].transform
	var biggest_reach:=0.
	for step in 209:
		var t:=step/60.
		actor.pose("chapter/ReturnTheBow",t)
		actor.finish_pose(1./60.,t,{},0.,"wonder",Vector3.INF)
		var left: Vector3=actor.palm(true,true)
		bow.at_rest_after_break(t,left)
		if t>1.48 and t<1.68: biggest_reach=maxf(biggest_reach,left.distance_to(MOTION.REST))
	check(biggest_reach<.057,"Hand missed the bow rest at release")
	check(bow.grip.distance_to(MOTION.REST)<.001,"The lower bow failed to settle on its rest")
	check(bow.wood[0].position.distance_to(upper_before.origin)<.005,"The grounded half moved during the handoff")
	var bride=performer("sita","wedding")
	var groom=performer("rama","wedding")
	bride.transform=PAIR.mark("sita",true)
	groom.transform=PAIR.mark("rama",true)
	var closest:=INF
	var held_time:=0.
	for step in 320:
		var t:=step/60.
		bride.acting("chapter/GiveHand",1./60.,t,t,{},t,"vow",groom.eye_position())
		groom.acting("chapter/TakeHand",1./60.,t,t,{},t,"vow",bride.eye_position())
		var gap: float=bride.palm(false).distance_to(groom.palm(false))
		closest=minf(closest,gap)
		if gap<.078: held_time+=1./60.
	check(held_time>.8,"The wedding contact passed too quickly to read")
	var report:={"minimum_outward_elbow_m":min_clearance,"max_resting_fragment_step_m":rest_drift,
		"hand_to_rest_m":biggest_reach,"wedding_closest_palm_centres_m":closest,"wedding_contact_seconds":held_time,"failures":failures}
	var folder:=ProjectSettings.globalize_path("res://../tools/cache/mithila-space")
	DirAccess.make_dir_recursive_absolute(folder)
	var file:=FileAccess.open(folder.path_join("ceremony.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("MITHILA_CEREMONY ",JSON.stringify(report))
	for object in [actor,bow,bride,groom]: object.free()
	quit(0 if failures.is_empty() else 1)
