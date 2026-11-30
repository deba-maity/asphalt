extends SceneTree

# The little bronze seal is riveted to the spine-weighted baldric. Bake the
# right glove against its actual rest-space location, then store just the
# changed arm, finger and neck rotations over the character's normal idle.
const SEAL := Vector3(-.062,1.437,.127)
const TOUCH := Vector3(-.007,.122,.019)
const DURATION := 4.80
const DEST := "res://assets/performance/wayfarer_vow.res"
var solver := PerformanceFeet.new()

func _initialize() -> void: call_deferred("bake")

func bake() -> void:
	var character := load("res://assets/performance/rayan.glb").instantiate() as Node3D
	root.add_child(character)
	var rig: Skeleton3D = character.find_children("*","Skeleton3D",true,false)[0]
	var idle: Animation = load("res://assets/performance/shore_motion.res").get_animation("Idle")
	var clip := Animation.new()
	clip.length = DURATION
	var bones := PackedInt32Array()
	var fingers := PackedInt32Array()
	for bone in rig.get_bone_count():
		var tag := String(rig.get_bone_name(bone))
		if tag.ends_with("_r") and tag.get_slice("_",0) in ["index","middle","ring","pinky","thumb"]:
			fingers.append(bone)
		elif tag not in ["upperarm_r","lowerarm_r","hand_r","Head","neck_01"]:
			continue
		bones.append(bone)
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath("Skeleton3D:"+tag))
	var spine := rig.find_bone("spine_03")
	var upper := rig.find_bone("upperarm_r")
	var lower := rig.find_bone("lowerarm_r")
	var hand := rig.find_bone("hand_r")
	var max_gap := 0.0
	for key in range(roundi(DURATION*30.0)+1):
		var time := key/30.0
		var neutral := fposmod(time,idle.length)
		for bone in rig.get_bone_count():
			rig.set_bone_pose_rotation(bone,idle.rotation_track_interpolate(bone*2,neutral))
			rig.set_bone_pose_position(bone,idle.position_track_interpolate(bone*2+1,neutral))
		rig.force_update_all_bone_transforms()
		var weight := smoothstep(.36,1.79,time)*(1.0-smoothstep(2.90,4.46,time))
		var torso := rig.get_bone_global_pose(spine)*rig.get_bone_global_rest(spine).affine_inverse()
		var reach := torso.basis*Vector3(.66,.75,0).normalized()
		var outward := (torso.basis*Vector3.BACK).normalized()
		var palm := Basis(outward,reach,outward.cross(reach)).orthonormalized()
		var seal := torso*SEAL
		var contact := seal + outward*.017
		var original := rig.get_bone_global_pose(hand)
		var desired := contact-palm*TOUCH
		var wrist := original.origin.lerp(desired,weight)+outward*sin(PI*weight)*.095
		var guide := rig.get_bone_global_pose(lower).origin-rig.get_bone_global_pose(upper).origin
		guide = guide.normalized().lerp(torso.basis*Vector3(-.78,-.60,.17),weight)
		if weight>.0001:
			solver.solve(rig,upper,lower,hand,wrist,1.0,guide)
			var desired_rotation := original.basis.get_rotation_quaternion().slerp(palm.get_rotation_quaternion(),weight)
			var parent := rig.get_bone_global_pose(lower).basis.get_rotation_quaternion()
			rig.set_bone_pose_rotation(hand,(parent.inverse()*desired_rotation).normalized())
			for finger in fingers:
				var open := rig.get_bone_rest(finger).basis.get_rotation_quaternion()
				rig.set_bone_pose_rotation(finger,rig.get_bone_pose_rotation(finger).slerp(open,weight*.94))
		# He looks down at the seal, then up at the Keeper ahead of his hand.
		var bow := smoothstep(.24,1.34,time)*(1.0-smoothstep(2.24,3.16,time))
		for tag in ["neck_01","Head"]:
			var bone := rig.find_bone(tag)
			var axis := torso.basis.x.normalized()
			var nod := Quaternion(axis,bow*(.058 if tag=="neck_01" else .095))
			var parent := rig.get_bone_global_pose(rig.get_bone_parent(bone)).basis.get_rotation_quaternion()
			rig.set_bone_pose_rotation(bone,(parent.inverse()*nod*parent*rig.get_bone_pose_rotation(bone)).normalized())
			rig.force_update_all_bone_transforms()
		if weight>.999: max_gap=maxf(max_gap,(rig.get_bone_global_pose(hand)*TOUCH).distance_to(contact))
		for track in bones.size():
			clip.rotation_track_insert_key(track,time,rig.get_bone_pose_rotation(bones[track]))
	var result := ResourceSaver.save(clip,DEST,ResourceSaver.FLAG_COMPRESS)
	print("WAYFARER OATH ",bones.size()," tracks, greatest fingertip target error ",max_gap)
	quit(1 if result!=OK or max_gap>.003 else 0)
