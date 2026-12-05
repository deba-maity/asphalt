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
		"quality":view.quality,"scale":view.scale_factor,"presented":view.frame_ready,"environment_meshes":view.environment_meshes,"solid_walls":view.has_camera_solids}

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
