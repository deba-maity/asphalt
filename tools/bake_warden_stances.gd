extends SceneTree

# Offline pose authoring on the very same 65-bone rig that holds the sword.
# Shoulder and hand targets follow the moving chest. The result is sampled
# through the ordinary animation library with no arm IK cost during gameplay.
const DEST := "res://assets/performance/warden_stances.res"
const TOOL := Transform3D(Basis(Vector3(1,0,0),-PI/2),Vector3(0,.055,.025))
var rig: Skeleton3D
var library: AnimationLibrary
var arm := PerformanceFeet.new()
var worst_error := 0.0

func _initialize() -> void: call_deferred("bake")

func bake() -> void:
	var character := load("res://assets/performance/warden.glb").instantiate() as Node3D
	root.add_child(character)
	rig = character.find_children("*","Skeleton3D",true,false)[0]
	library = load("res://assets/performance/shore_motion.res")
	var unique := AnimationLibrary.new()
	for name_ in ["Warden_HighWatch","Warden_LowWatch","Warden_Oath"]:
		unique.add_animation(name_,perform(name_))
	unique.add_animation("Warden_Cleave",cleave(false))
	unique.add_animation("Warden_Cleave_Rec",cleave(true))
	var result := ResourceSaver.save(unique,DEST,ResourceSaver.FLAG_COMPRESS)
	print("WARDEN STANCES ",unique.get_animation_list()," greatest hand placement error ",worst_error)
	quit(1 if result!=OK or worst_error>.002 else 0)

func perform(name_: String) -> Animation:
	var salute := name_=="Warden_Oath"
	var low := name_=="Warden_LowWatch"
	var duration := 1.50 if salute else (2.60 if low else 3.20)
	var clip := Animation.new()
	clip.length=duration
	clip.loop_mode=Animation.LOOP_NONE if salute else Animation.LOOP_LINEAR
	for bone in rig.get_bone_count():
		for kind in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
			var track := clip.add_track(kind)
			clip.track_set_path(track,NodePath("Skeleton3D:"+rig.get_bone_name(bone)))
	var rest := library.get_animation("Sword_Idle")
	var pelvis := rig.find_bone("pelvis")
	for frame in range(roundi(duration*30)+1):
		var time := frame/30.0
		var cycle := time/duration
		var phase := TAU*cycle
		var sample_at := rest.length*cycle
		for bone in rig.get_bone_count():
			rig.set_bone_pose_rotation(bone,rest.rotation_track_interpolate(2*bone,sample_at))
			rig.set_bone_pose_position(bone,rest.position_track_interpolate(2*bone+1,sample_at))
		rig.force_update_all_bone_transforms()
		lift_visage(-.13 if not low else -.079)
		var shoulders := shoulder_frame()
		var hand := Vector3(.049,-.143+.008*sin(phase),.222)
		var line := Vector3(.53,.78+.038*sin(phase),.35)
		if low:
			hand=Vector3(-.064,-.198+.007*sin(phase),.276)
			line=Vector3(-.72,.13+.035*cos(phase),.65)
		elif salute:
			var lift := smoothstep(.04,.43,cycle)
			var return_to_watch := smoothstep(.61,.96,cycle)
			hand=Vector3(-.08,-.195,.245).lerp(Vector3(.040,-.097,.233),lift).lerp(hand,return_to_watch)
			line=Vector3(-.63,-.34,.70).lerp(Vector3(.018,.977,.18),lift).lerp(line,return_to_watch)
		hold_blade(shoulders,hand,line)
		for bone in rig.get_bone_count():
			clip.rotation_track_insert_key(2*bone,time,rig.get_bone_pose_rotation(bone))
			if frame==0 or bone==pelvis: clip.position_track_insert_key(2*bone+1,time,rig.get_bone_pose_position(bone))
	return clip

func shoulder_frame() -> Basis:
	var lateral := (position("upperarm_l")-position("upperarm_r")).normalized()
	var forward := lateral.cross(Vector3.UP).normalized()
	return Basis(lateral,forward.cross(lateral),forward)

func hold_blade(shoulders: Basis, hand: Vector3, line: Vector3) -> void:
	var middle := (position("upperarm_l")+position("upperarm_r"))*.5
	var grip := middle+shoulders*hand
	var blade_y := -(shoulders*line).normalized()
	var forward := shoulders.z
	var blade_z := (forward-blade_y*forward.dot(blade_y)).normalized()
	var blade := Transform3D(Basis(blade_y.cross(blade_z),blade_y,blade_z),grip)
	var right_hand := blade*TOOL.affine_inverse()
	var left_basis := blade.basis*Basis(Vector3.UP,-2.61)*TOOL.basis.inverse()
	var left_hand := Transform3D(left_basis,blade*Vector3(0,.120,0)-left_basis*Vector3(0,.052,.018))
	support("r",right_hand,shoulders*Vector3(-.68,-.63,-.22))
	support("l",left_hand,shoulders*Vector3(.70,-.62,-.12))
	curl_left_glove()

func cleave(recovery: bool) -> Animation:
	# The Warden gathers the hilt under his right shoulder, opens his off
	# hand into the sweep, then catches the pommel again on the way back.
	# The central cut keeps every original key and its measured blade path.
	var source := library.get_animation("Sword_Heavy_A_Rec" if recovery else "Sword_Heavy_A")
	var clip := source.duplicate() as Animation
	var work := PackedInt32Array()
	for bone in rig.get_bone_count():
		var tag := String(rig.get_bone_name(bone))
		if tag.get_slice("_",0) in ["upperarm","lowerarm","hand"] or (tag.ends_with("_l") and tag.get_slice("_",0) in ["thumb","index","middle","ring","pinky"]):
			work.append(bone)
	for key in source.track_get_key_count(0):
		var t := source.track_get_key_time(0,key)
		var weight := smoothstep(.27,.83,t) if recovery else 1.0-smoothstep(.19,.36,t)
		if weight < .0001: continue
		for bone in rig.get_bone_count():
			rig.set_bone_pose_rotation(bone,source.rotation_track_interpolate(2*bone,t))
			rig.set_bone_pose_position(bone,source.position_track_interpolate(2*bone+1,t))
		rig.force_update_all_bone_transforms()
		var raised := 1.0-smoothstep(.52,.86,t) if recovery else smoothstep(.015,.22,t)
		var hand := Vector3(.049,-.143,.222).lerp(Vector3(-.034,-.043,.185),raised)
		var line := Vector3(.53,.78,.35).lerp(Vector3(-.39,.85,-.35),raised)
		hold_blade(shoulder_frame(),hand,line)
		for bone in work:
			var original := source.rotation_track_interpolate(bone*2,t)
			clip.track_set_key_value(bone*2,key,original.slerp(rig.get_bone_pose_rotation(bone),weight))
	return clip

func position(tag: String) -> Vector3:
	return rig.get_bone_global_pose(rig.find_bone(tag)).origin

func support(side: String, desired: Transform3D, pole: Vector3) -> void:
	var upper := rig.find_bone("upperarm_"+side)
	var lower := rig.find_bone("lowerarm_"+side)
	var hand := rig.find_bone("hand_"+side)
	arm.solve(rig,upper,lower,hand,desired.origin,1.0,pole)
	var parent := rig.get_bone_global_pose(lower).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(hand,(parent.inverse()*desired.basis.get_rotation_quaternion()).normalized())
	rig.force_update_all_bone_transforms()
	worst_error=maxf(worst_error,rig.get_bone_global_pose(hand).origin.distance_to(desired.origin))

func lift_visage(pitch: float) -> void:
	var head := rig.find_bone("Head")
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(head)).basis
	var desired := Basis(Vector3.RIGHT,pitch)*rig.get_bone_global_pose(head).basis
	rig.set_bone_pose_rotation(head,(parent.inverse()*desired).get_rotation_quaternion())
	rig.force_update_all_bone_transforms()

func curl_left_glove() -> void:
	var mirror := Basis.from_scale(Vector3(-1,1,1))
	for left in rig.get_bone_count():
		var tag := String(rig.get_bone_name(left))
		if not tag.ends_with("_l") or not tag.get_slice("_",0) in ["index","middle","ring","pinky","thumb"]: continue
		var right := rig.find_bone(tag.trim_suffix("_l")+"_r")
		var rest_r := rig.get_bone_rest(right).basis
		var global_r := rig.get_bone_global_rest(right).basis
		var delta := global_r*rest_r.inverse()*Basis(rig.get_bone_pose_rotation(right))*global_r.inverse()
		var global_l := rig.get_bone_global_rest(left).basis
		var local_l := global_l.inverse()*mirror*delta*mirror*global_l
		rig.set_bone_pose_rotation(left,(rig.get_bone_rest(left).basis*local_l).orthonormalized().get_rotation_quaternion())
