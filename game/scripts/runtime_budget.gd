class_name RuntimeBudget
extends Node

# Idle screens suspend gameplay physics. The focused title and story screens
# can still animate their coast and fire within the lower presentation budget.
var main: Node
var focused: bool=true
var held_world: Node
var previous_mode: ProcessMode=Node.PROCESS_MODE_INHERIT
var effective_cap: int=60
var idle: bool=false
var last_render_usec := 0
var sample_time := 0.0
var sample_count := 0
var late_frames := 0
var slow_seconds := 0.0
var stable_seconds := 0.0
var cooldown := 1.5
var refresh_hz := 60.0
var graphical := false
const IDLE_MODES=["menu","archive","credits_info","settings","pause","journal","trial_briefing","trial_result","shore_confirm","dawn","duel_replays"]

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	graphical=DisplayServer.get_name()!="headless"
	if graphical:
		var rate := DisplayServer.screen_get_refresh_rate()
		if rate > 0: refresh_hz=rate
	Preferences.changed.connect(reset_observation)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: focused=false
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN: focused=true

func _process(_delta: float) -> void:
	update_policy()
	if not graphical or main == null or main.closing: return
	if not main.trial_active or not Preferences.adaptive_resolution:
		if Preferences.trial_scale < 1.0: Preferences.reset_render_scale()
		if last_render_usec != 0: reset_observation()
		return
	if idle or main.ui.mode != "play":
		if last_render_usec != 0: reset_observation()
		return
	# Engine delta can be smoothed or clamped. Count the intervals the player
	# actually sees, skipping the first frame after a menu or focus change.
	var now := Time.get_ticks_usec()
	if last_render_usec > 0:
		observe_frame((now-last_render_usec)/1000000.0,1.0/minf(Preferences.fps_cap,refresh_hz))
	last_render_usec=now

func reset_observation() -> void:
	last_render_usec=0
	sample_time=0.0
	sample_count=0
	late_frames=0
	slow_seconds=0.0
	stable_seconds=0.0
	cooldown=1.5

func observe_frame(interval: float, target: float) -> void:
	if interval <= 0.0 or interval > .2: return
	if cooldown > 0.0:
		cooldown-=interval
		return
	sample_time+=interval
	sample_count+=1
	if interval > target*1.25: late_frames+=1
	if sample_time < 1.05: return
	var fraction := float(late_frames)/sample_count
	slow_seconds = slow_seconds+sample_time if fraction >= .32 else 0.0
	# A single uneven second on a shared laptop must not throw away a long recovery.
	if fraction <= .13: stable_seconds += sample_time
	elif fraction >= .27: stable_seconds = 0.0
	else: stable_seconds = maxf(0.0,stable_seconds-sample_time)
	sample_time=0.0
	sample_count=0
	late_frames=0
	var scale := Preferences.trial_scale
	if slow_seconds >= 2.0: scale=maxf(.70,scale-.10)
	elif stable_seconds >= 13.0: scale=minf(1.0,scale+.10)
	if not is_equal_approx(scale,Preferences.trial_scale):
		Preferences.trial_scale=scale
		Preferences.update_render_scale()
		reset_observation()

func update_policy() -> void:
	if main==null or main.ui==null or main.closing: return
	idle=main.ui.mode in IDLE_MODES or not focused
	var world=main.world
	if is_instance_valid(held_world) and (held_world!=world or not idle):
		if held_world.process_mode==Node.PROCESS_MODE_DISABLED: held_world.process_mode=previous_mode
		held_world=null
	if idle and is_instance_valid(world) and held_world!=world:
		held_world=world; previous_mode=world.process_mode
		world.process_mode=Node.PROCESS_MODE_DISABLED
	effective_cap=mini(Preferences.fps_cap,10 if not focused else (30 if idle else Preferences.fps_cap))
	Engine.max_fps=effective_cap
	OS.low_processor_usage_mode=idle
	OS.low_processor_usage_mode_sleep_usec=50000 if not focused else 16000
