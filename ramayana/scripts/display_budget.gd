extends RefCounted

const SCALES := [.75,.92,1.]
const FLOORS := [.55,.64,.72]
var current := .75
var quality := -1
var window_size := Vector2i.ZERO
var previous_us := 0
var samples := 0
var late := 0
var window_seconds := 0.
var bad_seconds := 0.
var good_seconds := 0.
var changes := 0

func apply(view: Window, profile, active: bool, focused: bool, reset: bool=false) -> void:
	Engine.max_fps = (profile.fps if active else 20) if focused else 5
	OS.low_processor_usage_mode = not active or not focused
	OS.low_processor_usage_mode_sleep_usec=64000 if not focused else 15000
	if quality!=profile.quality or window_size!=view.size or reset:
		quality=profile.quality
		current=SCALES[quality]
		window_size=view.size
		view.mesh_lod_threshold=[2.3,1.35,.85][quality]
		view.msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
		apply_scale(view)
	reset_timing()

func apply_scale(view: Window) -> void:
	# Limit 3D fill rate independently of the full-size canvas on high-DPI displays.
	var ceiling := [720.,900.,1080.][quality] as float
	view.scaling_3d_scale=current*minf(1.,ceiling/maxf(1.,view.size.y))

func reset_timing() -> void:
	previous_us=0
	samples=0
	late=0
	window_seconds=0.
	bad_seconds=0.
	good_seconds=0.

func observe(view: Window,profile) -> void:
	var now:=Time.get_ticks_usec()
	if previous_us!=0 and profile.adaptive:
		observe_interval((now-previous_us)*.000001,view,profile.fps)
	previous_us=now

func observe_interval(seconds: float,view: Window,cap: int) -> void:
	if seconds<=0.: return
	samples+=1
	if seconds>1.23/cap: late+=1
	window_seconds+=minf(.25,seconds)
	if window_seconds<1.: return
	var fraction:=float(late)/samples
	bad_seconds=bad_seconds+window_seconds if fraction>.23 else 0.
	good_seconds=good_seconds+window_seconds if fraction<.07 else 0.
	samples=0
	late=0
	window_seconds=0.
	var next:=current
	if bad_seconds>=2.: next=maxf(FLOORS[quality],current-.075)
	elif good_seconds>=18.: next=minf(SCALES[quality],current+.04)
	if not is_equal_approx(next,current):
		current=next
		changes+=1
		if view: apply_scale(view)
		reset_timing()
