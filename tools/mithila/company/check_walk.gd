extends SceneTree

# Run against a staged Windows campaign with --headless --fixed-fps 30
# and a private profile. After -- pass --external-input --mithila-preview
# --label=walk-check. Samples the final campaign skeleton after motion transfer.
const Feet = preload("res://mithila/space/footwork.gd")
const Walker = preload("res://mithila/space/promise/bystander.gd")
const Extra = preload("res://mithila/space/company/extra.gd")
const RATES := [15., 30., 60.]
const FLOOR := Rect2(-60., -60., 120., 120.)
var game
var failures := 0
var count := 0

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" or "--external-input" not in args or "--mithila-preview" not in args:
		quit(2)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.focused = true
	await process_frame
	if not game.profile.path.begins_with("user://verification-"):
		quit(3)
		return
	game.start_at("departure", false, 0)
	var deadline := Time.get_ticks_msec() + 120000
	while game.mode != "travel" or not is_instance_valid(game.walk) or not game.walk.ready_to_play:
		if game.mode == "error" or Time.get_ticks_msec() > deadline:
			fail("Could not open the departure from Ayodhya")
			await game.quit_game(1)
			return
		game._process(1./30.)
		OS.delay_msec(1)
		await process_frame
	await campaign()
	var expected := ["Rama", "Lakshmana", "SitaCourtyard", "Dipika", "Potter"]
	for cast in get_nodes_in_group("campaign_cast"):
		if not cast.is_visible_in_tree() or cast.key not in expected: continue
		if not cast.motion or not cast.model.is_visible_in_tree(): continue
		expected.erase(cast.key)
		cast.set_process(false)
		# Give each actor a clear stretch of ground to repeat the same
		# sequence without set geometry changing the requested velocity.
		cast.actor.walk_clearance = null
		for rate: float in RATES: lane(cast, rate)
	if expected: fail("Missing visible cast " + str(expected))
	var stage := Node3D.new()
	root.add_child(stage)
	for key in ["Guest01", "Guest05", "WaterBearer"]:
		var extra := Extra.new()
		if not extra.fit(stage, key):
			fail("Missing bystander " + key)
			continue
		for rate: float in RATES: bystander(extra, key, rate)
	stage.free()
	print("PASS" if not failures else "FAIL", " ", count, " fitted poses, ", failures, " failures.")
	await game.quit_game(1 if failures else 0)

func campaign() -> void:
	# Exercise normal navigation and companion following before isolating
	# individual strides. Let the campaign process the fitted rigs itself.
	var stage = game.walk
	var start: Vector3 = stage.hero.global_position
	stage.test_move = true
	var active := {}
	for j in 103:
		stage.manual_move = Vector2.UP if j < 78 else Vector2.ZERO
		game._process(1./30.)
		await process_frame
		for cast in get_nodes_in_group("campaign_cast"):
			if not cast.is_visible_in_tree() or not cast.motion or not cast.actor.travelling: continue
			active[cast.key] = active.get(cast.key, 0) + 1
	stage.test_move = false
	var distance := start.distance_to(stage.hero.global_position)
	print("Campaign travel ", distance, " m, moving frames ", active)
	if distance < 1. or not active.has("Rama") or active.size() < 2:
		fail("Could not exercise movement and following through the game")

func lane(cast, rate: float) -> void:
	var actor = cast.actor
	var rig: Skeleton3D = cast.motion.target
	var feet := Feet.new()
	feet.bind(rig)
	feet.bridal_soles = actor.feet.bridal_soles
	var hips := rig.find_bone("pelvis")
	var palm := rig.find_bone("hand_l")
	var dt := 1./rate
	actor.stop()
	actor.position = Vector3.ZERO
	actor.rotation = Vector3.ZERO
	var elapsed := .0
	var duration := 0
	var low := INF
	var high := -INF
	var hand_near := INF
	var hand_far := -INF
	var prev := [Vector3.INF, Vector3.INF]
	var drift := PackedFloat32Array()
	var ground := .0
	var swing := .0
	var contacts := 0
	var previous := ""
	var stopped := Vector3.INF
	var tried_run := false
	var turned := false
	var pivot_gap := INF
	for segment in [
		[.6, Vector3.ZERO], [3., Vector3.BACK * 1.62],
		[.8, Vector3.BACK * .68], [.8, Vector3.BACK * 2.14],
		[.7, Vector3.BACK * 3.21], [.7, Vector3.BACK * 5.42],
		[1.2, Vector3.BACK * 1.48], [.9, Vector3.RIGHT * 1.43],
		[1.4, Vector3.LEFT * 1.45], [1., Vector3.ZERO]]:
		var wish: Vector3 = segment[1]
		if wish == Vector3.ZERO and elapsed > 1.: stopped = actor.position
		for frame in roundi(segment[0]*rate):
			elapsed += dt
			var start := Time.get_ticks_usec()
			actor.walk(wish, dt, FLOOR, elapsed)
			cast._process(dt)
			duration += Time.get_ticks_usec() - start
			count += 1
			var hip := rig.get_bone_global_pose(hips).origin
			var hand := rig.get_bone_global_pose(palm).origin
			if not hip.is_finite() or not hand.is_finite() or not actor.global_transform.is_finite():
				fail(cast.key + " invalid pose")
				return
			if actor.running: tried_run = true
			if actor.global_basis.z.normalized().dot(Vector3.LEFT) > .9: turned = true
			if actor.feet.turning_in_place and actor.feet.cut_weight > .5:
				var span: Vector3 = actor.to_local(feet.mark(0,false)) - actor.to_local(feet.mark(1,false))
				pivot_gap = minf(pivot_gap, span.x)
			if not is_equal_approx(wish.z, 1.62) or frame*dt < .55: continue
			if not actor.step_side.is_empty():
				if previous == actor.step_side: fail(cast.key + " repeated footfall")
				previous = actor.step_side
				contacts += 1
			low = minf(low, hip.y)
			high = maxf(high, hip.y)
			hand_near = minf(hand_near, hand.z)
			hand_far = maxf(hand_far, hand.z)
			var bottom := INF
			for side in 2:
				var foot := feet.midpoint(side, true)
				if not foot.is_finite():
					fail(cast.key + " invalid sole")
					return
				var height: float = foot.y - actor.global_position.y
				bottom = minf(bottom, height)
				swing = maxf(swing, height)
				# Follow the same point during flat support. Rolling
				# from heel to toe pivots the centre of the foot.
				var phase := fposmod(actor.gait_phase - .49267*side, 1.)
				if phase >= .13 and phase < .34:
					if prev[side].is_finite():
						drift.append((foot - prev[side]).slide(Vector3.UP).length()/dt)
					prev[side] = foot
				else: prev[side] = Vector3.INF
			ground = maxf(ground, absf(bottom))
	drift.sort()
	var slip := drift[floori(drift.size()*.9)] if not drift.is_empty() else INF
	var id := "%s %d Hz" % [cast.key, rate]
	print(id, " p90 planted speed %.3f m/s, contact %.1f mm, hips %.1f mm, hand %.1f mm, %d us/pose" %
		[slip, ground*1000, (high-low)*1000, (hand_far-hand_near)*1000, roundi(duration*dt/elapsed)])
	if drift.size() < 3 or slip > .095 or contacts < 4 or ground > .013 or swing < .033:
		fail(id + " stance or swing")
	if high-low < .014 or high-low > .065:
		fail(id + " weight transfer")
	if cast.key in ["Rama", "Lakshmana"] and hand_far-hand_near < .19:
		fail(id + " arm swing")
	if not turned or (cast.key in ["Rama", "Lakshmana", "SitaCourtyard"] and not tried_run):
		fail(id + " turn or pace change")
	if cast.key in ["Rama", "Lakshmana"] and (pivot_gap < .08 or not is_finite(pivot_gap)):
		fail(id + " crossing toes or missing pivot " + str(pivot_gap))
	if actor.travelling or not actor.feet.stopping_from.is_empty() or actor.position.distance_to(stopped) > .19:
		fail(id + " did not settle")

func bystander(extra: Extra, key: String, rate: float) -> void:
	var walker := Walker.new([0., 0., 0., 0., 0., 6., .5], Color(.3, .0, .0, .53), 0, 1.04, 1.03)
	var empty: Array[Vector2] = []
	var dt := 1./rate
	var low := INF
	var high := -INF
	var drift := .0
	var ground := .0
	var contacts := 0
	var sole := .09 if extra.model.find_child("Bound sandals*",true,false) else .073
	var prev := Vector3.INF
	var leg := extra.rig.find_bone("foot_l")
	var hip := extra.rig.find_bone("pelvis")
	var frames := roundi((walker.duration+.6)*rate)
	var duration := 0
	for frame in frames:
		var sec := frame*dt
		walker.sample(sec-walker.delay, dt, Vector2(90.,0.), empty, null)
		var start := Time.get_ticks_usec()
		extra.play(walker.pose, sec, walker.dye.g, walker.dye.b)
		duration += Time.get_ticks_usec()-start
		count += 1
		if walker.dye.b < .999: continue
		var y := extra.rig.get_bone_global_pose(hip).origin.y
		high = maxf(high,y)
		low = minf(low,y)
		if walker.dye.g >= .13 and walker.dye.g < .32:
			var foot := extra.rig.to_global(extra.rig.get_bone_global_pose(leg).origin)
			ground = maxf(ground,absf(foot.y - sole * extra.rig.global_basis.y.length()))
			if prev.is_finite():
				drift = maxf(drift, (foot-prev).slide(Vector3.UP).length()/dt)
				contacts += 1
			prev = foot
		else: prev = Vector3.INF
	var id := "%s %d Hz" % [key, rate]
	print(id, " peak planted speed %.3f m/s, hips %.1f mm, %d us/pose" % [drift, (high-low)*1000, roundi(float(duration)/frames)])
	if contacts < 3 or not is_finite(drift) or drift > .06 or ground > .009 or high-low < .017 or high-low > .08 or walker.dye.b > .0:
		fail(id + " crowd stride or arrival")
