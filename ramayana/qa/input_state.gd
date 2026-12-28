extends Node

# Read-only observations for the dedicated headless browser's real keyboard and two-finger test.
var director
var freeze_review:=false
var sent_at:=0.
var post_draw_serial:=-1
var post_draw_us:=0

func _ready() -> void:
	if OS.has_feature("web"):
		RenderingServer.frame_post_draw.connect(observe_draw)

func observe_draw() -> void:
	if post_draw_serial==director.transition_serial:return
	if director.mode=="travel":
		if not is_instance_valid(director.walk) or not director.walk.ready_to_play:return
		if not director.walk.view.frame_ready:return
	elif director.mode=="story":
		if director.scene_id not in director.MITHILA.LOCATIONS or director.opening_pending or not is_instance_valid(director.hud.film):return
		if not director.hud.film.active or not director.hud.film.view or not director.hud.film.view.frame_ready:return
	else:return
	post_draw_serial=director.transition_serial
	post_draw_us=Time.get_ticks_usec()

func snapshot() -> Dictionary:
	var hud=director.hud
	var dims: Vector2=hud.root.size
	var buttons:={}
	var button_sizes:={}
	for b: Button in hud.root.find_children("*","Button",true,false):
		if not b.is_visible_in_tree(): continue
		var rect:=b.get_global_rect()
		button_sizes[b.text]=[rect.size.x/dims.x,rect.size.y/dims.y]
		buttons[b.text]=[rect.get_center().x/dims.x,rect.get_center().y/dims.y]
	var data:={"mode":director.mode,"scene":director.scene_id,"line":director.line_idx,"buttons":buttons,"button_sizes":button_sizes,
		"play":director.played_seconds,"film":director.directed_seconds,
		"quality":director.profile.quality,"cap":director.profile.fps,"active_cap":director.chapter_clock.requested if director.chapter_clock.synchronized else Engine.max_fps,
		"checkpoint":director.profile.checkpoint,"save_error":director.profile.last_error,"logical":[dims.x,dims.y],"move_finger":director.moving_touch,"action_finger":director.action_touch,"held":director.fresh_press}
	# The player's clock is evidence of playback. Device and speaker latency
	# remain outside the engine and cannot be measured by this observer.
	var speech:AudioStreamPlayer=director.audio.speech
	var playing:=is_instance_valid(speech) and speech.playing and not speech.stream_paused
	data.difficulty=director.profile.difficulty
	data.speech_language=director.audio.language
	data.presentation={"bank":director.audio.active_take.get("bank","en"),"serial":director.transition_serial,"now_us":Time.get_ticks_usec(),
		"first_draw_us":post_draw_us if post_draw_serial==director.transition_serial else 0,
		"voice":director.audio.current_line,"playing":playing,"seconds":speech.get_playback_position() if playing else .0,
		"pose_seconds":director.audio.dialogue_seconds(.0)}
	data.render_sample={"frames":Engine.get_frames_drawn(),
		"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
	data.resources=[Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC)]
	var film=hud.film if is_instance_valid(hud.film) else hud.paused_film
	if is_instance_valid(film) and film.location in director.MITHILA.LOCATIONS and film.view:
		data.film_ready=film.active and film.view.frame_ready and not director.opening_pending
		if director.opening_pending and is_instance_valid(hud.opening_panel) and hud.opening_panel.is_visible_in_tree():
			data.opening_load={"stage":hud.opening_label.text,"progress":hud.opening_fill.anchor_right}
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
		if not w.ready_to_play:
			data.preparation=[director.resources.active.size(),director.resources.requested.size(),w.build_step]
		if w.ready_to_play:
			data.hero=xyz(w.hero.position)
			data.company={}
			for id: String in w.view.actors:
				var role=w.view.actors[id]
				if role.visible:data.company[id]=xyz(role.position)
			data.leg=w.leg
			data.field=w.target.task
			data.site=w.step_id()
			data.to_go=w.distance
			data.target=[w.target_point.x,w.target_point.y]
			data.line=w.line
			data.camera=camera_info(w.view)
			data.surface=surface_info(w.view)
			data.rig=player_info(w.hero)
			data.station=w.nearby_range()
			data.rolling=w.hero.rolling
			data.roll_age=w.hero.roll_age
			data.walk_speed=w.hero.velocity.length()
			if w.current:data.water_gain=w.current.volume_linear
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
			if w.area=="vigil":
				if w.welcome.active:
					var cups=w.welcome
					data.welcome={"first":cups.first,"serving":cups.selected,"cup":cups.cup,"flow":cups.flow,"water":cups.amount,"pours":Array(cups.pours)}
					if cups.selected>=0:
						data.welcome.next=cups.unfilled()
						data.welcome.complete=cups.complete()
				var lamp=w.lights
				data.lighter={"time":lamp.age,"guard":lamp.guarded,"lit":lamp.lit,"count":lamp.row,
					"palm":lamp.gap,"contact":lamp.contact if lamp.lit and is_finite(lamp.contact) else -1.,
					"street":w.chosen.get("vigil",""),"rows":Array(w.district.lanterns.lit)}
			if w.area=="court" and w.stitch.setup:
				data.panel=w.stitch.track
				data.needle_gap=w.stitch.grip_gap
				data.edge_gap=w.stitch.hold_gap
				data.stitched=w.stitch.secured
				data.parted=w.stitch.fold
				data.blossoms=w.stitch.set_piece.floating
			if w.area=="ford":
				data.crossed=w.reveal.passage.passed
				data.water=w.reveal.passage.stream.position.y
				data.flushed=w.reveal.passage.washed
			if w.area in director.FOREST_ROUTES:
				data.lead=w.view.lead
				data.drawing=w.drawing
				data.pull=w.archery.pull
				data.focus=pair(w.project(w.focus_at())/w.size)
				if w.area=="tataka":
					if w.shower.active:
						var rain=w.shower
						data.storm={"row":rain.stage,"wave":rain.wave,"air":rain.relay==rain.AIR,"age":rain.age,"kind":rain.kind,"ready":w.can_draw()}
					var tie=w.first_string
					data.repair={"active":tie.active,"gap":tie.thread_gap,"shaft":tie.catch_gap,"age":tie.age}
				if w.area=="homeward":
					if w.phase=="shelter":
						data.squall={"mode":w.cover.mode,"wind":w.cover.signed,"position":w.cover.order,"gust":w.cover.progress,"course":w.cover.route}
					data.time=w.age
					data.grip=w.give_gap
					data.calm=w.wind.strength
					data.heard=w.heard
					data.clearance=w.shot_safe
					data.bow_aside=w.laid_down
					data.firm=w.firm
					data.pull=w.pull
					data.lane=w.selected
				if w.area=="ahalya":
					data.greeting=w.greeted
					data.bowl=w.offering.error
					data.touch_gap=w.touch_gap
					data.stayed=w.stayed
					data.time=w.age
				if w.area=="siddhashrama":
					if w.phase=="perimeter":
						var ring=w.perimeter
						var target_open:bool=ring.pick!=null and not ring.pick.tag and ring.open(ring.pick)
						data.approach={"live":ring.live,"line":ring.completed[w.leg-2],"open":target_open,"draw":w.can_draw(),"held":w.clock-w.draw_start if w.drawing else -1.,"stopped":ring.stopped}
					if w.phase=="ward":
						var cord=w.line_watch
						data.ward={"started":cord.started,"strength":cord.strength,"chosen":cord.chosen,"fading":cord.fading,"current":cord.current,"stage":cord.stage}
					data.pass_time=w.shot.time
					data.pass_length=w.shot.span
					data.wave=w.wave
					data.lane=w.lane
					data.wind=w.wind
					data.incoming=w.shot.side
					data.results=w.counters
					data.time=w.age
			if director.travel_book(w.area):
				sample_travel(w,data)
			if w.phase=="range":
				data.targets=[]
				for i in w.archery.marks.size():
					if not w.archery.hit[i]: data.targets.append(pair(w.archery.projected(i)))
				data.fire=w.archery.release_time<0. and not w.archery.pending
				data.score=w.archery.score
				data.hits=w.archery.hits
				data.pull=w.archery.pull
				data.shots=w.archery.shots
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
	if id in director.FOREST_ROUTES:
		director.route_data={"area":id,"leg":int(query.get("leg",0)),"x":float(query.get("x",.0)),
			"z":float(query.get("z",66.)),"start":int(query.get("side",-1)),"wind":int(query.get("wind",1)),
			"upper":bool(query.get("terrace",false))}
		director.start_at(id,false,0)
		return
	if director.travel_book(id):
		inspect_travel(query,id)
		return
	if id not in director.TERRITORY.QUARTERS: return
	var maps: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	preload("res://mithila/space/promise/gate_road.gd").open(id,maps.maps["city" if id=="vigil" else id],maps.routes[id],{})
	if id=="vigil" and query.has("lamps"):
		var street:=clampi(int(query.get("lamps")),0,1)
		director.route_data={"area":id,"leg":2,"x":2.08-float(street)*22.,"z":-31.4,"heading":.0}
		director.start_at(id,false,0)
		return
	var n:=clampi(int(query.get("leg",0)),0,maps.routes[id].size()-1)
	var row: Dictionary=maps.routes[id][n]
	var targets: Array=row.get("options",[row])
	var spot: Dictionary=targets[mini(targets.size()-1,int(query.get("option",0)))]
	var heading:=float(query.get("yaw",PI))
	var distance:=float(query.get("distance",1.95))
	var x: float=spot.x-sin(heading)*distance
	var z: float=spot.z-cos(heading)*distance
	if id!="vigil" and director.mode=="travel" and director.scene_id==id and director.walk.ready_to_play:
		var w=director.walk
		if w.phase=="range": w.archery.end()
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
		w.crossing=5 if id=="ford" and n<=2 else 7
		w.paths.update(w.crossing)
		w.phase="roam"
		w.show_map=false
		w.view.resume_render()
		w.choose_objective(true)
		w.toast_clock=0.
		w.guide.done=""
		w.guide.refresh()
		return
	director.route_data={"area":id,"leg":row.step,"x":x,"z":z,"crossing":(5 if id=="ford" and n<=2 else 7),"heading":heading}
	director.start_at(id,false,0)

func sample_travel(w,data:Dictionary) -> void:
	var in_forest:bool=w.area in director.DANDAKA.AREAS
	var record:Dictionary=director.profile.dandaka if in_forest else director.profile.ayodhya
	if w.area in director.BEYOND.AREAS:record=director.profile.books.get(w.chapter.key,{})
	data.lead=w.view.lead
	data.saving=director.campaign_save
	data.visits=record.get("solved",{}).get("visits",{}).size()
	data.nearby_calls=w.foley.animal_calls
	data.scene_key=w.passage
	data.saved=record.duplicate()
	# The browser probe polls several times per second. Send history counts
	# and the open page, instead of serializing the growing text list.
	data.saved.erase("solved")
	data.history=w.solved_here.get("history",[]).size()
	if director.mode=="pause":
		var panel=director.hud.safe.get_node_or_null("Chronicle")
		if panel:
			var page:Dictionary=panel.pages[panel.cursor]
			data.journal={"index":panel.cursor,"size":panel.pages.size(),"key":page.scene,"count":page.lines.size(),"voice":panel.voice.playing,"line":panel.playing}
	data.decisions=w.chosen
	data.line_time=w.line_clock
	data.play_time=w.clock
	if w.exchange.speaking:data.exchange=[w.exchange.key,w.exchange.slot,w.exchange.time]
	data.names=w.options.map(func(row):return row.title)
	if w.options.size()>1:
		var point:Dictionary=w.options[1 if "--east" in OS.get_cmdline_user_args() else 0]
		var loc:=Vector2(point.x,point.z)
		data.option={"title":point.title,"target":pair(loc),"to_go":w.at().distance_to(loc),"route":[]}
		for p in w.paths.route(w.at(),loc):data.option.route.append(pair(p))
	if w.phase!="activity":return
	if in_forest:
		w.sample_activity(data)
		return
	if w.has_method("sample_activity"):w.sample_activity(data)
	var a=w.tasks
	data.task=a.mode
	data.preparing=a.preparing
	if a.mode=="view":
		var l=a.lookout
		data.seek=pair(l.error)
		data.focus=l.confirmation
		data.discovered=l.located
		data.sight=l.index
	elif a.mode in a.RIDES and not a.preparing:
		var r=a.ride
		data.vessel={"at":pair(r.pilot),"speed":r.speed,"rudder":r.rudder,"course":r.course(),
			"heading":r.heading,"next":pair(r.path[r.index]),"index":r.index,"current":pair(r.current),
			"warnings":r.warnings,"idle":r.inactivity,"time":r.elapsed}
	elif a.mode=="hunt":
		var hunt=a.hunt
		var p:Vector2=w.view.camera.unproject_position(hunt.stag.centre())/Vector2(w.view.viewport.size)
		data.hunt={"stage":hunt.state,"distance":hunt.distance,"ready":hunt.ready,"alarm":hunt.wood.alarm,"edge":hunt.range_min.y,
			"pos":pair(p),"held":hunt.holding,"draw":hunt.pull,"shots":hunt.shots,"pending":hunt.pending,
			"flight":hunt.flight!=null,"miss":hunt.after_miss}
	elif a.mode=="gather":
		var figs=a.figs
		var available=[]
		for j in figs.wood.fruit.size():
			if j not in figs.picked:available.append([j,pair(figs.position(j)/w.size)])
		data.gather={"items":available,"picked":figs.picked,"green":figs.until>.0,"hand":figs.selection,"t":figs.started}
	elif a.mode=="herd":
		var h=w.props.herd
		data.herd={"stand":pair(h.stand),"centre":pair(h.centre),"progress":h.distance,"total":h.total,"speed":h.speed}
	elif a.mode in a.ESCORTS:
		var e=a.escort
		var p:Vector2=e.path[-1] if e.mode=="quiet" else e.path[e.index]
		data.escort={"goal":pair(p),"path":[],"behind":e.behind,"wait":e.wait_for_others,"index":e.index,"end":float(e.arriving)}
		for v in e.route:data.escort.path.append(pair(v))
	else:data.insert=a.work.elapsed

func inspect_travel(query:Dictionary,id:String) -> void:
	var book=director.travel_book(id)
	if not FileAccess.file_exists(book.WAYS):return
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(book.WAYS))
	var legs:Array=data.areas[id].legs
	var leg:Dictionary=legs[clampi(int(query.get("leg",0)),0,legs.size()-1)]
	var options:Array=leg.get("options",[leg])
	var spot:Dictionary=options[clampi(int(query.get("option",0)),0,options.size()-1)]
	var angle:=float(query.get("yaw",PI))
	var dist:=float(query.get("distance",1.95))
	var at_x:float=44. if spot.get("branch",false) and query.get("choices",{}).get("road","")=="flowers" else spot.x
	var x:float=query.get("x",at_x-sin(angle)*dist)
	var z:float=query.get("z",spot.z-cos(angle)*dist)
	director.route_data={"area":id,"leg":leg.step,"x":x,"z":z,"heading":angle,"choices":query.get("choices",{"road":"quay"})}
	director.start_at(id,false,0)
