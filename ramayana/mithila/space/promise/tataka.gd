extends "res://mithila/space/promise/forest_bow.gd"

const FIELD=preload("res://mithila/space/promise/tataka_field.gd")
const OVERLAY=preload("res://mithila/space/promise/tataka_guide.gd")
const COMPANY:=["rama","lakshmana","vishvamitra","tataka"]
const CHAPTER:=["The forest path","The broken ridge","A brother’s flank","Through the dust","The last charge","The birds return","To Siddhashrama"]
var field:=FIELD.new()
var shower:=preload("res://mithila/space/promise/stone_rain.gd").new()
var battle:=preload("res://mithila/space/promise/tataka_battle.gd").new()
var clearing:=preload("res://mithila/space/promise/tataka_stage.gd").new()
var recall:=preload("res://mithila/space/promise/tataka_recall.gd").new()
var first_string:=preload("res://mithila/space/promise/first_string.gd").new()
var foe
const COMBAT_STEP:=1./120.
var fight_lag:=.0
var trail_only:=false
var cast_requested:=false
var walking_trail:=false

func begin(owner_director,id:String) -> void:
	director=owner_director
	area=id
	paths=field
	touch=director.force_touch or DisplayServer.is_touchscreen_available()
	var saved:Dictionary=director.route_data
	leg=clampi(int(saved.get("leg",0)),0,6) if saved.get("area","")==id else 0
	shower.configure(saved,leg,director.mithila_goal.active)
	if leg>0:
		checkpoint_pos=Vector2(float(saved.get("x",.0)),float(saved.get("z",66.)))
		field.remaining=clampi(int(saved.get("trunks",2)),0,2)
		battle.first_side=1 if int(saved.get("side",1))>0 else -1
		battle.patient=bool(saved.get("longer",false))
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
	trail_only=leg==0 and director.packages.opening_trail
	director.resources.need(requests(trail_only))
	director.audio.request_music("promise-breeze" if leg in [0,5,6] else "gold-between-trees")
	checkpoint()

func requests(partial:bool) -> Array[String]:
	var required:=FILES.walk_assets("ford",false,partial)
	if partial:return required
	for path in FILES.files("malini","malini"):
		if not required.has(path):required.append(path)
	required.append(FILES.silhouette_path(FILES.files("malini","malini")[0]))
	return required

# Load the rest of the cast only once the brothers set out. Keep the
# forest, bowstring repair, camera and player state alive at the handoff.
func continue_trail(dt:float) -> void:
	if not walking_trail:
		if at().distance_to(checkpoint_pos)<.25:return
		walking_trail=true
	if not cast_requested and director.packages.finish_trail(dt):
		director.resources.need(requests(false))
		cast_requested=true
	if director.mode!="travel":return
	if cast_requested:
		director.resources.pump()
		if director.resources.failure("film")!="":
			director.packages.problem("Could not load the ridge. Retry to return to the forest.",true)
			return
		if director.resources.ready():
			var cache:Dictionary=director.resources.active
			if not foe:
				district.character("tataka",cache,"malini")
				foe=view.actors.tataka
				clearing.outfit()
			elif hero.position.z<71.7:
				district.character("vishvamitra",cache,"vishvamitra")
				sage=view.actors.vishvamitra
				clearing.position_visitors()
				trail_only=false
				toast_clock=.0
				return
	if hero.position.z<FIELD.SHOOTING_LINE+.05:
		hero.position.z=FIELD.SHOOTING_LINE+.05
		if toast_clock<.31:toast(director.packages.ridge_status(),.69)

func chapter_heading() -> String:return "I     /     BEFORE MITHILA"
func page_name() -> String:return "Tataka’s forest"
func step_id() -> int:return leg

func checkpoint() -> void:
	current_checkpoint={"area":area,"leg":leg,"x":checkpoint_pos.x,"z":checkpoint_pos.y,
		"side":battle.first_side,"trunks":field.remaining,"longer":battle.patient}
	if shower.enabled and leg==2:current_checkpoint.showers=shower.data()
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
	if build_step==0:
		district.prepare(cache)
		preload("res://mithila/space/promise/forest_floor.gd").new().build(district,field)
	elif build_step<=COMPANY.size():
		var id:String=COMPANY[build_step-1]
		if not trail_only or id in ["rama","lakshmana"]:
			district.character(id,cache,"malini" if id=="tataka" else id)
	elif build_step==5:
		hero=view.actors.rama
		hero.controlled=true
		hero.walk_clearance=field
		brother=view.actors.lakshmana
		sage=view.actors.get("vishvamitra")
		foe=view.actors.get("tataka")
		hero.show()
		archery.w=self
		archery.hero=hero
		archery.shaft_ink=FINISH.paint(view.pigments.sunset)
		archery.bow=weapon(hero)
		brother_bow=weapon(brother)
		first_string.build(self)
		hero.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
		preload("res://mithila/space/promise/woodland_roots.gd").build(self)
		clearing.build(self)
		flight.build(self)
		recall.build(self)
		battle.build(self)
		district.birds.arrive(district.root,"ford",field,true)
		# Keep the flock outside the walking alarm radius until the twang.
		for bird in district.birds.flock:
			if bird.home.z>61.:bird.home.z-=4.21
		restart_phase()
		if OS.has_feature("web") and first_string.active:preview.load_stage(self)
	elif build_step==6:
		preview.end(view)
		move_hero(.0,Vector2.ZERO)
		clearing.actors(.0)
		view.frame_orbit(hero.position,.0,true)
		if OS.has_feature("web") and first_string.active:
			# Walking can dismiss the repair immediately. Present the full
			# travel camera under cover before the close shot hides the trees.
			district.effects(.0,0,leg)
			view.render(.0)
		else:frame(.0)
	elif build_step==7:
		view.picture.show()
		if OS.has_feature("web") and first_string.active:frame(.0)
		else:view.render(.0)
	elif OS.has_feature("web") and build_step<10:view.render(.0)
	else:
		view.resume_render()
		ready_to_play=true
		guide.reveal()
	build_step+=1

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
	hero.brace_until=-1.
	hero.mobility.reset()
	field.set_capsule(hero.mobility.capsule())
	focus_locked=false
	hero.position=place(checkpoint_pos)
	hero.rotation.y=PI
	archery.yaw=PI
	clearing.place_party()
	flight.marks.clear()
	fight_lag=.0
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
	if field.overhead(checkpoint_pos) or not field.clear_floor(checkpoint_pos):checkpoint_pos=Vector2(.0,66.)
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
	if director.mithila_goal.active!="":
		director.mithila_goal.finish(director,true)
		return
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

func is_walking() -> bool:
	return ready_to_play and phase not in ["down","fall","counter","grant","invoke","outbound","inbound","return"]

func move_to_screen(screen:Vector2) -> void:
	if first_string.active:
		first_string.leave(self)
		view.frame_orbit(hero.position,.0,true)
	super.move_to_screen(screen)

func duck() -> void:
	first_string.leave(self)
	if not is_walking() or hero.mobility.airborne:return
	if not hero.mobility.toggle(hero) and field.overhead(at()):
		toast("Clear the roots before you stand.",1.67)

func leap() -> void:
	first_string.leave(self)
	if not is_walking() or hero.rolling or hero.mobility.airborne:return
	var axis:=view.axes(direction())
	if hero.mobility.start_jump(hero,axis,FIELD.BORDER,clock):
		cancel_draw()
		last_moved=clock
		steer_to.clear()
		fx("leaf-step",-11.,.81)
	elif hero.mobility.crouched:toast("Stand in the open before jumping.",1.14)
	else:toast("Find room to land.",1.13)

func roll() -> void:
	first_string.leave(self)
	if not is_walking() or hero.rolling or hero.mobility.airborne:return
	var vector:=view.axes(direction())
	var side:=1. if hero.position.x<.0 else -1.
	if vector.length()<.15:vector=Vector3.RIGHT*side
	cancel_draw()
	if hero.start_roll(vector,FIELD.BORDER,clock):
		last_moved=clock
		steer_to.clear()
		fx("promise-tumble",-11.)
	elif hero.brace_until>clock:
		steer_to.clear()
		toast("No room to dodge. Bracing.",1.04)

func move_hero(dt:float,raw:Vector2) -> void:
	var running:=view.sprinting(raw)
	var velocity:Vector3=view.axes(raw)*(hero.SPRINT if running else (1.79 if leg in [0,5,6] else 3.34))
	if leg in [1,2,3,4] and step_at_draw(velocity,dt,FIELD.BORDER):return
	if drawing or phase in ["down","counter","fall","grant","invoke","outbound","inbound","return"]:velocity=Vector3.ZERO
	if raw.length()>.05:steer_to.clear()
	elif not steer_to.is_empty() and phase in ["approach","escort","lesson"]:velocity=destination_velocity(dt)
	if director.profile.auto_vault and phase=="approach" and not hero.mobility.airborne and not hero.mobility.crouched and velocity.length()>.1:
		var axis:=Vector2(velocity.x,velocity.z).normalized()
		var gate:float=field.log_crossing(at(),axis)
		if gate>.0 and gate<1.45 and hero.mobility.start_jump(hero,velocity.normalized(),FIELD.BORDER,clock):
			last_moved=clock
			fx("leaf-step",-11.,.81)
	var start:Vector3=hero.position
	if velocity.length()>.1 or hero.rolling:last_moved=clock
	var bow_at_rest:bool=phase in ["down","counter","approach","lesson","grant","fall","return"]
	if bow_at_rest or hero.rolling or hero.mobility.airborne or clock-last_moved<.22:
		hero.step_side=""
		hero.walk(velocity,dt,FIELD.BORDER,clock)
		if hero.mobility.land_sound:
			hero.mobility.land_sound=false
			clearing.disturb(hero.position,hero.rotation.y,1.37)
			fx("leaf-step",-8.,.76)
		if hero.step_side!="":
			district.footfalls.land(hero,true,area)
			fx("leaf-step",-21. if running else -24.,.96 if hero.step_side=="l" else 1.04)
		step_sum+=hero.position.distance_to(start)
	else:
		hero.mobility.lower(hero,dt)
		if hero.travelling:hero.stop()

func frame(dt:float) -> void:
	focus_step(dt)
	clearing.shoulder(dt)
	view.frame_orbit(hero.position,dt)
	clearing.foreground()
	carry(brother,brother_bow,dt)
	var use_bow:bool=not hero.rolling and not hero.mobility.airborne and phase not in ["approach","counter","down","fall","lesson","grant","return"] and (drawing or clock-last_moved>=.22)
	archery.bow.visible=not hero.rolling
	if use_bow:bow_pose(dt)
	else:carry(hero,archery.bow,dt)
	first_string.pose(self)
	first_string.serve(archery.bow)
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
	first_string.step(self,dt,raw)
	if first_string.active or phase in ["down","answer","answer_end","fall","counter"]:
		director.directed_seconds+=dt
	elif hero.rolling or raw.length()>.04 or drawing or phase not in ["approach","flank","string","return","lesson","grant","invoke","escort"]:
		director.played_seconds+=dt
	move_hero(dt,raw)
	if trail_only:
		continue_trail(dt)
		if director.mode!="travel":return
	# A fast counter and a hit may land inside the same slow video frame.
	# Resolve the throws and the running attack independently of rendering.
	fight_lag+=dt
	while fight_lag>=COMBAT_STEP-.00000001:
		fight_lag-=COMBAT_STEP
		battle.tick(COMBAT_STEP)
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
	if shower.active:return shower.look(self)
	if phase=="flight":return flight.previous
	if phase in ["invoke","outbound","inbound"]:return recall.BANK
	if leg==3:return battle.echo(battle.lane if phase=="windup" else battle.selected)
	if leg==0:return Vector3(.0,1.41,48.)
	if phase=="exposed":return clearing.guard.mark(leg-1)
	if phase=="windup":return clearing.hand()
	return foe.position+Vector3.UP*2.34

func visible_threat() -> bool:
	return leg!=3 and phase not in ["counter","fall","down","lesson","grant","return"]

func face_threat() -> void:
	first_string.leave(self)
	var point:=focus_at()
	if leg==3 and phase!="flight":point=battle.echo(battle.selected)
	elif phase=="lesson":point=sage.position
	elif phase=="approach":point=place(Vector2(.0,62.))
	var delta:Vector3=point-hero.position
	hero.rotation.y=atan2(delta.x,delta.z)
	view.recenter()

func call_partner() -> void:
	if ready_to_play and director.mode=="travel":shower.call_partner(self)

func handle(event:InputEvent) -> void:
	if ready_to_play and phase=="barrage":
		var key:bool=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_X
		var pad:bool=event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X
		if key or pad:
			guide.input_device(event)
			call_partner()
			get_viewport().set_input_as_handled()
			return
	super.handle(event)

func choose_lane(which:int) -> void:
	if phase=="flank" and ready_to_play and interact_lock<=.0:
		shower.choose(which)
		shower.deploy(self)
	if leg==3:battle.selected=clampi(which,-1,1)

func can_draw() -> bool:
	if phase=="barrage":return ready_to_play and not hero.rolling and not hero.mobility.airborne and shower.relay in [shower.LIFT,shower.AIR] and flight.ready()
	return ready_to_play and not hero.rolling and not hero.mobility.airborne and phase in ["string","windup","flight","charge","exposed","invoke"] and flight.ready()

func action() -> void:
	if not ready_to_play or director.mode!="travel" or interact_lock>.0:return
	if hero.mobility.airborne:return
	if phase=="flank":
		shower.deploy(self)
	elif phase=="down":
		restart_phase()
	elif phase=="guard":
		battle.start_exchange()
	elif phase=="grant":
		battle.set_phase("invoke")
		say("Vishvamitra","Aim across the water. Call your arrow back before it lands.",5.41)
	elif phase=="outbound":recall.recall()
	elif phase=="return":
		cancel_draw()
		director.route_data={}
		director.enter("siddhashrama")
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
	if phase=="barrage":
		shower.loose(self,point,full)
		return
	if phase=="string":
		battle.ring()
		return
	var assist:=battle.CHALLENGE.guided(self)
	if assist and leg==3:battle.selected=battle.lane
	var mark:=focus_at()
	var guided:=assist or not point.is_finite() or phase=="invoke"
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
	var radius:float=maxf(40.,size.y*(.093 if touch else .068))*director.profile.aim_assist
	radius*=battle.CHALLENGE.target(self)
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
	pose_release(mark)
	if phase=="invoke":
		recall.launch(archery.bow.to_global(archery.bow.nock))
		return
	flight.release(archery.bow.to_global(archery.bow.nock),mark,kind,full)
	battle.counters.shots+=1
	fx("loose",-7.)
