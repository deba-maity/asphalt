extends RefCounted
const Ceremony = preload("res://scripts/paired_performance.gd")
# The gameplay skeleton remains authoritative for input, collisions,
# choreography and prop anchors. Copy its final pose after IK and speech.
const Arm = preload("res://mithila/space/company/arm.gd")
const Draw = preload("res://mithila/space/company/draw.gd")
const Roll = preload("res://mithila/space/company/shoulder_roll.gd")
var roll: Roll
var bow_hand: Draw
var source: Skeleton3D
var target: Skeleton3D
var src := PackedInt32Array()
var dst := PackedInt32Array()
var offsets := PackedVector3Array()
var fixed_socket := PackedByteArray()
var arms: Array[Arm] = []
var portrait: MeshInstance3D
var expression_slots := PackedInt32Array()
var drive_slots := PackedInt32Array()
var rest_to_source := Transform3D.IDENTITY
var neck: int
var head: int
var neck_drop := Vector2.ZERO
var shoulders := PackedInt32Array()
var fitted := false
var giant := false
var sandals
var relaxed := .0
var last_up := Vector3.UP
var clasped := false
var royal := false
var sash := false
var court

func bind(driver: Skeleton3D, model: Node3D, key: String, slots: Dictionary = {}) -> bool:
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty(): return false
	source = driver
	target = rigs.front()
	head = target.find_bone("Head")
	neck = target.find_bone("neck_01")
	if head < 0: return false
	var archer := key.begins_with("Rama") or key.begins_with("Lakshmana")
	var princess := key.begins_with("Sita") or key == "FalseSita"
	clasped = princess
	royal = key in ["Vibhishana","BharataRegent","Bharata","Shatrughna","Janaka","Dasharatha","Suparshva"]
	sash = key == "Janaka"
	if key in ["BharataRegent","Bharata","Vibhishana","Suparshva","Kaikeyi","Kausalya","Sumitra","Mandodari","Manthara"]:
		court = preload("res://mithila/space/company/audience.gd").new()
		court.bind(model,target,key)
	fitted = archer or princess
	if archer:
		roll = Roll.new()
		roll.bind(target)
	giant = key == "Kumbhakarna"
	if giant:
		sandals = preload("res://mithila/space/footwork.gd").new()
		sandals.bind(target)
	if archer: neck_drop = Vector2(.006 if key.begins_with("Rama") else .008, .007)
	if key == "Ravana": neck_drop = Vector2(.014, .012)
	if princess: neck_drop = Vector2(.014, .012 if key == "Sita" else .015)
	var draws := archer or key in ["Prince", "Ravana", "Indrajit", "Khara", "Atikaya"]
	for side in ["l", "r"]:
		var arm := Arm.new()
		arm.plated = key in ["Ravana", "Indrajit"]
		if arm.bind(source, target, side, draws): arms.append(arm)
		if princess: shoulders.append(target.find_bone("clavicle_" + side))
	if arms.size() == 2 and (slots.size() or key in ["Prince","Trijata"]):
		bow_hand = Draw.new()
		bow_hand.bind(target,key)
	for j in target.get_bone_count():
		var bone := target.get_bone_name(j)
		var i := source.find_bone(bone)
		if i < 0: continue
		src.append(i)
		dst.append(j)
		# Preserve fitted segment lengths. Only copy movement relative to rest.
		var offset := target.get_bone_rest(j).origin - source.get_bone_rest(i).origin
		if bone == "root": offset = Vector3.ZERO
		offsets.append(offset)
		# Some original takes resize the arms in translation tracks. The
		# fitted bind already includes those changes, including the helper
		# bones that share each pivot. Their lengths must stay in sync.
		var limb := bone.trim_prefix("Bend_").trim_suffix("_l").trim_suffix("_r")
		fixed_socket.append(1 if limb in ["upperarm", "lowerarm", "hand"] else 0)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.get_blend_shape_count() < 15: continue
		portrait = mesh
		for i in mesh.get_blend_shape_count():
			var channel := String(mesh.mesh.get_blend_shape_name(i))
			mesh.set_blend_shape_value(i, 0.)
			if slots.has(channel):
				expression_slots.append(i)
				drive_slots.append(slots[channel])
		break
	# Both the staging plinth and hero GLBs offset the feet to frame a
	# portrait. Keep the campaign's ground, direction and authored height.
	var local := model.global_transform.affine_inverse() * target.global_transform
	rest_to_source = local.affine_inverse()
	return true

func settle(bone: int, shift: Vector3) -> void:
	var parent := target.get_bone_parent(bone)
	var basis := target.get_bone_global_pose(parent).basis
	target.set_bone_pose_position(bone, target.get_bone_rest(bone).origin + basis.inverse() * shift)

func support_sandals() -> void:
	# Work in the model's unscaled metres. A small tilt of the leather
	# at this scale puts an entire foot below the battlefield.
	var weight := smoothstep(.57,.81,target.get_bone_global_pose(sandals.hip_joint).origin.y)
	if weight <= .0: return
	for i in 2:
		var foot: int = sandals.legs[i][2]
		var pose := target.get_bone_global_pose(foot)
		# Plane of the flat sole in the ankle joint's local frame.
		var up := pose.basis * Vector3(.0,-.260495,-.965475)
		var load := weight*(1.-smoothstep(.084,.138,pose.origin.y))
		load *= smoothstep(.865,.987,up.y)
		if load <= .0: continue
		var turn := Quaternion.IDENTITY.slerp(Quaternion(up.normalized(),Vector3.UP),load)
		pose.basis = Basis(turn)*pose.basis
		target.set_bone_global_pose(foot,pose)
		var lift := maxf(.0,.08699-pose.origin.y)
		sandals.translate_sole(i,target.global_basis*Vector3.UP*(load*lift))

# The wedding clips were authored on different wrists. Direct both
# fitted palms to the shared stage mark as their hands come together.
func vow_hand(offer: bool, clock: float) -> Transform3D:
	var point := Ceremony.vow(clock)
	point += Vector3(.003,.042,.034) if offer else Vector3(.013,-.042,.009)
	var fingers := (Vector3(.982,.123,.201) if offer else Vector3(-.881,.035,.466)).normalized()
	# On the way up the supporting hand is tilted towards the thumb.
	# Set the fingertips down on its open side before both palms level.
	if offer:
		point += Vector3(.0,-.024,.019) * (1.-smoothstep(1.81,2.68,clock))
		point.y -= .005 * smoothstep(4.,4.8,clock)
	var normal := (Vector3.UP if offer else Vector3.DOWN).slide(fingers).normalized()
	var basis := Basis(normal, fingers, normal.cross(fingers))
	var local := target.global_basis.orthonormalized().inverse()*basis
	return Transform3D(local, target.to_local(point)-local*Vector3(.0,.081,.0))

func apply(frame: Node3D, expressions: PackedFloat32Array, contact: bool, stance = null, dt := 0.) -> void:
	frame.global_transform = source.global_transform * rest_to_source
	for k in src.size():
		var pose := source.get_bone_pose(src[k])
		if fixed_socket[k]:
			pose.origin = target.get_bone_rest(dst[k]).origin
		else:
			pose.origin += offsets[k]
		target.set_bone_pose(dst[k], pose)
	if sandals: support_sandals()
	if roll:
		if frame.actor.motion == "agile/Roll": roll.sample(frame.actor)
		elif roll.sling: roll.release()
	if neck_drop.x > 0.:
		settle(neck, Vector3.DOWN * neck_drop.x)
		settle(head, Vector3.DOWN * neck_drop.y)
	for i in shoulders.size():
		settle(shoulders[i], Vector3(-.022 if i == 0 else .022, -.001, 0.))
	if stance: stance.plant(frame.actor, dt)
	var shooting := bow_hand != null and bow_hand.prepare(source,arms[0],frame.actor.motion=="range/Shoot")
	var lifting := false
	if bow_hand and not stance and not shooting and frame.actor.motion in ["chapter/CeremonialLift","chapter/ReturnTheBow"]:
		lifting = bow_hand.ceremony(frame.actor.stave,frame.actor.bearing,arms)
	if court: court.blend(frame.actor,target,not shooting and not contact,dt)
	var at_rest: bool = not stance and not contact and not shooting and frame.actor.motion == frame.actor.rest_clip
	var pilgrim = frame.actor.pilgrim if bow_hand and not stance and not shooting else null
	var carrying: bool = pilgrim and is_instance_valid(pilgrim.walking_stick) and pilgrim.walking_stick.is_visible_in_tree()
	relaxed = move_toward(relaxed,1. if at_rest else .0,dt*5.2)
	# A cut to a sleeping pose tips the actor onto the bedding at once.
	# Do not carry the previous upright arm swing into that first shot.
	var up: Vector3 = frame.actor.basis.y.normalized()
	var arm_dt := .0 if up.dot(last_up) < .49 else dt
	last_up = up
	var stride: bool = clasped and not contact and frame.actor.motion in [frame.actor.pace_clip, frame.actor.jog_clip]
	var overlap := .0
	if clasped and relaxed > .0 and not contact and arms.size() == 2:
		var span := target.get_bone_global_pose(arms[0].wrist).origin - target.get_bone_global_pose(arms[1].wrist).origin
		overlap = relaxed * (1.-smoothstep(.248,.328,span.length()))
	for arm in arms:
		arm.braced = bow_hand.brace if shooting and arm.left else Vector3.ZERO
		var held: float = source.get_meta(&"contact_l" if arm.left else &"contact_r", 0.)
		if frame.key=="Trijata" and not arm.left and held>.5:
			arm.braced=Vector3(-.23,-.873,-.572)
		var cane := carrying and arm.left and held <= .001
		if cane: held = 1.
		var weight := 1. if contact else lerpf(.38 if fitted else .21, 1., held)
		var palm := source.get_bone_global_pose(arm.source_hand)
		var grasp := .0
		var free := .0
		if clasped and held < .01 and not contact and frame.actor.motion == "chapter/Jog":
			free = .90
		if royal and not contact and not shooting and held < .01:
			# Let free fingers fall into a gentle curl below the ribcage.
			# Janaka's hanging silk occupies the inside of the left wrist.
			var low := 1. - smoothstep(1.12,1.36,palm.origin.y)
			free = low*smoothstep(.12,.235,absf(palm.origin.x))
			if sash and arm.left:
				var waisted := free*smoothstep(.822,.974,palm.origin.y)*(1.-smoothstep(.22,.315,palm.origin.z))
				palm.origin.z += .074*waisted
				weight = lerpf(weight,1.,waisted)
		if overlap > .001 and held < .01 and arm.left:
			# Lay the left palm against the right, keeping the little
			# finger inside the clasp as she looks from side to side.
			var facing := Vector3(-.827,-.018,.562).normalized()
			var inward := Vector3(-.562,.043,-.827).slide(facing).normalized()
			var cupped := Basis(inward,facing,inward.cross(facing))
			var wrist := target.get_bone_global_pose(arm.wrist).origin
			palm = palm.interpolate_with(Transform3D(cupped, wrist+Vector3(-.006,.004,-.032)),overlap)
			weight = lerpf(weight,1.,overlap)
		if court:
			var pause: float = court.power(arm.left)
			if court.prayer: arm.prayer = minf(pause,court.power(not arm.left))
			if pause > .0:
				palm = palm.interpolate_with(court.resting_palm(target,arm),pause)
				weight = lerpf(weight,1.,pause)
				free *= 1.-pause
		if not frame.forest and not arm.left and frame.actor.motion in ["chapter/GiveHand", "chapter/TakeHand"]:
			var at: float = frame.actor.combat.stamp
			var meet := smoothstep(.86,1.96,at)
			var vow := vow_hand(frame.actor.motion == "chapter/GiveHand",at)
			palm = palm.interpolate_with(vow, meet)
			weight = lerpf(weight,1.,meet)
		if shooting:
			grasp = bow_hand.hand_weight if arm.left else (1. if bow_hand.tracking else bow_hand.hook)
			if grasp > .001:
				palm = palm.interpolate_with(bow_hand.wrist(arm.left), grasp)
		elif lifting:
			arm.braced = bow_hand.pole(arm.left)
			grasp = bow_hand.hold(arm.left)
			if grasp > .001:
				palm = palm.interpolate_with(bow_hand.underhand(arm.left),grasp)
		var resting := arm.support() if giant and held < .01 else .0
		arm.sample(palm, maxf(weight, grasp)*(1.-resting), contact or held > .65 or grasp > .05, arm_dt, stride and held < .01)
		if cane:
			bow_hand.close_hand(1,1.)
			pilgrim.seat_in_hand(target.global_transform*target.get_bone_global_pose(arm.wrist))
		if bow_hand and held > .0:
			var handle:float=source.get_meta(&"handle_l" if arm.left else &"handle_r",.0)
			if handle > .0:bow_hand.close_hand(1 if arm.left else 2,handle)
		if held < .01 and not shooting and not contact and (relaxed > .0 or resting > .0 or free > .0):
			var quiet := relaxed*(.96 if giant else .61)
			if court: quiet *= 1.-court.power(arm.left)
			arm.soften(maxf(free*.94,maxf(quiet,resting)))
	if court: court.fingers(target)
	if shooting: bow_hand.curl()
	elif lifting: bow_hand.lift()
	if stance:
		stance.gesture()
		for arm in arms:
			var turn := target.get_bone_pose_rotation(arm.wrist)
			target.set_bone_pose_rotation(arm.wrist, arm.align_palm(turn))
		stance.follow(frame.actor, dt)
		for arm in arms:
			arm.finish_blend()
			var hand := target.get_bone_pose_rotation(arm.wrist)
			target.set_bone_pose_rotation(arm.wrist, arm.align_palm(hand))
	for i in expression_slots.size():
		var index := drive_slots[i]
		if index < expressions.size():
			portrait.set_blend_shape_value(expression_slots[i], maxf(0., expressions[index]))
