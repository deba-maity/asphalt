class_name PerformanceBalance
extends RefCounted

var previous_velocity := Vector3.ZERO
var lean := Vector3.ZERO
var gaze := 0.0
var gaze_pitch := 0.0
var head_yaw := 0.0
var head_chain := PackedInt32Array()
var rest_face := Quaternion.IDENTITY

func apply(figure: PerformanceFigure, actor: Fighter, delta: float) -> void:
	var rig := figure.body_skeleton
	if head_chain.is_empty():
		var head := rig.find_bone("Head")
		rest_face = rig.get_bone_global_rest(head).basis.get_rotation_quaternion().inverse()
		var ancestor := head
		while ancestor >= 0:
			head_chain.insert(0,ancestor)
			ancestor = rig.get_bone_parent(ancestor)
	var acceleration := (actor.velocity-previous_velocity)/maxf(.001,delta)
	previous_velocity = actor.velocity
	var allowed := actor.model.state in ["idle","guard"]
	var local := actor.global_basis.inverse()*acceleration
	var desired_lean := Vector3(-local.z,0,local.x).limit_length(18)*.006 if allowed else Vector3.ZERO
	lean = lean.lerp(desired_lean,1.0-exp(-delta*10))
	var turn := 0.0
	if allowed and not is_nan(actor.turning.desired):
		turn = clampf(wrapf(actor.turning.desired-actor.rotation.y,-PI,PI),-.65,.65)
	gaze = lerpf(gaze,turn,1.0-exp(-delta*12))

	var target: Fighter = actor.target if actor.player else (actor.world.hero if actor.world is TrialWorld else null)
	var pitch := 0.0
	var yaw := 0.0
	if allowed and not figure.shore_stance.sword_on_back:
		# The authored crouch keeps the chin tucked. Measure its actual forward
		# vector before adjusting the cervicals, so the eyes can meet a rival at
		# a different height without steering the ribcage or the striking hand.
		var head_rotation := Quaternion.IDENTITY
		for bone in head_chain: head_rotation *= figure.rotations[bone]
		var facing := (head_rotation * rest_face) * Vector3.BACK
		var direction := Vector3(0,-.10,1).normalized()
		if is_instance_valid(target) and target.model.state != "dead":
			var eyes := rig.to_global(rig.get_bone_global_pose(head_chain[-1]).origin)
			var subject := target.global_position+Vector3.UP*(1.46*target.global_basis.get_scale().y)
			var aim := (rig.global_basis.inverse()*(subject-eyes)).normalized()
			if aim.z > .25: direction = aim
		pitch = clampf(asin(clampf(facing.y,-1,1))-asin(clampf(direction.y,-1,1)),-.44,.32)
		yaw = clampf(wrapf(atan2(direction.x,direction.z)-atan2(facing.x,facing.z)-gaze,-PI,PI),-.29,.29)
	gaze_pitch = lerpf(gaze_pitch,pitch,1.0-exp(-delta*9))
	head_yaw = lerpf(head_yaw,yaw,1.0-exp(-delta*10))
	if not allowed: return
	if lean.length_squared()<.000000001 and absf(gaze)+absf(gaze_pitch)+absf(head_yaw)<.00001: return
	var parent_rotation := Quaternion.IDENTITY
	for bone in head_chain:
		var global_rotation := parent_rotation*figure.rotations[bone]
		var offset := Vector3.ZERO
		match rig.get_bone_name(bone):
			"spine_01": offset=lean*.45+Vector3.UP*gaze*.08
			"spine_02": offset=lean*.55+Vector3.UP*gaze*.12
			"neck_01": offset=-lean*.25+Vector3.UP*(gaze+head_yaw)*.35+Vector3.RIGHT*gaze_pitch*.35
			"Head": offset=-lean*.25+Vector3.UP*(gaze*.45+head_yaw*.65)+Vector3.RIGHT*gaze_pitch*.65
		if offset.length_squared()>.0000001:
			global_rotation=PoseTransition.exponential(offset)*global_rotation
			figure.rotations[bone]=(parent_rotation.inverse()*global_rotation).normalized()
		parent_rotation=global_rotation
