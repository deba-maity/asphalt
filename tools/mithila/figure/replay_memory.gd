extends SceneTree
## Compare one stable point in successive playthroughs. This observer runs
## outside the player. Discard timings from prior passes to avoid counting
## the test harness's growing archive as retained game content.
const LIMIT := 5
var game
var seen := -1

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not "--soak" in args or not "--mithila-only" in args or not "--real-story" in args:
		quit(2)
		return
	start.call_deferred()

func start() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.test.duration = 3600.
	process_frame.connect(inspect)

func inspect() -> void:
	if not is_instance_valid(game) or game.scene_id != "wedding" or game.mode != "story":
		return
	var journey = game.test
	if seen == journey.cycles or journey.completed or not game.hud.film or game.hud.film.clock < 4.:
		return
	seen = journey.cycles
	report("loaded")
	if seen + 1 >= LIMIT:
		journey.duration = 0.
		return
	journey.metrics.clear()
	journey.windows.clear()
	journey.first_minute.clear()
	journey.painted_frames.clear()
	report("cleared")

func report(point: String) -> void:
	var measurement := {
		"run":seen+1, "observation":point,
		"seconds":game.test.total, "sample":game.hud.film.clock,
		"timing_samples":game.test.metrics.size(),
		"static":OS.get_static_memory_usage(),
		"objects":Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"nodes":get_node_count(), "orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	}
	print("MITHILA_CENSUS ", JSON.stringify(measurement))
