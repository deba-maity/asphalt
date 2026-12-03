extends SceneTree

# Exercise the adaptive resolution limits even when the local GPU meets its frame cap.
const DisplayBudget = preload("res://scripts/display_budget.gd")
const PlayerProfile = preload("res://scripts/profile.gd")

var failures: Array[String] = []
var profiles: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		push_error(description)

func run() -> void:
	var view := root
	var initial_size := view.size
	view.size = Vector2i(2560,1440)
	for quality in 3:
		for cap in [30,60]:
			var profile := PlayerProfile.new()
			profile.quality = quality
			profile.fps = cap
			var budget := DisplayBudget.new()
			budget.apply(view,profile,true,true,true)
			var top: float = DisplayBudget.SCALES[quality]
			var floor_scale: float = DisplayBudget.FLOORS[quality]
			var ceiling_px: float = [720.,900.,1080.][quality]
			var screen_factor := minf(1.,ceiling_px/view.size.y)
			var initial_3d := view.scaling_3d_scale
			var label := "%s at %d" % [PlayerProfile.MODES[quality],cap]
			expect(Engine.max_fps==cap,label+" selected frame cap")
			expect(is_equal_approx(initial_3d,top*screen_factor),label+" high-DPI starting resolution")
			# Repeated late intervals should reduce only the 3D buffer and respect the preset's lower bound.
			for i in range(cap*15):
				budget.observe_interval(1.5/float(cap),view,cap)
			var lowest := view.scaling_3d_scale
			expect(is_equal_approx(budget.current,floor_scale),label+" sustained overload reaches the floor")
			expect(is_equal_approx(lowest,floor_scale*screen_factor),label+" viewport applies floor")
			for i in range(cap*180):
				budget.observe_interval(1./float(cap),view,cap)
			expect(is_equal_approx(budget.current,top),label+" recovers after stable frames")
			expect(is_equal_approx(view.scaling_3d_scale,initial_3d),label+" restores rendering scale")
			expect(view.size==Vector2i(2560,1440),label+" keeps the UI at the output size")
			budget.apply(view,profile,false,true)
			expect(Engine.max_fps==20,label+" menu cap")
			budget.apply(view,profile,false,false)
			expect(Engine.max_fps==5,label+" unfocused cap")
			profiles.append({"quality":profile.MODES[quality],"cap":cap,"output_px":[view.size.x,view.size.y],
				"initial_3d_scale":initial_3d,"floor_3d_scale":lowest,"recovered_3d_scale":view.scaling_3d_scale})
	view.size = initial_size
	print("RAMAYANA_DISPLAY_CHECK ",JSON.stringify({"passed":failures.is_empty(),"profiles":profiles,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
