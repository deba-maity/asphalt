extends Control

const FILES=preload("res://mithila/space/assets.gd")
const WORLD=preload("res://mithila/space/world.gd")
const GARDENS=preload("res://mithila/space/promise/district.gd")
const PATHS=preload("res://mithila/space/promise/paths.gd")
const CRAFT=preload("res://mithila/space/promise/board.gd")
const HUD=preload("res://mithila/space/promise/guide.gd")
const ACT=preload("res://mithila/space/promise/blocking.gd")
const NAMES:={"ford":"The river crossing","city":"The procession","court":"The palace gardens","vigil":"The wedding road"}
const NEXT:={"ford":"city","city":"court","court":"janaka","vigil":"wedding"}
const MUS:={"ford":"water","city":"bells","court":"garden","vigil":"lights"}
const REACH:=2.57
var rounds:=preload("res://mithila/space/promise/rounds.gd").new()
var district:=GARDENS.new()
var paths:=PATHS.new()
var view:=WORLD.new()
var acting:=ACT.new()
var guide
var board
var director
var hero
var area: String
var rows: Array=[]
var book: Dictionary={}
var leg:=0
var options: Array=[]
var target: Dictionary={}
var target_point:=Vector2.ZERO
var target_index:=0
var distance:=INF
var chosen: Dictionary={}
var clock:=0.
var ready_to_play:=false
var phase:="load"
var build_step:=0
var preview:=preload("res://mithila/space/promise/rehearsal.gd").new()
var touch:=false
var lines: Array=[]
var line:=0
var line_clock:=0.
var line_time:=0.
var acting_clock:=0.
var after_time:=0.
var message:=""
var toast_clock:=0.
var route:=PackedVector2Array()
var show_map:=false
var arrows:=false
var last_position:=Vector2.INF
var plan_time:=0.
var interact_lock:=.0
var checkpoint_pos:=Vector2.ZERO
var crossing:=0
var last_motion:=0.
var current_checkpoint: Dictionary={}
var return_heading:=PI
var reveal:=preload("res://mithila/space/promise/flow.gd").new()
var guide_time:=0.
var footpath:=PackedVector3Array()
var manual_move:=Vector2.ZERO
var test_move:=false
var solved_here: Dictionary={}
var cadence:=0.
var step_sum:=0.
var nav_axis:=Vector2.ZERO
var last_selection:=-1
var play_focus:=0.
var used_puzzle_hints:=0
var camera_start:=Vector3.ZERO
var last_vel:=Vector3.ZERO
var last_dist:=INF
var release_input:=false

func begin(owner_director,id: String) -> void:
	director=owner_director
	area=id
	touch=director.force_touch or DisplayServer.is_touchscreen_available()
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	book=JSON.parse_string(FileAccess.get_file_as_string("res://voices/procession.json"))
	rows=data.routes[id]
	var layout: Dictionary=data.maps["city" if id=="vigil" else id]
	var saved: Dictionary=director.route_data
	var resuming: bool=saved.get("area","")==area
	leg=clampi(int(saved.get("leg",0)),0,rows.size()-1) if resuming else 0
	crossing=int(saved.get("crossing",0)) if resuming else 0
	chosen=saved.get("choices",{}).duplicate()
	solved_here=saved.get("solved",{}).duplicate() if resuming else {}
	paths.build(id,layout,crossing)
	checkpoint_pos=Vector2(-22,-76) if area=="vigil" else Vector2(0,78)
	if resuming:
		var candidate:=Vector2(float(saved.get("x",checkpoint_pos.x)),float(saved.get("z",checkpoint_pos.y)))
		if candidate.is_finite() and paths.can_stand(candidate): checkpoint_pos=candidate
		return_heading=float(saved.get("heading",PI))
	elif area=="vigil": return_heading=0.
	add_child(view)
	view.make(director,"road")
	view.picture.hide()
	district.attach(view,id,layout)
	guide=HUD.new()
	add_child(guide)
	guide.build(self)
	director.resources.need(FILES.walk_assets(id))
	director.audio.request_music("promise-"+MUS[id])
	if not resuming: checkpoint()

func page_name() -> String: return NAMES[area]
func at() -> Vector2: return Vector2(hero.position.x,hero.position.z) if hero else checkpoint_pos
func place(p: Vector2) -> Vector3: return Vector3(p.x,0,p.y)
func key_down() -> bool: return Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_SPACE)
func is_walking() -> bool: return phase=="roam" and not show_map

func checkpoint() -> void:
	director.route_data={"area":area,"leg":leg,"choices":chosen.duplicate(),"crossing":crossing,
		"x":checkpoint_pos.x,"z":checkpoint_pos.y,"heading":return_heading,"solved":solved_here.duplicate(),"rounds":rounds.state.duplicate(true)}
	director.save_checkpoint()

func prepare() -> void:
	if director.resources.failure("film")!="":
		guide.failure("An area could not load. Pause and retry the checkpoint.")
		return
	var total: int=FILES.COMPANY[area].size()
	guide.progress(.66*director.resources.progress("film")+.34*float(build_step)/(total+3.))
	if not director.resources.ready(): return
	if build_step==0:
		district.prepare(director.resources.active)
	elif build_step<=total:
		district.character(FILES.COMPANY[area][build_step-1],director.resources.active)
	elif build_step==total+1:
		hero=view.actors.rama
		hero.position=place(checkpoint_pos)
		hero.rotation.y=return_heading
		hero.walk_clearance=paths
		hero.show()
		view.yaw=wrapf(return_heading+PI,-PI,PI)
		view.pitch=.19
		view.distance=3.81
		acting.start(self)
		rounds.connect_world(self,director.route_data)
		choose_objective(true)
		district.birds.arrive(district.root,area,paths)
		preview.load_stage(self)
	elif build_step==total+2:
		preview.end(view)
		acting.update(.0,true)
		district.effects(.0,crossing,leg)
		view.frame_orbit(hero.position,.0,true)
		district.terraces.frame(view)
		view.render(.0)
	else:
		view.resume_render()
		acting.portrait.plane.hide()
		view.picture.show()
		phase="roam"
		ready_to_play=true
		guide.reveal()
		message_for("Follow the gold diamond. Open the map to see the routes.",5.)
	build_step+=1

func choose_objective(first:=false) -> void:
	if not rounds.refresh():
		options=rows[leg].get("options",[rows[leg]])
	target_index=-1
	update_target()
	acting.change_cast(first)
	interact_lock=.31
	guide_time=0.

func update_target() -> void:
	distance=INF
	var pick:=-1
	for i in options.size():
		var p:=Vector2(options[i].x,options[i].z)
		var d:=at().distance_to(p)
		if d<distance:
			distance=d
			pick=i
	if pick!=target_index:
		target_index=pick
		target=options[pick]
		target_point=Vector2(target.x,target.z)
		last_position=Vector2.INF
		plan_time=0.
	if plan_time<=0. and last_position.distance_to(at())>.48:
		route=paths.route(at(),target_point)
		plan_time=.41
		last_position=at()

func toggle_map() -> void:
	if phase!="roam": return
	show_map=not show_map
	hero.stop()
	view.hold()
	if not show_map: view.resume_render()
	guide.refresh()

func toggle_path() -> void:
	arrows=not arrows
	guide.refresh()

func message_for(words: String,duration:=3.4) -> void:
	message=words
	toast_clock=duration

func action() -> void:
	if not ready_to_play or director.mode!="travel" or interact_lock>0.: return
	if phase=="reveal":
		reveal.finish(self)
		return
	if phase=="scene":
		next_line()
		return
	if show_map:
		toggle_map()
		return
	if phase!="roam": return
	if rounds.active() and (rounds.mode!="search" or distance<=REACH):
		rounds.interact()
		return
	if distance>REACH:
		arrows=true
		message_for("Follow the gold trail to "+target.title+".")
		return
	hero.stop()
	view.hold()
	view.resume_render()
	if options.size()>1: chosen[area]=target.task
	lines=book.get(target.scene,[])
	if not lines.is_empty() and not solved_here.has(str(leg)+"_"+target.scene):
		phase="scene"
		acting_clock=0.
		line=0
		acting.begin_shot()
		cue()
	else: do_task()

func cue() -> void:
	interact_lock=.165
	line_clock=0.
	var data: Array=lines[line]
	line_time=float(data[3])+.47
	director.audio.speak(data[2])
	for person in view.actors.values(): person.face_acting.cue()
	acting.speaker_changed()
	guide.refresh()

func next_line() -> void:
	if phase!="scene": return
	line+=1
	if line>=lines.size(): end_scene()
	else: cue()

func end_scene() -> void:
	if phase=="reveal":
		reveal.finish(self)
		return
	if phase!="scene": return
	director.audio.finish_line()
	solved_here[str(leg)+"_"+target.scene]=true
	acting.end_shot()
	do_task()

func do_task() -> void:
	var task: String=target.task
	if task!="" and task!="stones":
		open_board(task)
	elif task=="stones":
		crossing|=4
		paths.update(crossing)
		complete_objective()
		message_for("Stay on the pale stones. Look down to follow the bend.",6.)
	else:
		complete_objective()

func open_board(task: String) -> void:
	phase="puzzle"
	interact_lock=.26
	view.touch_axes=Vector2.ZERO
	view.move_finger=-1
	view.orbit_finger=-1
	view.hand_drag=false
	guide.refresh()
	if is_instance_valid(board) and board.code!=task:
		board.queue_free()
		board=null
	if not is_instance_valid(board):
		board=CRAFT.new()
		add_child(board)
		board.make(self,task)
		board.z_index=3
	board.show()
	play_focus=7.

func leave_puzzle() -> void:
	if phase!="puzzle": return
	board.hide()
	phase="roam"
	interact_lock=.24
	guide.refresh()

func finished_puzzle() -> void:
	if phase!="puzzle": return
	used_puzzle_hints+=board.model.hints
	board.queue_free()
	board=null
	if target.task=="rope1":
		crossing|=1
		paths.update(crossing)
	if area=="ford" and target.task=="canal2":
		crossing|=2
		paths.update(crossing)
	var outcome: String=target.task
	complete_objective()
	reveal.after_task(self,outcome)

func complete_objective() -> void:
	var previous: String=target.title
	var note: String=target.task
	if note=="": director.audio.effect("promise-arrival",-18.)
	leg+=1
	if leg>=rows.size():
		phase="out"
		after_time=.0
		guide.refresh()
		return
	phase="roam"
	checkpoint_pos=at()
	choose_objective()
	return_heading=atan2(target_point.x-at().x,target_point.y-at().y)
	checkpoint()
	guide.stamp(previous)
	guide.refresh()

func tone(which: int,db:=-9.) -> void:
	director.audio.effect("promise-note"+str(which),db)

func tick(dt: float) -> void:
	if not ready_to_play:
		prepare()
		return
	if not director.focused: return
	clock+=dt
	plan_time-=dt
	toast_clock-=dt
	interact_lock-=dt
	if show_map: return
	if phase=="puzzle":
		play_focus-=dt
		if board.model.showing or play_focus>0.: director.played_seconds+=dt
		board.tick(dt)
		if phase=="puzzle":
			# A static background is intentional. Do not count board time as
			# the cost of a single 3D frame when the player resumes walking.
			view.last_sample=0
			guide.refresh()
			return
	if phase=="out":
		after_time+=dt
		district.grade.set_shader_parameter("cut",smoothstep(.0,.49,after_time))
		if after_time>.53: director.enter(NEXT[area])
		return
	if phase=="scene":
		line_clock+=dt
		acting_clock+=dt
		director.directed_seconds+=dt
		acting.update(dt)
		acting.frame_scene(dt)
		if line_clock>=line_time: next_line()
	elif phase=="roam":
		acting.portrait.plane.hide()
		guide_time+=dt
		var raw: Vector2=manual_move if test_move else view.movement()
		var running: bool=Input.is_physical_key_pressed(KEY_SHIFT) or (view.move_finger>=0 and raw.length()>.90)
		if Input.get_connected_joypads().size() and Input.is_joy_button_pressed(Input.get_connected_joypads()[0],JOY_BUTTON_LEFT_STICK): running=true
		var velocity: Vector3=view.axes(raw)*(2.89 if running else 1.76)
		if rounds.rooted():velocity=Vector3.ZERO
		if rounds.dancing(): velocity=velocity.limit_length(1.94)
		hero.cautious=area=="ford" and hero.position.x>26. and hero.position.z<40.55 and hero.position.z>23.61
		if hero.cautious: velocity=velocity.limit_length(1.61)
		var before: Vector3=hero.position
		hero.spoken_line=-1
		if rounds.performance.carry:velocity=velocity.limit_length(1.91)
		hero.step_side=""
		if not rounds.performance.update(dt,rounds):
			hero.walk(velocity,dt,PATHS.LIMITS,clock)
		if hero.step_side!="":
			var effect: String="leaf-step" if area=="ford" else "stone-step"
			director.audio.effect(effect,-21. if running else -24.,.96 if hero.step_side=="l" else 1.04)
		if rounds.mode=="offer":
			director.directed_seconds+=dt
		elif hero.travelling or hero.pivot_span>0. or view.hand_drag or view.orbit_finger>=0 or (rounds.rooted() and rounds.approach<10.):
			director.played_seconds+=dt
		step_sum+=hero.position.distance_to(before)
		if footpath.is_empty() or hero.position.distance_squared_to(footpath[-1])>.095:
			footpath.append(hero.position)
			if footpath.size()>52: footpath.remove_at(0)
		update_target()
		rounds.tick(dt)
		acting.update(dt)
		if not rounds.camera(dt): view.frame_orbit(hero.position,dt)
	view.sync_shadow("rama")
	district.crowd.direct(phase=="scene" or rounds.mode in ["offer","mirror","valve"])
	var ignition:=reveal.time+dt if phase=="reveal" and reveal.perform=="street" else -1.
	district.effects(dt,crossing,leg,ignition)
	if phase=="reveal":
		reveal.roll(self,dt)
		district.terraces.frame(view)
	guide.refresh()
	view.render(dt)

func handle(event: InputEvent) -> void:
	if not ready_to_play: return
	if phase=="puzzle":
		if event is InputEventKey or event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventJoypadButton:
			play_focus=10.
		if interact_lock<=0.: board.input(event)
		return
	if event is InputEventKey and event.pressed:
		if event.echo: return
		match event.keycode:
			KEY_M,KEY_TAB: toggle_map()
			KEY_G,KEY_H: toggle_path()
			KEY_V: view.recenter()
			KEY_E,KEY_SPACE,KEY_ENTER: action()
			KEY_F: end_scene()
			_: return
		get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A: action()
			JOY_BUTTON_X: end_scene()
			JOY_BUTTON_BACK: toggle_map()
			JOY_BUTTON_Y: toggle_path()
			JOY_BUTTON_RIGHT_STICK: view.recenter()
			_: return
		get_viewport().set_input_as_handled()
	if not is_walking(): return
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_RIGHT: view.hand_drag=event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			view.zoom_by(-1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.)
	elif event is InputEventMouseMotion and view.hand_drag and event.device!=InputEvent.DEVICE_ID_EMULATION:
		view.look(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if guide.hits_button(event.position) or event.position.y<108: return
			if event.position.x>size.x*.50:
				if event.double_tap: view.recenter()
				elif view.orbit_finger<0: view.orbit_finger=event.index
			elif view.move_finger<0:
				view.move_finger=event.index
				view.touch_origin=event.position
		else:
			if view.move_finger==event.index:
				view.move_finger=-1
				view.touch_axes=Vector2.ZERO
			if view.orbit_finger==event.index: view.orbit_finger=-1
	elif event is InputEventScreenDrag:
		if event.index==view.move_finger: view.touch_axes=((event.position-view.touch_origin)/85.).limit_length(1.)
		elif event.index==view.orbit_finger: view.look(event.relative)

func suspend() -> void:
	if rounds.shout: rounds.shout.stream_paused=true
	view.hold()
	if hero: hero.stop()
	hide()

func resume() -> void:
	if rounds.shout: rounds.shout.stream_paused=false
	show()
	move_to_front()
	view.resume_render()
	interact_lock=.24

func release() -> void:
	view.hold()
	director.audio.finish_line()
