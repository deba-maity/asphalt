extends "res://mithila/space/promise/walk.gd"

const FIELD=preload("res://mithila/space/promise/tataka_field.gd")
const OVERLAY=preload("res://mithila/space/promise/tataka_guide.gd")
const FINISH=preload("res://mithila/space/promise/fieldwork.gd")
const BOW=preload("res://scripts/bow.gd")
const COMPANY:=["rama","lakshmana","vishvamitra","tataka"]
const CHAPTER:=["The forest path","The broken ridge","A brother’s flank","Through the dust","The last charge","The birds return","The road to Mithila"]
var field:=FIELD.new()
var battle:=preload("res://mithila/space/promise/tataka_battle.gd").new()
var clearing:=preload("res://mithila/space/promise/tataka_stage.gd").new()
var recall:=preload("res://mithila/space/promise/tataka_recall.gd").new()
var flight:=preload("res://mithila/space/promise/tataka_flight.gd").new()
var foe
var brother
var sage
var brother_bow
var speaker:=""
var caption:=""
var text_time:=.0
var hurt_at:=-2.
var loading:=""
var drawing:=false
var draw_start:=.0
var draw_finger:=-1
var aim:=Vector2.INF
var buffered:=false
var skipped:=false
var last_moved:=-2.

func begin(owner_director,id:String) -> void:
	director=owner_director
	area=id
	paths=field
	touch=director.force_touch or DisplayServer.is_touchscreen_available()
	var saved:Dictionary=director.route_data
	leg=clampi(int(saved.get("leg",0)),0,6) if saved.get("area","")==id else 0
	if leg>0:
		checkpoint_pos=Vector2(float(saved.get("x",.0)),float(saved.get("z",66.)))
		field.remaining=clampi(int(saved.get("trunks",2)),0,2)
		battle.first_side=1 if int(saved.get("side",1))>0 else -1
	else:checkpoint_pos=Vector2(.0,78.)
	field.sapling=leg==0
	var layout:=field.clearing()
	if not checkpoint_pos.is_finite() or not field.can_stand(checkpoint_pos):
		checkpoint_pos=Vector2(.0,66.)
	add_child(view)
	view.make(director,"road")
	view.clear_party=true
	view.picture.hide()
	district.attach(view,id,layout)
	district.crowd.paths=paths
	district.crowd.party=view.actors
	guide=OVERLAY.new()
	add_child(guide)
	guide.build(self)
	var required:=FILES.walk_assets("ford")
	for path in FILES.files("malini","malini"):
		if not required.has(path):required.append(path)
	required.append(FILES.silhouette_path(FILES.files("malini","malini")[0]))
	director.resources.need(required)
	director.audio.request_music("promise-breeze" if leg in [0,5,6] else "gold-between-trees")
	checkpoint()

func chapter_heading() -> String:return "I     /     BEFORE MITHILA"
func page_name() -> String:return "Tataka’s forest"
func step_id() -> int:return leg

func checkpoint() -> void:
	current_checkpoint={"area":area,"leg":leg,"x":checkpoint_pos.x,"z":checkpoint_pos.y,
		"side":battle.first_side,"trunks":field.remaining}
	director.route_data=current_checkpoint.duplicate(true)
	director.save_checkpoint()

func prepare() -> void:
	loading=director.resources.failure("film")
	if loading!="":
		guide.failure("Could not load the forest. Retry or continue to the road.")
		return
	guide.progress(.67*director.resources.progress("film")+.33*build_step/10.)
	if not director.resources.ready():return
	var cache:Dictionary=director.resources.active
	if build_step==0:district.prepare(cache)
	elif build_step<=COMPANY.size():
		var id:String=COMPANY[build_step-1]
		district.character(id,cache,"malini" if id=="tataka" else id)
	elif build_step==5:
		hero=view.actors.rama
		hero.controlled=true
		hero.walk_clearance=field
		brother=view.actors.lakshmana
		sage=view.actors.vishvamitra
		foe=view.actors.tataka
		hero.show()
		archery.w=self
		archery.hero=hero
		archery.shaft_ink=FINISH.paint(view.pigments.sunset)
		archery.bow=weapon(hero)
		brother_bow=weapon(brother)
		hero.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
		clearing.build(self)
		flight.build(self)
		recall.build(self)
		battle.build(self)
		district.birds.arrive(district.root,"ford",field,true)
		# Keep the flock outside the walking alarm radius until the twang.
		for bird in district.birds.flock:
			if bird.home.z>61.:bird.home.z-=4.21
		restart_phase()
	elif build_step==6:
		move_hero(.0,Vector2.ZERO)
		clearing.actors(.0)
		view.frame_orbit(hero.position,.0,true)
		frame(.0)
	elif build_step==7:
		view.picture.show()
		view.render(.0)
	elif OS.has_feature("web") and build_step<10:view.render(.0)
	else:
		view.resume_render()
		ready_to_play=true
		guide.reveal()
	build_step+=1

func weapon(person):
	var bow=BOW.new()
	person.rig.add_child(bow)
	FINISH.dress_bow(bow,archery.shaft_ink)
	return bow

func carry(person,bow,dt:float) -> void:
	var palm:Vector3=person.rig.to_local(person.palm(true))
	var tilt:=Basis(Vector3.RIGHT,-.81)*Basis(Vector3.UP,.14)
	bow.carried_step(palm,dt)
	bow.pose(palm,palm,tilt,.0,.0,palm,-1.,Vector3.BACK)

func restart_phase() -> void:
	cancel_draw()
	view.hold()
	view.resume_render()
	steer_to.clear()
	toast_clock=.0
	text_time=.0
	interact_lock=.16
	field.sapling=leg==0
	field.remaining=current_checkpoint.trunks
	field.edge=80. if leg in [0,5,6] else maxf(checkpoint_pos.y+.72,70.22)
	hero.stop()
	hero.roll_until=.0
	hero.position=place(checkpoint_pos)
	hero.rotation.y=PI
	archery.yaw=PI
	clearing.place_party()
	battle.reset()
	view.recenter()
	update_goal()

func advance() -> void:
	leg+=1
	cancel_draw()
	toast_clock=.0
	text_time=.0
	interact_lock=.14
	# A checkpoint must never restore a moving body or a stone in flight.
	# A retry rebuilds only this exchange, in the already loaded clearing.
	checkpoint_pos=at()
	if not field.clear_floor(checkpoint_pos):checkpoint_pos=Vector2(.0,66.)
	field.edge=80. if leg==5 else maxf(checkpoint_pos.y+.72,70.22)
	checkpoint()
	battle.reset()
	if leg==5:
		sage.position=Vector3(1.84,.0,58.11)
		brother.position=Vector3(-5.23,.0,54.79)
	elif leg==6:
		director.audio.request_music("promise-breeze")
	update_goal()

func finish() -> void:
	if director.mode!="travel" or skipped:return
	skipped=true
	cancel_draw()
	director.route_data={}
	director.enter("road")

func update_goal() -> void:
	var point:=Vector2(.0,65.)
	if leg==0:point=Vector2(-2.17 if at().x<0. else 2.17,67.78)
	elif leg>=5:point=Vector2(sage.position.x,sage.position.z)
	elif phase=="escort":point=Vector2(-1.29,61.65)
	else:point=Vector2(foe.position.x,foe.position.z)
	target_point=point
	distance=at().distance_to(point)
	target={"title":CHAPTER[leg],"task":phase,"x":point.x,"z":point.y}

func say(who:String,words:String,seconds:float) -> void:
	speaker=who
	caption=words
	text_time=seconds

func toast(words:String,seconds:float) -> void:
	message_for(words,seconds)

func fx(id:String,db:float=-9.,pitch:float=1.) -> void:
	director.audio.effect(id,db,pitch)

func hurt() -> bool:return clock-hurt_at<.52

func is_walking() -> bool:
	return ready_to_play and phase not in ["down","fall","counter","grant","invoke","outbound","inbound","return"]

func direction() -> Vector2:
	return manual_move if test_move else view.movement()

func roll() -> void:
	if not is_walking() or hero.rolling:return
	var vector:=view.axes(direction())
	var side:=1. if hero.position.x<.0 else -1.
	if vector.length()<.15:vector=Vector3.RIGHT*side
	cancel_draw()
	for option in [vector,Vector3.RIGHT*side,Vector3.LEFT*side,Vector3.FORWARD,Vector3.BACK]:
		if hero.start_roll(option,FIELD.BORDER,clock):
			last_moved=clock
			steer_to.clear()
			fx("promise-tumble",-11.)
			break

func move_hero(dt:float,raw:Vector2) -> void:
	var running:=view.sprinting(raw)
	var velocity:Vector3=view.axes(raw)*(hero.SPRINT if running else (1.79 if leg in [0,5,6] else 3.34))
	if drawing or phase in ["down","counter","fall","grant","invoke","outbound","inbound","return"]:velocity=Vector3.ZERO
	if raw.length()>.05:steer_to.clear()
	elif not steer_to.is_empty() and phase in ["approach","escort","lesson"]:velocity=destination_velocity(dt)
	var start:Vector3=hero.position
	if velocity.length()>.1 or hero.rolling:last_moved=clock
	var bow_at_rest:bool=phase in ["down","counter","approach","lesson","grant","fall","return"]
	if bow_at_rest or hero.rolling or clock-last_moved<.22:
		hero.step_side=""
		hero.walk(velocity,dt,FIELD.BORDER,clock)
		if hero.step_side!="":
			district.footfalls.land(hero,true,area)
			fx("leaf-step",-21. if running else -24.,.96 if hero.step_side=="l" else 1.04)
		step_sum+=hero.position.distance_to(start)
	elif hero.travelling:hero.stop()

func frame(dt:float) -> void:
	view.frame_orbit(hero.position,dt)
	carry(brother,brother_bow,dt)
	var use_bow:bool=not hero.rolling and phase not in ["approach","counter","down","fall","lesson","grant","return"] and (drawing or clock-last_moved>=.22)
	archery.bow.visible=not hero.rolling
	if use_bow:bow_pose(dt)
	else:carry(hero,archery.bow,dt)
	view.sync_shadow("rama")
	district.effects(dt,0,leg)
	view.render(dt)
	guide.refresh()

func tick(dt:float) -> void:
	if not ready_to_play:
		prepare()
		return
	if not director.focused:return
	clock+=dt
	toast_clock-=dt
	text_time-=dt
	interact_lock-=dt
	var raw:=direction()
	if phase in ["down","answer","answer_end","fall","counter"]:
		director.directed_seconds+=dt
	elif hero.rolling or raw.length()>.04 or drawing or phase not in ["approach","string","return","lesson","grant","invoke","escort"]:
		director.played_seconds+=dt
	move_hero(dt,raw)
	battle.tick(dt)
	clearing.actors(dt)
	if buffered and phase=="flight":shoot(aim)
	update_goal()
	frame(dt)

func suspend() -> void:
	cancel_draw()
	if is_instance_valid(clearing.warning):clearing.warning.stream_paused=true
	super.suspend()

func resume() -> void:
	if is_instance_valid(clearing.warning):clearing.warning.stream_paused=false
	super.resume()

func focus_at() -> Vector3:
	if phase=="flight":return flight.previous
	if phase in ["invoke","outbound","inbound"]:return recall.BANK
	if leg==3:return battle.echo(battle.lane if phase=="windup" else battle.selected)
	if leg==0:return Vector3(.0,1.41,48.)
	if phase=="exposed":return clearing.guard.mark(leg-1)
	if phase=="windup":return clearing.hand()
	return foe.position+Vector3.UP*2.34

func project(point:Vector3) -> Vector2:
	return view.camera.unproject_position(point)*size/Vector2(view.viewport.size)

func facing(point:Vector3) -> bool:
	if view.camera.is_position_behind(point):return false
	return Rect2(Vector2(23.,46.),size-Vector2(46.,81.)).has_point(project(point))

func face_threat() -> void:
	var point:=focus_at()
	if phase=="lesson":point=sage.position
	elif phase=="approach":point=place(Vector2(.0,62.))
	var delta:Vector3=point-hero.position
	hero.rotation.y=atan2(delta.x,delta.z)
	view.recenter()

func bow_pose(dt:float) -> void:
	var p:=focus_at()
	if not facing(p) or p.z>=view.camera.position.z-.05:
		carry(hero,archery.bow,dt)
		return
	archery.marks.assign([p])
	archery.shoulder=view.camera.position
	archery.aim=(aim if drawing and aim.is_finite() else project(p))/size
	var time:float=clock-flight.nocked_at
	archery.release_time=time if time<.39 else -1.
	archery.pull=smoothstep(.0,.42,clock-draw_start) if drawing else .41
	archery.yaw=hero.rotation.y
	archery.pose(dt)
	if phase in ["string","answer","answer_end","outbound","inbound"]:archery.bow.arrow.hide()

func choose_lane(which:int) -> void:
	if leg==3:battle.selected=clampi(which,-1,1)

func can_draw() -> bool:
	return ready_to_play and not hero.rolling and phase in ["string","windup","flight","charge","exposed","invoke"] and flight.ready()

func start_draw(point:=Vector2.INF) -> void:
	if not can_draw() or drawing:return
	drawing=true
	draw_start=clock
	aim=point
	steer_to.clear()
	fx("bow-creak",-17.)

func cancel_draw() -> void:
	drawing=false
	buffered=false
	aim=Vector2.INF
	draw_finger=-1

func stop_draw() -> void:
	if drawing and not buffered:shoot(aim)

func action() -> void:
	if not ready_to_play or director.mode!="travel" or interact_lock>.0:return
	if phase=="down":
		restart_phase()
	elif phase=="guard":
		battle.start_exchange()
	elif phase=="grant":
		battle.set_phase("invoke")
		say("Vishvamitra","Aim across the water. Call your arrow back before it lands.",5.41)
	elif phase=="outbound":recall.recall()
	elif phase=="return":
		finish()
	elif phase=="approach":
		face_threat()
		toast("Walk around the fig tree to reach the clearing.",2.)
	elif can_draw():
		if phase=="exposed" and leg in [1,2] and not battle.perfect and battle.hit_distance()>16.2:
			if drawing:stop_draw()
			else:start_draw()
		else:shoot(Vector2.INF)

func shoot(point:Vector2) -> void:
	var full:bool=drawing and clock-draw_start>=.335
	cancel_draw()
	if not can_draw():return
	if phase=="string":
		battle.ring()
		return
	var mark:=focus_at()
	var guided:=not point.is_finite() or phase=="invoke"
	if phase=="exposed" and leg==3 and not guided:
		var shortest:=INF
		for side in [-1,0,1]:
			var q:=battle.echo(side)
			var delta:=project(q).distance_to(point)
			if delta<shortest:
				shortest=delta
				battle.selected=side
				mark=q
	if not facing(mark):
		face_threat()
		toast("Face the sound. Draw again.",.93)
		return
	var pixel:=project(mark)
	var radius:=maxf(40.,size.y*(.093 if touch else .068))
	if full:radius*=1.25
	var aligned:=guided or pixel.distance_to(point)<=radius
	if phase=="windup" and battle.windup()-battle.age<.247 and aligned:
		# Queue a release just inside the final beat, then compute the
		# actual intersection only once the stone has left her hand.
		buffered=true
		drawing=true
		draw_start=clock-.38
		return
	var kind:="miss"
	if aligned:
		match phase:
			"flight":kind="stone"
			"exposed":
				kind="arm"
				if leg==3:kind="echo" if battle.selected==battle.lane else "wrong"
			"charge":
				if battle.charge_open():kind="charge"
	else:
		var ray:Vector3=view.camera.project_ray_normal(point*Vector2(view.viewport.size)/size)
		var eye:=view.camera.position
		mark=eye+ray*clampf((mark.z-eye.z)/minf(ray.z,-.01),2.,37.)
		if mark.y<.0:mark=eye-ray*eye.y/minf(-.001,ray.y)
	hero.stop()
	hero.rotation.y=atan2(mark.x-hero.position.x,mark.z-hero.position.z)
	last_moved=-2.
	archery.yaw=hero.rotation.y
	archery.shoulder=view.camera.position
	archery.aim=project(mark)/size
	archery.marks.assign([mark])
	archery.release_time=.0
	archery.pull=1.
	archery.pose(.0)
	if phase=="invoke":
		recall.launch(archery.bow.to_global(archery.bow.nock))
		return
	flight.release(archery.bow.to_global(archery.bow.nock),mark,kind,full)
	battle.counters.shots+=1
	fx("loose",-7.)

func pointer_down(at_screen:Vector2,finger:int) -> void:
	if guide.hits_button(at_screen):return
	if phase in ["approach","escort","lesson"]:
		press_at=at_screen
		return
	if phase in ["guard","grant","outbound"]:
		action()
		return
	if can_draw() and not drawing:
		start_draw(at_screen)
		draw_finger=finger

func pointer_up(at_screen:Vector2,finger:int) -> void:
	if draw_finger==finger and drawing:
		aim=at_screen
		stop_draw()
	elif press_at.distance_to(at_screen)<9. and phase in ["approach","escort","lesson"]:
		move_to_screen(at_screen)
	press_at=Vector2.INF

func handle(event:InputEvent) -> void:
	if not ready_to_play:return
	var input_view:=get_viewport()
	if event is InputEventKey:
		if event.echo:return
		if event.keycode==KEY_SPACE:
			if event.pressed:
				if can_draw():start_draw()
				else:action()
			else:stop_draw()
		elif not event.pressed:return
		else:
			match event.keycode:
				KEY_E,KEY_ENTER:action()
				KEY_R:roll()
				KEY_V:face_threat()
				KEY_F:guide.ask_to_skip()
				KEY_1,KEY_LEFT:choose_lane(-1)
				KEY_2,KEY_DOWN:choose_lane(0)
				KEY_3,KEY_RIGHT:choose_lane(1)
				_:return
		input_view.set_input_as_handled()
	elif event is InputEventJoypadButton:
		if event.button_index==JOY_BUTTON_A:
			if event.pressed:
				if can_draw():start_draw()
				else:action()
			else:stop_draw()
		elif event.pressed:
			match event.button_index:
				JOY_BUTTON_B:roll()
				JOY_BUTTON_DPAD_LEFT:choose_lane(-1)
				JOY_BUTTON_DPAD_DOWN:choose_lane(0)
				JOY_BUTTON_DPAD_RIGHT:choose_lane(1)
				JOY_BUTTON_RIGHT_STICK:face_threat()
				JOY_BUTTON_BACK:guide.ask_to_skip()
				_:return
		input_view.set_input_as_handled()
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:pointer_down(event.position,-2)
			else:pointer_up(event.position,-2)
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			view.hand_drag=event.pressed and not guide.hits_button(event.position)
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if drawing and draw_finger==-2:aim=event.position
		elif view.hand_drag:view.look(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if guide.hits_button(event.position):return
			if event.position.x<size.x*.37 and event.position.y>size.y*.52 and view.move_finger<0:
				view.move_finger=event.index
				view.touch_origin=event.position
			elif event.position.y<112. or phase in ["approach","escort","lesson"]:
				view.orbit_finger=event.index
				press_at=event.position
			else:pointer_down(event.position,event.index)
		else:
			if view.move_finger==event.index:
				view.move_finger=-1
				view.touch_axes=Vector2.ZERO
			else:
				if view.orbit_finger==event.index:view.orbit_finger=-1
				pointer_up(event.position,event.index)
	elif event is InputEventScreenDrag:
		if view.move_finger==event.index:view.touch_axes=((event.position-view.touch_origin)/81.).limit_length(1.)
		elif view.orbit_finger==event.index:
			if press_at.distance_to(event.position)>10.:press_at=Vector2.INF
			view.look(event.relative)
		elif drawing and draw_finger==event.index:aim=event.position
