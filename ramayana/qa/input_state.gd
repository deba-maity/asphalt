extends Node

# Read-only observations for the dedicated headless browser's real keyboard and two-finger test.
var director
var freeze_review:=false
var sent_at:=0.

func snapshot() -> Dictionary:
	var hud=director.hud
	var dims: Vector2=hud.root.size
	var buttons:={}
	for b: Button in hud.screen.find_children("*","Button",true,false):
		if not b.is_visible_in_tree(): continue
		var rect:=b.get_global_rect()
		buttons[b.text]=[rect.get_center().x/dims.x,rect.get_center().y/dims.y]
	var data:={"mode":director.mode,"scene":director.scene_id,"line":director.line_idx,"buttons":buttons,
		"quality":director.profile.quality,"cap":director.profile.fps,"active_cap":director.chapter_clock.requested if director.chapter_clock.synchronized else Engine.max_fps,
		"checkpoint":director.profile.checkpoint,"save_error":director.profile.last_error,"logical":[dims.x,dims.y],"move_finger":director.moving_touch,"action_finger":director.action_touch,"held":director.fresh_press}
	var film=hud.film if is_instance_valid(hud.film) else hud.paused_film
	if is_instance_valid(film) and film.location in director.MITHILA.LOCATIONS and film.view:
		data.film_ready=film.active and film.view.frame_ready and not director.opening_pending
		data.surface=surface_info(film.view)
		if film.location=="road" and film.active:
			data.walk_x=film.road_x
			data.walk_speed=film.road_speed
			data.companion_x=film.actors.lakshmana.position.x
			data.gate=film.reached_gate()
			data.rig=player_info(film.actors.rama)
		if film.location=="wedding" and film.active:
			var bride=film.actors.bride
			var groom=film.actors.groom
			data.hand_distance=(bride.position+bride.socket*bride.scale.y).distance_to(groom.position+groom.socket*groom.scale.y)
	if director.stage:
		var st=director.stage
		data.stage=st.stage_id
		data.hero=[st.hero.position.x,st.hero.position.y,0.] if st.stage_id=="lift" else [st.hero.position.x,st.hero.position.y,st.hero.position.z]
		data.move=[st.touch_move.x,st.touch_move.y]
		if st.stage_id=="lift":
			data.part=st.part
			data.clock=st.clock
			data.braced=st.braced
			data.ready=st.ready_for_press
			data.surface=surface_info(st.view)
			data.rig=player_info(st.hero)
			var grip: Vector2=st.bow.position-st.hero.position
			var string: Vector2=st.bow.in_scene(st.bow.taut_center)-st.hero.position
			data.grip_error=st.hero.hand_far.distance_to(grip)
			data.string_error=st.hero.hand_near.distance_to(string)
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
		"quality":view.quality,"scale":view.scale_factor,"presented":view.frame_ready,"center":pair(view.center),"zoom":view.zoom}

func player_info(hero) -> Dictionary:
	return {"facing":hero.facing,"phase":hero.phase,"near_foot":pair(hero.near_sole),"far_foot":pair(hero.far_sole),
		"near_hand":pair(hero.hand_near),"far_hand":pair(hero.hand_far),"near_elbow":pair(hero.elbow_near),"far_elbow":pair(hero.elbow_far)}

func _process(delta: float) -> void:
	sent_at+=delta
	if sent_at<.062: return
	sent_at=0.
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.ramayanaInputState="+JSON.stringify(snapshot()),true)
