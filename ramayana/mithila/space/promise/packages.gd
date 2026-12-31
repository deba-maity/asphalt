extends RefCounted

const COMPANY = preload("res://mithila/space/company/library.gd")

# Standard Web and native exports already contain all the resources. Only the
# streamed page supplies the bridge and an initial chapter choice.
var active:=false
var director
var launched:=false
var order:=PackedStringArray()
var poll_in:=0.
var next_scene:=""
var failed:=false
var detail:Label
var idle_timer:Timer
var opening_defence:=false
var opening_trail:=false
var trail_requested:=false
var ridge_held:=false
var preparing_graphics:=false

func bind(owner) -> void:
	director=owner
	if OS.has_feature("web"):
		active=JavaScriptBridge.eval("typeof window.mithilaRequest",true)=="function"
		if active:owner.ready.connect(launch,CONNECT_ONE_SHOT|CONNECT_DEFERRED)

func launch() -> void:
	# The profile and title are ready. Only the game can authoritatively
	# restore a journey, including a backup unavailable to the page.
	launched=true
	idle_timer=Timer.new()
	idle_timer.wait_time=.65
	idle_timer.timeout.connect(prepare_next)
	director.add_child(idle_timer)
	idle_timer.start()
	var quality=int(JavaScriptBridge.eval("window.mithilaChoice.quality",true))
	if quality>=0 and quality<director.profile.MODES.size():
		director.profile.quality=quality
		director.refresh_budget()
	var intent=JavaScriptBridge.eval("window.mithilaChoice.intent",true)
	match intent:
		"mithila":
			if director.can_continue():director.resume_journey.call_deferred()
			elif director.profile.checkpoint.is_empty():director.begin_with_tataka.call_deferred()
			else:cancel()
		"kosala":
			if director.profile.ayodhya.get("area","") in director.KOSALA.AREAS or director.profile.ayodhya.is_empty():
				director.KOSALA.begin.call_deferred(director)
			else:cancel()
		"borrowed":
			director.BEYOND.open.call_deferred(director,director.BEYOND.last_open(director))
		"resume":
			# A stale browser hint must never restart a completed chapter or
			# overwrite a different checkpoint restored from disk.
			var id=JavaScriptBridge.eval("window.mithilaChoice.id",true)
			if id is String and id in director.BEYOND.AREAS:
				var chapter:int=director.BEYOND.book_index(id)+3
				if director.HUD.ATLAS.saved_area(director,chapter)==id:
					director.hud.play_chapter.call_deferred(chapter)
					return
			cancel()
		"dandaka":
			if director.profile.dandaka.get("area","") in director.DANDAKA.AREAS or director.profile.dandaka.is_empty():
				director.DANDAKA.begin.call_deferred(director)
			else:cancel()
		_:cancel()

func demand(id: String) -> bool:
	# Leave campaign IDs and all existing saves intact. Only a new or
	# resumed settlement needs this smaller first cast. Revisit and
	# developer fixtures can enter the city at any objective.
	opening_defence=false
	opening_trail=false
	trail_requested=false
	ridge_held=false
	preparing_graphics=false
	order.clear()
	if active and id=="tataka" and director.campaign_save:
		var trail_save:Dictionary=director.route_data
		opening_trail=int(trail_save.get("leg",0))==0 and director.mithila_goal.active==""
	if active and id=="ayodhya" and director.campaign_save:
		var saved:Dictionary=director.route_data
		opening_defence=int(saved.get("leg",0))<=10 and not saved.get("choices",{}).get("potters_safe",false)
	if not active:return false
	stop_observing()
	var history:Array[String]=[]
	if director.travel_book(id):
		for entry in director.route_data.get("solved",{}).get("history",[]):
			if entry is Array and not entry.is_empty():history.append(str(entry[0]))
	var scene:=JSON.stringify(id)
	var entry:=JSON.stringify("potters") if opening_defence else scene
	if opening_trail:entry=JSON.stringify("figtree")
	var names=request(entry,history)
	next_scene=id
	failed=false
	if not names is String:
		problem("This area is unavailable. Reload to check for updates.")
		return true
	order=names.split(",",false)
	if order.is_empty():
		if director.campaign_save:JavaScriptBridge.eval("window.mithilaRemember("+scene+")",true)
		next_scene=""
		if id!="end":RenderingServer.frame_post_draw.connect(observe_opening)
		return false
	poll_in=.0
	director.mode="download"
	director.audio.finish_line()
	var title:="The road to Mithila"
	if id in director.FOREST_ROUTES:title=director.FOREST_ROUTES[id][1]
	elif id in director.KOSALA.AREAS:title="Ayodhya and exile"
	elif id in director.DANDAKA.AREAS:title="The forest of Dandaka"
	elif id in director.BEYOND.AREAS:title=director.BEYOND.BOOKS[director.BEYOND.book_index(id)].title
	elif id=="wedding":title="Beside the sacred fire"
	elif id=="ford":title="The river crossing"
	elif id!="road":title="Janaka’s court"
	show_download(title)
	# Web exports can return a JS boolean as a number. A mixed bool /
	# number comparison would abort demand() and start an unmounted area.
	preparing_graphics=bool(JavaScriptBridge.eval("window.mithilaPrepare?.("+entry+") ? 1 : 0",true))
	return true

func show_download(title:String) -> void:
	var ui=director.hud
	ui.loading(title)
	detail=ui.label("Checking saved files…",19,ui.MUTE)
	detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui.pin(detail,ui.safe,.06,.59,.94,.69)
	ui.safe.resized.connect(fit_detail)
	fit_detail()

func fit_detail() -> void:
	var ui=director.hud
	if not is_instance_valid(detail) or detail.get_parent()!=ui.safe:return
	var tap:float=ui.tap_size()
	detail.add_theme_font_size_override("font_size",maxi(19,roundi(14.*tap/44.)))

# Report the first uncovered draw in an ordinary release as well as QA. A
# mounted pack and a saved checkpoint can both precede that draw by seconds.
func observe_opening() -> void:
	if not is_instance_valid(director):
		stop_observing()
		return
	if director.mode=="travel":
		var walk=director.walk
		if not is_instance_valid(walk) or not walk.ready_to_play or not walk.view.frame_ready:return
	elif director.mode=="story":
		var film=director.hud.film
		if director.opening_pending or not is_instance_valid(film) or not film.active or not film.view or not film.view.frame_ready:return
	elif director.mode=="stage" and director.scene_id=="lift":
		var stage=director.stage
		if not is_instance_valid(stage) or not stage.prepared or not stage.view or not stage.view.frame_ready:return
	elif director.mode in ["loading","pause","settings"]:return
	else:
		stop_observing()
		return
	stop_observing()
	JavaScriptBridge.eval("window.mithilaReady?.("+JSON.stringify(director.scene_id)+")",true)

func stop_observing() -> void:
	if RenderingServer.frame_post_draw.is_connected(observe_opening):
		RenderingServer.frame_post_draw.disconnect(observe_opening)

func release_old(entry: String, history: Array) -> void:
	var old=JavaScriptBridge.eval("window.mithilaDiscard?.("+entry+","+JSON.stringify(history)+")",true)
	if not old is String:return
	for part in old.split(",",false):
		if part.begins_with("models-") or part.begins_with("group-"):
			COMPANY.release(part)
		elif part.begins_with("speech-") and part.is_valid_filename():
			director.audio.release_voices(part)
		elif part.begins_with("costume-") and part.ends_with(".res") and part.is_valid_filename():
			var file:String="/tmp/mithila-"+part
			if FileAccess.file_exists(file):DirAccess.remove_absolute(file)

func request(entry: String, history: Array):
	release_old(entry,history)
	return JavaScriptBridge.eval("window.mithilaRequest("+entry+","+JSON.stringify(history)+")",true)

func cancel() -> void:
	# show_menu() runs once at startup too. Keep the selected place warming
	# until the restored profile chooses its authoritative starting point.
	if not active or not launched:return
	stop_observing()
	opening_defence=false
	opening_trail=false
	trail_requested=false
	ridge_held=false
	preparing_graphics=false
	order.clear()
	next_scene=""
	poll_in=.0
	failed=false
	detail=null
	JavaScriptBridge.eval("window.mithilaCancel()",true)
	release_old("null",[])

func mount(part:String) -> int:
	var name:=JSON.stringify(part)
	var result=JavaScriptBridge.eval("window.mithilaPack("+name+")",true)
	if result==null:return -1
	if float(result)<0.:return int(result)
	if float(result)<1.:return 0
	var ok:bool
	if result==2 and part.begins_with("wear-"):
		# The browser has already staged the individual .res files.
		ok=true
	elif part.begins_with("models-") or part.begins_with("group-"):
		ok=COMPANY.receive(part)
	elif part.begins_with("speech-"):
		ok=director.audio.receive_voices(part)
		if not ok:director.audio.release_voices(part)
	else:
		ok=ProjectSettings.load_resource_pack("/tmp/mithila-"+part+".pck",false)
	JavaScriptBridge.eval("window.mithilaMounted("+name+","+JSON.stringify(ok)+")",true)
	if not ok:return -1
	print("MITHILA_MOUNTED ",part)
	return 1

# Let the brothers keep walking as the ridge downloads. A failed request
# uses the existing retry screen with the campaign checkpoint intact.
func finish_trail(dt:float) -> bool:
	if not active:return true
	if not trail_requested:
		trail_requested=true
		next_scene="tataka"
		var names=request('"tataka"',[])
		if not names is String:
			problem("The ridge is unavailable. Reload to check for updates.",true)
			return false
		order=names.split(",",false)
		poll_in=.0
	if not order.is_empty():
		poll_in-=dt
		if poll_in>.0:return false
		poll_in=.05
		var result:=mount(order[0])
		if result<0:
			# The opening forest is already playable. Keep this walk alive
			# while the missing ridge files are retried from the error page.
			ridge_held=true
			director.walk.suspend()
			director.reset_input()
			director.audio.suspend(true)
			mount_error(result)
		if result<=0:return false
		order.remove_at(0)
	if not order.is_empty():return false
	opening_trail=false
	return true

func ridge_status() -> String:
	if active and not order.is_empty():
		var bytes=JSON.parse_string(JavaScriptBridge.eval("window.mithilaProgress()",true))
		if bytes is Dictionary and bytes.total>bytes.done:
			return "Ridge ahead   ·   %.1f MB remaining"%(ceilf(float(bytes.total-bytes.done)/100000.)*.1)
	return "Preparing the ridge…"

func mount_error(result:int) -> void:
	if result==-2:problem("Files could not be verified. Reload if the game was updated.",true)
	else:problem("Download interrupted. Check your connection and retry.")

func prepare_next() -> void:
	if director.mode not in ["travel","story"] or not order.is_empty():return
	if director.mode=="travel" and (not is_instance_valid(director.walk) or not director.walk.ready_to_play):return
	if director.mode=="story" and director.opening_pending:return
	var part=JavaScriptBridge.eval("window.mithilaAhead()",true)
	if part is String and not part.is_empty():mount(part)

func pump(dt: float) -> void:
	if failed or (order.is_empty() and not preparing_graphics):return
	poll_in-=dt
	if poll_in>.0:return
	poll_in=.05
	if order.is_empty():
		var percent=JavaScriptBridge.eval("window.mithilaGraphicsProgress?.()",true)
		if percent!=null and float(percent)>=0.:
			director.hud.load_progress(float(percent)*.01)
			if is_instance_valid(detail):detail.text="Preparing graphics   ·   %d%%"%int(percent)
			return
		preparing_graphics=false
		director.enter(next_scene)
		return
	var part:=order[0]
	var result:=mount(part)
	if result<0:
		mount_error(result)
		return
	var bytes=JSON.parse_string(JavaScriptBridge.eval("window.mithilaProgress()",true))
	if bytes is Dictionary and bytes.total>0:
		director.hud.load_progress(float(bytes.done)/bytes.total)
		var remaining:=maxf(0.,float(bytes.total-bytes.done))
		var label:="Preparing the area…" if remaining<1. else "%.1f MB remaining"%(ceilf(remaining/100000.)*.1)
		if bytes.cached>100000:label+="    ·    %.1f MB from this device"%(float(bytes.cached)/1000000.)
		if is_instance_valid(detail):detail.text=label
	if result==0:return
	order.remove_at(0)
	poll_in=0.
	if order.is_empty():
		if ridge_held:resume_approach()
		elif not preparing_graphics:director.enter(next_scene)

func retry() -> void:
	if not failed or director.mode!="error":return
	if not ridge_held:
		director.enter(next_scene)
		return
	var names=request('"tataka"',[])
	if not names is String:return
	order=names.split(",",false)
	failed=false
	poll_in=.0
	if order.is_empty():
		resume_approach()
		return
	director.mode="download"
	show_download("The ridge ahead")

func resume_approach() -> void:
	ridge_held=false
	detail=null
	director.hud.fresh()
	director.mode="travel"
	director.walk.resume()
	director.audio.suspend(not director.focused)
	director.refresh_budget()
	if not director.focused:director.pause_game()

func problem(message: String,check_update:=false) -> void:
	failed=true
	director.mode="error"
	var ui=director.hud
	ui.loading(message)
	var retry_button=ui.button("Retry",retry,true)
	ui.loading_button(retry_button,true,-1 if check_update else 0)
	if check_update:
		var refresh=ui.button("Reload page",reload_page)
		ui.loading_button(refresh,true,1)
	retry_button.grab_focus()

func reload_page() -> void:
	if active and failed and director.mode=="error":
		JavaScriptBridge.eval("window.location.reload()",true)
