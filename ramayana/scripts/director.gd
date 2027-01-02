extends Node

const HUD := preload("res://scripts/hud.gd")
const STORY := preload("res://scripts/story.gd")
const MITHILA:=preload("res://mithila/catalog.gd")
const KOSALA:=preload("res://mithila/space/kosala/catalog.gd")
const DANDAKA:=preload("res://mithila/space/dandaka/catalog.gd")
const BEYOND:=preload("res://mithila/space/borrowed/catalog.gd")
const WALK := "res://mithila/space/promise/walk.gd"
const FOREST_ROUTES := {
	"homeward":["res://mithila/space/promise/homeward.gd","The road home"],
	"tataka":["res://mithila/space/promise/tataka.gd","Tataka’s forest"],
	"siddhashrama":["res://mithila/space/promise/siddhashrama.gd","Siddhashrama"],
	"ahalya":["res://mithila/space/promise/ahalya.gd","Ahalya’s hermitage"],
}
var packages:=preload("res://mithila/space/promise/packages.gd").new()
const TERRITORY := preload("res://mithila/space/assets.gd")
var walk
var route_data: Dictionary={}
var played_seconds:=0.
var directed_seconds:=0.
const PROFILE := preload("res://scripts/profile.gd")
const AUDIO := preload("res://scripts/soundtrack.gd")
const BUDGET := preload("res://scripts/display_budget.gd")
const STAGES := {"lift":"res://lift.tscn","hunt":"res://hunt.tscn","roof":"res://roof.tscn"}
var hud
var resources:=preload("res://scripts/resource_queue.gd").new()
var stage_demand:=""
var stage_load_ms: Array[float]=[]
var audio
var profile:=PROFILE.new()
var access:=preload("res://scripts/input_options.gd").new()
var passes:=preload("res://mithila/space/promise/game_access.gd").new()
var budget:=BUDGET.new()
var chapter_clock:=preload("res://scripts/chapter_frame_clock.gd").new()
var story_frame_rate:=30
var opening_pending:=false
var opening_start_us:=0
var opening_prepare_ms:=0.
var mode := "menu"
var trials:=preload("res://mithila/space/promise/practice_book.gd").new()
var mithila_goal:=preload("res://mithila/space/promise/mithila_goals.gd").new()
var scene_id := ""
var line_idx := 0
var elapsed := 0.
var scene_elapsed := 0.
var scene_length := 0.
var stage: Node
var preview: SubViewport
var prepared_stage: Node
var prepared_path := ""
var prepared_mark := -1
var prepare_cost_us: Array[int]=[]
var wanted := ""
var next_asset := ""
var in_flight := {}
var ready_assets := {}
var previous_mode := ""
var settings_paused := false
var focused := true
var force_touch := false
var mithila_preview:=false
var last_mithila_reading:=""
var campaign_save := true
var active_mark := 0
var moving_touch := -1
var aiming_touch := -1
var action_touch := -1
var stick_origin := Vector2.ZERO
var drag_mouse := false
var mouse_action:=false
var aim_origin:=Vector2.ZERO
var test: Node
var startup_ms := 0
var transition_serial := 0
var story_texture: Texture2D
var fresh_press := false
var right_triggers:Dictionary={}
var bench_start_usec := 0

func _ready() -> void:
	# Keep existing bindings. The default menu map can provide D-pad navigation
	# without providing the south face button for Confirm.
	var confirm:=InputEventJoypadButton.new()
	confirm.device=-1
	confirm.button_index=JOY_BUTTON_A
	if not InputMap.action_has_event("ui_accept",confirm):
		InputMap.action_add_event("ui_accept",confirm)
	Input.joy_connection_changed.connect(controller_connection)
	var args:=OS.get_cmdline_user_args()
	force_touch="--touch" in args
	mithila_preview=OS.has_feature("mithila_preview") or "--mithila-preview" in args
	if mithila_preview and OS.has_feature("android"):
		get_tree().quit_on_go_back=false
	if mithila_preview: get_tree().root.disable_3d=true
	packages.bind(self)
	if "--sample-audio" in args and "--soak" in args and OS.has_feature("web"):
		get_tree().node_added.connect(func(node: Node):
			if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
				node.playback_type=AudioServer.PLAYBACK_TYPE_SAMPLE)
	profile.restore("--verify" in args or "--soak" in args or "--external-input" in args,mithila_preview)
	audio=AUDIO.new()
	add_child(audio)
	audio.language=profile.speech_language
	hud=HUD.new()
	hud.director=self
	add_child(hud)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,profile.volume)))
	get_tree().root.size_changed.connect(refresh_budget)
	if mithila_preview and OS.has_feature("web") and (force_touch or DisplayServer.is_touchscreen_available()):
		get_tree().root.size_changed.connect(on_screen_turn,CONNECT_DEFERRED)
	show_menu()
	startup_ms=Time.get_ticks_msec()
	print("RAMAYANA_TITLE_READY ms=",startup_ms," display=",DisplayServer.get_name())
	if OS.has_feature("web") and "--measure-title" in args:
		RenderingServer.frame_post_draw.connect(func():
			JavaScriptBridge.eval("window.dispatchEvent(new Event('ramayana-presented'))",true),CONNECT_ONE_SHOT)
	if "--external-input" in args or "--verify" in args or "--soak" in args:
		test=load("res://qa/input_state.gd" if "--external-input" in args else "res://qa/journey.gd").new()
		test.director=self
		add_child(test)

func on_screen_turn() -> void:
	# Phones can change orientation while a finger is holding a control.
	# Pause first so a held input cannot play through a scene unseen.
	var pixels:=get_window().size
	if pixels.x*5<=pixels.y*4 and mode in ["travel","story","stage","loading"]:
		pause_game()

func can_continue() -> bool:
	if profile.checkpoint in TERRITORY.QUARTERS: return true
	if mithila_preview and profile.checkpoint in FOREST_ROUTES: return true
	return profile.checkpoint in MITHILA.LOCATIONS if mithila_preview else profile.checkpoint in STORY.ORDER and profile.checkpoint!="end"

# Legacy saves carry only their last scene. Keep access to the parts
# they passed even if the player starts a different route later.
const MITHILA_ORDER:=["tataka","siddhashrama","ahalya","road","ford","city","court","janaka","lift","thunder","vigil","wedding","homeward","end"]
func visited(id:String) -> bool:
	if profile.mithila_visits.has(id):return true
	var step:=MITHILA_ORDER.find(id)
	return step>=0 and MITHILA_ORDER.find(profile.checkpoint)>=step

func remember_mithila() -> void:
	if not mithila_preview:return
	var past:=MITHILA_ORDER.find(profile.checkpoint)
	for i in range(past+1):profile.mithila_visits[MITHILA_ORDER[i]]=true
	if scene_id in MITHILA_ORDER:profile.mithila_visits[scene_id]=true

func new_journey() -> void:
	route_data={}
	played_seconds=0.
	directed_seconds=0.
	start_at("road",true,0)

func begin_with_tataka() -> void:
	route_data={}
	played_seconds=0.
	directed_seconds=0.
	start_at("tataka",true,0)

func resume_journey() -> void:
	if not can_continue(): return
	route_data=profile.pilgrimage.duplicate(true)
	played_seconds=maxf(0.,float(route_data.get("play",0.)))
	directed_seconds=maxf(0.,float(route_data.get("film",0.)))
	start_at(profile.checkpoint,true,profile.hunt_mark)

func play_fragment() -> void:
	start_at("glint",false,0)

func rooftop_trial() -> void:
	start_at("roof",false,0)

func replay(id: String) -> void:
	route_data={}
	played_seconds=0.
	directed_seconds=0.
	start_at(id,false,0)

func start_at(id: String,save_campaign: bool,mark: int) -> void:
	if not check_access(id):return
	campaign_save=save_campaign
	active_mark=mark
	# An existing checkpoint may not write again until the next objective.
	if save_campaign and mithila_preview and profile.recent_area!=id and HUD.ATLAS.has_checkpoint(self,id):
		persist_progress(id)
	enter(id)

func remember_trail(value: int) -> void:
	active_mark=value
	save_checkpoint()

func persist_profile() -> void:
	var written:bool=profile.save()
	if not written:push_warning("Saving "+scene_id+" failed. "+profile.last_error)

func persist_progress(area:String) -> void:
	if mithila_preview:profile.recent_area=area
	persist_profile()

# Chapters keep distinct routes and saves, even if the player switches books.
func travel_book(id: String):
	if id in BEYOND.AREAS:return BEYOND
	if id in DANDAKA.AREAS:return DANDAKA
	if id in KOSALA.AREAS:return KOSALA
	return null

func save_checkpoint() -> void:
	var book=travel_book(scene_id)
	if book:
		book.checkpoint(self)
		return
	if campaign_save:
		remember_mithila()
		profile.checkpoint=scene_id
		route_data.play=played_seconds
		route_data.film=directed_seconds
		profile.pilgrimage=route_data.duplicate(true)
		profile.hunt_mark=active_mark if scene_id=="hunt" else 0
		persist_progress(scene_id)

func dispose_stage() -> void:
	if is_instance_valid(stage):
		stage.clear_input()
		stage.stop_audio()
		remove_child(stage)
		stage.queue_free()
	stage=null
	reset_input()

func discard_preparation() -> void:
	if is_instance_valid(prepared_stage):
		preview.remove_child(prepared_stage)
		prepared_stage.queue_free()
	prepared_stage=null
	prepared_path=""
	prepared_mark=-1
	if is_instance_valid(preview):
		preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
		preview.queue_free()
	preview=null

func prepare_for(path: String,mark: int) -> void:
	if not ready_assets.has(path): return
	if path==prepared_path and mark==prepared_mark: return
	discard_preparation()
	preview=SubViewport.new()
	preview.disable_3d=path==STAGES.lift
	preview.own_world_3d=path!=STAGES.lift
	preview.size=Vector2i(144,96)
	if path==STAGES.hunt:
		var display:=get_tree().root
		preview.scaling_3d_mode=display.scaling_3d_mode
		preview.scaling_3d_scale=display.scaling_3d_scale
		preview.msaa_3d=display.msaa_3d
		preview.screen_space_aa=display.screen_space_aa
		preview.use_debanding=display.use_debanding
		preview.use_hdr_2d=display.use_hdr_2d
	preview.audio_listener_enable_3d=false
	preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(preview)
	prepared_stage=(ready_assets[path] as PackedScene).instantiate()
	prepared_stage.director=self
	prepared_stage.entry_mark=mark
	prepared_path=path
	prepared_mark=mark
	preview.add_child(prepared_stage)

func pump_preparation() -> void:
	if mode not in ["story","loading"]: return
	var target:=wanted if mode=="loading" else next_asset
	if target not in STAGES.values(): return
	prepare_for(target,active_mark if mode=="loading" else 0)
	if not is_instance_valid(prepared_stage): return
	if not prepared_stage.prepared:
		var before:=Time.get_ticks_usec()
		prepared_stage.prepare_next()
		preview.render_target_update_mode=SubViewport.UPDATE_ONCE
		if prepare_cost_us.size()<512: prepare_cost_us.append(Time.get_ticks_usec()-before)
	elif mode=="loading" and wanted==prepared_path:
		stage=prepared_stage
		prepared_stage=null
		stage.reparent(self,false)
		if stage.stage_id=="lift": resources.need([],"stage")
		discard_preparation()
		mode="stage"
		hud.game()
		stage.begin_play()
		audio.request_music("sea-of-tile" if scene_id=="roof" else ("gold-between-trees" if scene_id=="hunt" and active_mark<2 else ("borrowed-voice" if scene_id=="hunt" else "")))
		refresh_budget()

func reset_input() -> void:
	moving_touch=-1
	aiming_touch=-1
	action_touch=-1
	drag_mouse=false
	mouse_action=false
	aim_origin=Vector2.ZERO
	fresh_press=false
	if hud: hud.joystick(Vector2.ZERO)

func close_walk(keep_until_next_request:=false) -> void:
	if not is_instance_valid(walk): return
	walk.release()
	walk.get_parent().remove_child(walk)
	walk.queue_free()
	walk=null
	if not keep_until_next_request:resources.need([])

func start_walk(id: String) -> void:
	discard_preparation()
	resources.need([],"next_film")
	resources.need([],"stage")
	ready_assets.clear()
	next_asset=""
	stage_demand=""
	wanted=""
	story_texture=null
	mode="travel"
	hud.fresh()
	var book=travel_book(id)
	walk=load(FOREST_ROUTES[id][0] if id in FOREST_ROUTES else (book.JOURNEY if book else WALK)).new()
	hud.root.add_child(walk)
	walk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	walk.begin(self,id)
	refresh_budget()

func after_scene() -> void:
	match scene_id:
		"road": enter("ford")
		"thunder": enter("vigil")
		"wedding": finish_mithila()
		_: enter(STORY.next(scene_id))

func show_menu() -> void:
	trials.browsing=false
	mithila_goal.active=""
	packages.cancel()
	close_walk()
	resources.need([],"next_film")
	opening_pending=false
	hud.release_held_story()
	dispose_stage()
	discard_preparation()
	story_texture=null
	wanted=""
	next_asset=""
	ready_assets.clear()
	stage_demand=""
	resources.need([],"stage")
	audio.suspend(false)
	audio.request_music("")
	audio.clear_effects()
	audio.finish_line()
	mode="menu"
	hud.menu()
	refresh_budget()

func check_access(id:String) -> bool:
	if passes.permits(id):return true
	show_menu()
	mode="settings"
	settings_paused=false
	access.reset()
	access.open(hud,6)
	return false

func enter(id: String) -> void:
	if not check_access(id):return
	# On direct district changes, need() can retain the exact intersection
	# of the two manifests. Drop the old set before downloads, failures,
	# menu visits and film changes, as they have no immediate next request.
	var consecutive:=not packages.active and (id in FOREST_ROUTES or id in TERRITORY.QUARTERS or travel_book(id)!=null)
	close_walk(consecutive and resources.failure("film").is_empty())
	if packages.demand(id):return
	audio.prepare_audio()
	audio.mount_voices()
	if id not in MITHILA.LOCATIONS: resources.need([],"next_film")
	opening_pending=false
	hud.release_held_story()
	if id not in STORY.ORDER and id!="roof" and id not in FOREST_ROUTES and id not in TERRITORY.QUARTERS and not travel_book(id): id="road"
	transition_serial+=1
	if id!="cry" or audio.current_line!="cry-0": audio.finish_line()
	dispose_stage()
	scene_id=id
	if prepared_path!="" and prepared_path!=asset_for(id): discard_preparation()
	line_idx=0
	elapsed=0.
	scene_elapsed=0.
	if id not in ["hunt","roof"]: active_mark=0
	if id in FOREST_ROUTES or id in TERRITORY.QUARTERS or travel_book(id):
		start_walk(id)
		return
	save_checkpoint()
	if id=="end":
		mode="end"
		wanted=""
		next_asset=""
		story_texture=null
		ready_assets.clear()
		audio.request_music("empty-throne")
		hud.ending()
		refresh_budget()
		return
	var path:String=asset_for(id)
	wanted=path
	next_asset=asset_for(STORY.next(id)) if id in ["hunt","lift"] else ""
	if story_texture and story_texture.resource_path==next_asset: ready_assets[next_asset]=story_texture
	prune_assets()
	if ready_assets.has(path):
		activate(ready_assets[path])
	elif STORY.SCENES.has(id) and story_texture and story_texture.resource_path==path:
		activate(story_texture)
	else:
		mode="loading"
		hud.loading("Lanka rooftops" if id=="roof" else ("Panchavati" if id=="hunt" else ("Mithila" if id=="lift" else STORY.SCENES[id][2])))
		queue_asset(path)
	refresh_budget()

func preload_mithila_handoff() -> void:
	# Janaka's audience and the trial share the same court. After the
	# trial we walk through the city, which releases the next film's group.
	# Loading the wedding here would stall the cut and discard those assets.
	var next_cast: Array[String]=[]
	if scene_id in ["janaka","lift"]:
		next_cast=TERRITORY.needs("thunder")
	resources.need(next_cast,"next_film")

func asset_for(id: String) -> String:
	if mithila_preview and id not in MITHILA.LOCATIONS: return ""
	if STAGES.has(id): return STAGES[id]
	if MITHILA.LOCATIONS.has(id): return MITHILA.plate(id,profile.quality)
	if STORY.SCENES.has(id): return "res://art/"+str(STORY.SCENES[id][0])+".webp"
	return ""

func queue_asset(path: String) -> void:
	if path=="" or ready_assets.has(path) or in_flight.has(path): return
	if path in STAGES.values():
		stage_demand=path
		resources.need(preload("res://scripts/stage_manifest.gd").essentials(path,profile.quality),"stage")
		return
	var result:=ResourceLoader.load_threaded_request(path,"",false)
	if result in [OK,ERR_BUSY]: in_flight[path]=true
	else: load_failed(path)

func pump_stage_asset() -> void:
	if stage_demand=="": return
	var target:=stage_demand
	if target!=wanted and target!=next_asset:
		stage_demand=""
		resources.need([],"stage")
		return
	var failure:=resources.failure("stage")
	if failure!="":
		stage_demand=""
		resources.need([],"stage")
		load_failed(target)
		return
	if not resources.ready("stage"): return
	var before:=Time.get_ticks_usec()
	var packed:=load(target) as PackedScene
	if stage_load_ms.size()<256: stage_load_ms.append((Time.get_ticks_usec()-before)*.001)
	stage_demand=""
	if target!=STAGES.lift or not packed: resources.need([],"stage")
	if not packed: load_failed(target); return
	ready_assets[target]=packed
	if mode=="loading" and target==wanted: activate(packed)

func load_failed(path: String) -> void:
	push_error("Unable to read campaign resource "+path)
	if path==wanted:
		mode="error"
		hud.loading("Could not load this scene. Press Escape to return to the title.")
		refresh_budget()

func pump_loads() -> void:
	for path: String in in_flight.keys():
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		in_flight.erase(path)
		if status!=ResourceLoader.THREAD_LOAD_LOADED:
			load_failed(path)
			continue
		var resource:=ResourceLoader.load_threaded_get(path)
		if path==wanted or path==next_asset: ready_assets[path]=resource
		if mode=="loading" and path==wanted: activate(resource)

func prune_assets() -> void:
	for path in ready_assets.keys():
		if path!=wanted and path!=next_asset: ready_assets.erase(path)

func activate(resource: Resource) -> void:
	if scene_id in STAGES:
		story_texture=null
		mode="loading"
		if not is_instance_valid(prepared_stage) or not prepared_stage.prepared:
			hud.loading("Lanka rooftops" if scene_id=="roof" else ("Panchavati" if scene_id=="hunt" else "Mithila"))
		prepare_for(wanted,active_mark)
		if next_asset!="": queue_asset(next_asset)
	else:
		mode="story"
		story_texture=resource as Texture2D
		opening_pending=scene_id in MITHILA.LOCATIONS
		hud.story(scene_id,story_texture)
		var data: Array=STORY.SCENES[scene_id]
		scene_length=0.
		for i in data[4].size(): scene_length+=line_duration(i)
		audio.request_music(data[3])
		if opening_pending: opening_start_us=Time.get_ticks_usec()
		update_line()
	refresh_budget()
	if mode=="story":
		# The next handoff is allowed to load while its establishing shot plays.
		next_asset="" if scene_id in ["road","thunder"] else asset_for(STORY.next(scene_id))
		if next_asset!=wanted: queue_asset(next_asset)
		preload_mithila_handoff()
	prune_assets()

func _process(delta: float) -> void:
	chapter_clock.sync()
	if not focused or (test and test.freeze_review): return
	if mode=="download":
		packages.pump(delta)
		return
	if not in_flight.is_empty(): pump_loads()
	var loading_allowed:=mode in ["story","loading","travel"]
	if mode=="travel" and is_instance_valid(walk):
		if not walk.ready_to_play and (travel_book(scene_id) or not OS.has_feature("web")):
			resources.prepare_mounted()
		else:resources.pump(not walk.ready_to_play)
		walk.tick(minf(.099,delta))
		if mithila_goal.active!="" and is_instance_valid(walk) and walk.ready_to_play and (walk.leg>=5 or walk.phase=="trial_end"):
			mithila_goal.finish(self)
		return
	if mode=="story" and opening_pending and not OS.has_feature("web"):
		resources.prepare_mounted()
	elif not resources.pending.is_empty() or loading_allowed:resources.pump(loading_allowed)
	if loading_allowed: pump_stage_asset()
	pump_preparation()
	if mode=="loading":
		if is_instance_valid(prepared_stage): hud.load_progress(.70+.30*prepared_stage.preparation_progress())
		elif stage_demand!="": hud.load_progress(.70*resources.progress("stage"))
	if mode=="story":
		if opening_pending:
			var missing:=resources.failure("film")
			if missing!="":
				mode="error"
				push_error("Unable to read Mithila scene resource "+missing)
				hud.loading("Could not load this scene. Press Escape to return to the title.")
				refresh_budget()
				return
			hud.opening_progress()
			if hud.film.prepare_opening(delta):
				opening_pending=false
				hud.opening_progress()
				if scene_id=="road": opening_prepare_ms=(Time.get_ticks_usec()-opening_start_us)*.001
				update_line()
			return
		scene_elapsed+=delta
		if scene_id in MITHILA.LOCATIONS:
			if scene_id=="road":
				if hud.film and hud.film.actors.has("rama") and hud.film.actors.rama.travelling: played_seconds+=delta
			else: directed_seconds+=delta
		elapsed+=delta
		hud.move_camera(clampf(scene_elapsed/maxf(1.,scene_length),0.,1.),STORY.SCENES[scene_id][1])
		if hud.film:
			hud.film.tick(delta,scene_elapsed,elapsed)
			var wanted_hz:=profile.fps if hud.film.active and hud.film.visible else 30
			if wanted_hz!=story_frame_rate:
				story_frame_rate=wanted_hz
				Engine.max_fps=wanted_hz
				apply_chapter_clock()
		if elapsed>=line_duration(line_idx): advance_line()
	elif mode=="stage" and is_instance_valid(stage):
		budget.observe(get_tree().root,profile)
		if scene_id=="lift" and (stage.held or stage.hero.travelling): played_seconds+=delta
		stage.step(minf(.075,delta))

func line_duration(index: int) -> float:
	return audio.line_seconds(STORY.voice_key(scene_id,index),STORY.SCENES[scene_id][4][index][2])

func update_line() -> void:
	var l:Array=STORY.SCENES[scene_id][4][line_idx]
	hud.line(l[0],l[1])
	if not opening_pending:
		if scene_id=="wedding" and line_idx>=6: audio.request_music("promise-fire")
		audio.speak(STORY.voice_key(scene_id,line_idx))

func advance_line() -> void:
	if mode!="story" or opening_pending: return
	if scene_id=="road" and line_idx==STORY.SCENES[scene_id][4].size()-1 and hud.film and not hud.film.reached_gate(): return
	line_idx+=1
	elapsed=0.
	if line_idx>=STORY.SCENES[scene_id][4].size():
		after_scene()
	else: update_line()

func skip_scene() -> void:
	if mode=="story":
		after_scene()

func take_road_home() -> void:
	if mode!="chapter_end":return
	# Keep the wedding outcome intact. The coda joins the same save only
	# when the player chooses it from a continuing playthrough.
	route_data.area="homeward"
	route_data.leg=0
	enter("homeward")

func finish_mithila() -> void:
	resources.need([],"next_film")
	audio.finish_line()
	opening_pending=false
	wanted=""
	next_asset=""
	ready_assets.clear()
	story_texture=null
	mode="chapter_end"
	if campaign_save:
		remember_mithila()
		profile.checkpoint="end" if mithila_preview else "boons"
		route_data.play=played_seconds
		route_data.film=directed_seconds
		profile.pilgrimage=route_data.duplicate(true)
		profile.hunt_mark=0
		persist_progress(profile.checkpoint)
	hud.mithila_end()
	refresh_budget()

func continue_from_mithila() -> void:
	if mode=="chapter_end" and not mithila_preview: enter("boons")

func stage_complete() -> void:
	if mode!="stage": return
	if scene_id=="roof":
		dispose_stage()
		discard_preparation()
		ready_assets.clear()
		wanted=""
		next_asset=""
		audio.request_music("")
		audio.clear_effects()
		mode="trial_end"
		hud.trial_end()
		refresh_budget()
	else: enter(STORY.next(scene_id))

func stage_action(pressed: bool) -> void:
	if mode!="stage" or not is_instance_valid(stage): return
	if pressed:
		if fresh_press: return
		fresh_press=true
	elif not fresh_press: return
	else: fresh_press=false
	stage.action(pressed)

var paused_take_clock:=0.

func pause_game() -> void:
	if mode not in ["story","stage","loading","travel"]: return
	paused_take_clock=hud.film.clock if mode=="story" and is_instance_valid(hud.film) and hud.film.active else 0.
	last_mithila_reading=""
	if mode=="story" and scene_id in MITHILA.LOCATIONS and is_instance_valid(hud.film) and hud.film.active:
		last_mithila_reading=hud.film.view.frame_summary()
	elif mode=="stage" and scene_id=="lift" and is_instance_valid(stage):
		last_mithila_reading=stage.view.frame_summary()
	if mode=="story": hud.hold_story()
	if mode=="travel":
		walk.suspend()
		last_mithila_reading=walk.view.frame_summary()
	previous_mode=mode
	mode="pause"
	if stage:
		stage.clear_input()
		stage.suspend_stage(true)
	reset_input()
	audio.suspend(true)
	hud.pause_page()
	refresh_budget()

func unpause() -> void:
	mode=previous_mode
	audio.suspend(false)
	if mode=="travel":
		hud.fresh()
		walk.resume()
		refresh_budget()
		return
	if mode=="story":
		var held: bool=is_instance_valid(hud.paused_film)
		hud.story(scene_id,story_texture)
		hud.line(STORY.SCENES[scene_id][4][line_idx][0],STORY.SCENES[scene_id][4][line_idx][1])
		if hud.film and not held: hud.film.resume_clock=paused_take_clock
	elif mode=="stage" and stage:
		stage.suspend_stage(false)
		hud.game()
	elif mode=="loading":
		if ready_assets.has(wanted): activate(ready_assets[wanted])
		else: hud.loading("Loading")
	refresh_budget()

func retry() -> void:
	if previous_mode=="travel" and scene_id in BEYOND.AREAS and walk and walk.ready_to_play and walk.tasks.can_restart_here():
		unpause()
		walk.tasks.restart_here()
		return
	if previous_mode=="travel" and scene_id in FOREST_ROUTES and walk and walk.ready_to_play:
		unpause()
		walk.restart_phase()
		return
	audio.suspend(false)
	enter(scene_id)

func settings(from_pause: bool) -> void:
	access.reset()
	settings_paused=from_pause
	mode="settings"
	hud.settings(settings_paused)
	refresh_budget()

func close_settings() -> void:
	if settings_paused:
		mode="pause"
		hud.pause_page()
		refresh_budget()
	else: show_menu()

func change_quality(value: int) -> void:
	var painted_hold: bool=is_instance_valid(hud.paused_film) and MITHILA.LOCATIONS.has(scene_id)
	if profile.quality!=clampi(value,0,2) and not painted_hold: hud.release_held_story()
	profile.quality=clampi(value,0,2)
	if painted_hold:
		story_texture=load(MITHILA.plate(scene_id,profile.quality))
		hud.paused_film.apply_quality(profile.quality)
	if scene_id in MITHILA.LOCATIONS: preload_mithila_handoff()
	if scene_id in MITHILA.LOCATIONS and previous_mode=="story":
		next_asset=asset_for(STORY.next(scene_id))
		prune_assets()
	profile.save()
	if walk: walk.view.apply_quality(profile.quality)
	if stage: stage.apply_quality(profile.quality)
	elif is_instance_valid(prepared_stage) and (prepared_stage.stage_id=="lift" or prepared_stage.build_phase>=6):
		prepared_stage.apply_quality(profile.quality)
	if stage_demand!="":
		resources.need(preload("res://scripts/stage_manifest.gd").essentials(stage_demand,profile.quality),"stage")
	budget.apply(get_tree().root,profile,false,focused,true)
	apply_chapter_clock()
	hud.settings(settings_paused)

func change_fps(value: int) -> void:
	profile.fps=60 if value==60 else 30
	profile.save()
	refresh_budget()
	hud.settings(settings_paused)

func toggle_adaptive() -> void:
	profile.adaptive=not profile.adaptive
	profile.save()
	budget.apply(get_tree().root,profile,false,focused,true)
	apply_chapter_clock()
	hud.settings(settings_paused)

func change_volume(value: float) -> void:
	profile.volume=clampf(value,0.,1.)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,profile.volume)))
	profile.save()

func refresh_budget() -> void:
	if hud: budget.apply(get_tree().root,profile,mode in ["story","stage","loading","travel"],focused)
	if focused and mode in ["story","loading"]:
		story_frame_rate=profile.fps if mode=="story" and hud.film and hud.film.active and hud.film.visible else 30
		Engine.max_fps=story_frame_rate
	apply_chapter_clock()

func apply_chapter_clock() -> void:
	if hud and is_inside_tree():
		chapter_clock.configure(Engine.max_fps,scene_id!="roof" or mode in ["menu","chapters"])

func location() -> String:
	if walk: return walk.page_name()
	if stage: return stage.state_description()
	if STORY.SCENES.has(scene_id): return STORY.SCENES[scene_id][2]
	return "Ramayana"

func _notification(what: int) -> void:
	if not is_node_ready(): return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and mithila_preview:
		navigate_back(true)
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		focused=false
		if mode in ["stage","story","loading","travel"]: pause_game()
		audio.suspend(true)
		refresh_budget()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		focused=true
		audio.suspend(mode in ["pause","settings"] and settings_paused or mode=="pause")
		refresh_budget()

func controller_connection(device:int,attached:bool) -> void:
	var down:=right_triggers.has(device)
	right_triggers.erase(device)
	if attached or mode!="travel" or not walk or travel_book(scene_id) or not walk.ready_to_play:return
	walk.guide.pad_hints=false
	if not down:return
	if scene_id in FOREST_ROUTES:
		walk.cancel_draw()
		walk.trigger_down=false
	elif walk.phase=="range":walk.archery.cancel()

# The analogue trigger continues to send pressure changes while held.
# Keep the release latch alive across a pause, a new scene or a new bow.
# Later chapters apply their own thresholds to bow and guard inputs.
func repeated_trigger(event:InputEventJoypadMotion) -> bool:
	if event.axis!=JOY_AXIS_TRIGGER_RIGHT:return false
	if event.axis_value<.235:
		right_triggers.erase(event.device)
		return false
	if right_triggers.has(event.device):return true
	if event.axis_value>.58 and not travel_book(scene_id):
		right_triggers[event.device]=true
	return false

func navigate_back(system_button:=false) -> void:
	if not hud:return
	if is_instance_valid(hud.restart_panel):
		hud.cancel_restart()
		return
	match mode:
		"story","stage","loading","travel":pause_game()
		"pause":unpause()
		"settings":access.back(hud)
		"atlas":hud.atlas.close()
		"transfers":hud.backup_page.close()
		"engine_credits":hud.credits()
		"chapters","credits","end","chapter_end","trial_end","error","download":show_menu()
		"menu":
			if system_button:quit_game()

func _input(event: InputEvent) -> void:
	if mode.is_empty() or hud==null: return
	if is_instance_valid(hud.restart_panel):
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B):
			hud.cancel_restart()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion and repeated_trigger(event):return
	if event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B and mode in ["atlas","pause","settings","transfers","engine_credits","chapters","credits"]:
		navigate_back()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.echo: return
	if mode=="settings" and access.input(hud,event):
		get_viewport().set_input_as_handled()
		return
	if mode in ["travel","stage","story"]:event=profile.translate(event)
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		navigate_back()
		get_viewport().set_input_as_handled()
		return
	if mode=="travel" and walk:
		if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_START and event.pressed:
			pause_game()
		else: walk.handle(event)
		return
	if mode=="story" and not opening_pending and scene_id in MITHILA.LOCATIONS and is_instance_valid(hud.film):
		hud.film.handle_input(event)
	if mode=="story" and event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_E]:
		advance_line()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_START:
			if mode in ["stage","story","loading"]: pause_game()
			elif mode=="pause": unpause()
			get_viewport().set_input_as_handled()
			return
		if mode=="story" and event.button_index==JOY_BUTTON_X:
			advance_line()
			get_viewport().set_input_as_handled()
			return
	if mode!="stage" or stage==null: return
	if event is InputEventKey:
		if event.keycode==KEY_SPACE:
			stage_action(event.pressed)
			get_viewport().set_input_as_handled()
		elif stage.stage_id=="lift" and event.keycode==KEY_V and event.pressed: stage.view.recenter()
		elif event.keycode==KEY_E and event.pressed: stage.listen()
	elif event is InputEventJoypadButton:
		if event.button_index==JOY_BUTTON_A: stage_action(event.pressed)
		if event.button_index==JOY_BUTTON_Y and event.pressed: stage.listen()
		if stage.stage_id=="lift" and event.button_index==JOY_BUTTON_RIGHT_STICK and event.pressed: stage.view.recenter()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT: drag_mouse=event.pressed
		elif stage.stage_id=="lift" and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			stage.view.zoom_by(-1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.)
		elif event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
			if event.pressed and not hovered_button():
				mouse_action=true
				stage_action(true)
			elif not event.pressed and mouse_action:
				mouse_action=false
				stage_action(false)
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION and aiming_touch<0 and (drag_mouse or stage.takes_pointer_aim()):
		stage.look(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if hud.action_button.is_visible_in_tree() and hud.action_button.get_global_rect().has_point(event.position):
				if action_touch<0:
					action_touch=event.index
					if stage.stage_id=="hunt" and stage.mode in ["watch","draw"] and aiming_touch<0:
						aiming_touch=event.index
						aim_origin=event.position
					stage_action(true)
				get_viewport().set_input_as_handled()
				return
			if event.position.y<115: return
			if stage.stage_id=="lift" and event.double_tap and event.position.x>hud.root.size.x*.5:
				stage.view.recenter()
				return
			if event.position.x>=hud.root.size.x*.5 and stage.stage_id=="hunt" and stage.mode=="watch" and action_touch<0:
				# Open space beside the draw button leaves room to steer either way.
				action_touch=event.index
				aiming_touch=event.index
				aim_origin=event.position
				stage_action(true)
				get_viewport().set_input_as_handled()
				return
			if event.position.x<hud.root.size.x*.5 and moving_touch<0:
				moving_touch=event.index
				stick_origin=event.position
			elif aiming_touch<0:
				aiming_touch=event.index
				aim_origin=event.position
		else:
			if event.index==moving_touch:
				moving_touch=-1
				stage.touch_move=Vector2.ZERO
				hud.joystick(Vector2.ZERO)
			if event.index==aiming_touch: aiming_touch=-1
			if event.index==action_touch:
				action_touch=-1
				stage_action(false)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index==moving_touch:
			stage.touch_move=((event.position-stick_origin)/62.).limit_length(1.)
			hud.joystick(stage.touch_move)
		elif event.index==aiming_touch:
			stage.look(event.position-aim_origin)
			aim_origin=event.position

func hovered_button() -> bool:
	var item:=get_viewport().gui_get_hovered_control()
	return item is BaseButton

func quit_game(code: int=0) -> void:
	if mode=="quit": return
	close_walk()
	hud.release_held_story()
	mode="quit"
	wanted=""
	next_asset=""
	dispose_stage()
	discard_preparation()
	audio.finish_line()
	audio.set_process(false)
	for p in audio.beds+audio.sfx:
		p.stop()
		p.stream=null
	audio.effects.clear()
	ready_assets.clear()
	story_texture=null
	if mithila_preview or scene_id in MITHILA.LOCATIONS:
		# Retire the last 3D view and font layouts while the rendering server is still running.
		# The native and Web exports can both exit directly from the ceremony or ending.
		set_process(false)
		hud.root.hide()
		if is_instance_valid(hud.screen): hud.screen.queue_free()
		resources.need([],"next_film")
	# Audio voices retire on the mixer thread, including when tests advance simulation time.
	var stop_at:=Time.get_ticks_msec()+160
	resources.need([])
	resources.need([],"stage")
	stage_demand=""
	while not in_flight.is_empty() or not resources.pending.is_empty() or Time.get_ticks_msec()<stop_at:
		if not resources.pending.is_empty(): resources.pump(false)
		if not in_flight.is_empty(): pump_loads()
		await get_tree().process_frame
	get_tree().quit(code)
