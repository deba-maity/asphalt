extends Node

# Read-only observations for the dedicated headless browser's real keyboard and two-finger test.
var director
var freeze_review:=false
var sent_at:=0.

func snapshot() -> Dictionary:
	var hud=director.hud
	var dims: Vector2=hud.root.size
	var buttons:={}
	for b: Button in hud.root.find_children("*","Button",true,false):
		if not b.is_visible_in_tree(): continue
		var rect:=b.get_global_rect()
		buttons[b.text]=[rect.get_center().x/dims.x,rect.get_center().y/dims.y]
	var data:={"mode":director.mode,"scene":director.scene_id,"line":director.line_idx,"buttons":buttons,
		"play":director.played_seconds,"film":director.directed_seconds,
		"quality":director.profile.quality,"cap":director.profile.fps,"active_cap":director.chapter_clock.requested if director.chapter_clock.synchronized else Engine.max_fps,
		"checkpoint":director.profile.checkpoint,"save_error":director.profile.last_error,"logical":[dims.x,dims.y],"move_finger":director.moving_touch,"action_finger":director.action_touch,"held":director.fresh_press}
	var film=hud.film if is_instance_valid(hud.film) else hud.paused_film
	if is_instance_valid(film) and film.location in director.MITHILA.LOCATIONS and film.view:
		data.film_ready=film.active and film.view.frame_ready and not director.opening_pending
		data.surface=surface_info(film.view)
		data.stats=[Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
		if film.active:
			data.camera=camera_info(film.view)
		if film.location=="road" and film.active:
			var hero=film.actors.rama
			data.hero=xyz(hero.position)
			data.walk_speed=hero.velocity.length()
			data.companion=xyz(film.actors.lakshmana.position)
			data.gate=film.reached_gate()
			data.rig=player_info(hero)
		if film.location=="wedding" and film.active:
			data.hand_distance=film.actors.sita.palm(false).distance_to(film.actors.rama.palm(false))
	if director.walk:
		var w=director.walk
		data.ready=w.ready_to_play
		data.part=w.phase
		if w.ready_to_play:
			data.hero=xyz(w.hero.position)
			data.company={}
			for id: String in w.view.actors:
				var role=w.view.actors[id]
				if role.visible:data.company[id]=xyz(role.position)
			data.leg=w.leg
			data.field=w.rounds.mode
			data.site=w.rounds.stop
			data.aim=w.rounds.aligned() if w.rounds.rooted() else false
			data.bearing=w.rounds.mirror_error() if w.rounds.mode=="mirror" else .0
			data.to_go=w.distance
			data.target=[w.target_point.x,w.target_point.y]
			data.line=w.line
			data.camera=camera_info(w.view)
			data.surface=surface_info(w.view)
			data.rig=player_info(w.hero)
			data.map=w.show_map
			data.time=w.acting_clock
			data.film=director.directed_seconds
			data.play=director.played_seconds
			data.title=w.target.title
			data.to_act=w.interact_lock
			data.route=[]
			for p in w.route: data.route.append(pair(p))
			if w.options.size()>1 and "--east" in OS.get_cmdline_user_args():
				var choice: Dictionary=w.options[1]
				var target:=Vector2(choice.x,choice.z)
				data.alt={"title":choice.title,"target":pair(target),"to_go":w.at().distance_to(target),"route":[]}
				for p in w.paths.route(w.at(),target): data.alt.route.append(pair(p))
			if w.phase=="puzzle":
				data.task=w.target.task
				data.solved=w.board.model.solved
				data.waiting=w.board.model.showing
				data.hint=w.board.model.step_hint()
				data.anchors=[]
				for p in w.board.anchors: data.anchors.append(pair(p/dims))
			data.stats=[Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
	if director.stage:
		var st=director.stage
		data.stage=st.stage_id
		data.hero=xyz(st.hero.position)
		data.move=[st.touch_move.x,st.touch_move.y]
		if st.stage_id=="lift":
			data.part=st.part
			data.clock=st.clock
			data.braced=st.braced
			data.walk_speed=st.hero.velocity.length()
			data.ready=st.ready_for_press
			data.surface=surface_info(st.view)
			data.rig=player_info(st.hero)
			data.camera=camera_info(st.view)
			data.grip_error=st.grip_error()
			data.string_error=st.string_error()
		elif st.stage_id=="hunt":
			data.phase=st.mode;data.mark=st.mark;data.listen=st.ears
			data.goal=[st.SIGNS[st.mark].x,st.SIGNS[st.mark].z]
			data.offset=[st.aim_offset.x,st.aim_offset.y]
			data.sight=st.has_line;data.clear=st.clear_view;data.draw=st.shot_time
			data.misses=st.misses;data.cycle=st.cycle;data.yaw=st.yaw
			data.valid=st.valid_release;data.aim_finger=director.aiming_touch
		elif st.stage_id=="roof":
			data.phase=st.mode;data.roof=st.current_roof
			data.lip=st.distance_to_lip();data.gather=st.gather_time;data.batched=st.batched
	return data

func pair(point: Vector2) -> Array:
	return [point.x,point.y]

func surface_info(view) -> Dictionary:
	return {"pixels":pair(Vector2(view.target_pixels)),"extent":pair(view.picture.size),
		"timing":sample_times(view),"quality":view.quality,"scale":view.scale_factor,"presented":view.frame_ready,"environment_meshes":view.environment_meshes,"solid_walls":view.has_camera_solids}

func sample_times(view) -> Array:
	# Consecutive render start times. The JS observer consumes just the new
	# samples at each snapshot, including both frames of a 30 Hz display step.
	var span: int=view.intervals.size()
	var readings: Array=[view.last_sample,view.timing_cursor,span]
	var count:=mini(view.interval_count,10)
	for i in range(count,0,-1):
		readings.append(snappedf(view.intervals[posmod(view.timing_cursor-i,span)],.01))
	return readings

func xyz(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func camera_info(view) -> Dictionary:
	return {"eye":xyz(view.camera.position),"focus":xyz(view.focus_point),"yaw":view.yaw,"pitch":view.pitch,"manual":view.manual_camera,"distance":view.distance}

func player_info(hero) -> Dictionary:
	return {"yaw":hero.rotation.y,"clip":hero.motion,"phase":hero.gait_phase,"left_sole":xyz(hero.sole(true)),"right_sole":xyz(hero.sole(false)),"left_hand":xyz(hero.palm(true,true)),"right_hand":xyz(hero.palm(false))}

func _process(delta: float) -> void:
	if director.mode=="quit": return
	sent_at+=delta
	if sent_at<.062: return
	sent_at=0.
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.ramayanaInputState="+JSON.stringify(snapshot()),true)
		if "--inspect-promise" in OS.get_cmdline_user_args():
			var cmd=JavaScriptBridge.eval("(()=>{let v=window.mithilaInspection; window.mithilaInspection=null; return v ? JSON.stringify(v) : '';})()",true)
			if cmd is String and cmd.length()>0: inspect_shot(JSON.parse_string(cmd))

# Only the explicit windowless QA fixture starts a scene at a specified mark.
# Ordinary Web inputs never enter here. Playthrough tests omit --inspect-promise.
func inspect_shot(query: Dictionary) -> void:
	var id: String=query.get("area","")
	if id=="line":
		if director.mode=="story" and not director.opening_pending:
			director.line_idx=clampi(int(query.get("leg",0)),0,director.STORY.SCENES[director.scene_id][4].size()-1)
			director.elapsed=0.
			director.update_line()
			if director.hud.film:director.hud.film.clock=0.
		return
	if id in director.MITHILA.LOCATIONS:
		director.start_at(id,false,0)
		return
	if id not in director.TERRITORY.QUARTERS: return
	var maps: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	var n:=clampi(int(query.get("leg",0)),0,maps.routes[id].size()-1)
	var row: Dictionary=maps.routes[id][n]
	var rounds: Dictionary={str(n):int(query.get("round",1000))}
	var targets: Array=row.get("options",[row])
	var spot: Dictionary=targets[mini(targets.size()-1,int(query.get("option",0)))]
	var heading:=float(query.get("yaw",PI))
	var distance:=float(query.get("distance",1.95))
	var x: float=spot.x-sin(heading)*distance
	var z: float=spot.z-cos(heading)*distance
	if director.mode=="travel" and director.scene_id==id and director.walk.ready_to_play:
		var w=director.walk
		if w.board:
			w.board.queue_free()
			w.board=null
		director.audio.finish_line()
		w.acting.before.clear()
		w.hero.position=Vector3(x,0,z)
		w.hero.rotation.y=heading
		w.hero.stop()
		w.footpath.clear()
		w.view.yaw=wrapf(heading+PI,-PI,PI)
		w.view.pitch=float(query.get("pitch",.19))
		w.view.manual_camera=false
		w.view.has_shown=false
		w.solved_here={}
		w.leg=n
		w.rounds.state=rounds
		w.crossing=7
		w.paths.update(7)
		w.phase="roam"
		w.show_map=false
		w.view.resume_render()
		w.choose_objective(true)
		if w.rounds.active():
			var point: Vector2=w.rounds.origin
			var staging:=point-Vector2(sin(heading),cos(heading))*distance
			w.hero.position=w.acting.safe_mark(w.place(staging))
			w.hero.rotation.y=atan2(point.x-w.hero.position.x,point.y-w.hero.position.z)
			w.view.yaw=wrapf(w.hero.rotation.y+PI,-PI,PI)
			w.target_index=-1
			w.update_target()
			w.acting.change_cast(true)
		w.toast_clock=0.
		w.guide.done=""
		w.guide.refresh()
		return
	director.route_data={"area":id,"leg":n,"x":x,"z":z,"crossing":7,"heading":heading,"rounds":rounds}
	director.start_at(id,false,0)
