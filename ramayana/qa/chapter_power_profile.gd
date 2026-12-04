extends RefCounted

# Compare the same camera, audio and scene while isolating the cost of each update path.
const CASES:=["moving-plate","static-plate","plate-without-audio","plate-repeat",
	"acted","posed-repeatedly","held-composite","acted-repeat"]
var index:=-1
var elapsed:=0.
var waiting:=0.
var original_plate: Material
var clocks: Dictionary={}
var dwell:=17.

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--power-dwell="): dwell=clampf(float(arg.get_slice("=",1)),6.,40.)

func bucket() -> String:
	return "settle" if index<0 or index>=CASES.size() or elapsed<2.5 else CASES[index]

func tick(director,delta: float) -> bool:
	if index<0:
		index=0
		director.change_fps(30)
		director.replay("counsel")
		return false
	var film=director.hud.film
	if director.mode!="story" or not film:
		waiting+=delta
		return false
	var id: String=CASES[index]
	if elapsed>3. and not clocks.has(id):
		clocks[id]={"engine_limit":Engine.max_fps,"requested":director.chapter_clock.requested,"synced":director.chapter_clock.synchronized,"low_usage":OS.low_processor_usage_mode,"focus":director.focused}
		if OS.has_feature("web"):
			clocks[id]["browser"]=JavaScriptBridge.eval("JSON.stringify(window.ramayanaChapterClock && {seen:window.ramayanaChapterClock.seen,frames:window.ramayanaChapterClock.frames})",true)
		print("CHAPTER_CLOCK ",id," ",clocks[id])
	var portrait:=index>=4
	if portrait and (director.scene_id!="wedding" or director.line_idx<3 or not film.active):
		if director.scene_id!="wedding": director.replay("wedding")
		elif director.line_idx<3: director.advance_line()
		waiting+=delta
		return false
	if index==0 and not original_plate: original_plate=director.hud.backdrop.material
	director.elapsed=minf(director.elapsed,1.5)
	elapsed+=delta
	if portrait:
		film.clock=fposmod(film.clock,4.85)
		# Frozen director preserves all skin buffers, the FBO, the plate and the current pose.
		director.focused=id not in ["posed-repeatedly","held-composite"]
		if not director.focused:
			film.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if id=="posed-repeatedly" else SubViewport.UPDATE_DISABLED
	else:
		director.hud.backdrop.material=original_plate if id in ["moving-plate","plate-repeat"] else null
		director.audio.suspend(id=="plate-without-audio")
	if elapsed<dwell: return false
	if not director.focused:
		director.focused=true
		film.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	elapsed=0.
	index+=1
	return index>=CASES.size()
