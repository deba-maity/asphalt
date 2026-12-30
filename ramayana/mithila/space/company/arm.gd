extends RefCounted

# Retarget the elbow and the palm separately. The live rig knows the point
# of contact, the costume knows where the shoulder, elbow and knuckles sit.
const HUMAN_ROLL = [.18, .46, .74, .965]
const VANARA_ROLL = [.093, .273, .518, .754, .931, .995]
var rig: Skeleton3D
var upper: int
var elbow: int
var wrist: int
var source_hand: int
var cap: int
var fold: int
var hinge: int
var crease: int
var bands := PackedInt32Array()
var fractions: Array
var left: bool
var archer: bool
var plated := false
var axial_roll := INF
var prior_palm := Quaternion.IDENTITY
var prior_upper := Quaternion.IDENTITY
var prior_lower := Quaternion.IDENTITY
var prior_roll := .0
var posing := false
var forearm_axis := Vector3.UP
var axis := Vector3.UP
var bend_rest := Quaternion.IDENTITY
var upper_axis := Vector3.ZERO
var shoulder_rest := Quaternion.IDENTITY
var palm_rest := Quaternion.IDENTITY
var knuckles := Vector3.UP
var breadth := Vector3.BACK
var loaded := false
var prayer := .0
var digits := PackedInt32Array()
var gentle: Array[Quaternion] = []
var upper_length: float
var lower_length: float

func bind(source: Skeleton3D, target: Skeleton3D, side: String, archery: bool) -> bool:
	rig = target
	left = side == "l"
	archer = archery
	var end := "_" + side
	upper = rig.find_bone("upperarm" + end)
	elbow = rig.find_bone("lowerarm" + end)
	wrist = rig.find_bone("hand" + end)
	source_hand = source.find_bone("hand" + end)
	if mini(mini(upper, elbow), mini(wrist, source_hand)) < 0: return false
	cap = rig.find_bone("Mantle_upperarm" + end)
	fold = rig.find_bone("Bend_upperarm" + end)
	hinge = rig.find_bone("Bend_lowerarm" + end)
	crease = rig.find_bone("Bend_hand" + end)
	var human := rig.find_bone("Radius1" + end) >= 0
	fractions = HUMAN_ROLL if human else VANARA_ROLL
	for i in fractions.size():
		var prefix := "Radius" if human else "Forearm"
		bands.append(rig.find_bone(prefix + str(i + 1) + end))
	shoulder_rest = rig.get_bone_rest(upper).basis.get_rotation_quaternion()
	bend_rest = rig.get_bone_rest(elbow).basis.get_rotation_quaternion()
	palm_rest = rig.get_bone_rest(wrist).basis.get_rotation_quaternion()
	upper_length = rig.get_bone_rest(elbow).origin.length()
	lower_length = rig.get_bone_rest(wrist).origin.length()
	upper_axis = rig.get_bone_rest(elbow).origin.normalized()
	axis = shoulder_rest * upper_axis
	forearm_axis = rig.get_bone_rest(wrist).origin.normalized()
	var first := rig.find_bone("index_01" + end)
	var last := rig.find_bone("pinky_01" + end)
	if mini(first, last) >= 0:
		var a := rig.get_bone_rest(first).origin
		var b := rig.get_bone_rest(last).origin
		knuckles = (a + b).normalized()
		breadth = (a - b).slide(knuckles).normalized()
	for digit in 4:
		var label: String = ["index", "middle", "ring", "pinky"][digit]
		for j in 3:
			var phalanx := rig.find_bone(label + "_0" + str(j+1) + end)
			if phalanx < 0: continue
			var degrees: float = [13., 21., 12.][j] + [3.1, 4.3, 1.7][j] * digit
			digits.append(phalanx)
			var bind_turn := rig.get_bone_rest(phalanx).basis.get_rotation_quaternion()
			var fan: float = [3.8, .9, -1.9, -5.4][digit] * (1. if left else -1.) if j == 0 else .0
			gentle.append(bind_turn * Quaternion(Vector3.BACK,deg_to_rad(fan)) * Quaternion(Vector3.RIGHT,deg_to_rad(degrees)))
	return true

func soften(power: float) -> void:
	for i in digits.size():
		var joint := digits[i]
		var turn := rig.get_bone_pose_rotation(joint)
		rig.set_bone_pose_rotation(joint, turn.slerp(gentle[i], power).normalized())

# A reclining giant rests on a deep armlet and cuff. Leave enough
# clearance for both while the chest rises and the palm rolls open.
func support() -> float:
	var a := rig.get_bone_global_pose(upper).origin
	var b := rig.get_bone_global_pose(elbow).origin
	var c := rig.get_bone_global_pose(wrist).origin
	var power := 1. - smoothstep(.21, .42, a.y)
	if power < .001: return .0
	var height := maxf(.124,b.y)
	aim(upper,b-a,Vector3(b.x,lerpf(b.y,height,power),b.z)-a)
	b = rig.get_bone_global_pose(elbow).origin
	var goal := Vector3(c.x,lerpf(c.y,maxf(.105,c.y),power),c.z)
	aim(elbow,rig.get_bone_global_pose(wrist).origin-b,goal-b)
	return power

func aim(joint: int, from: Vector3, to: Vector3) -> void:
	if minf(from.length_squared(), to.length_squared()) < .000001: return
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(joint)).basis.orthonormalized().get_rotation_quaternion()
	var turn := Quaternion(from.normalized(), to.normalized())
	rig.set_bone_pose_rotation(joint, (parent.inverse() * turn * parent * rig.get_bone_pose_rotation(joint)).normalized())

# Solve in shoulder space using the performed elbow as a pole. For very
# straight arms use the prior bend plane to avoid flipping at full reach.
var plane := Vector3.ZERO
var braced := Vector3.ZERO

func advance_shoulder(offset: Vector3) -> bool:
	# The elbow alone cannot accommodate a draw hand far across the
	# chest. Let the collarbone follow the reach before solving the arm.
	var collar := rig.get_bone_parent(upper)
	var start := rig.get_bone_global_pose(collar)
	var d := clampf(offset.length(), .01, upper_length+lower_length)
	var along := (upper_length*upper_length + d*d - lower_length*lower_length) / (2.*d*upper_length)
	var required := (start.basis*axis).angle_to(offset) - acos(clampf(along,-1.,1.))
	var amount := smoothstep(1.62,2.37,required)
	if amount < .001: return false
	start.basis = Basis(Vector3.UP, .367*amount)*start.basis
	rig.set_bone_global_pose(collar,start)
	return true

func reach(goal: Vector3, weight: float) -> void:
	var a := rig.get_bone_global_pose(upper).origin
	var b := rig.get_bone_global_pose(elbow).origin
	var c := rig.get_bone_global_pose(wrist).origin
	var mark := c.lerp(goal, weight)
	var offset := mark - a
	if offset.length_squared() < .0001: return
	if not archer and c.distance_squared_to(goal) < .000001: return
	if plated and not left and advance_shoulder(offset):
		a = rig.get_bone_global_pose(upper).origin
		b = rig.get_bone_global_pose(elbow).origin
		offset = mark - a
	var d := clampf(offset.length(), absf(upper_length - lower_length) + .001, upper_length + lower_length - .0002)
	var n := offset.normalized()
	var pole := (b - a).slide(n)
	if not braced.is_zero_approx():
		pole = pole.normalized().lerp(braced.normalized().slide(n),minf(1.,braced.length()))
	if pole.length_squared() < .00006:
		pole = plane.slide(n)
		if pole.length_squared() < .00001:
			pole = Vector3(.4 if left else -.4, -.7, -.5).slide(n)
	if pole.length_squared() < .00001: return
	plane = pole.normalized()
	var x := (upper_length * upper_length - lower_length * lower_length + d * d) / (2. * d)
	var radius := sqrt(maxf(0., upper_length * upper_length - x * x))
	if archer and radius > .001:
		# With a fixed hand and two rigid bones the elbow travels on a
		# circle. Choose the closest point on it that keeps the upper arm
		# inside its natural arc, including when the palm crosses the body.
		var rest := (rig.get_bone_global_pose(rig.get_bone_parent(upper)).basis * axis).normalized()
		var projected := rest.slide(n)
		var span := radius * projected.length()
		var bound := cos(deg_to_rad(107. if plated else 113.)) * upper_length
		if span > .00001 and x * rest.dot(n) + radius * projected.dot(plane) < bound:
			var centre := projected.normalized()
			var arc := acos(clampf((bound - x * rest.dot(n)) / span, -1., 1.))
			var turn := centre.signed_angle_to(plane,n)
			plane = centre.rotated(n,clampf(turn,-arc,arc))
	var bend := n * x + plane * radius
	aim(upper, b - a, bend)
	b = rig.get_bone_global_pose(elbow).origin
	aim(elbow, rig.get_bone_global_pose(wrist).origin - b, n * d - bend)

static func twist(q: Quaternion, normal: Vector3) -> float:
	var v := Vector3(q.x, q.y, q.z)
	return wrapf(2. * atan2(v.dot(normal), q.w), -PI, PI)

func align_palm(local: Quaternion) -> Quaternion:
	# Limit deviation towards the little finger more than flexion. Use
	# the actual line to the knuckles, including the sculpt's bind angle.
	var lengthwise := local * knuckles
	var angle := forearm_axis.angle_to(lengthwise)
	var side := absf((local * breadth).dot(forearm_axis))
	# Joined palms are supported by one another. Allow the sideways
	# bend of that pose only for as long as the hands remain together.
	var limit := deg_to_rad(lerpf(49. if loaded else 21.,49.,prayer))
	var across := deg_to_rad(lerpf(29. if loaded else 13.,39.,prayer))
	var tilt := side / maxf(.0001, sin(angle))
	var bound := limit / sqrt(1. + tilt * tilt * (limit * limit / (across * across) - 1.))
	if angle <= bound: return local
	var straighten := Quaternion(lengthwise, forearm_axis)
	return (Quaternion.IDENTITY.slerp(straighten, 1. - bound / angle) * local).normalized()

static func through(previous: Quaternion, next: Quaternion, step: float) -> Quaternion:
	var distance := previous.angle_to(next)
	if distance <= step: return next
	return previous.slerp(next,step/distance).normalized()

# At contact the bone must point at the new joint immediately, but a
# returning run cycle can give it the opposite roll around that axis.
# Carry the old frame onto the new direction before admitting any twist.
static func transport(previous: Quaternion, goal: Quaternion, ray: Vector3, step: float) -> Quaternion:
	if previous.angle_to(goal) <= step: return goal
	var swing := Quaternion((previous*ray).normalized(), (goal*ray).normalized())
	var aligned := (swing * previous).normalized()
	return through(aligned,goal,maxf(step*.34,step-.42*swing.get_angle()))

func ease_fold(contact: bool) -> void:
	# The running and carrying clips were made for different arm lengths.
	# Leave room for the biceps and wrist cuff at the top of the swing.
	var joint := rig.get_bone_pose_rotation(elbow)
	var ray := joint * forearm_axis
	if upper_axis.dot(ray) > -.65: return
	var span := upper_axis.angle_to(ray)
	var limit := deg_to_rad(149. if contact else 143.)
	var slack := span - (limit - .11)
	if slack <= .0: return
	var pole := ray.cross(upper_axis)
	if pole.length_squared() < .000001: pole = ray.cross(bend_rest * forearm_axis)
	if pole.length_squared() < .000001: pole = ray.cross(Vector3.UP if absf(ray.y)<.9 else Vector3.RIGHT)
	var release := slack - .11 * (1. - exp(-slack / .11))
	rig.set_bone_pose_rotation(elbow, (Quaternion(pole.normalized(),release) * joint).normalized())

func finish_blend() -> void:
	# A hand-off between run and guard interpolates two valid forearms.
	# The intermediate arc can still fold past the biceps. Rotate the
	# cuffs with the corrected forearm and preserve their individual roll.
	var raw:=rig.get_bone_pose_rotation(elbow)
	if upper_axis.dot(raw*forearm_axis)>-.85:return
	ease_fold(true)
	var turn:=rig.get_bone_pose_rotation(elbow)*raw.inverse()
	for bone in bands:
		if bone>=0:rig.set_bone_pose_rotation(bone,(turn*rig.get_bone_pose_rotation(bone)).normalized())
	if hinge>=0:rig.set_bone_pose_rotation(hinge,bend_rest.slerp(rig.get_bone_pose_rotation(elbow),.53))

# During a change of stride the relaxed hand can take a shortcut through
# the sari. Keep the wrist and bangles outside the waist on the same side
# as the working shoulder. The elbow, cuff and fingers follow the correction.
func clear_silk() -> void:
	var base := rig.get_bone_global_pose(rig.find_bone("pelvis")).origin
	var chest := rig.get_bone_global_pose(rig.find_bone("spine_03")).origin
	var hand := rig.get_bone_global_pose(wrist).origin
	var near := Geometry3D.get_closest_point_to_segment(hand, base, chest)
	var offset := hand - near
	const GAP := .211
	if offset.length_squared() >= GAP*GAP: return
	var shoulder := rig.get_bone_global_pose(upper).origin
	var outward := (shoulder - chest).slide((chest-base).normalized()).normalized()
	var reach_out := offset.dot(outward)
	# Preserve the same clearance on a diagonal approach. Blending the
	# side margin down linearly lets the palm enter the hip on a turn.
	var padding := sqrt(maxf(.0, GAP*GAP - offset.slide(outward).length_squared()))
	if reach_out < padding:
		reach(hand + outward*(padding-reach_out), 1.)

func sample(hand: Transform3D, weight: float, contact: bool, dt := .0, walking_silk := false) -> void:
	if weight > 0.: reach(hand.origin, weight)
	var live := posing and dt > .0 and dt < .15
	if live and contact and not archer:
		var raw := rig.get_bone_pose_rotation(upper)
		var kept := transport(prior_upper,raw,rig.get_bone_rest(elbow).origin.normalized(),dt*11.3)
		var joint := (kept.inverse() * raw * rig.get_bone_pose_rotation(elbow)).normalized()
		rig.set_bone_pose_rotation(upper,kept)
		rig.set_bone_pose_rotation(elbow,transport(prior_lower,joint,forearm_axis,dt*11.8))
	elif live and not contact:
		# As a prop is released, blend out the last reach in joint space.
		# Never delay the elbow on the way into a live contact.
		var arm := through(prior_upper,rig.get_bone_pose_rotation(upper),dt*10.9)
		var fore := through(prior_lower,rig.get_bone_pose_rotation(elbow),dt*12.1)
		rig.set_bone_pose_rotation(upper, arm)
		rig.set_bone_pose_rotation(elbow, fore)
	if walking_silk: clear_silk()
	ease_fold(contact)
	prior_upper = rig.get_bone_pose_rotation(upper)
	prior_lower = rig.get_bone_pose_rotation(elbow)
	# The deltoid follows elevation much more strongly than axial twist.
	# Carry the remainder below the sleeve without moving the elbow.
	var shoulder := rig.get_bone_pose_rotation(upper)
	var delta := shoulder * shoulder_rest.inverse()
	var swing := Quaternion(axis, delta * axis)
	var roll := twist(swing.inverse() * delta, axis)
	if archer:
		# Crossing the signed half turn in a draw is a small change,
		# even though the two signed angles differ by almost 2 pi.
		if is_finite(axial_roll) and absf(roll-axial_roll) > PI and absf(roll) > 1.74:
			roll = axial_roll + angle_difference(axial_roll,roll)
		roll = clampf(roll,-PI,PI)
		if live: roll = move_toward(axial_roll,roll,dt*16.)
		axial_roll = roll
	var direction := rig.get_bone_global_pose(elbow).origin - rig.get_bone_global_pose(upper).origin
	var hanging := smoothstep(.24, .78, -direction.normalized().y)
	var sleeve := fold if plated and cap < 0 else cap
	if sleeve >= 0:
		rig.set_bone_pose_position(sleeve, rig.get_bone_pose_position(upper))
		var lift := (.58 if left else .544) if archer else .735
		var wrap := (.15 if left else .119) if archer else .065
		if plated and not left:
			lift = .638
			wrap = .155
		var mantle := Quaternion.IDENTITY.slerp(swing, lift) * Quaternion(axis, wrap * roll)
		rig.set_bone_pose_rotation(sleeve, (mantle * shoulder_rest).normalized())
	if archer:
		var share := .76 if left else (.42 if plated else .47)
		var corrected := (swing * Quaternion(axis, roll * share) * shoulder_rest).normalized()
		rig.set_bone_pose_rotation(elbow, (corrected.inverse() * shoulder * rig.get_bone_pose_rotation(elbow)).normalized())
		shoulder = corrected
		rig.set_bone_pose_rotation(upper, shoulder)
	# A raised draw arm needs a round cap. In a relaxed pose the cap and
	# biceps must follow the hanging upper arm to avoid a second elbow.
	if sleeve >= 0:
		var cap_turn := rig.get_bone_pose_rotation(sleeve)
		rig.set_bone_pose_rotation(sleeve, cap_turn.slerp(shoulder, .50 * hanging))
	if fold >= 0 and fold != sleeve: rig.set_bone_pose_rotation(fold, shoulder_rest.slerp(shoulder, .773 + .104 * hanging))
	var lower := rig.get_bone_pose_rotation(elbow)
	if hinge >= 0:
		rig.set_bone_pose_rotation(hinge, bend_rest.slerp(lower, .53))
		var ridge := rig.get_bone_rest(elbow).origin.normalized() - lower * forearm_axis
		rig.set_bone_pose_position(hinge, rig.get_bone_rest(hinge).origin + ridge * (.016 if archer else .009))
	# Forearm roll is independent of flexion at the wrist. Distribute it
	# along the radial helper bones so neither the skin nor cuffs collapse.
	var local := (rig.get_bone_global_pose(elbow).basis.orthonormalized().get_rotation_quaternion().inverse() * hand.basis.orthonormalized().get_rotation_quaternion()).normalized()
	loaded = contact
	local = align_palm(local)
	# The source clip can be unchanged while the bow switches from
	# nocked to carried. Roll through the forearm, including its cuffs,
	# instead of rotating the palm half a turn in a single sample.
	if live:
		var step := (12.8 if contact else 8.7)*dt
		local = align_palm(through(prior_palm,local,step))
	prior_palm = local
	posing = true
	var pronation := twist(local * palm_rest.inverse(), forearm_axis)
	if live: pronation = move_toward(prior_roll,pronation,dt*12.9)
	prior_roll = pronation
	var neutral := Quaternion(forearm_axis, pronation) * palm_rest
	rig.set_bone_pose_rotation(wrist, local)
	if crease >= 0: rig.set_bone_pose_rotation(crease, neutral.slerp(local, .53))
	for i in bands.size():
		if bands[i] >= 0:
			rig.set_bone_pose_position(bands[i], rig.get_bone_pose_position(elbow))
			rig.set_bone_pose_rotation(bands[i], (lower * Quaternion(forearm_axis, pronation * fractions[i])).normalized())
