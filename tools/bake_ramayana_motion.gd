extends SceneTree

# Bake with the art_reference Godot project so the offline two-link solver and motion
# library are available. The new game ships only the finished selected tracks.
const OUT := "res://../ramayana/actors/"
const LEFT_CONTACT := Vector3(0, .073, .016)
const RIGHT_CONTACT := Vector3(0, .084, .018)
const FULL := 1.62
const RELEASE := 1.76
var rig: Skeleton3D
var source: AnimationLibrary
var library := AnimationLibrary.new()
var solver := PerformanceFeet.new()
var stance := {}
var soles:= {}
var foot_error := 0.0
var audit := []
var contacts := []
var compression: Dictionary={}
var destination:=OUT
var reference:=false

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	reference="--uncompressed-reference" in OS.get_cmdline_user_args()
	if reference:
		destination="res://../tools/cache/ramayana-human/reference/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination))
	var figure: Node3D = load("res://assets/performance/rayan.glb").instantiate()
	root.add_child(figure)
	rig = figure.find_children("*","Skeleton3D",true,false)[0]
	source = load("res://assets/performance/shore_motion.res")
	var keep := {"Idle":"Breathe", "Idle_LookAround":"Listen", "Walk_Fwd":"Walk", "Jog_Fwd":"Run", "Idle_Talking":"Speak"}
	for id in source.get_animation_list():
		var clip := source.get_animation(id)
		var feet := {}
		for side in ["l","r"]:
			var lo := INF
			var hi := -INF
			for k in range(0, ceili(clip.length*30)+1, 3):
				sample_rig(clip, minf(clip.length, k/30.0))
				var y := joint("ball_"+side).y
				lo = minf(lo,y)
				hi = maxf(hi,y)
			feet[side] = [snappedf(lo,.001),snappedf(hi,.001)]
		var reason := "Outside the actions in the first three chapters."
		if keep.has(id):
			var selected := author_run(clip) if id=="Jog_Fwd" else clip.duplicate(true) as Animation
			selected.loop_mode = Animation.LOOP_LINEAR
			library.add_animation(keep[id],selected)
			reason = "Retain %s on the fitted woodland rig." % keep[id]
			if id=="Jog_Fwd": reason="Retain the upper-body cadence. Rebuild the legs to place both soles over the new running stride."
		elif str(id).begins_with("Sword") or str(id).begins_with("Shield"):
			reason = "Weapon hand and silhouette belong to the court duel."
		elif str(id).begins_with("Walk") or str(id).begins_with("Jog"):
			reason = "The tracker turns into travel. This strafe or reverse cycle is unused."
		elif id in ["Turn90_L","Turn90_R"]: reason = "Fixed turn length conflicts with the direction-controlled tracking camera."
		elif id in ["Sprint","Sprint_Enter","Sprint_Exit"]: reason = "Pace exceeds the deer's first reveal distance."
		elif id == "Interact": reason = "Reach ends at a generic point. The ceremonial lift needs two-hand contact."
		audit.append({"clip":str(id),"seconds":clip.length,"ball_height_range_m":feet,"decision":reason})
	sample_rig(source.get_animation("Idle"),0)
	for side in ["l","r"]:
		stance[side]=joint("foot_"+side)
		soles[side]=(sole(side,true)+sole(side,false))*.5
	for action in ["WoodlandShot","ShivaLift"]:
		library.add_animation(action, author(action))
	library.add_animation("ReadTrail",author_read())
	for id in library.get_animation_list(): bake_cloth(library.get_animation(id),id)
	compact(library)
	var err := ResourceSaver.save(library, destination+"archer_motion.res",ResourceSaver.FLAG_COMPRESS)
	var film_library:=AnimationLibrary.new()
	for id in ["Breathe","Walk","Listen","Speak"]: film_library.add_animation(id,library.get_animation(id))
	for id in ["GoldInLeaves","OfferPalm","KeepWatch","HearCry","WayAhead","BearSandals","RecallPromise","AskMercy"]:
		var take:=author_acting(id)
		bake_cloth(take,id)
		film_library.add_animation(id,take)
	compact(film_library)
	if ResourceSaver.save(film_library,destination+"court_motion.res",ResourceSaver.FLAG_COMPRESS)!=OK: err=ERR_CANT_CREATE
	var vanara_library:=AnimationLibrary.new()
	for id in ["SeaBalance","RoofRun","LedgeLeap","LedgeReach","WallVault"]:
		vanara_library.add_animation(id,author_vanara(id))
	compact(vanara_library)
	if ResourceSaver.save(vanara_library,destination+"vanara_motion.res",ResourceSaver.FLAG_COMPRESS)!=OK: err=ERR_CANT_CREATE
	if reference:
		quit(1 if err!=OK else 0)
		return
	var report := FileAccess.open("res://../source_assets/ramayana-motion-audit.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"sample_rate_hz":30,"compressed_tracks":compression,"original_clips":audit,"authored_anchor_m":contacts,"planted_ankle_max_error_m":foot_error},"  "))
	report.close()
	print("Baked ",library.get_animation_list()," max planted ankle deviation ",foot_error)
	quit(1 if err!=OK else 0)

func compact(bank: AnimationLibrary) -> void:
	if reference: return
	for id in bank.get_animation_list():
		var clip:=bank.get_animation(id)
		if clip.track_is_compressed(0): continue
		var before:=0
		for track in clip.get_track_count(): before+=clip.track_get_key_count(track)
		clip.optimize(.0004,.0004,6)
		var after:=0
		for track in clip.get_track_count(): after+=clip.track_get_key_count(track)
		var timebase:=600 if id in ["Walk","Run","RoofRun"] else 240
		# A short take fits on one page so interpolating a planted limb never crosses a compressed page boundary.
		clip.compress(262144,timebase,4.)
		compression[id]={"authored_keys":before,"retained_keys":after,"timebase_hz":timebase}

func bake_cloth(clip: Animation,id: String) -> void:
	# The tails share the pelvis rest axes. Bake their delayed response in that
	# reference frame, with a different lag and wind exposure at each attachment.
	var axes:=rig.get_bone_global_rest(rig.find_bone("pelvis")).basis.orthonormalized().inverse()
	for i in 4:
		var track:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath("Skeleton3D:"+["SashRoot","SashMiddle","SashFold","SashHem"][i]))
		for k in ceili(clip.length*24)+1:
			var t:=minf(clip.length,k/24.)
			var p:=TAU*t/clip.length
			var lag:=i*.42
			var strength:=.48+float(i)*.24
			var swing:=0.
			var side:=0.
			match id:
				"Walk","Run":
					var stride:=1.50 if id=="Run" else .8
					swing=(.095+.082*sin(p*2.-lag)+.052*cos(p-lag))*stride*strength
					side=.082*sin(p-lag)*stride*strength
				"WoodlandShot","ShivaLift":
					var loose_at:=RELEASE if id=="WoodlandShot" else 3.22
					var recoil:=maxf(0.,t-loose_at-i*.03)
					swing=.08*sin(PI*smoothstep(.0,.65,t-i*.025))+.075*exp(-6.*recoil)*sin(17.*recoil)
					side=-.067*sin(PI*smoothstep(.12,1.75,t-i*.05))
				_:
					swing=.025*sin(p-lag)*strength
					side=.012*cos(p-lag)
			var q:=Quaternion(axes*Vector3.RIGHT,swing)*Quaternion(axes*Vector3.BACK,side)
			clip.rotation_track_insert_key(track,t,q.normalized())

# Sole landmarks come from the fitted mesh, distal to the skeletal ankle.
func sole(side: String,heel: bool) -> Vector3:
	var x:=1. if side=="l" else -1.
	var offset:=Vector3(x*.01033,.095269,.040624) if heel else Vector3(x*.011429,.067844,-.020277)
	return rig.get_bone_global_pose(rig.find_bone(("foot_" if heel else "ball_")+side))*offset

func plant_sole(side: String,goal: Vector3,tilt: float,pole: Vector3) -> void:
	var line:=sole(side,false)-sole(side,true)
	global_turn("foot_"+side,Vector3.RIGHT,atan2(line.y,hypot2(line.x,line.z))-tilt)
	var heel:=sole(side,true)
	var toe:=sole(side,false)
	var under:=(heel+toe)*.5
	under.y=minf(heel.y,toe.y)
	var ankle:=rig.find_bone("foot_"+side)
	var target:=rig.get_bone_global_pose(ankle).origin+goal-under
	solver.solve(rig,rig.find_bone("thigh_"+side),rig.find_bone("calf_"+side),ankle,target,1.,pole)

func hypot2(a: float,b: float) -> float:
	return Vector2(a,b).length()

func running_legs(phase: float,vanara: bool) -> void:
	var y:=joint("pelvis").y
	var base:=.814 if vanara else .871
	var bob:=.043 if vanara else .047
	translate_joint("pelvis",Vector3(0,base+bob*cos(TAU*(phase-.30)*2.)-y,0))
	for j in 2:
		var side: String=["l","r"][j]
		var sx:=1. if j==0 else -1.
		var p:=fposmod(phase-.065+.5*j,1.)
		var duty:=.41 if vanara else .42
		var stride:=2.76 if vanara else 2.88
		var lift:=0.
		var z:=stride*(duty*.5-p)
		var tilt:=lerpf(.14,-.31,smoothstep(.08,duty,p))
		if p>=duty:
			var swing:=(p-duty)/(1.-duty)
			lift=(.251 if vanara else .232)*pow(sin(PI*swing),1.27)
			z=lerpf(-stride*duty*.5,stride*duty*.5,smoothstep(0.,1.,swing))
			tilt=lerpf(-.31,.14,smoothstep(.0,.69,swing))-.29*sin(PI*swing)
		plant_sole(side,Vector3(sx*(.147+.022*lift),.012+lift,.081+z),tilt,Vector3(sx*.28,-.24,.97))

func author_run(original: Animation) -> Animation:
	var clip:=Animation.new()
	clip.length=.75
	for i in rig.get_bone_count():
		for kind in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
			var tr:=clip.add_track(kind)
			clip.track_set_path(tr,NodePath("Skeleton3D:"+str(rig.get_bone_name(i))))
	for k in 26:
		var phase:=k/25.
		var t:=phase*clip.length
		sample_rig(original,minf(original.length,phase*original.length))
		running_legs(phase,false)
		for i in rig.get_bone_count():
			clip.rotation_track_insert_key(i*2,t,rig.get_bone_pose_rotation(i))
			clip.position_track_insert_key(i*2+1,t,rig.get_bone_pose_position(i))
	return clip

func author_vanara(id: String) -> Animation:
	var catching:=id=="LedgeReach"
	var leap:=id in ["LedgeLeap","LedgeReach"]
	var vault:=id=="WallVault"
	var running:=id=="RoofRun"
	var clip:=Animation.new()
	clip.length=2.20 if leap else (1.02 if vault else (.86 if running else 3.6))
	clip.loop_mode=Animation.LOOP_NONE if leap or vault else Animation.LOOP_LINEAR
	var original:=source.get_animation("Jog_Fwd" if running else "Idle")
	for i in rig.get_bone_count():
		for kind in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
			var track:=clip.add_track(kind)
			clip.track_set_path(track,NodePath("Skeleton3D:"+str(rig.get_bone_name(i))))
	var tail_tracks: Array[int]=[]
	for i in 8:
		var index:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(index,NodePath("Skeleton3D:Tail%02d"%i))
		tail_tracks.append(index)
	var axis:=rig.get_bone_global_rest(rig.find_bone("pelvis")).basis.orthonormalized().inverse()
	for frame in ceili(clip.length*30)+1:
		var t:=minf(clip.length,frame/30.)
		var phase:=t/clip.length
		sample_rig(original,minf(original.length,phase*original.length))
		var gather:=smoothstep(.02,.37,t)*(1.-smoothstep(.38,.59,t)) if leap else 0.
		var flight:=smoothstep(.48,.83,t)*(1.-smoothstep(1.10,1.46,t)) if leap else 0.
		var reach:=smoothstep(.61,.97,t)*(1. if catching else (1.-smoothstep(1.24,1.64,t))) if leap else 0.
		var compress:=smoothstep(1.18,1.51,t)*(1.-smoothstep(1.57,2.19,t)) if leap and not catching else 0.
		if vault:
			reach=1.-smoothstep(.27,.99,t)
			compress=sin(PI*smoothstep(.16,1.02,t))
		var plant:=.075 if not leap and not vault else .060+.194*gather+.325*compress
		translate_joint("pelvis",Vector3(.014*sin(phase*TAU),-plant,.034-.063*gather+.079*compress))
		global_turn("spine_01",Vector3.RIGHT,.13+gather*.24+reach*.16+compress*.36)
		global_turn("spine_02",Vector3.RIGHT,.055+flight*.11)
		if leap and not catching:
			global_turn("spine_03",Vector3.UP,.17*flight-.075*compress)
			global_turn("spine_01",Vector3.BACK,-.085*flight+.10*compress)
		global_turn("neck_01",Vector3.RIGHT,-.10-.24*compress)
		global_turn("Head",Vector3.RIGHT,.06*(1.-reach)-.17*reach-.11*gather)
		if not running:
			for sign_index in 2:
				var side: String=["l","r"][sign_index]
				var sign_x:=1. if sign_index==0 else -1.
				var foot: Vector3=stance[side]
				foot+=Vector3(sign_x*.036, .015,sign_x*.074)
				var tuck:=flight
				if leap and not catching:
					tuck=smoothstep(.48,.83,t)*(1.-smoothstep(1.04,1.27 if sign_index==0 else 1.35,t))
				foot+=Vector3(sign_x*.03,.17*tuck+(1.-sign_x)*.032*tuck,(-.35 if sign_index==0 else -.52)*tuck)
				if leap and not catching:
					var final_step:=smoothstep(1.03,1.29,t)
					foot.z+=lerpf(.105*reach,.053*sign_x,final_step)
					foot.y+=.051*smoothstep(1.12,1.24,t)*(1.-smoothstep(1.27,1.43,t)) if sign_x<0. else 0.
				else: foot.z+=.17*reach
				if vault:
					foot.y+=(.25 if sign_index==0 else .13)*sin(PI*smoothstep(.08,.97,t))
					foot.z+=.17*sin(PI*smoothstep(.16,.88,t))-.11*(1.-smoothstep(.22,.63,t))
				var sole_goal: Vector3=soles[side]+foot-Vector3(stance[side])
				sole_goal.y=.010+foot.y-Vector3(stance[side]).y-.015
				var roll:=-.26*sin(PI*smoothstep(.33,.76,t)) if leap else 0.
				if leap and not catching:
					roll+=.10*sin(PI*smoothstep(1.14,1.51,t))
				if vault and sign_index==0:
					var heel_over:=smoothstep(.20,.56,t)*(1.-smoothstep(.69,1.02,t))
					sole_goal.y+=.404*heel_over
					sole_goal.z+=.18*heel_over
				plant_sole(side,sole_goal,roll,Vector3(sign_x*.31,-.4,.90))
				var palm:=Vector3(sign_x*(.32 if sign_x>0. else .29),.91+sign_x*.037,.14+sign_x*.049)
				palm+=Vector3(sign_x*.01,-.14*gather,-.26*gather)
				palm=palm.lerp(Vector3(sign_x*(.305 if catching else .32),1.46,.49 if catching else .66),reach)
				if leap and not catching:
					var reaching_palm:=Vector3(.24,1.43,.57) if side=="l" else Vector3(-.39,1.03,.08)
					palm=palm.lerp(reaching_palm,flight)
				var balancing_palm:=Vector3(.36,.54,.31) if side=="l" else Vector3(-.29,.62,.47)
				palm=palm.lerp(balancing_palm,compress)
				if vault:
					palm=Vector3(sign_x*.305,lerpf(1.46,.56,smoothstep(0.,.73,t)),lerpf(.49,.31,smoothstep(0.,.76,t)))
					palm=palm.lerp(Vector3(sign_x*.37,.91,.15),smoothstep(.72,1.02,t))
				var palm_basis:=Basis.from_euler(Vector3(1.12-.93*reach,sign_x*.22,-sign_x*.43))
				hand(side,palm,palm_basis,Vector3(sign_x*.82,.1,-.54),.78 if not leap and not vault else 1.)
		else:
			var sway:=sin(phase*TAU)
			running_legs(phase,true)
			global_turn("spine_03",Vector3.UP,.12*sway)
			global_turn("upperarm_l",Vector3.RIGHT,.18+.10*sway)
			global_turn("upperarm_r",Vector3.RIGHT,.18-.10*sway)
		for i in rig.get_bone_count():
			clip.rotation_track_insert_key(i*2,t,rig.get_bone_pose_rotation(i))
			clip.position_track_insert_key(i*2+1,t,rig.get_bone_pose_position(i))
		for i in 8:
			var delay:=.038*i
			var swing:=.053*sin(phase*TAU-i*.34)
			var sideways: float=(.081 if running else .043)*sin(phase*TAU-i*.38+.2)
			if leap:
				var tt:=t-delay
				swing=.105*sin(PI*smoothstep(.04,.63,tt))-.11*sin(PI*smoothstep(.51,1.30,tt))+.152*sin(PI*smoothstep(1.18,2.08,tt))
				sideways=.075*sin(PI*smoothstep(.17,1.58,tt))
			var q: Quaternion=Quaternion(axis*Vector3.RIGHT,swing)*Quaternion(axis*Vector3.UP,sideways)
			clip.rotation_track_insert_key(tail_tracks[i],t,q.normalized())
	return clip

func sample_rig(clip: Animation,t: float) -> void:
	for bone in rig.get_bone_count():
		rig.set_bone_pose_rotation(bone,clip.rotation_track_interpolate(bone*2,t))
		rig.set_bone_pose_position(bone,clip.position_track_interpolate(bone*2+1,t))
	rig.force_update_all_bone_transforms()

func joint(tag: String) -> Vector3:
	return rig.get_bone_global_pose(rig.find_bone(tag)).origin

func translate_joint(tag: String,rig_delta: Vector3) -> void:
	var i:=rig.find_bone(tag)
	var parent:=rig.get_bone_parent(i)
	var local_delta:=rig.get_bone_global_pose(parent).basis.inverse()*rig_delta if parent>=0 else rig_delta
	rig.set_bone_pose_position(i,rig.get_bone_pose_position(i)+local_delta)
	rig.force_update_all_bone_transforms()

func global_turn(tag: String, axis: Vector3, angle: float) -> void:
	var i := rig.find_bone(tag)
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(i,(parent.inverse()*Quaternion(axis,angle)*parent*rig.get_bone_pose_rotation(i)).normalized())
	rig.force_update_all_bone_transforms()

func hand(side: String, point: Vector3, basis: Basis, guide: Vector3, weight: float) -> void:
	var upper := rig.find_bone("upperarm_"+side)
	var elbow := rig.find_bone("lowerarm_"+side)
	var end := rig.find_bone("hand_"+side)
	var original := rig.get_bone_global_pose(end)
	var final_q := original.basis.get_rotation_quaternion().slerp(basis.get_rotation_quaternion(),weight)
	var palm := LEFT_CONTACT if side=="l" else RIGHT_CONTACT
	var wrist := original.origin.lerp(point - Basis(final_q)*palm,weight)
	solver.solve(rig,upper,elbow,end,wrist,1,guide)
	rig.set_bone_pose_rotation(end,(rig.get_bone_global_pose(elbow).basis.get_rotation_quaternion().inverse()*final_q).normalized())
	rig.force_update_all_bone_transforms()

func author_read() -> Animation:
	var clip:=Animation.new()
	clip.length=1.86
	var idle:=source.get_animation("Idle")
	for i in rig.get_bone_count():
		for kind in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
			var tr:=clip.add_track(kind)
			clip.track_set_path(tr,NodePath("Skeleton3D:"+str(rig.get_bone_name(i))))
	for k in ceili(clip.length*30)+1:
		var t:=minf(clip.length,k/30.)
		var low:=smoothstep(.03,.73,t)*(1.-smoothstep(1.08,1.85,t))
		var reach:=smoothstep(.22,.88,t)*(1.-smoothstep(1.14,1.71,t))
		sample_rig(idle,fposmod(.44+t*.74,idle.length))
		# Transfer weight onto the advanced left foot. The right knee folds down towards the soil.
		translate_joint("pelvis",Vector3(-.025,-.494,.101)*low)
		global_turn("pelvis",Vector3.RIGHT,.24*low)
		global_turn("pelvis",Vector3.BACK,.09*low)
		global_turn("spine_01",Vector3.RIGHT,.79*low)
		global_turn("spine_02",Vector3.RIGHT,.54*low)
		global_turn("spine_03",Vector3.UP,-.13*low)
		global_turn("spine_03",Vector3.BACK,.29*low)
		global_turn("neck_01",Vector3.RIGHT,-.21*low)
		global_turn("Head",Vector3.UP,-.17*low)
		for side in ["l","r"]:
			var plant: Vector3=soles[side]
			var target:=Vector3(.218,.008,.349) if side=="l" else Vector3(-.167,.010,-.287)
			plant.y=.011
			var place:=smoothstep(.01,.26,t)*(1.-smoothstep(1.64,1.85,t)) if side=="l" else smoothstep(.19,.56,t)*(1.-smoothstep(1.32,1.61,t))
			var step:=plant.lerp(target,place)
			step.y+=.037*sin(place*PI)
			var pole:=Vector3(.14,-.13,.63) if side=="l" else Vector3(-.015,-.42,.11)
			plant_sole(side,step,-.90*low if side=="r" else 0.,pole)
		hand("r",Vector3(-.167,.041,.378+.039*smoothstep(.79,1.17,t)),Basis.from_euler(Vector3(2.68,.12,.16)),Vector3(-.36,-.18,.09),reach)
		hand("l",Vector3(.29,.505,.155),Basis.from_euler(Vector3(1.12,.14,-.67)),Vector3(.61,-.21,-.12),low)
		for i in rig.get_bone_count():
			var tag:=str(rig.get_bone_name(i))
			if tag.ends_with("_r") and tag.get_slice("_",0) in ["index","middle","ring","pinky","thumb"]:
				var open:=rig.get_bone_rest(i).basis.get_rotation_quaternion()
				rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(open,.96*reach))
		for i in rig.get_bone_count():
			clip.rotation_track_insert_key(i*2,t,rig.get_bone_pose_rotation(i))
			clip.position_track_insert_key(i*2+1,t,rig.get_bone_pose_position(i))
	return clip

func author_acting(id: String) -> Animation:
	var clip:=Animation.new()
	clip.length=7. if id=="BearSandals" else 4.6
	var idle:=source.get_animation("Idle")
	var closed:=source.get_animation("Sword_Idle")
	for i in rig.get_bone_count():
		for kind in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
			var track:=clip.add_track(kind)
			clip.track_set_path(track,NodePath("Skeleton3D:"+str(rig.get_bone_name(i))))
	for k in range(ceili(clip.length*30)+1):
		var t:=minf(clip.length,k/30.)
		sample_rig(idle,fposmod(.56+t*.80,idle.length))
		var recognise:=smoothstep(.13,.61,t)
		var lift:=smoothstep(.38,1.25,t)
		var relax:=smoothstep(2.52,4.41,t)
		var reach:=lift*(1.-relax)
		var gaze:=recognise*(1.-.88*relax)
		var turn:=.25 if id in ["GoldInLeaves","WayAhead"] else (-.37 if id=="HearCry" else .14)
		global_turn("spine_02",Vector3.UP,turn*reach*.33)
		global_turn("spine_03",Vector3.UP,turn*reach*.29)
		global_turn("neck_01",Vector3.UP,turn*gaze*.36)
		global_turn("Head",Vector3.UP,turn*gaze*.74)
		global_turn("Head",Vector3.RIGHT,(-.07 if id=="HearCry" else .043)*gaze)
		var pad:=Vector3(.29,1.32,.34)
		var pose:=Basis.from_euler(Vector3(.72,.12,-.70))
		match id:
			"GoldInLeaves","WayAhead":
				pad=Vector3(.43,1.415,.49)
				pose=Basis.from_euler(Vector3(.82,.38,-.73))
			"OfferPalm":
				pad=Vector3(.185,1.13,.38)
				pose=Basis.from_euler(Vector3(1.45,.24,-.24))
			"KeepWatch":
				pad=Vector3(.17,1.35,.13)
				pose=Basis.from_euler(Vector3(.37,-.22,-1.07))
			"HearCry":
				pad=Vector3(.20,1.21,.19)
				reach*=.54
			"RecallPromise":
				pad=Vector3(.13,1.355,.185)
				pose=Basis.from_euler(Vector3(.82,-.36,-.84))
				var answer:=smoothstep(.58,1.23,t)*(1.-smoothstep(2.46,3.81,t))
				hand("r",Vector3(.065,1.33+.018*sin(PI*answer),.222),Basis.from_euler(Vector3(.86,.42,.92)),Vector3(-.65,-.21,-.05),answer)
				global_turn("Head",Vector3.RIGHT,.14*reach-.22*answer)
			"AskMercy":
				pad=Vector3(.145,1.305,.306)
				pose=Basis.from_euler(Vector3(1.43,.36,-.37))
				translate_joint("spine_02",Vector3(0.,-.009,.015)*reach)
				global_turn("Head",Vector3.RIGHT,.087*reach)
				hand("r",Vector3(-.15,1.288,.262),Basis.from_euler(Vector3(1.24,-.29,.49)),Vector3(-.54,-.43,-.15),reach*.91)
			"BearSandals":
				var offering:=smoothstep(.38,2.23,t)
				var height:=1.243+.065*offering+.004*sin(t*1.4)
				var depth:=.219+.080*offering
				pad=Vector3(.087,height+.003,depth)
				pose=Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
				hand("r",Vector3(-.087,height-.003,depth+.007),Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT),Vector3(-.58,-.46,.09),1.)
				global_turn("Head",Vector3.RIGHT,.14*(1.-offering)-.038*offering)
				reach=1.
		hand("l",pad,pose,Vector3(.60,-.47,-.13),reach)
		for i in rig.get_bone_count():
			var bone:=str(rig.get_bone_name(i))
			if id in ["BearSandals","AskMercy","RecallPromise"] and bone.get_slice("_",0) in ["middle","pinky","ring","thumb","index"]:
				var open_pose:=rig.get_bone_rest(i).basis.get_rotation_quaternion()
				var curl:=.13 if id=="BearSandals" else (.23 if id=="RecallPromise" and not bone.begins_with("index") else .08)
				var natural:=open_pose.slerp(closed.rotation_track_interpolate(i*2,.25),curl)
				rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(natural,.96 if id=="BearSandals" else reach))
			if id in ["GoldInLeaves","WayAhead"] and bone.ends_with("_l") and bone.get_slice("_",0) in ["middle","pinky","ring","thumb"]:
				rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(closed.rotation_track_interpolate(i*2,.25),reach*.77))
			clip.rotation_track_insert_key(i*2,t,rig.get_bone_pose_rotation(i))
			clip.position_track_insert_key(i*2+1,t,rig.get_bone_pose_position(i))
	return clip

func author(action: String) -> Animation:
	var ritual := action=="ShivaLift"
	var length := 4.3 if ritual else 2.63
	var clip := Animation.new()
	clip.length=length
	var idle := source.get_animation("Idle")
	var curl := source.get_animation("Sword_Idle")
	for i in rig.get_bone_count():
		for kind in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
			var track := clip.add_track(kind)
			clip.track_set_path(track,NodePath("Skeleton3D:"+str(rig.get_bone_name(i))))
	var frames := ceili(length*30)
	for k in range(frames+1):
		var t := minf(k/30.0,length)
		var clock := t if not ritual else remap(clampf(t,.85,3.22),.85,3.22,0,RELEASE)+maxf(t-3.22,0.0)
		var take := smoothstep(.02,.75,clock)
		var draw := smoothstep(.62,FULL,clock)
		var recover := smoothstep(RELEASE+.13,RELEASE+.80,clock)
		var effort := take*(1.0-recover)
		var anchor := draw*(1.0-recover)
		# Compress breathing into a three-frame stillness before release.
		var breath_clock := lerpf(.13+t,.13+FULL,smoothstep(1.28,FULL,clock)*(1.0-recover))
		sample_rig(idle,fposmod(breath_clock,idle.length))
		var crouch := (smoothstep(0,.43,t)*(1.-smoothstep(.68,1.85,t)) if ritual else .0)
		translate_joint("pelvis",Vector3(-.017*effort,-.037*effort-.21*crouch,.027*effort))
		global_turn("pelvis",Vector3.UP,-.22*effort)
		global_turn("spine_01",Vector3.UP,-.20*effort)
		global_turn("spine_02",Vector3.UP,-.25*effort)
		global_turn("spine_03",Vector3.UP,-.23*effort)
		global_turn("spine_02",Vector3.RIGHT,.25*crouch)
		global_turn("neck_01",Vector3.UP,.45*effort)
		global_turn("Head",Vector3.UP,.43*effort)
		global_turn("Head",Vector3.RIGHT,-.08*anchor+.16*crouch)
		global_turn("clavicle_l",Vector3.UP,-.19*anchor)
		global_turn("clavicle_r",Vector3.UP,-.24*anchor)
		for side in ["l","r"]:
			var plant: Vector3 = stance[side]
			var place := smoothstep(.03,.42,clock)
			if side=="l": plant += Vector3(.025*place,.026*sin(place*PI),.084*place)
			solver.solve(rig,rig.find_bone("thigh_"+side),rig.find_bone("calf_"+side),rig.find_bone("foot_"+side),plant,1.,Vector3(.30 if side=="l" else -.3,-.6,.8))
			if clock>.46: foot_error=maxf(foot_error,joint("foot_"+side).distance_to(plant))
		# Grip and nock are authored in rig space. Both hands make contact
		# before the shoulders rotate open and the string hand travels to the face.
		var pickup := Vector3(.12,.69,.31)
		var left := Vector3(.135,1.21,.35).lerp(Vector3(.085,1.435,.61),draw)
		var right := left + Vector3(-.035,-.012,-.17)
		right=right.lerp(Vector3(-.107,1.504,.078),draw)
		var loose := smoothstep(RELEASE,RELEASE+.095,clock)
		right+=Vector3(-.038,.009,-.095)*loose
		left+=Vector3(.008,-.015,.017)*sin(PI*smoothstep(RELEASE,RELEASE+.28,clock))
		if ritual:
			var lifted := smoothstep(.68,1.87,t)
			left=pickup.lerp(left,lifted)
			right=(pickup+Vector3(-.22,.035,.01)).lerp(right,lifted)
			effort=maxf(effort,smoothstep(.05,.55,t)*(1.-recover))
		var left_basis := Basis.from_euler(Vector3(.26,-.16,-1.26))
		var right_basis := Basis.from_euler(Vector3(1.36,-.52,.38))
		hand("l",left,left_basis,Vector3(.8,-.42,-.1),effort)
		var reach_weight:=effort
		if not ritual and t<.74:
			var retrieve:=smoothstep(.0,.29,t)*(1.-smoothstep(.30,.74,t))
			var quiver_nock:=Vector3(-.309,1.705,-.164)
			var pass_cheek:=quiver_nock.lerp(Vector3(-.27,1.66,.18),smoothstep(.29,.54,t))
			right=right.lerp(pass_cheek,retrieve)
			right_basis=right_basis.slerp(Basis.from_euler(Vector3(.23,-.68,.63)),retrieve)
			reach_weight=maxf(effort,smoothstep(0.,.26,t))
		hand("r",right,right_basis,Vector3(-.85,.22,-.74),reach_weight)
		for bone in rig.get_bone_count():
			var tag := String(rig.get_bone_name(bone))
			if tag.get_slice("_",0) in ["thumb","index","middle","ring","pinky"]:
				var grip := .86*effort
				if tag.ends_with("_r"): grip*=1.-loose*.9
				var q:=rig.get_bone_pose_rotation(bone)
				rig.set_bone_pose_rotation(bone,q.slerp(curl.rotation_track_interpolate(bone*2,.28),grip))
			clip.rotation_track_insert_key(bone*2,t,rig.get_bone_pose_rotation(bone))
			clip.position_track_insert_key(bone*2+1,t,rig.get_bone_pose_position(bone))
		if absf(clock-FULL)<.019:
			var lp := rig.get_bone_global_pose(rig.find_bone("hand_l"))*LEFT_CONTACT
			var rp := rig.get_bone_global_pose(rig.find_bone("hand_r"))*RIGHT_CONTACT
			contacts.append({"action":action,"seconds":t,"grip_error_m":lp.distance_to(left),"draw_hand_error_m":rp.distance_to(right)})
	return clip
