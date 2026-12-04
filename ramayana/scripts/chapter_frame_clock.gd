extends RefCounted

# The single-thread Web template implements its engine frame delay by spinning on
# performance.now(). Gate only Godot's own named Emscripten animation callback and let
# the browser sleep between presentations. Native builds retain the OS frame limiter.
var browser
var requested:=0
var synchronized:=false

func configure(cap: int,chapter: bool) -> void:
	if not OS.has_feature("web"): return
	if not browser and chapter:
		JavaScriptBridge.eval("""
		(() => {
			if (window.ramayanaChapterClock) return window.ramayanaChapterClock;
			const request = window.requestAnimationFrame.bind(window);
			let engineFrame, due = 0, target = 0;
			const scheduler = {
				seen: false, frames: 0,
				setCap(value) {
					if (target === value) return;
					target = value;
					due = 0;
				}
			};
			window.requestAnimationFrame = function(callback) {
				if (callback !== engineFrame) {
					if (callback.name !== 'MainLoop_runner') return request(callback);
					engineFrame = callback;
					scheduler.seen = true;
				}
				if (!target) return request(callback);
				return request(function onRefresh(now) {
					if (!target) { callback(now); return; }
					const period = 1000 / target;
					if (due && now + 1.0 < due) {
						request(onRefresh);
						return;
					}
					// Keep fractional refreshes on their original clock. A long suspension
					// starts a new clock without replaying a queue of late game frames.
					due = !due || now - due > period ? now + period : due + period;
					scheduler.frames++;
					callback(now);
				});
			};
			window.ramayanaChapterClock = scheduler;
			return scheduler;
		})()
		""",true)
		browser=JavaScriptBridge.get_interface("ramayanaChapterClock")
	requested=cap if chapter else 0
	if not browser: return
	browser.setCap(requested)
	synchronized=false
	sync()

func sync() -> void:
	if synchronized or requested<=0 or not browser: return
	# A replacement Web template with a different scheduler retains the engine cap.
	if browser.seen:
		Engine.max_fps=0
		OS.low_processor_usage_mode=false
		synchronized=true
