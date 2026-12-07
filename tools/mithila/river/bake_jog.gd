extends "res://../tools/mithila/bake_gestures.gd"

const DESTINATION := "res://../ramayana/mithila/space/art/road-rama-stride.res"
const CYCLE := .86
const SPINE := ["spine_01", "spine_02", "spine_03", "neck_01", "Head"]
const DIGITS := ["thumb", "index", "middle", "ring", "pinky"]
var torso_reference: Array[Basis] = []
var neutral_joints := PackedInt32Array()
var neutral_rotations: Array[Quaternion] = []
var neutral_positions := PackedVector3Array()

func bake() -> void:
	var model: Node3D = load("res://assets/performance/rayan.glb").instantiate()
	root.add_child(model)
	rig = model.find_children("*", "Skeleton3D", true, false)[0]
	source = load("res://assets/performance/shore_motion.res")
	idle = source.get_animation("Idle")
	closed = source.get_animation("Sword_Idle")
	sample_rig(idle, 0.)
	for side in ["l", "r"]:
		feet_rest[side] = rig.get_bone_global_pose(rig.find_bone("foot_"+side)).basis.orthonormalized()
		feet_rest["toe_"+side] = rig.get_bone_pose_rotation(rig.find_bone("ball_"+side))
	resting(.69, "rama")
	for label in SPINE:
		torso_reference.append(rig.get_bone_global_pose(rig.find_bone(label)).basis.orthonormalized())
	for i in rig.get_bone_count():
		var label := str(rig.get_bone_name(i))
		var part := label.get_slice("_", 0)
		if part in ["clavicle","upperarm","lowerarm","hand"] or part in DIGITS:
			neutral_joints.append(i)
			neutral_rotations.append(rig.get_bone_pose_rotation(i))
			neutral_positions.append(rig.get_bone_pose_position(i))
	var bank := AnimationLibrary.new()
	add_take(bank, "Jog", CYCLE, road_jog, true)
	compact(bank)
	var error := ResourceSaver.save(bank, DESTINATION, ResourceSaver.FLAG_COMPRESS)
	model.free()
	print("Baked Rama's road jog ", error_string(error))
	quit(0 if error == OK else 1)

func orient_world(label: String, frame: Basis) -> void:
	var bone := rig.find_bone(label)
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(bone)).basis.orthonormalized()
	rig.set_bone_pose_rotation(bone, (parent.inverse()*frame).get_rotation_quaternion().normalized())

func road_jog(t: float) -> void:
	# Preserve the foot placements and stride length used by the playable controller.
	jogging(t)
	for k in neutral_joints.size():
		rig.set_bone_pose_position(neutral_joints[k], neutral_positions[k])
		rig.set_bone_pose_rotation(neutral_joints[k], neutral_rotations[k])
	var phase := TAU*t/CYCLE
	var swing := cos(phase+.12)
	for k in SPINE.size():
		var yaw: float = [.025,.050,.083,.053,.026][k]*swing
		var lean: float = [.043,.070,.095,.050,.016][k]
		var roll: float = [.012,.018,.022,.015,.008][k]*sin(phase)
		var axes := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,lean)
		orient_world(SPINE[k], axes*torso_reference[k])
	for i in 2:
		var side: String = ["l","r"][i]
		var sign_x := 1. if i==0 else -1.
		var reach := -cos(phase-PI*i+.16)
		var backswing := maxf(0.,-reach)
		global_turn("clavicle_"+side,Vector3.UP,sign_x*.043*reach)
		global_turn("clavicle_"+side,Vector3.BACK,sign_x*.024*backswing)
		var shoulder := rig.find_bone("upperarm_"+side)
		var elbow := rig.find_bone("lowerarm_"+side)
		var wrist := rig.find_bone("hand_"+side)
		# The elbow passes beside the lower ribs as the opposite foot strikes.
		# Independent upper-arm and forearm arcs keep the wrists clear of the waist.
		var upper_angle := -.07+.48*reach
		var fore_angle := upper_angle+1.41+.18*reach
		var upper_ray := Vector3(sign_x*(.13+.08*backswing),-cos(upper_angle),sin(upper_angle)).normalized()
		var fore_ray := Vector3(-sign_x*(.16+.10*maxf(0.,reach)),-cos(fore_angle),sin(fore_angle)).normalized()
		point_phalanx(shoulder,elbow,rig.get_bone_global_pose(shoulder).origin+upper_ray,1.)
		point_phalanx(elbow,wrist,rig.get_bone_global_pose(elbow).origin+fore_ray,1.)
		var palm := palm_frame(side,Vector3(-sign_x*.98,-.11,.12),fore_ray+Vector3(0.,-.14,0.))
		orient_world("hand_"+side,palm)
		relax_running_hand(side,palm,reach)

func relax_running_hand(side: String, palm: Basis, reach: float) -> void:
	# The hand carries its own rounded shape throughout the swing. The index stays
	# looser than the little finger, with a shallow crease at each distal joint.
	var inward:=palm.x*(1. if side=="l" else -1.)
	var hinge:=palm.y.cross(inward).normalized()
	digit_closure(side,"thumb",.40+.024*reach)
	for i in 4:
		var digit: String=DIGITS[i+1]
		digit_closure(side,digit,0.)
		for k in 3:
			var label:=digit+"_"+str(k+1).pad_zeros(2)+"_"+side
			var flex: float=[.43,.51,.26][k] * (1.+.113*i+.08*reach)
			global_turn(label,hinge,flex)
