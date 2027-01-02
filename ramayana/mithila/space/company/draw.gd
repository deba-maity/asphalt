extends RefCounted

# Solve against the two live marks on a field bow. Only the visual rig
# follows these targets. Arrow flight, release time and aim stay with Bow.
const Bow = preload("res://scripts/bow.gd")
const Arm = preload("res://mithila/space/company/arm.gd")
const Palm = Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)
const Grips = preload("res://mithila/space/company/bow_grips.gd")
const DRAW_LENGTHS = [.28, .428, .577, .695]
const DIGITS = ["index", "middle", "ring", "pinky", "thumb"]
var rig: Skeleton3D
var grip: Transform3D
var nock: Transform3D
var hook := 0.
var hand_weight := 1.
var tracking := false
var exchanging := false
var distance := .0
var fingers := [PackedInt32Array(), PackedInt32Array()]
var poses := []
var calibration: Array
var brace := Vector3.ZERO
var extension := Vector3.ZERO
var bearing := Vector3.ZERO
var timber := [Transform3D.IDENTITY, Transform3D.IDENTITY]

func bind(skeleton: Skeleton3D, key: String) -> void:
	rig = skeleton
	match key:
		"Lakshmana": calibration = Grips.LAKSHMANA
		"Ravana": calibration = Grips.RAVANA
		_: calibration = Grips.STANDARD

func fit() -> void:
	# Only allocate finger tracks for a performer who takes up a bow.
	for s in 2:
		var side := "_l" if s == 0 else "_r"
		for digit in DIGITS:
			for part in ["01", "02", "03"]:
				fingers[s].append(rig.find_bone(digit + "_" + part + side))
	for i in calibration.size():
		var joints: PackedInt32Array = fingers[0 if i < 2 else 1]
		var shape: Array[Quaternion] = []
		for j in joints.size():
			if joints[j] < 0:
				shape.append(Quaternion.IDENTITY)
				continue
			var rest := rig.get_bone_rest(joints[j]).basis.get_rotation_quaternion()
			shape.append((rest * calibration[i][j]).normalized())
		poses.append(shape)

func prepare(source: Skeleton3D, arm: Arm, aiming: bool) -> bool:
	brace = Vector3.ZERO
	for bow in source.get_children():
		if not bow is Bow or bow.ritual or not bow.grip_wrap: continue
		if not bow.is_visible_in_tree() and not (aiming and bow.exchanging): continue
		exchanging = bow.exchanging
		hand_weight=bow.hand_weight
		if hand_weight<=.001:continue
		var local: Transform3D = rig.global_transform.affine_inverse() * bow.global_transform
		grip = local * bow.grip_wrap.transform
		grip.origin = local * bow.grip
		grip.basis = grip.basis.orthonormalized()
		var point: Vector3 = local * bow.nock
		var clear := Vector3(.0,.044,.0)
		if aiming and not bow.broken and bow.clip_time >= 1.:
			var t: float = bow.clip_time
			var load_weight := smoothstep(1.075,1.68,t)*(1.-smoothstep(1.81,2.14,t))
			# Lay the shaft alongside the wood on the thumb. Keep a little
			# bend at full stretch and let the elbow lead the recovery.
			var forward := grip.basis.z
			brace = (grip.basis.x*.97-grip.basis.y*.24)*load_weight
			clear = clear.lerp(Vector3(-.027,.049,.0),load_weight)
			if bow.hook > .999:
				var shoulder := rig.get_bone_global_pose(arm.upper).origin
				var offset := point+grip.basis*(Vector3(.0365,.005,-.073)-clear)-shoulder
				var reach := arm.upper_length+arm.lower_length-.003
				var length := sqrt(maxf(.001,reach*reach-offset.cross(forward).length_squared()))-offset.dot(forward)
				extension = point+forward*clampf(length,.31,.78)-grip.basis*clear-grip.origin
			var slide := extension*load_weight
			grip.origin += slide
			point += slide*(1.-bow.hook)
			var back := local.affine_inverse()
			var flight := grip.origin+grip.basis*clear-point
			bow.fit_draw(back*grip.origin,back*point,(back.basis*flight).normalized())
		else:
			extension = Vector3.ZERO
		tracking = aiming and bow.draw_hand.is_finite()
		if tracking: point = local * bow.draw_hand
		distance = point.distance_to(grip.origin)
		if distance < .08: continue
		var along := (grip.origin + grip.basis*clear - point).normalized()
		var side := grip.basis.y.cross(along).normalized()
		if side.length_squared() < .9: continue
		nock = Transform3D(Basis(side, along.cross(side), along),point)
		hook = bow.hook
		if bow.hand_turn != .0:
			grip.basis*=Basis(Vector3.UP,bow.hand_turn)
			var low := (grip.basis.x*.84-grip.basis.z*.54).normalized()
			brace=low.lerp(-grip.basis.z*.624,smoothstep(.55,.91,absf(grip.basis.y.y)))
		return true
	return false

func wrist(left: bool) -> Transform3D:
	if left: return grip * Transform3D(Palm,Vector3(.0365,.005,-.073))
	var tension := smoothstep(.28,.577,distance)
	var tilt := Basis(Vector3.RIGHT, -.096*tension)
	return nock * Transform3D(tilt * Palm, tilt * Vector3(-.035,-.015,-.079+.0065*tension))

# The palm follows the live handle. Keep the finger angles in its frame,
# even when a bent wrist puts a fingertip beyond the other side of the wood.
func close_hand(index: int, amount: float, between := .0) -> void:
	if amount < .001: return
	if poses.is_empty(): fit()
	var joints: PackedInt32Array = fingers[0 if index < 2 else 1]
	for j in joints.size():
		var bone := joints[j]
		if bone < 0: continue
		var turn: Quaternion = poses[index][j]
		if between > .0: turn = turn.slerp(poses[index+1][j], between)
		if amount < 1.: turn = rig.get_bone_pose_rotation(bone).slerp(turn, amount)
		rig.set_bone_pose_rotation(bone, turn.normalized())

func curl() -> void:
	if exchanging: return
	close_hand(0, hand_weight)
	string_fingers()

func string_fingers() -> void:
	if hook < .001: return
	# The string's angle to the nock varies throughout the draw. Open the
	# fingers back into the active clip as soon as the arrow is loosed.
	var i := 0
	while i < 2 and distance > DRAW_LENGTHS[i+1]: i += 1
	var u := clampf(inverse_lerp(DRAW_LENGTHS[i], DRAW_LENGTHS[i+1], distance), .0, 1.)
	close_hand(3+i, hook, u)

# The palace bow has a wider handle and no arrow. The second claimant
# and Rama support the curved limb before Rama reaches for the string.
func ceremony(stave: Bow, amount: Vector3, arms: Array) -> bool:
	if not stave or amount.is_zero_approx(): return false
	bearing = amount
	var to_rig := rig.global_transform.affine_inverse()
	grip = to_rig * stave.grip_wrap.global_transform
	grip.basis = grip.basis.orthonormalized()
	var axis := grip.basis.y
	var level := 1.-smoothstep(.16,.88,absf(axis.y))
	timber[0] = support(grip.origin+axis*.027*level,arms[0])
	var point: Vector3 = to_rig*(stave.wood[1].global_transform*stave.curve(.253,-1.,.0))
	timber[1] = support(point,arms[1])
	hook = amount.z
	if hook > .0:
		var notch := to_rig*stave.to_global(stave.nock)
		var forward := notch.direction_to(grip.origin)
		var side := axis.cross(forward).normalized()
		nock = Transform3D(Basis(side,forward.cross(side),forward),notch)
		distance = notch.distance_to(grip.origin)
	return true

func support(point: Vector3, arm: Arm) -> Transform3D:
	# Solve the palm's angle around the wood. The wrist, forearm and
	# fingertips lie on one side of the grip until the fingers curl.
	var side := 1. if arm.left else -1.
	var shoulder := rig.get_bone_global_pose(arm.upper).origin
	var offset := grip.basis.transposed()*(point-shoulder)+Vector3.UP*(.009*side)
	var reach := Vector2(.045,arm.lower_length+.079)
	var radial := maxf(.001,Vector2(offset.x,offset.z).length())
	var cosine := (offset.length_squared()+reach.length_squared()-arm.upper_length*arm.upper_length)/(2.*reach.length()*radial)
	var angle := atan2(offset.x,offset.z)+side*atan2(reach.x,reach.y)-acos(clampf(cosine,-1.,1.))
	angle = clampf(angle,-1.25,1.17)
	var turn := grip.basis*Basis(Vector3.UP,angle)
	if not arm.left: turn *= Basis(Vector3.BACK,PI)
	return Transform3D(turn,point)

func pole(left: bool) -> Vector3:
	var i := 0 if left else 1
	var face: Basis = timber[i].basis
	# Give the elbows room beside the cuirass during the first heave.
	var outward := .698*(1.-smoothstep(.15,.912,absf(grip.basis.y.y)))
	var heave:Vector3=(face.y*outward-face.z).normalized()
	if left:
		# Once the stave stands upright, bend the loaded arm below
		# the handle, independent of the wrist roll used to lift it.
		var up:=smoothstep(.48,.959,grip.basis.y.y)
		heave=heave.lerp(Vector3(.387,-1.,-.062).normalized(),up)
	return heave.normalized()*bearing[i]

func hold(left: bool) -> float:
	return bearing.x if left else maxf(bearing.y,hook)

func underhand(left: bool) -> Transform3D:
	if not left and hook > .0: return wrist(false)
	return timber[0 if left else 1] * Transform3D(Palm,Vector3(.045 if left else -.045,.009,-.079))

func lift() -> void:
	close_hand(1, bearing.x)
	close_hand(2, bearing.y)
	string_fingers()
