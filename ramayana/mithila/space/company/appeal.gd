extends RefCounted

# SeaBalance is a braced landing. During conversation use the individual
# actor's planted stance and relaxed arms, keeping contact hands, combat,
# the direction of the head and the tail under campaign control.
var rig: Skeleton3D
var clip: Animation
var joints := PackedInt32Array()
var indices := PackedInt32Array()
var sides := PackedByteArray()
var weight := PackedFloat32Array([0., 0.])
var clock := 0.
var stance := .0
var legs := PackedInt32Array()
var lower_tracks := PackedInt32Array()
var pelvis: int
var anchor := -1
var initial := true
var stole: MeshInstance3D
var use_hand := [true, true]
var right
var relax := false
var speech_time := 0.
var listen_at := .0
var cue_at := .0
var emphasis := .0
var prior_action := ""
var last_turns: Array[Quaternion] = []
var pivots := PackedInt32Array()
var change := 1.
var last_mark := Vector3.INF
var support := preload("res://mithila/space/footwork.gd").new()

func bind(model: Node3D, motion, key: String) -> void:
	rig = motion.target
	support.bind(rig)
	for arm in motion.arms:
		if not arm.left: right = arm
	relax = key in ["Jambavan", "Hanuman", "Vali", "Rishabha", "Rabhasa"]
	pelvis = rig.find_bone("pelvis")
	clock = float(key.hash() % 461) * .01
	# Reserve the hand that was curled around a study weapon. Open the
	# fingers on that side when the live scene has no weapon equipped.
	for side in 2:
		var prefix := "hand_lFitting" if side == 0 else "hand_rFitting"
		if model.find_child(prefix + "*", true, false): use_hand[side] = false
	stole = model.find_child("Windward stole", true, false)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty(): return
	var player := players.front() as AnimationPlayer
	if not player.has_animation("Watch"): return
	clip = player.get_animation("Watch")
	for i in clip.get_track_count():
		var path := clip.track_get_path(i)
		if not path.get_subname_count(): continue
		var joint := String(path.get_subname(0))
		var bone := rig.find_bone(joint)
		if bone < 0: continue
		var kind := clip.track_get_type(i)
		if kind == Animation.TYPE_POSITION_3D and bone == pelvis:
			anchor = i
			continue
		if kind not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]: continue
		if joint.get_slice("_", 0) in ["pelvis", "thigh", "calf", "foot", "ball"]:
			lower_tracks.append(i)
			legs.append(bone)
			continue
		if kind != Animation.TYPE_ROTATION_3D: continue
		if not joint.ends_with("_l") and not joint.ends_with("_r"): continue
		if joint.get_slice("_", 0) not in ["clavicle", "upperarm", "lowerarm", "hand", "index", "middle", "pinky", "ring", "thumb", "Mantle", "Bend"] and not joint.begins_with("Forearm"): continue
		if joint.get_slice("_",0) in ["upperarm", "lowerarm", "hand"]:
			pivots.append(joints.size())
		indices.append(i)
		joints.append(bone)
		sides.append(0 if joint.ends_with("_l") else 1)
	last_turns.resize(joints.size())

func follow(actor, dt: float) -> void:
	# Running, speaking and guarding use different arm controls. Carry
	# the last visible pose across the switch, including the elbow helper
	# and the six radial bones. A scripted prop contact takes precedence.
	var action: String = actor.gesture
	if action in ["strike","ready","stagger"]: action = "guard"
	if action == "talk": action = "idle"
	var held := maxf(actor.rig.get_meta(&"contact_l", .0), actor.rig.get_meta(&"contact_r", .0))
	if action != prior_action and not prior_action.is_empty():
		if action in ["guard", "run"] or prior_action in ["guard", "run"]:
			change = .0
	if held > .0 and action != "guard": change = 1.
	var continuing := not prior_action.is_empty() and dt > .0 and dt < .15
	prior_action = action
	var was := smoothstep(.0, 1., change)
	change = minf(1., change + dt/.342)
	var portion := 1. if change >= 1. else (smoothstep(.0,1.,change)-was)/maxf(.00001,1.-was)
	# The study and live rigs can have opposite palm rolls. Turn the
	# whole forearm, including the cuff, through the shorter arc. Keep
	# one arm free to gesture while the other reaches for a handle.
	var steps := Vector2(portion,portion)
	if continuing:
		for i in pivots:
			var gap := last_turns[i].angle_to(rig.get_bone_pose_rotation(joints[i]))
			if gap > .0001:
				var side := sides[i]
				steps[side] = minf(steps[side],dt*12.6/gap)
	for i in joints.size():
		var joint := joints[i]
		var turn := rig.get_bone_pose_rotation(joint)
		var step := steps[sides[i]]
		if step < 1.:
			turn = last_turns[i].slerp(turn, step).normalized()
			rig.set_bone_pose_rotation(joint, turn)
		last_turns[i] = turn

func brace_feet(actor) -> void:
	# Bowing rotates the source rig around its origin. Leave its hands and
	# hips on the authored path, but let the knees take the weight. Solve in
	# the actor's space so a scaled guard or a rider keeps his own ground.
	for i in 2:
		var limb:PackedInt32Array=support.legs[i]
		if limb[3]<0:continue
		var foot:=rig.get_bone_global_pose(limb[2])
		var ball:=rig.get_bone_global_pose(limb[3]).origin
		var sole:Basis=actor.global_basis.inverse()*rig.global_basis
		var toe:Vector3=sole*(ball-foot.origin)
		var tangent:=toe.slide(Vector3.UP)
		if tangent.length_squared()<.0001:continue
		var ground:=tangent.normalized()*sqrt(maxf(.0001,toe.length_squared()-.061*.061))-Vector3.UP*.061
		var from:=sole.inverse()*toe
		var toward:=sole.inverse()*ground
		foot.basis=Basis(Quaternion(from.normalized(),toward.normalized()))*foot.basis
		rig.set_bone_global_pose(limb[2],foot)
		var ankle:=Vector3(.245,.074,.157) if i==0 else Vector3(-.236,.074,-.158)
		support.translate_sole(i,actor.to_global(ankle)-rig.to_global(foot.origin))

func plant(actor, dt: float) -> void:
	if not clip: return
	# Hard cuts can move the same actor from running on the far side of
	# camp to standing in council. Never blend a stride into that shot.
	if actor.global_position.distance_squared_to(last_mark) > 5.29:
		initial = true
		prior_action = ""
		change = 1.
	last_mark = actor.global_position
	var free: bool = actor.pose == "SeaBalance" and actor.gesture in ["idle", "talk"]
	# Keep the last speaking pose when a line ends. Rewinding the clock
	# in one frame snaps the forearm back to the start of the gesture.
	var speaking:bool = actor.gesture == "talk"
	emphasis = move_toward(emphasis,1. if speaking else .0,dt*2.63)
	if speaking:speech_time = fposmod(speech_time + dt * .93, clip.length)
	elif emphasis <= .0:speech_time = .0
	listen_at = .13 + .19 * (.5 + .5 * cos(idle_angle(actor.identity, dt)))
	cue_at = .38 + (clip.length - .76) * (.5 - .5 * cos(TAU * speech_time / clip.length))
	clock = lerpf(listen_at,cue_at,smoothstep(.0,1.,emphasis))
	if stole:
		stole.set_blend_shape_value(0, .28 + .16 * sin(clock * 2.4166))
		stole.set_blend_shape_value(1, .49 if actor.gesture in ["run", "leap"] else .08)
		stole.set_blend_shape_value(2, .32 + .15 * sin(clock * 3.6249))
	var step := 1. if initial else dt * (5. if free else 12.)
	stance = move_toward(stance, 1. if free else .0, step)
	for s in 2:
		var held: float = actor.rig.get_meta(&"contact_l" if s == 0 else &"contact_r", .0)
		weight[s] = minf(1. - held, move_toward(weight[s], 1. if free else 0., step))
	initial = false
	if actor.gesture in ["leap", "guard", "strike", "bow", "down", "crouch", "kneel"]: stance = .0
	if actor.gesture in ["crouch","bow"] and actor.pose=="SeaBalance":
		brace_feet(actor)
	if stance < .001: return
	var blend := smoothstep(.0, 1., stance)
	# Bring the study's raised root back to the campaign ground.
	var origin := clip.position_track_interpolate(anchor, clock) if anchor >= 0 else rig.get_bone_rest(pelvis).origin
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(pelvis)).basis
	origin += parent.inverse() * (Vector3.DOWN * .078)
	rig.set_bone_pose_position(pelvis, rig.get_bone_pose_position(pelvis).lerp(origin, blend))
	for i in legs.size():
		var j := legs[i]
		var track := lower_tracks[i]
		if clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			rig.set_bone_pose_position(j, rig.get_bone_pose_position(j).lerp(clip.position_track_interpolate(track,clock), blend))
		else:
			rig.set_bone_pose_rotation(j, rig.get_bone_pose_rotation(j).slerp(clip.rotation_track_interpolate(track,clock), blend).normalized())

var breath := 0.

func idle_angle(id: String, dt: float) -> float:
	breath = fposmod(breath + dt * 1.81, TAU)
	return breath + float(id.hash() % 619) * .01

func gesture() -> void:
	if not clip: return
	if weight[0] + weight[1] == 0.: return
	for i in indices.size():
		var power := weight[sides[i]]
		if power <= 0.: continue
		var joint := joints[i]
		var turn := clip.rotation_track_interpolate(indices[i], cue_at if emphasis > .0 else listen_at)
		if emphasis > .0 and emphasis < 1.:
			var listening := clip.rotation_track_interpolate(indices[i], listen_at)
			turn = listening.slerp(turn,smoothstep(.0,1.,emphasis))
		if not use_hand[sides[i]]:
			var part := String(rig.get_bone_name(joint)).get_slice("_",0)
			if part in ["index","middle","ring","pinky","thumb"]:
				var rest := rig.get_bone_rest(joint).basis.get_rotation_quaternion()
				turn = rest.slerp(turn, .39)
		# Give the grip control of the palm before the elbow arrives.
		# The idle palm and the braced one can point opposite ways.
		var start := .337 if rig.get_bone_name(joint).begins_with("hand_") else .0
		rig.set_bone_pose_rotation(joint,rig.get_bone_pose_rotation(joint).slerp(turn,smoothstep(start,1.,power)).normalized())
	if relax and right and weight[1] > .001:
		# With no mace or staff present, let the right hand hang beside
		# the hip. Preserve the contact pose as soon as gameplay takes it.
		var shoulder := rig.get_bone_global_pose(right.upper).origin
		var goal := Vector3(minf(-.341, shoulder.x - .125), shoulder.y - .491, shoulder.z + .10)
		var palm := Quaternion(-.104,.245,.952,.135).normalized()
		var current := rig.get_bone_global_pose(right.wrist).basis.orthonormalized().get_rotation_quaternion()
		var amount := smoothstep(.0, 1., weight[1])
		right.sample(Transform3D(Basis(current.slerp(palm, amount)), goal), amount, false)
