extends Node

# Real menu callbacks and movement/action input drive the same state machine as a player.
var director
var walker:=preload("res://qa/procession.gd").new()
var started := 0
var prev_us := 0
var windows := {}
var checks: Array[String]=[]
var failures: Array[String]=[]
var path: Array[String]=[]
var run_path: Array[String]=[]
var completed_paths: Array=[]
var film_sampling: Dictionary={}
var run_started:=.0
var current := ""
var stage_key := 0
var stage_age := 0.
var total := 0.
var step_age := 0.
var second := 0.
var cycles := 0
var trial_press := false
var did_pause := false
var did_retry := false
var had_miss := false
var saw_release := false
var testing_started := false
var completed := false
var duration := 0.
var subsecond := 0.
var peaks := {}
var captures := {}
var metrics: Array=[]
var baseline_title_memory := 0
var tag := "walkthrough"
var fast_story := true
var target_cap := 30
var target_quality := 0
var roof_only := false
var fragment_only:=false
var roof_fall := false
var roof_rescue := false
var roof_landing := false
var largest_catch_gap := 0.
var largest_palm_plane := 0.
var largest_catch_snap := 0.
var largest_landing_gap:=0.
var visited_roofs: Array[int]=[]
var peak_flames:=0
var alternate:=false
var prep_ms: Array[float]=[]
var first_minute := PackedFloat64Array()
var test_render := false
var capture_only := false
var study_film:=false
var study_motion:=false
var chapter_takes:=false
var mithila_only:=false
var latch_wait:=0.
var study_camera:=false
var check_cinematic_pause:=false
var pause_sample: Dictionary={}
var measured_pause_rates: Dictionary={}
var trace_gpu:=false
var trace_state:=""
var long_intervals: Array=[]
var shadow_areas: Array=[]
var forest_profile
var power_profile
var camera_index:=0
var recording:=""
var recorded: Array[String]=[]
var markers: Array=[]
var record_started:=0.
var film_index:=0
var film_shots: Array=[]
var film_requested:=false
var film_clock:=0.
const FILM_SHOTS:=[["road",1],["janaka",1],["wedding",2],["boons",1],["boons",2],["sandals",3],["departure",2],["glint",0],["glint",1],["cry",2],["sky",1],["sky",2],["witness",2]]
var freeze_review := false
var waiting_for_capture := ""
var capture_since := 0
var starting_settings := false
var loading_pause := false
var off_target := false
var aiming := false
var restored_last_mark := false
var trail_contact := {}
var painted_frames: Array=[]
var previous_painted_bucket:=""
var ritual_samples:=0
var ritual_string_samples:=0
var ritual_grip_max:=0.
var ritual_string_max:=0.
var hand_samples := 0
var max_grip_error := 0.
var max_anchor_slip := 0.
var previous_ankle := Vector3.INF
var waiting_frames := 0
var loading_since_us := 0
var loading_progress_key:=""

func _ready() -> void:
	film_shots=FILM_SHOTS.duplicate()
	started=Time.get_ticks_usec()
	prev_us=started
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="): duration=float(arg.get_slice("=",1))
		if arg.begins_with("--quality="): target_quality=int(arg.get_slice("=",1))
		if arg.begins_with("--cap="): target_cap=int(arg.get_slice("=",1))
		if arg.begins_with("--label="): tag=arg.get_slice("=",1).validate_filename()
		if arg=="--roof": roof_only=true
		if arg=="--fragment": fragment_only=true
		if arg=="--real-story": fast_story=false
		if arg=="--capture": test_render=true
		if arg=="--capture-only": capture_only=true
		if arg=="--film": study_film=true
		if arg=="--contact-shots":
			study_film=true
			film_shots=[["wedding",8],["sandals",3],["witness",1]]
		if arg=="--court-shots":
			study_film=true
			film_shots=[["janaka",0],["thunder",0],["boons",0],["boons",1],["boons",3],["stranger",1],["stranger",2]]
		if arg=="--road-shots":
			study_film=true
			film_shots=[["road",0],["road",0,3.35,"crossing"],["road",1,2.72,"point"],["road",2],["road",3]]
		if arg=="--regency-shots":
			study_film=true
			film_shots=[["regent",0,.68,"carry"],["regent",0,2.58,"settled"],["regent",0,4.39,"released"],["regent",1,.82,"sandals"],["regent",1,2.77,"prayer"]]
		if arg=="--shelter-shots":
			study_film=true
			film_shots=[["seasons",0,.38,"weigh"],["seasons",0,2.28,"gather"],["seasons",1,1.70,"eaves"],["seasons",2,2.42,"trees"]]
		if arg=="--check-film-pause": check_cinematic_pause=true
		if arg=="--stag-shots":
			study_film=true
			film_shots=[["glint",0,.78,"browse"],["glint",0,1.73,"alert"],["glint",0,2.95,"look"],["glint",1,1.60,"answer"]]
		if arg=="--sky-shots":
			study_film=true
			film_shots=[["sky",0],["sky",1],["sky",2],["sky",2,2.31,"impact"],["witness",1]]
		if arg=="--study-motion": study_motion=true
		if arg=="--chapter-takes": chapter_takes=true
		if arg=="--mithila-only": mithila_only=true
		if arg=="--study-camera": study_camera=true
		if arg in ["--trace-gpu","--trace-cpu"]: trace_gpu=OS.has_feature("web")
		if arg=="--forest-profile":
			forest_profile=preload("res://qa/forest_profile.gd").new()
			fragment_only=true
		if arg=="--power-profile":
			power_profile=preload("res://qa/chapter_power_profile.gd").new()
	if study_film and mithila_only:
		film_shots=film_shots.filter(func(shot): return shot[0] in director.MITHILA.LOCATIONS)
	baseline_title_memory=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check(director.stage==null and director.ready_assets.is_empty(),"Title starts with no 3D encounter assets")
	for entry in director.STORY.CHAPTERS:
		if mithila_only and entry[2]!="road": continue
		var previous: int=director.STORY.ORDER.find(entry[2])-1
		check(previous<0 or director.STORY.chapter(director.STORY.ORDER[previous])<director.STORY.chapter(entry[2]),"Chapter replay opens at the first scene of "+str(entry[0]))
	capture("title")

func check(ok: bool,description: String) -> void:
	if ok:
		if description not in checks: checks.append(description)
	elif description not in failures:
		failures.append(description)
		push_error("VERIFY "+description)

func capture(id: String) -> void:
	if not test_render or captures.has(id): return
	captures[id]=true
	print("RAMAYANA_CAPTURE ",id)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.ramayanaCapture && window.ramayanaCapture("+JSON.stringify(id)+")",true)
		waiting_for_capture=id
		capture_since=Time.get_ticks_msec()
		freeze_review=true

func _process(delta: float) -> void:
	if completed: return
	var now:=Time.get_ticks_usec()
	var ms:=(now-prev_us)*.001
	total=(now-started)*.000001
	prev_us=now
	step_age+=delta
	second+=delta
	if total<60.: first_minute.append(ms)
	var bucket:String=director.mode+("/"+director.scene_id if director.mode in ["stage","story"] else "")
	if director.mode=="travel" and director.walk: bucket=director.walk.phase+"/"+director.scene_id
	if director.mode=="story" and director.opening_pending: bucket="preparing/"+director.scene_id
	if director.mode=="stage" and director.scene_id=="lift" and director.stage and director.stage.braced:
		var trial=director.stage
		if trial.clock>=.94 and trial.clock<3.20:
			ritual_samples+=1
			ritual_grip_max=maxf(ritual_grip_max,trial.grip_error())
		if trial.clock>=1.94 and trial.clock<3.20:
			ritual_string_samples+=1
			ritual_string_max=maxf(ritual_string_max,trial.string_error())
	if director.mode=="story" and director.hud.film and director.hud.film.active and director.hud.film.visible and director.hud.film.clock>.5 and not freeze_review:
		var scene: String=director.scene_id
		if not film_sampling.has(scene): film_sampling[scene]={"milliseconds":.0,"presentations":0}
		film_sampling[scene].milliseconds+=ms
		if director.hud.film.since_pose==.0: film_sampling[scene].presentations+=1
	if forest_profile and bucket=="stage/hunt": bucket+="/"+forest_profile.bucket()
	if power_profile: bucket="chapter-power/"+power_profile.bucket()
	if trace_gpu:
		var context:=bucket+" "+str(director.scene_id)+"/"+str(director.line_idx)
		if director.mode=="stage" and director.scene_id=="hunt" and director.stage:
			context+=" marker "+str(director.stage.mark)+" "+director.stage.mode+" "+director.stage.deer_clip
		if is_instance_valid(director.prepared_stage):
			context+=" prep "+str(director.prepared_stage.build_phase)
			if director.prepared_stage.stage_id!="lift": context+=" "+str(director.prepared_stage.warmup.last_group)
		if ms>=80. and long_intervals.size()<300:
			long_intervals.append([snappedf(total,.001),snappedf(ms,.01),trace_state,context])
		if context!=trace_state:
			trace_state=context
			JavaScriptBridge.eval("window.ramaFrameContext="+JSON.stringify(context),true)
	# The elapsed interval belongs to the preceding state. In particular, first-use
	# shader compilation finishes before the first spoken road frame is available.
	var interval_bucket:=bucket
	if mithila_only:
		if not previous_painted_bucket.is_empty(): interval_bucket=previous_painted_bucket
		previous_painted_bucket=bucket
	if not windows.has(interval_bucket): windows[interval_bucket]=[]
	windows[interval_bucket].append(ms)
	if freeze_review:
		if JavaScriptBridge.eval("Boolean(window.ramayanaCaptured && window.ramayanaCaptured["+JSON.stringify(waiting_for_capture)+"])",true):
			freeze_review=false
		elif Time.get_ticks_msec()-capture_since>18000:
			fail("Offscreen capture timed out at "+waiting_for_capture)
		return
	if second>=1:
		second=0
		var nodes:=get_tree().get_node_count()
		var resources:=int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
		peaks["nodes"]=maxi(nodes,int(peaks.get("nodes",0)))
		peaks["resources"]=maxi(resources,int(peaks.get("resources",0)))
		metrics.append([snappedf(total,.01),bucket,nodes,resources,director.budget.current,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		if director.scene_id in director.MITHILA.LOCATIONS:
			var painted=null
			if director.mode=="story" and director.hud.film: painted=director.hud.film.view
			elif director.mode=="stage" and director.stage: painted=director.stage.view
			if painted and painted.frame_ready:
				painted_frames.append([snappedf(total,.01),bucket,painted.target_pixels.x,painted.target_pixels.y,painted.scale_factor])
		if director.mode=="stage" and director.scene_id=="hunt":
			var hunter: Vector4=director.stage.figure_shadow.surface.get_shader_parameter("footprint_bounds")
			shadow_areas.append((hunter.z-hunter.x)*(hunter.w-hunter.y))
			if director.stage.deer.visible:
				var stag: Vector4=director.stage.hoof_shadow.surface.get_shader_parameter("footprint_bounds")
				shadow_areas.append((stag.z-stag.x)*(stag.w-stag.y))
	if not pause_sample.is_empty():
		review_pause()
		return
	if power_profile:
		if power_profile.tick(director,delta): finish()
		elif power_profile.waiting>60.: fail("Could not prepare the recorded chapter performance")
		return
	if study_film:
		if not testing_started:
			director.settings(false)
			director.change_quality(target_quality)
			director.change_fps(target_cap)
			director.close_settings()
			testing_started=true
		review_film(delta)
		return
	if director.mode=="loading":
		waiting_frames+=1
		if not loading_pause:
			loading_pause=true
			director.pause_game()
			check(director.mode=="pause","A skipped scene can pause and retry while its replacement is loading")
			director.retry()
		var progress_key:=str(director.wanted)+"/"+str(director.resources.active.size())
		if is_instance_valid(director.prepared_stage): progress_key+="/"+str(director.prepared_stage.build_phase)
		if loading_since_us==0 or loading_progress_key!=progress_key:
			loading_since_us=now
			loading_progress_key=progress_key
		if now-loading_since_us>30_000_000: fail("No scene-load progress for 30 seconds")
		return
	loading_since_us=0
	if not testing_started:
		if step_age<.23: return
		if not starting_settings:
			starting_settings=true
			director.settings(false)
			director.change_quality(target_quality)
			director.change_fps(target_cap)
			capture("settings")
			return
		testing_started=true
		director.close_settings()
		if roof_only: director.rooftop_trial()
		elif fragment_only: director.play_fragment()
		else: director.new_journey()
		step_age=0.
		return
	if director.mode=="error": fail("Campaign entered its resource error screen"); return
	if forest_profile and director.mode=="stage":
		if forest_profile.tick(director,delta): finish()
		return
	if director.mode=="trial_end":
		if test_render and not captures.has("roof-end"):
			capture("roof-end")
			return
		cycles+=1
		check(roof_fall and roof_rescue,"A short leap can drop to the checkpoint or be rescued with a climb")
		check(largest_landing_gap<.03,"The lead sole meets the roof within 3 cm of the impact cue")
		check(roof_landing,"Hanuman lands and transfers his weight before running again")
		check(largest_palm_plane<.025,"Both palms stay within 2.5 cm of the masonry lip")
		check(largest_catch_snap<.035,"The reaching body meets the vault with less than 3.5 cm of correction")
		check(largest_catch_gap<.015,"Hands stay on the ledge during the pull-up")
		if cycles>=2: check(visited_roofs.has(3) and visited_roofs.has(4),"Both branches reconnect with the sea wall")
		if total>=duration and cycles>=2: finish()
		else:
			alternate=not alternate
			director.rooftop_trial()
		return
	if director.mode=="chapter_end":
		if not mithila_only:
			director.continue_from_mithila()
			return
		cycles+=1
		check(run_path==["road","ford","city","court","janaka","lift","thunder","vigil","wedding"],"Four walks and all ceremonial scenes reach the wedding")
		print("PROMISE_FINISH ",JSON.stringify({"play":director.played_seconds,"film":director.directed_seconds,"objectives":walker.log_rows.size(),"puzzles":walker.puzzles,"scenes":walker.scenes,"distance":walker.traversed,"choices":director.route_data.get("choices",{})}))
		completed_paths.append({"seconds":snappedf(total-run_started,.01),"scenes":run_path.duplicate()})
		run_path.clear()
		run_started=total
		if total>=duration: finish()
		else:
			director.new_journey()
			stage_key=0
			current=""
			step_age=0.
		return
	if director.mode=="end":
		if test_render and not captures.has("end"):
			capture("end")
			return
		cycles+=1
		completed_paths.append({"seconds":snappedf(total-run_started,.01),"scenes":run_path.duplicate()})
		if not fast_story and not fragment_only:
			var expected: Array=["road","ford","city","court","janaka","lift","thunder","vigil"]+director.STORY.ORDER.slice(4,-1)
			check(run_path==expected,"Every chapter scene played in sequence on run "+str(cycles))
		run_path.clear()
		run_started=total
		check(saw_release,"Released arrow reached Maricha and returned to the hermitage")
		if fragment_only: check(path.has("glint") and path.has("cry") and path.has("witness"),"The deer fragment reaches the hermitage and Jatayu")
		else: check(path.has("wedding") and path.has("regent") and path.has("witness"),"Wedding, Bharata and Jatayu each have an authored scene")
		if total>=duration:
			finish()
		else:
			if fragment_only: director.play_fragment()
			else: director.new_journey()
			stage_key=0
			stage_age=0.
			current=""
			step_age=0.
		return
	if director.scene_id!=current:
		current=director.scene_id
		if not path.has(current): path.append(current)
		if run_path.is_empty() or run_path.back()!=current: run_path.append(current)
		step_age=0.
	if director.mode=="travel":
		walker.tick(director.walk,delta,fast_story)
		if walker.bad!="": fail(walker.bad)
		return
	if director.mode=="story":
		if recording=="ceremonial-lift": motion_clip("ceremonial-lift",false)
		if recording=="rama-draw": motion_clip("rama-draw",false)
		if current=="road" and director.hud.film:
			director.hud.film.set_road_touch(1,not director.hud.film.reached_gate())
		if chapter_takes and review_chapter_line(): return
		if current in ["road","wedding","seasons","glint","cry","witness"]: capture(current)
		if fast_story and step_age>(.65 if test_render else .15):
			director.skip_scene()
		return
	if director.mode!="stage" or not is_instance_valid(director.stage): return
	var st=director.stage
	if st.get_instance_id()!=stage_key:
		stage_key=st.get_instance_id()
		stage_age=0.
		step_age=0.
		trial_press=false
		previous_ankle=Vector3.INF
	stage_age+=delta
	if stage_age>125.: fail("Stalled at "+st.state_description()); return
	st.use_qa_move=true
	if st.stage_id=="roof":
		run_roof(st)
		return
	if st.stage_id=="lift":
		if chapter_takes:
			if st.clock<.01: motion_clip("ceremonial-lift",true)
			if st.clock>.74: motion_mark("both hands meet the stave")
			if st.part==1:
				latch_wait+=delta
				if latch_wait<.46: return
			if st.thunder: motion_mark("the bow gives way")
			if st.clock>.80: capture("bow-rest")
			if st.clock>3.36: capture("bow-fracture")
			if st.clock>4.65: capture("bow-settle")
		if st.part==0 and not trial_press:
			director.stage_action(true);trial_press=true
		elif st.part==1:
			if trial_press and not st.ready_for_press:
				director.stage_action(false)
				trial_press=false
			elif not trial_press:
				director.stage_action(true)
				trial_press=true
		if st.clock>.33 and st.clock<.55: capture("lift-ground")
		if st.clock>2.54: capture("lift")
		return
	if st.stage_id!="hunt": return
	if chapter_takes and st.mark==2:
		if st.mode in ["approach","read"]: motion_clip("read-the-water",true)
		elif recording=="read-the-water": motion_clip(recording,false)
	if st.mode=="track":
		if st.mark==0: capture("hunt-start")
		var v: Vector3=st.SIGNS[st.mark]-st.hero.position
		st.qa_move=Vector2(v.x,v.z).normalized().rotated(st.yaw)
		if v.length()<2.8: st.listen()
		if st.mark==1 and not did_pause:
			did_pause=true
			director.pause_game()
			check(director.mode=="pause" and Engine.max_fps<=20,"Pause suspends 3D gameplay and caps frames")
			director.unpause()
		elif st.mark==2 and not did_retry:
			did_retry=true
			director.pause_game()
			director.retry()
			check(director.active_mark==2,"Retry restores the stream crossing without replaying Sita")
		return
	st.qa_move=Vector2.ZERO
	if st.mode=="read":
		if st.sign_clock>=.76 and st.sign_clock<=1.10:
			var error: float=st.hero.fingertip().distance_to(st.read_point)
			trail_contact[st.mark]=minf(trail_contact.get(st.mark,INF),error)
		if st.sign_clock>.85: capture("read-water" if st.mark==2 else "read-print")
	if st.mode=="watch":
		if not restored_last_mark:
			restored_last_mark=true
			director.pause_game()
			director.retry()
			check(director.active_mark==4,"The fork checkpoint survives retry before the shot")
			return
		if not had_miss and st.cycle>5.2:
			director.stage_action(true)
		elif had_miss and st.cycle>.82 and st.cycle<2.0:
			if off_target: motion_clip("rama-draw",true)
			director.stage_action(true)
	elif st.mode=="draw":
		if st.shot_time>=.42: motion_mark("front foot planted")
		if st.shot_time>=1.60: motion_mark("breath held")
		hand_samples+=1
		max_grip_error=maxf(max_grip_error,st.hero.grip_error())
		var ankle:Vector3=st.hero.rig.get_bone_global_pose(st.hero.rig.find_bone("foot_l")).origin
		if st.shot_time>1.1 and previous_ankle.is_finite():
			max_anchor_slip=maxf(max_anchor_slip,ankle.distance_to(previous_ankle))
		previous_ankle=ankle
		if study_camera and st.shot_time>1.52 and camera_index<6:
			frame_comparison(st)
			return
		if st.shot_time>.19 and st.shot_time<.40: capture("front-foot")
		if st.shot_time>1.50: capture("draw")
		if had_miss and not off_target and not aiming:
			aiming=true
			st.look(Vector2(155,0))
		elif off_target and st.shot_time<1.4:
			st.look(Vector2(-st.aim_offset.x,st.aim_offset.y)*15.)
		if not had_miss and st.shot_time>=.86:
			director.stage_action(false)
			had_miss=true
		elif had_miss and st.clear_view and st.shot_time>=1.61:
			if not off_target:
				check(not st.has_line,"Moving the sight beyond the shoulder misses even during the clear pause")
				off_target=true
			director.stage_action(false)
	elif st.mode=="release":
		if st.arrow_released and st.valid_release:
			capture("loose")
			motion_mark("string release")
		if st.impacted and st.valid_release: motion_mark("impact")
		if st.impacted and not st.valid_release and aiming: check(st.misses>=1,"The deliberate off-target release reaches the forest floor")
		if st.valid_release and st.impacted: saw_release=true

func frame_comparison(st) -> void:
	var angles: Array=[Vector3(.92,2.18,1.67),Vector3(1.55,2.08,1.55),Vector3(1.82,1.65,1.53),Vector3(2.06,1.32,1.42),Vector3(-1.62,1.83,1.51),Vector3(-2.07,1.32,1.45)]
	var lens: Vector3=angles[camera_index]
	var forward: Vector3=(st.deer.position-st.hero.position).normalized()
	var side:=forward.cross(Vector3.UP)
	var actor: Vector3=st.hero.position
	st.camera.fov=40. if camera_index>0 else 35.
	st.camera.position=actor-forward*lens.y+side*lens.x+Vector3.UP*lens.z
	# Frame both ends of the shot with predictable screen margins.
	var hero_head:=actor+Vector3.UP*1.47
	var quarry: Vector3=st.deer.position+Vector3.UP*1.12
	var axis: Vector3=st.camera.position.direction_to(hero_head).slerp(st.camera.position.direction_to(quarry),.49)
	st.camera.look_at(st.camera.position+axis)
	capture("draw-angle-"+str(camera_index))
	camera_index+=1

func run_roof(st) -> void:
	if st.current_roof not in visited_roofs: visited_roofs.append(st.current_roof)
	peak_flames=maxi(peak_flames,st.fires.count)
	largest_catch_gap=maxf(largest_catch_gap,st.max_catch_error)
	largest_palm_plane=maxf(largest_palm_plane,st.max_palm_surface_error)
	largest_catch_snap=maxf(largest_catch_snap,st.max_catch_snap)
	largest_landing_gap=maxf(largest_landing_gap,st.max_sole_gap)
	check(st.fires.count<=st.fires.POOLS[target_quality],"Flame sheets stay inside the graphics preset budget")
	match st.mode:
		"travel":
			if recording=="hanuman-land" and st.current_roof==1: motion_clip(recording,false)
			if recording=="hanuman-vault" and st.current_roof==3: motion_clip(recording,false)
			if st.current_roof==0: capture("roof-start")
			var r: Dictionary=st.roofs[st.current_roof]
			var x: float=r.x
			if st.current_roof==2: x+=1.20 if alternate else -1.25
			var target:=Vector3(x,r.y,r.z-r.d*.5+.31)
			var gap:Vector3=target-st.hero.position
			st.qa_move=Vector2(gap.x,gap.z).normalized()
			if gap.length()<.26:
				st.qa_move=Vector2.ZERO
				if st.current_roof==0: motion_clip("hanuman-land",true)
				if st.current_roof==2 and not alternate: motion_clip("hanuman-vault",true)
				director.stage_action(true)
		"gather":
			if st.gather_time>.26:capture("roof-gather")
			if (st.current_roof==1 and not roof_rescue and st.gather_time>.065) or st.gather_time>=.40:
				director.stage_action(false)
		"leap":
			if st.flight_time>=.49: motion_mark("takeoff")
			if st.flight_time>=1.51 and st.heel: motion_mark("weight absorbed")
			if st.flight_time>=1.83 and st.heel: motion_mark("recovery")
			if st.flight_time>.83 and st.flight_time<1.0: capture("roof-leap")
			if st.heel: motion_mark("foot contact")
			if st.heel and st.flight_time>1.50:
				roof_landing=true
				capture("roof-land")
		"hang":
			capture("roof-catch")
			if roof_fall and st.age>.35 and not roof_rescue:
				roof_rescue=true
				director.stage_action(true)
				director.stage_action(false)
		"fall": roof_fall=true
		"climb":
			motion_mark("hand contact")
			if st.landing_time>=.56: motion_mark("lead foot passes the lip")
			if st.landing_time>=.72: motion_mark("push over the ledge")
			if st.landing_time>.39: capture("roof-vault")

func motion_clip(id: String,start: bool) -> void:
	if not study_motion or not OS.has_feature("web"): return
	if start:
		if recording!="" or id in recorded: return
		recording=id
		record_started=total
		recorded.append(id)
	else:
		if recording!=id: return
		recording=""
	JavaScriptBridge.eval("window.ramayanaMotion("+JSON.stringify(id)+","+("true" if start else "false")+")",true)

func review_chapter_line() -> bool:
	var takes:={"road":[0,"road-to-mithila"],"glint":[0,"gold-in-the-leaves"],"wedding":[8,"wedding-vow"],"sandals":[3,"bharata-promise"],"regent":[0,"bharata-installs-sandals"],"seasons":[0,"the-forest-years"],"sky":[2,"jatayu-interposes"],"boons":[0,"two-wishes"],"witness":[1,"last-witness"]}
	if recording in ["road-to-mithila","gold-in-the-leaves","wedding-vow","bharata-promise","bharata-installs-sandals","the-forest-years","jatayu-interposes","two-wishes","last-witness"]:
		if not takes.has(current) or director.line_idx!=takes[current][0]:
			motion_clip(recording,false)
	if not takes.has(current): return false
	var l: Array=takes[current]
	if director.line_idx<l[0]:
		director.advance_line()
		return true
	if director.line_idx!=l[0]: return false
	var film=director.hud.film
	if film and film.active:
		motion_clip(l[1],true)
		if film.clock>1.82: capture(l[1])
	return true

func motion_mark(event: String) -> void:
	if recording=="": return
	var marker:=recording+"/"+event
	for row in markers:
		if row[0]==marker: return
	markers.append([marker,snappedf(total-record_started,.001)])

func fail(why: String) -> void:
	check(false,why)
	finish()

func distribution(frames) -> Dictionary:
	if frames.is_empty(): return {}
	var a=frames.duplicate()
	a.sort()
	var mean:=0.
	for item in a: mean+=item
	var result:={"frames":a.size(),"mean_ms":mean/a.size(),"p50_ms":a[int((a.size()-1)*.50)],"p95_ms":a[int((a.size()-1)*.95)],"p99_ms":a[int((a.size()-1)*.99)],"max_ms":a[-1]}
	for limit in [50,100,250,1000]:
		result["over_%s_ms"%limit]=a.size()-a.bsearch(float(limit),false)
	return result

func review_film(delta: float) -> void:
	if film_index>=film_shots.size():
		finish()
		return
	var shot: Array=film_shots[film_index]
	if not film_requested:
		film_requested=true
		film_clock=0.
		director.replay(shot[0])
		return
	film_clock+=delta
	if film_clock>25.:
		fail("Could not frame "+str(shot))
		return
	if director.mode!="story": return
	if director.line_idx<shot[1]:
		director.advance_line()
		return
	if director.line_idx>shot[1]: return
	var film=director.hud.film
	if not film or not film.active or film.clock<(float(shot[2]) if shot.size()>2 else 1.36): return
	if check_cinematic_pause:
		check_cinematic_pause=false
		pause_sample={"id":film.get_instance_id(),"at":film.clock,"leases":director.resources.active.size(),
			"phase":"pause","since":Time.get_ticks_usec(),"frames":0}
		director.pause_game()
		check(director.hud.paused_film==film and not film.is_visible_in_tree() and film.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Pausing the shot stops its viewport and retains the cast")
		return
	if shot[0] in director.MITHILA.LOCATIONS:
		var scene: String=shot[0]
		var cast: Array=preload("res://mithila/space/assets.gd").CAST[scene]
		check(film.view.frame_ready and not film.viewport.disable_3d and film.view.camera.current,
			"The 3D camera presents "+str(shot))
		check(film.view.environment_meshes>=6 and film.actors.size()==cast.size(),"The set and cast are present in "+str(shot))
		for identity: String in cast:
			var performer=film.actors[identity]
			var body: String=preload("res://mithila/space/assets.gd").files(identity,scene)[0]
			check(performer.get_child(0).scene_file_path==body and performer.rig.get_bone_count()>30,
				identity+" uses the fitted 3D costume for "+scene)
			check(performer.portrait.get_blend_shape_count()>=20,"The face can perform dialogue for "+identity)
		if scene in ["road","janaka","thunder"]: check(is_instance_valid(film.view.staff),"Vishvamitra carries the staff in "+scene)
	elif film.selection[0]=="maricha":
		check(film.tableau.rig.find_bone("Jaw")>=0 and film.tableau.rig.find_bone("LidL")>=0 and is_instance_valid(film.tableau.twig.mesh),"The browsing stag has an articulated face and a responsive branch")
	elif film.selection[0]=="jatayu":
		check(is_instance_valid(film.bird_rig) and film.bird_player.is_playing(),"Jatayu's articulated flight plays in "+str(shot))
	else:
		if shot[0]=="sandals" and shot[1]==3:
			var bearer=film.actors["bharata"]
			check(is_instance_valid(bearer.carried) and bearer.carried.visible,"Bharata bears the sandals in both hands")
		if shot[0]=="regent":
			check(film.actors.size()==1 and is_instance_valid(film.tableau.sandals),"Bharata and the shoes are staged in Nandigrama "+str(shot))
		elif shot[0]=="seasons":
			check(film.actors.size()==3 and is_instance_valid(film.tableau.pitcher),"All three exiles share the shelter with the clay pitcher "+str(shot))
		else: check(film.actors.size()==2,"Two performers are present in "+str(shot))
		check(film.actors[film.selection[0]].portrait.get_blend_shape_count()>=20,"Facial performance is available in "+str(shot))
	capture("film-"+str(shot[0])+"-"+str(shot[1])+("-"+str(shot[3]) if shot.size()>3 else ""))
	film_index+=1
	film_requested=false

func review_pause() -> void:
	pause_sample.frames+=1
	var now:=Time.get_ticks_usec()
	var wall: float=(now-int(pause_sample.since))*.000001
	if wall<3.5: return
	var rate: float=float(pause_sample.frames)/wall
	var phase: String=pause_sample.phase
	measured_pause_rates[phase]=rate
	var held=director.hud.paused_film
	check(is_instance_valid(held) and is_equal_approx(held.clock,pause_sample.at),"The film and camera hold their time throughout "+phase)
	if phase=="pause":
		check(rate<=22.,"The paused chapter presents at most 22 frames per second")
		director.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		pause_sample.phase="simulated-focus-loss"
		pause_sample.since=now
		pause_sample.frames=0
		return
	check(rate<=7.,"Simulated focus loss lowers the chapter to its idle frame budget")
	director.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	director.settings(true)
	director.change_fps(30 if director.profile.fps==60 else 60)
	director.close_settings()
	director.unpause()
	check(director.hud.film.get_instance_id()==pause_sample.id and is_equal_approx(pause_sample.at,director.hud.film.clock) and pause_sample.leases==director.resources.active.size(),"Resume presents the same posed frame after changing the frame cap")
	var original: int=director.profile.quality
	director.pause_game()
	director.settings(true)
	director.change_quality((original+1)%3)
	var painted: bool=preload("res://mithila/catalog.gd").LOCATIONS.has(director.scene_id)
	if painted: check(is_instance_valid(director.hud.paused_film),"Changing Mithila resolution retains the actor pose")
	else: check(not is_instance_valid(director.hud.paused_film),"Changing quality replaces the suspended materials")
	director.change_quality(original)
	director.change_fps(target_cap)
	director.close_settings()
	director.unpause()
	if painted: check(director.hud.film.get_instance_id()==pause_sample.id and is_equal_approx(pause_sample.at,director.hud.film.clock),"A Mithila quality change retains the same take")
	else: check(director.hud.film.get_instance_id()!=pause_sample.id and is_equal_approx(pause_sample.at,director.hud.film.resume_clock),"A rebuilt quality profile keeps the film's time")
	pause_sample.clear()

func finish() -> void:
	if completed: return
	completed=true
	if power_profile:
		check(power_profile.index>=power_profile.CASES.size(),"Sampled the same shot with rendering and acting isolated")
	elif forest_profile:
		check(forest_profile.index>=forest_profile.CASES.size(),"All forest render passes were measured at a fixed camera and scale")
	elif not mithila_only and not roof_only and not study_film and failures.is_empty():
		check(max_grip_error<.008 and hand_samples>0,"Bow stays seated in the animated hand")
		check(trail_contact.get(1,INF)<.055 and trail_contact.get(2,INF)<.055,"Rama touches both hoofprints within 5.5 cm")
	for value in director.prepare_cost_us: prep_ms.append(value*.001)
	var stats:={}
	for key in windows: stats[key]=distribution(windows[key])
	var data:={"label":tag,"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name() if DisplayServer.get_name()!="headless" else null,
		"engine":Engine.get_version_info().string,"seconds":total,"completed_runs":cycles,"passed":failures.is_empty(),"checks":checks,"failures":failures,
		"startup_engine_ms":director.startup_ms,"quality":director.profile.MODES[director.profile.quality],"fps_cap":director.profile.fps,
		"sample_columns":["seconds","state","nodes","resources","3d_scale","draw_calls","visible_primitives"],
		"construction_steps_ms":distribution(prep_ms),"roof_routes":visited_roofs,"peak_flame_sheets":peak_flames,"largest_ledge_hand_gap_m":largest_catch_gap,"palm_plane_error_m":largest_palm_plane,"catch_transition_m":largest_catch_snap,"leading_sole_at_impact_m":largest_landing_gap,"title_nodes":baseline_title_memory,"wait_frames":waiting_frames,"first_minute":distribution(first_minute),"states":stats,"peaks":peaks,
		"motion_markers":markers,"scene_script_load_ms":distribution(director.stage_load_ms),"minimum_fingertip_to_print_m":trail_contact,"hand_samples":hand_samples,"max_grip_gap_m":max_grip_error,"largest_planted_ankle_step_m":max_anchor_slip,"path":path,"samples":metrics}
	data["completed_paths"]=completed_paths
	if mithila_only:
		data["painted_surface_samples"]=painted_frames
		data["bow_contact"]={"grip_samples":ritual_samples,"string_samples":ritual_string_samples,"grip_max_m":ritual_grip_max,"string_max_m":ritual_string_max}
	data["opening_cast_preparation_ms"]=director.opening_prepare_ms
	if not shadow_areas.is_empty():
		shadow_areas.sort()
		data["median_shadow_ground_area_m2"]=shadow_areas[shadow_areas.size()/2]
	data["acted_scene_frames"]=film_sampling
	if not measured_pause_rates.is_empty(): data["measured_pause_fps"]=measured_pause_rates
	if trace_gpu: data["long_intervals"]=long_intervals
	var file:=FileAccess.open("user://"+tag+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"  "))
	file.close()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.ramayanaReport && window.ramayanaReport("+JSON.stringify(data)+")",true)
	print("RAMAYANA_RESULT ",JSON.stringify({"ok":failures.is_empty(),"seconds":total,"cycles":cycles,"issues":failures,"report":ProjectSettings.globalize_path("user://"+tag+".json")}))
	director.quit_game(0 if failures.is_empty() else 1)
