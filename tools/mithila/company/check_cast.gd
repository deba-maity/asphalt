extends SceneTree

# Run on a private verification profile with --external-input --mithila-preview.
# --journey <completed test export> enables individual encounters in IV-X.
# Pass --start=N and --count=N to repeat a range after a correction.
# --stances exercises the forest cast. --strides checks Sita's pace changes.
# --contacts checks the wedding, the bedside clasp and the handoff of Agastya's bow.
# --journey <export> --props checks the bowl, chariot sword, bow exchanges and both spear approaches.
const TRANSFER = preload("res://scripts/portable_journey.gd")
var game
var args := OS.get_cmdline_user_args()
var failures := 0
var checked := 0
var seen := {}
var observations := 0
var worst := 0.
var bend := [0., 0.]
var step := 1./30.

func _initialize() -> void:
	call_deferred("run")

func option(prefix: String, fallback: int) -> int:
	for arg in args:
		if arg.begins_with(prefix): return int(arg.trim_prefix(prefix))
	return fallback

func run() -> void:
	if DisplayServer.get_name() != "headless" or "--external-input" not in args or "--mithila-preview" not in args:
		quit(2)
		return
	root.size = Vector2i(1280, 720)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.focused = true
	await process_frame
	if not game.profile.path.begins_with("user://verification-"):
		quit(3)
		return
	if "--props" in args and "--journey" not in args:
		fail("--props needs --journey and a completed test export")
		await game.quit_game(4)
		return
	if "--contacts" in args:
		await check_wedding()
		await check_contacts("monsoon", 40, "breath")
		await check_contacts("agastya", 20, "agastyabow")
		print("PASS" if not failures and observations else "FAIL", " ", observations, " contact frames, ", failures, " failures.")
		await game.quit_game(0 if not failures and observations else 1)
		return
	if "--strides" in args:
		await check_strides()
		print("PASS" if not failures and observations else "FAIL", " ", observations,
			" stride poses, ", failures, " failures.")
		await game.quit_game(0 if not failures and observations else 1)
		return
	if "--stances" in args:
		await check_stances()
		print("PASS" if not failures and checked else "FAIL", " ", checked, " forest roles, ", observations,
			" poses, peak relaxed and loaded wrist angles ", bend, ", ", failures, " failures.")
		await game.quit_game(0 if not failures and checked else 1)
		return
	var cases := []
	for area in game.FOREST_ROUTES.keys() + game.MITHILA.LOCATIONS.keys() + game.TERRITORY.QUARTERS + game.KOSALA.AREAS + game.DANDAKA.AREAS:
		cases.append([area, 0])
	if "--journey" in args:
		var transfer := TRANSFER.new()
		if args.find("--journey") + 1 >= args.size():
			fail("Missing test journey path")
			await game.quit_game(4)
			return
		var saved := transfer.decode(transfer.read_file(args[args.find("--journey") + 1]), game)
		if saved.is_empty() or not transfer.install(game, saved):
			print("FAIL verification journey ", transfer.failure)
			quit(4)
			return
		game.profile.restore(true, true)
		if "--props" in args:
			await check_prop("fivefigures", 100, "refuge_answer")
			await check_prop("westsally", 50, "mirage_blade")
			await check_bow_exchange()
			for side in 2: await check_guard(side)
			print("PASS" if not failures else "FAIL", " ", observations, " prop frames, ", failures, " failures.")
			await game.quit_game(0 if not failures else 1)
			return
		var areas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.BEYOND.WAYS)).areas
		for area in areas:
			for leg in areas[area].legs:
				if "--walk-ups" not in args or not leg.get("direct", false):
					cases.append([area, int(leg.step)])
		# A completed journey records just one of the two artisan routes.
		# Keep the original case indices and exercise both costumes at the end.
		if "--activities" in args:
			cases.append(["highlanes", 50, 3, "IslandDyer"])
			cases.append(["highlanes", 50, 4, "Coppersmith"])
	else:
		for area in game.BEYOND.AREAS: cases.append([area, 0])
	game.profile.quality = 1
	game.profile.adaptive = false
	var first := option("--start=", 0)
	var frames := maxi(3, option("--frames=", 8))
	var limit := mini(cases.size(), first + option("--count=", cases.size()))
	print("CASES ", first, " to ", limit - 1, " of ", cases.size())
	for i in range(first, limit):
		game.show_menu()
		await process_frame
		var area: String = cases[i][0]
		var leg: int = cases[i][1]
		game.route_data = {}
		var start := Time.get_ticks_msec()
		if cases[i].size() > 2:
			game.route_data = game.BEYOND.MOMENTS.snapshot(game, game.BEYOND.book_index(area), area, leg)
			if game.route_data.is_empty():
				fail("Missing rooftop encounter " + str(cases[i]))
				continue
			game.route_data.choices.lanka_roof = cases[i][2]
			game.start_at(area, false, 0)
		elif leg:
			game.BEYOND.MOMENTS.play(game, game.BEYOND.book_index(area), area, leg)
		else:
			game.start_at(area, false, 0)
		if game.scene_id != area or not await ready_case():
			fail("Could not load " + str(cases[i]))
			continue
		var actors := {}
		if leg and ("--activities" in args or "--walk-ups" in args):
			enter_activity()
		for frame in frames:
			game.focused = true
			game._process(step)
			await process_frame
			if frame < 2: continue
			for cast in get_nodes_in_group("campaign_cast"):
				if not cast.is_visible_in_tree() or cast.is_queued_for_deletion(): continue
				inspect(cast, actors, frame == 2)
			for kind in ["campaign_creature", "campaign_extra"]:
				for model in get_nodes_in_group(kind):
					if not model.is_visible_in_tree() or model.is_queued_for_deletion(): continue
					var key := str(model.get_meta("cast_key", ""))
					if key.is_empty() or not model.global_transform.is_finite():
						fail("Invalid " + kind + " at " + area)
						continue
					actors[key.to_lower()] = key
					seen[key] = seen.get(key, 0) + 1
					observations += 1
		if cases[i].size() > 2 and cases[i][3] not in actors.values():
			fail("Missing rooftop character " + str(cases[i][3]))
		checked += 1
		print("CASE ", i, " ", area, ".", leg, " ", Time.get_ticks_msec()-start, " ms ", JSON.stringify(actors))
	print("CAST ", JSON.stringify(seen))
	print("Maximum wrist deviation in degrees, relaxed and contact ", bend)
	print("PASS" if not failures and checked else "FAIL", " ", checked, " entrances, ", observations,
		" actor frames, ", seen.size(), " distinct costumes, maximum pivot gap ", worst, " m, ", failures, " failures.")
	await game.quit_game(0 if not failures and checked else 1)

# Sweep through different phases of the run as the cloth settles. The
# wrist can be clear even when the metacarpals pass through the hip.
func check_strides() -> void:
	game.start_at("departure", false, 0)
	if not await ready_case():
		fail("Could not load the departure from Ayodhya")
		return
	var sita
	for cast in get_nodes_in_group("campaign_cast"):
		if cast.is_visible_in_tree() and cast.key == "SitaCourtyard":
			sita = cast
			break
	if not sita or not sita.motion:
		fail("Missing Sita at departure")
		return
	var actor = sita.actor
	var rig: Skeleton3D = sita.motion.target
	var actors := {}
	var sec := .0
	var shortest := INF
	for rate: float in [24., 30., 60.]:
		var dt := 1. / rate
		for j in 714:
			var tick := j % 42
			sec += dt
			var clip: String = actor.jog_clip if tick < 16 else actor.pace_clip if tick < 31 else actor.rest_clip
			actor.acting(clip, dt, sec * 1.32, sec, {}, .0, "look", actor.to_global(Vector3(.16,1.54,2.1)), true)
			sita._process(dt)
			inspect(sita, actors, j == 0)
			var waist := rig.get_bone_global_pose(rig.find_bone("pelvis")).origin
			var chest := rig.get_bone_global_pose(rig.find_bone("spine_03")).origin
			for arm in sita.motion.arms:
				var hand := rig.get_bone_global_pose(arm.wrist)
				var palm := hand * Vector3(.016 if arm.left else -.016, .084, .0)
				var centre := Geometry3D.get_closest_point_to_segment(palm, waist, chest)
				var gap := palm.distance_to(centre)
				shortest = minf(shortest, gap)
				if gap < .12:
					fail("Hand inside the sari during %s at %d fps, frame %d" % [clip, rate, j])
	print("Minimum palm distance from torso axis ", shortest, " m")

# Check the skeleton used for rendering. On the source rig a bow rotates
# both feet off the ground. The live fitted pose has to absorb that tilt.
func check_stances() -> void:
	var library = preload("res://mithila/space/company/library.gd")
	var vanara = preload("res://mithila/space/borrowed/vanara.gd")
	var stage := Node3D.new()
	root.add_child(stage)
	var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(library.INDEX))
	for key in roster:
		if roster[key].face not in ["ape", "bear"]: continue
		var actor = vanara.spawn(stage, key.to_lower())
		actor.position = Vector3(1.412, .713, -23.164)
		actor.rotation.y = .628
		var cast = actor.get_node("CampaignCast")
		cast.set_process(false)
		var actors := {}
		for j in 135:
			var action := "run" if j < 20 else "crouch" if j < 69 else "bow" if j > 83 else "idle"
			actor.play(j * step, step, action, actor.to_global(Vector3(.3, .48, 1.63)), .5 + .5 * cos(j * .161))
			cast._process(step)
			inspect(cast, actors, j == 0)
			if not cast.motion: break
			if action not in ["crouch", "bow"]: continue
			var rig: Skeleton3D = cast.motion.target
			if action == "bow":
				var chest := rig.get_bone_global_pose(rig.find_bone("spine_03")).origin
				var head := rig.get_bone_global_pose(rig.find_bone("Head")).origin
				for arm in cast.motion.arms:
					var elbow := rig.get_bone_global_pose(arm.elbow).origin
					var palm := rig.get_bone_global_pose(arm.wrist)*Vector3(.0,.083,.0)
					for centre in [chest, head]:
						var near := Geometry3D.get_closest_point_to_segment(centre, elbow, palm)
						if near.distance_to(centre) < .113:
							fail("Forearm crossing the body on %s during bow at %d" % [key, j])
			for side in ["l", "r"]:
				var ankle := rig.find_bone("foot_" + side)
				var toe := rig.find_bone("ball_" + side)
				if ankle < 0 or toe < 0:
					fail("Missing leg joints on " + key)
					break
				var heel: Vector3 = actor.to_local(rig.to_global(rig.get_bone_global_pose(ankle).origin))
				var ball: Vector3 = actor.to_local(rig.to_global(rig.get_bone_global_pose(toe).origin))
				if not heel.is_finite() or not ball.is_finite() or absf(heel.y - .074) > .022 or absf(ball.y - .013) > .022:
					fail("Unplanted foot on %s during %s at %d" % [key, action, j])
		if cast.motion:
			if key in ["Angada","Hanuman","Vali","Sugriva","Jambavan"]:
				check_gestures(actor, cast, actors)
			for j in 61:
				actor.play(j*step, step, "down", Vector3.INF, smoothstep(.0, 47., j))
				cast._process(step)
				inspect(cast, actors, false)
			var rig: Skeleton3D = cast.motion.target
			for name in ["Head", "pelvis", "foot_l", "foot_r", "Tail01", "Tail06"]:
				if name.begins_with("Tail") and roster[key].face == "bear": continue
				var joint := rig.find_bone(name)
				if joint < 0:
					fail("Missing " + name + " on " + key)
					continue
				var pt := rig.to_global(rig.get_bone_global_pose(joint).origin)
				var height: float = actor.to_local(pt).y
				if height < .025 or height > .243:
					fail("%s failed to settle to the ground at %s (%.3f)" % [key, name, height])
		checked += 1
		actor.queue_free()
		await process_frame
		await process_frame
	stage.queue_free()

# Exercise the actual appeal animation, including the less active hand
# and the return to listening. A single neutral frame misses the peak.
func check_gestures(actor, cast, actors: Dictionary) -> void:
	var rig: Skeleton3D = cast.motion.target
	var peak := Vector2.ZERO
	var last := {}
	var jump := .0
	for j in 228:
		var action := "talk" if j >= 24 and j < 198 else "idle"
		actor.play(j*step, step, action, actor.to_global(Vector3(.41,1.54,2.76)))
		cast._process(step)
		inspect(cast, actors, false)
		for arm in cast.motion.arms:
			var hand := rig.get_bone_global_pose(arm.wrist)
			var elbow := rig.get_bone_global_pose(arm.elbow).origin
			var axis: Vector3 = (hand.basis * arm.knuckles).normalized()
			if j < 24: continue
			var side := 0 if arm.left else 1
			peak[side] = maxf(peak[side], rad_to_deg((hand.origin-elbow).angle_to(axis)))
			if last.has(side): jump = maxf(jump, rad_to_deg(axis.angle_to(last[side])))
			last[side] = axis
	print(cast.key, " speech, wrist peaks in degrees L/R ", peak, " fastest turn ", jump)
	if peak.x > 21.2 or peak.y > 21.2 or jump > 30.:
		fail("Unnatural wrist during dialogue on " + cast.key)

# Evaluate world-space contacts on the fitted skeletons, after the
# character-specific hand limits and forearm twist have been applied.
func hand_frame(person: String, left := false) -> Transform3D:
	var model = game.walk.view.actors[person].get_node("CampaignCast")
	var rig: Skeleton3D = model.motion.target
	var hand := rig.find_bone("hand_l" if left else "hand_r")
	return rig.global_transform * rig.get_bone_global_pose(hand)

# Check the fitted fingers after both actors have finished their frame.
# The original skeletons can agree even when the visible hands are apart.
func check_wedding() -> void:
	game.show_menu()
	await process_frame
	game.route_data = {}
	game.start_at("wedding", false, 0)
	if game.scene_id != "wedding" or not await ready_case():
		fail("Could not enter wedding")
		return
	var pair := {}
	var frames := 0
	var vertical := Vector2(INF, -INF)
	var across := .0
	var raised := false
	for tick in 2700:
		game.focused = true
		game._process(step)
		await process_frame
		if game.scene_id != "wedding" or game.mode != "story": break
		if pair.size() < 2:
			for cast in get_nodes_in_group("campaign_cast"):
				if cast.is_visible_in_tree() and cast.key in ["Sita","RamaGroom"]: pair[cast.key] = cast
			if pair.size() < 2: continue
		var bride = pair.Sita.actor
		if bride.motion != "chapter/GiveHand" or bride.combat.stamp < 2.: continue
		var giver: Skeleton3D = pair.Sita.motion.target
		var receiver: Skeleton3D = pair.RamaGroom.motion.target
		var fingertips := giver.to_global(giver.get_bone_global_pose(giver.find_bone("middle_03_r")).origin)
		var support := receiver.to_global(receiver.get_bone_global_pose(receiver.find_bone("middle_01_r")).origin)
		var delta := fingertips - support
		vertical.x = minf(vertical.x, delta.y)
		vertical.y = maxf(vertical.y, delta.y)
		across = maxf(across, Vector2(delta.x, delta.z).length())
		frames += 1
		if bride.combat.stamp >= 6.:
			raised = true
			break
	observations += frames
	print("Wedding frames ", frames, " finger bone height difference ", vertical, " m, lateral ", across, " m")
	if not raised or frames < 60 or not vertical.is_finite() or not is_finite(across):
		fail("Incomplete wedding lift")
	elif vertical.x < .019 or vertical.y > .064 or across > .052:
		fail("Wedding fingers lost alignment with the supporting hand")

func check_contacts(area: String, leg: int, passage: String) -> void:
	game.show_menu()
	await process_frame
	var book = game.travel_book(area)
	var pages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book.WAYS))
	game.route_data = {}
	for row in pages.areas[area].legs:
		if int(row.step) == leg:
			var mark = row.get("options", [row])[0]
			game.route_data = {"area":area, "leg":leg, "x":mark.x, "z":mark.z+1.28, "heading":PI, "choices":{"road":"quay"}}
			break
	game.start_at(area, false, 0)
	if game.scene_id != area or not await ready_case():
		fail("Could not enter " + area)
		return
	var walk = game.walk
	walk.start_passage(passage)
	var samples := 0
	var low := INF
	var high := .0
	var overlap := 0
	var across := .0
	var max_dot := -1.
	var first := false
	var last := false
	for tick in 1200:
		game.focused = true
		game._process(step)
		await process_frame
		if game.mode != "travel" or walk.phase != "scene" or walk.passage != passage: break
		var progress: float = walk.line_clock / maxf(.001, walk.line_time)
		var gap: float
		if passage == "breath":
			if walk.line < 2 or (walk.line == 2 and progress < .72): continue
			if walk.line > 4: break
			var king := hand_frame("dasharatha")
			var queen := hand_frame("kausalya")
			var palm := Vector3(.0, .084, .018)
			gap = (king * palm).distance_to(queen * palm)
			max_dot = maxf(max_dot, king.basis.x.normalized().dot(queen.basis.x.normalized()))
			first = first or walk.line == 2
			last = last or walk.line == 4
		else:
			var gift: Node3D = walk.props.heirloom.gift
			if not gift.is_visible_in_tree():
				fail("Bow disappeared at frame " + str(tick))
				return
			var axis := gift.global_basis.y.normalized()
			var give := hand_frame("vasishtha") * Vector3(-.045, .079, -.009)
			var take := hand_frame("rama", true) * Vector3(.045, .079, -.009)
			var a := give.distance_to(gift.global_position + axis * .068)
			var b := take.distance_to(gift.global_position - axis * .062)
			var holding := give if a <= b else take
			across = maxf(across, (holding - gift.global_position).slide(axis).length())
			if maxf(a,b) < .03: overlap += 1
			gap = minf(a, b)
			first = first or (walk.line == 0 and a < .03 and b > .09)
			last = last or (walk.line == 1 and b < .03 and a > .09)
		if not is_finite(gap):
			fail("Non-finite hand placement in " + passage)
			return
		samples += 1
		low = minf(low, gap)
		high = maxf(high, gap)
	print(passage, " frames ", samples, " min/max m ", [low,high], " ends ", [first,last],
		" shared grip frames ", overlap, " palm dot ", max_dot)
	if samples < 30 or not first or not last:
		fail("Incomplete contact sequence in " + passage)
	elif passage == "breath":
		if low < .024 or high > .072 or max_dot > -.52: fail("Lost palm contact during the farewell")
	else:
		print("Maximum sideways displacement of the bow in the hand ", across, " m")
		if high > .032 or across > .024 or overlap < 3:
			fail("Lost contact during the bow transfer")
	observations += samples

func enter_activity() -> void:
	if game.mode != "travel" or game.walk.phase == "activity": return
	var w = game.walk
	if w.phase == "roam" and not w.target.scene.is_empty():
		w.start_passage(w.target.scene)
	if w.target.task.is_empty(): return
	if w.phase == "scene":
		w.end_scene()
	elif w.phase == "roam":
		w.exchange.stop()
		w.hero.stop()
		w.do_task()

func load_activity(area: String, leg: int, task: String) -> bool:
	game.show_menu()
	await process_frame
	game.route_data = {}
	game.BEYOND.MOMENTS.play(game, game.BEYOND.book_index(area), area, leg)
	if game.scene_id != area or not await ready_case():
		fail("Cannot load " + task)
		return false
	enter_activity()
	if game.mode != "travel" or game.walk.phase != "activity" or game.walk.tasks.mode != task:
		fail("Cannot enter " + task)
		return false
	return true

func check_prop(area: String, leg: int, task: String) -> void:
	if not await load_activity(area, leg, task): return
	var driver = game.walk.tasks.driver
	var gap := .0
	var low := INF
	var high := -INF
	var frames := 0
	var finished := false
	var bowl := task == "refuge_answer"
	for tick in 720:
		if bowl and driver.state == "present": driver.act()
		if bowl and driver.state == "weigh" and driver.clock > .37: driver.act()
		game.focused = true
		game._process(step)
		await process_frame
		if game.mode != "travel" or game.walk.phase != "activity": break
		var prop: Node3D = driver.carried if bowl else driver.sword
		if not bowl and driver.index > 0:
			finished = not prop.is_visible_in_tree()
			break
		if not prop.is_visible_in_tree() or not prop.global_transform.is_finite():
			fail("Missing prop during " + task)
			return
		if bowl:
			for side: float in [-1.,1.]:
				var hand := hand_frame("lakshmana", side > 0.) * Vector3(.013*side,.081,.0)
				var rim := prop.to_global(Vector3(.187*side,.067,.0))
				gap = maxf(gap, hand.distance_to(rim))
			finished = driver.state == "speak" and driver.clock > .21
		else:
			var palm := hand_frame("guha") * Vector3(-.045,.079,-.009)
			gap = maxf(gap, palm.distance_to(prop.global_position))
		low = minf(low, prop.global_position.y)
		high = maxf(high, prop.global_position.y)
		frames += 1
		if finished: break
	observations += frames
	print(task, " frames ", frames, " maximum hand gap ", gap, " m, travel ", high-low, " m")
	if not finished or frames < 24 or high-low < (.35 if bowl else .15):
		fail("Incomplete prop movement during " + task)
	if not is_finite(gap) or gap > (.05 if bowl else .014):
		fail("Lost grip during " + task)

# Watch the wrist on both sides of every frame where a bow disappears
# or returns. Looking only at frames with a visible bow misses the flip.
func check_bow_exchange() -> void:
	if not await load_activity("arrowofindra", 10, "indrajit_bows"): return
	var duel = game.walk.tasks.driver
	var frames := 0
	var prev := Quaternion.IDENTITY
	var turn := .0
	var drawn := true
	var exchanges := 0
	var expected: int = duel.rounds - 1
	for tick in 480:
		if not duel.good and not duel.shot_pending:
			if not duel.quiver.lifting or (duel.quiver.ready() and duel.opening()):
				game.walk.action()
		game.focused = true
		game._process(1./15.)
		await process_frame
		if game.mode != "travel" or game.walk.phase != "activity": break
		var rig: Skeleton3D = duel.prince.get_node("CampaignCast").motion.target
		var hand := rig.get_bone_global_pose(rig.find_bone("hand_r"))
		var rotation := hand.basis.get_rotation_quaternion().normalized()
		if frames: turn = maxf(turn, rad_to_deg(prev.angle_to(rotation)))
		prev = rotation
		var visible: bool = duel.rival.bow.is_visible_in_tree()
		if not drawn and visible: exchanges += 1
		drawn = visible
		frames += 1
	observations += frames
	print("Indrajit bow exchanges ", exchanges, " frames ", frames, " peak turn ", turn)
	if frames == 480 or exchanges != expected or exchanges < 1:
		fail("Incomplete bow exchange")
	if not is_finite(turn) or turn > 60.: fail("Wrist flipped during bow exchange")

# The last stride used to twist the draw hand into the neck for one frame
# on the cut to the aiming view. Exercise both approach directions at 15 Hz.
func check_guard(side: int) -> void:
	if not await load_activity("eightbells", 40, "spear_shield"): return
	var action = game.walk.tasks.driver.scene
	var frames := 0
	var closest := INF
	var turn := .0
	var prev := Quaternion.IDENTITY
	for tick in 330:
		match action.state:
			"dialogue":
				if frames: break
				if action.time > .34: action.act()
			"flank":
				action.selected = side
				action.act()
			"shield":
				action.act()
			"return":
				if not action.quiver.lifting or action.quiver.ready(): action.act()
		game.focused = true
		game._process(1./15.)
		await process_frame
		if game.mode != "travel" or game.walk.phase != "activity": break
		if action.state != "return" or action.camera_cut: continue
		var rig: Skeleton3D = action.brother.get_node("CampaignCast").motion.target
		var hand := rig.get_bone_global_pose(rig.find_bone("hand_r"))
		var palm := rig.to_global(hand * Vector3(.0, .084, .018))
		var head := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
		var rotation := hand.basis.get_rotation_quaternion().normalized()
		closest = minf(closest, head.distance_to(palm))
		if frames: turn = maxf(turn, rad_to_deg(prev.angle_to(rotation)))
		prev = rotation
		frames += 1
	observations += frames
	print("spear approach ", side, " frames ", frames, " palm to head ", closest, " m, peak turn ", turn)
	if frames < 12 or action.target_id != 2 or signf(action.side) != 2 * side - 1:
		fail("Incomplete spear approach %d" % side)
	if not is_finite(closest) or closest < .11 or not is_finite(turn) or turn > 90.:
		fail("Draw hand crossed the face or flipped during approach %d" % side)

func ready_case() -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < deadline:
		game.focused = true
		game._process(step)
		if game.mode == "story" and not game.opening_pending: return true
		if game.mode == "stage" and is_instance_valid(game.stage): return true
		if game.mode == "travel" and is_instance_valid(game.walk) and game.walk.ready_to_play: return true
		if game.mode == "error": break
		OS.delay_msec(1)
		await process_frame
	return false

func fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)

func inspect(cast, actors: Dictionary, first: bool) -> void:
	var name: String = cast.actor.identity if cast.forest else cast.actor.studio_fit.voice
	if not cast.motion:
		if first: fail("No fitted model for " + name + " at " + game.scene_id)
		actors[name] = null
		return
	if cast.key != cast.role(): fail("Wrong costume " + cast.key + " on " + name)
	var surface := cast.model.get_node_or_null("Costume") as Node3D
	if not surface or not surface.is_visible_in_tree() or not surface.is_processing():
		fail("Missing portrait or skin updates for " + cast.key + " at " + game.scene_id)
	if first:
		for item in cast.masked:
			if is_instance_valid(item) and cast.live_prop(item):
				fail("Hidden gameplay prop on " + name + " in " + game.scene_id)
	actors[name] = cast.key
	seen[cast.key] = seen.get(cast.key, 0) + 1
	observations += 1
	var skeleton: Skeleton3D = cast.motion.target
	if not skeleton.global_transform.is_finite() or not (cast.voice.ready() if cast.forest else cast.motion.portrait != null):
		fail("Invalid transform or missing face for " + cast.key)
	for arm in cast.motion.arms:
		var hand := skeleton.get_bone_global_pose(arm.wrist)
		if not hand.is_finite(): fail("Invalid wrist " + cast.key)
		var elbow := skeleton.get_bone_global_pose(arm.elbow).origin
		var angle := rad_to_deg((hand.origin - elbow).angle_to(hand.basis * arm.knuckles))
		# Prayer transfers support from a free wrist to the opposite palm.
		# Check the interpolated bound throughout the entry and release.
		var joined: float = arm.prayer
		if joined > .0 and cast.key not in ["BharataRegent","Sumitra"]:
			fail("Unexpected prayer pose " + cast.key + " at " + game.scene_id)
		var category := int(arm.loaded or joined > .0)
		bend[category] = maxf(bend[category], angle)
		var limit := 49.2 if arm.loaded else lerpf(21.2,49.2,joined)
		if angle > limit:
			fail("Bent wrist " + cast.key + " " + str(angle) + " at " + game.scene_id)
		var shoulder := skeleton.get_bone_global_pose(arm.upper).origin
		var fold := rad_to_deg((elbow - shoulder).angle_to(hand.origin - elbow))
		if not is_finite(fold) or fold > 153.:
			fail("Folded forearm " + cast.key + " " + str(fold) + " at " + game.scene_id)
		var gap := 0.
		for bone in [arm.fold, arm.cap]:
			if bone >= 0: gap = maxf(gap, shoulder.distance_to(skeleton.get_bone_global_pose(bone).origin))
		for bone in arm.bands:
			if bone >= 0: gap = maxf(gap, elbow.distance_to(skeleton.get_bone_global_pose(bone).origin))
		worst = maxf(worst, gap)
		if gap > .001: fail("Separated joints " + cast.key + " " + str(gap))
