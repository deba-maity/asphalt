extends "res://mithila/space/promise/forest_bow.gd"

# Bala 30. The brothers keep watch during Vishvamitra's vow of silence.
# Routes, missile paths and the change of watch are playable staging.
const FIELD=preload("res://mithila/space/promise/ashram_field.gd")
const COURT=preload("res://mithila/space/promise/watch_court.gd")
const SHOT=preload("res://mithila/space/promise/watch_arrows.gd")
const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
var breaches:=.0
const OVERLAY=preload("res://mithila/space/promise/watch_guide.gd")
const CHAPTER:=["Choose your ground","Guard the fire","Maricha’s dive","Through the smoke","The wind weapon","After the rite"]
const COMPANY:=["rama","lakshmana","vishvamitra"]
const ACTIVE:=["stand","signal","attack","between"]
const DIRECTED:=["days","exchange","cast_out","burned","scattered","calm"]
var field:=FIELD.new()
var court:=COURT.new()
var shot:=SHOT.new()
var lance:=preload("res://mithila/space/promise/watch_lance.gd").new()
var bows:Dictionary={}
var upper:=false
var age:=.0
var lane:=0
var wave:=0
var wind:=1
var cause:=""
var start_side:=-1
var attempts:=0
var patient:=false
var downs:=0
var counters:={"shots":0,"deflected":0,"passed":0,"intercept":0,"missed":0,"cast_out":0,"burned":0,"scattered":0,"failed":0}
var perimeter:=preload("res://mithila/space/promise/rite_approaches.gd").new()
var line_watch:=WatchLine.new()
var generator:=RandomNumberGenerator.new()

func begin(owner_director,id:String) -> void:
	director=owner_director
	area=id
	paths=field
	touch=director.force_touch or DisplayServer.is_touchscreen_available()
	generator.randomize()
	var saved:Dictionary=director.route_data
	if saved.get("area","")==id:
		leg=clampi(int(saved.get("leg",0)),0,5)
		upper=bool(saved.get("upper",false))
		start_side=1 if int(saved.get("start",-1))>0 else -1
		wind=1 if int(saved.get("wind",1))>0 else -1
		patient=bool(saved.get("longer",false))
	else:
		wind=1 if generator.randi()%2 else -1
		start_side=1 if generator.randi()%2 else -1
	perimeter.configure(saved if saved.get("area","")==id else {},leg,director.mithila_goal.active)
	line_watch.load_seed(saved if saved.get("area","")==id else {},leg>0,director.mithila_goal.active!="")
	add_child(view)
	view.make(director,"road")
	view.picture.hide()
	view.clear_party=true
	district.attach(view,id,field.grove())
	district.crowd.paths=paths
	district.crowd.party=view.actors
	guide=OVERLAY.new()
	add_child(guide)
	guide.build(self)
	director.resources.need(FILES.woodland_assets(area))
	director.audio.request_music("promise-breeze" if leg in [0,5] else "gold-between-trees")
	checkpoint()

func chapter_heading() -> String:return "I     /     THE SIXTH DAY"
func page_name() -> String:return "Siddhashrama"
func step_id() -> int:return leg
func lead() -> String:return "lakshmana" if leg<=1 else "rama"
func reaction_scale() -> float:return (1.18 if touch else 1.)*(1.52 if patient else 1.)*CHALLENGE.reaction(self)

# This defence has one life per exchange. Easy can weather a first
# mistake and Very Easy has a permanent guard. Named shots still matter.
func protected() -> bool:
	breaches+=CHALLENGE.incoming(self)
	if breaches>=.999:return false
	toast("The fire is safe. Aim at the next weapon.",1.28)
	fx("promise-peg",-10.,1.16)
	return true

func checkpoint() -> void:
	checkpoint_pos=FIELD.HIGH if upper else FIELD.LOW
	if leg==0:checkpoint_pos=Vector2(.0,73.11)
	current_checkpoint={"area":area,"leg":leg,"upper":upper,"start":start_side,"wind":wind,
		"longer":patient,"lead":lead(),"maricha_alive":true,"maricha_cast_out":leg>2,
		"subahu_defeated":leg>3,"host_dispersed":leg>4}
	if perimeter.enabled:current_checkpoint.perimeter=perimeter.save()
	if line_watch.enabled:current_checkpoint.watchline=line_watch.record()
	director.route_data=current_checkpoint.duplicate(true)
	director.save_checkpoint()

func prepare() -> void:
	if drawing_opening():return
	loading=director.resources.failure("film")
	if loading!="":
		guide.failure("Could not prepare the hermitage. Retry or continue to the road.")
		return
	if not director.resources.ready():
		guide.progress(.58*director.resources.progress("film"))
		return
	guide.progress(.58+.41*build_step/11.)
	var cache:Dictionary=director.resources.active
	if build_step==0:district.prepare(cache)
	elif build_step<=3:
		var id:String=COMPANY[build_step-1]
		district.character(id,cache)
		view.actors[id].show()
	elif build_step==4:
		sage=view.actors.vishvamitra
		archery.w=self
		archery.shaft_ink=FINISH.paint(view.pigments.sunset)
		for role in ["rama","lakshmana"]:
			var person=view.actors[role]
			bows[role]=weapon(person)
			if not person.player.has_animation_library("range"):
				person.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
		flight.build(self)
	elif build_step==5:court.build(self)
	elif build_step==6:
		court.ranks.build(self,court.root)
		line_watch.build(self)
		perimeter.build(self)
		district.birds.arrive(district.root,"ford",field,true)
		restart_phase()
	elif build_step==7:
		actors(.0)
		frame(.0,true)
		view.programs.begin(view,guide.fill,.878)
	elif build_step<=10:
		view.picture.show()
		view.render(.0)
	else:
		view.resume_render()
		# No input is accepted while the area is built. Once Approach
		# appears, a fresh press must work on that first frame.
		if phase=="approach":interact_lock=.0
		ready_to_play=true
		guide.reveal()
	build_step+=1

func state(next:String) -> void:
	age=.0
	phase=next
	if phase not in ACTIVE:
		cancel_draw()
		focus_locked=false
		steer_to.clear()
	interact_lock=.11 if next in ["stand","return","days","exchange"] else .0

func change_lead() -> void:
	view.lead=lead()
	hero=view.actors[view.lead]
	brother=view.actors.rama if view.lead=="lakshmana" else view.actors.lakshmana
	hero.controlled=true
	hero.walk_clearance=field
	brother.controlled=false
	brother.walk_clearance=null
	brother_bow=bows[brother.actor]
	archery.hero=hero
	archery.bow=bows[view.lead]
	archery.yaw=PI
	for member in [hero,brother,sage]:
		member.stop()
		member.roll_until=.0
		member.brace_until=-1.
		member.rotation.y=PI
	sage.position=FIELD.SAGE
	sage.rotation.y=1.43

func restart_phase() -> void:
	breaches=.0
	cancel_draw()
	view.hold()
	view.resume_render()
	steer_to.clear()
	toast_clock=.0
	text_time=.0
	press_at=Vector2.INF
	lane=0
	wave=0
	hurt_at=-1.
	last_moved=-1.
	focus_locked=false
	change_lead()
	hero.position=field.on_floor(checkpoint_pos)
	brother.position=field.on_floor(Vector2(2.04 if upper else -4.17,65.92))
	if leg==0:brother.position=Vector3(1.64,.0,65.51)
	if leg==5:brother.position=Vector3(1.58,.0,64.25)
	view.recenter()
	align_watch()
	view.distance=4.33
	view.pitch=.116
	shot.reset(self)
	lance.reset()
	begin_phase()
	update_goal()

func align_watch() -> void:
	if leg==0:
		view.yaw=-.067
		return
	var delta:Vector3=Vector3(.0,1.83,51.2)-hero.position
	hero.rotation.y=atan2(delta.x,delta.z)
	view.recenter()
	view.pitch=.021
	view.distance=4.12

func finish_line_watch() -> void:
	hero.position=field.on_floor(FIELD.HIGH if upper else FIELD.LOW)
	brother.position=field.on_floor(Vector2(2.04 if upper else -4.76,65.92))
	hero.stop()
	brother.stop()
	lane=0
	shot.reset(self)
	align_watch()
	checkpoint()
	begin_phase()

func begin_phase() -> void:
	if perimeter.prepare():return
	if leg==1 and line_watch.enabled and not line_watch.completed:
		line_watch.begin()
		return
	if leg==0:
		state("approach")
		say("Rama","Six days, Lakshmana. While he keeps silence, we keep watch.",5.66)
	elif leg==5:
		state("return")
		say("Vishvamitra","The rite is complete. Janaka is holding a sacrifice at Mithila.",6.18)
	else:
		state("stand")
		shot.prepare(side_for_pass())
		match leg:
			1:say("Rama","The river and the trees. Watch both sides of the fire.",4.38)
			2:say("Lakshmana","Maricha! He’s coming straight down on us.",3.5)
			3:say("Rama","Maricha lives. Now Subahu is using the smoke.",4.02)
			4:say("Lakshmana","Look at the smoke. Send the wind through their ranks.",4.15)
	interact_lock=.19

func side_for_pass() -> int:
	if leg==1:return start_side if wave==0 else -start_side
	if leg==4:return wind
	return (-1 if leg==2 else 1)*start_side

func next_watch() -> void:
	breaches=.0
	leg+=1
	wave=0
	attempts=0
	downs=0
	lane=0
	checkpoint()
	if leg==1:
		brother.position=field.on_floor(Vector2(2.04 if upper else -4.76,65.92))
		align_watch()
		director.audio.request_music("gold-between-trees")
	elif leg==2:
		# Both keep their actual places as the control passes between them.
		change_lead()
		upper=hero.position.y>.67
		checkpoint()
		align_watch()
	elif leg==5:director.audio.request_music("promise-breeze")
	begin_phase()

func update_goal() -> void:
	if leg==0:
		target_point=FIELD.HIGH if hero.position.x< -1.32 else FIELD.LOW
	else:target_point=Vector2(.0,FIELD.ALTAR.z)
	distance=at().distance_to(target_point)
	target={"title":CHAPTER[leg],"task":phase,"x":target_point.x,"z":target_point.y}

func face_threat() -> void:
	if leg==0 or leg==5:
		var v:Vector3=field.on_floor(target_point)-hero.position
		hero.rotation.y=atan2(v.x,v.z)
		view.recenter()
		return
	var delta:Vector3=focus_at()-hero.position
	hero.rotation.y=atan2(delta.x,delta.z)
	view.recenter()
	view.pitch=.002
	view.distance=4.46

func focus_at() -> Vector3:
	if phase=="perimeter":return perimeter.aim_at()
	if leg==0 or leg==5:return FIELD.ALTAR+Vector3.UP
	if leg==3 and not shot.visible_at(shot.time):return Vector3(.0,3.24,49.58)
	return shot.station()

func visible_threat() -> bool:
	if phase=="perimeter":return perimeter.live
	return shot.visible_at(shot.time)

func can_point_walk() -> bool:return phase in ["approach","stand","return"]
func press_anywhere() -> bool:return false
func is_walking() -> bool:return ready_to_play and (phase in ACTIVE or phase=="perimeter" or can_point_walk())
func can_draw() -> bool:
	if phase=="perimeter":return ready_to_play and not hero.rolling and perimeter.can_draw()
	return ready_to_play and not hero.rolling and phase in ["signal","attack"] and shot.elapsed<.0 and clock-flight.nocked_at>(.26 if leg==1 else .43)

func roll() -> void:
	if not is_walking() or hero.rolling:return
	var axis:=view.axes(direction())
	if axis.length()<.15:axis=Vector3.RIGHT*(-1. if hero.position.x>.0 else 1.)
	cancel_draw()
	if hero.start_roll(axis,FIELD.EDGE,clock):
		steer_to.clear()
		last_moved=clock
		fx("promise-tumble",-11.)
	elif hero.brace_until>clock:toast("No room to dodge. Bracing.",1.1)

func choose_lane(which:int) -> void:
	if phase=="perimeter":perimeter.assign(which)
	if phase=="ward":line_watch.choose(which)
	if leg in [3,4] and phase in ACTIVE:lane=clampi(which,-1,1)

func airflow() -> float:
	if leg==0:return .116
	return wind*(1.09+.135*sin(2.15*clock)) if leg in [3,4] else .27*sin(clock*.49)

func action() -> void:
	if not ready_to_play or director.mode!="travel" or interact_lock>.0 or hero.rolling:return
	match phase:
		"approach":
			if distance<=2.12:
				upper=hero.position.y>.67
				state("days")
				hero.stop()
				say("Siddhashrama","Five nights pass. At dawn on the sixth day, the wind turns.",2.43)
			else:
				steer_to=field.route(at(),target_point)
				goal=target_point
				stuck_for=.0
		"days":next_watch()
		"perimeter":
			if not perimeter.live:perimeter.start()
			elif drawing:stop_draw()
			elif can_draw():start_draw()
		"ward":line_watch.respond()
		"stand":warn()
		"signal","attack":
			if drawing:stop_draw()
			elif leg==1 and wave!=1 and phase=="attack":shoot(Vector2.INF)
			else:start_draw()
		"down":restart_phase()
		"return":
			if skipped:return
			skipped=true
			director.route_data={}
			director.enter("ahalya")

func warn() -> void:
	shot.prepare(side_for_pass())
	lane=0
	state("signal")
	text_time=.0
	toast_clock=.0
	fx("promise-timbers",-12.,.67+leg*.094)
	if not facing(focus_at()) or (not view.manual_camera and leg<=2):face_threat()

func warning_time() -> float:
	return (1.28 if leg==1 and wave!=1 else 1.54)*reaction_scale()

func finish() -> void:
	if director.mode!="travel" or skipped:return
	skipped=true
	if director.mithila_goal.active!="":
		director.mithila_goal.finish(director,true)
		return
	cancel_draw()
	director.route_data={}
	director.enter("road")

func shot_mark(point:Vector2,start:Vector3) -> Vector3:
	# An assisted snap intercept has no bearing on the two deliberate
	# releases. A player must lead the crossing or choose a wind lane.
	var assisted:=not point.is_finite()
	var p:=shot.prediction(start)
	if CHALLENGE.guided(self):return p
	if assisted:
		if leg==3 and lane!=-shot.side:return shot.seen+Vector3.RIGHT*lane*1.82
		if leg==4 and lane!=wind:return shot.gate(lane)
		return p
	var reach:float=maxf(22.,size.y*(.067 if touch else .045))*director.profile.aim_assist*CHALLENGE.target(self)
	if leg<=2 and point.distance_to(project(shot.seen))<reach:return p
	if leg==4:
		for side in [-1,1]:
			if project(shot.gate(side)).distance_to(point)<reach:
				return p if side==wind else shot.gate(side)
	if leg==3 and point.distance_to(project(p))<reach*.71 and (point.x-project(shot.seen).x)*-shot.side>.0:
		return p
	var ray:Vector3=view.camera.project_ray_normal(point*Vector2(view.viewport.size)/size)
	var eye:=view.camera.position
	return eye+ray*clampf((p.z-eye.z)/minf(ray.z,-.01),1.,41.)

func shoot(point:Vector2) -> void:
	var full:=CHALLENGE.guided(self) or (drawing and clock-draw_start>=.38/sqrt(CHALLENGE.outgoing(self)))
	cancel_draw()
	if not can_draw():return
	if phase=="perimeter":
		perimeter.shoot(point,full)
		return
	if phase=="signal":
		if warning_time()-age<.215:
			buffered=true
			drawing=true
			draw_start=clock-(.43 if full else .0)
			aim=point
		else:toast("Wait until they move.",.78)
		return
	if not facing(focus_at()):
		face_threat()
		toast("Turn to face the attack.",.7)
		return
	var aim_here:=shot_mark(point,hero.position+Vector3.UP*1.46)
	pose_release(aim_here)
	var start:Vector3=archery.bow.to_global(archery.bow.nock)
	shot.release(start,shot_mark(point,start),full)

func defend(result:String) -> void:
	if result in ["weak","early","late","miss"]:
		counters.missed+=1
		match result:
			"weak":toast("Hold the draw until the ring closes.",1.06)
			"early":toast("Too early. Watch for the dive.",1.08)
			"late":toast("Too late. Lead the attack.",1.)
			"miss":
				if leg==4:toast("Read the smoke. Fire downwind.",1.)
				elif leg==3:toast("Lead him. Choose the side he’s flying towards.",1.)
				elif wave==1:toast("Move off the line of the spear!",.83)
				else:toast("Watch the falling stone.",.9)
		return
	cancel_draw()
	toast_clock=.0
	match result:
		"breach":
			if protected():
				if leg==1 and wave==1:lance.drop(self,true)
				state("stand")
				shot.prepare(side_for_pass())
				return
			cause=["","A stone reached the altar.","Maricha got through.","Subahu crossed the line.","The host closed in."][leg]
			if leg==1 and wave==1:cause="The spear caught you. Step aside or break it with a full draw."
			fx("promise-timbers",-6.,.74)
			hurt_at=clock
			counters.failed+=1
			downs+=1
			attempts+=1
			court.scatter(hero.position+Vector3.UP if leg==1 and wave==1 else FIELD.ALTAR+Vector3.UP,Color("efb93d"))
			state("down")
		"deflected","passed":
			counters[result]+=1
			lance.drop(self,result=="deflected")
			if result=="deflected":
				fx("promise-peg",-7.,1.13)
				court.scatter(shot.landing,Color("d8c28e"))
			else:fx("promise-flight",-8.,1.4)
			wave+=1
			state("between")
		"broken":
			fx("promise-peg",-6.,.81)
			court.scatter(shot.landing,Color("a97944"))
			counters.intercept+=1
			wave+=1
			if wave<3:state("between")
			else:
				state("exchange")
				hero.stop()
				brother.stop()
				hero.rotation.y=atan2(brother.position.x-hero.position.x,brother.position.z-hero.position.z)
				brother.rotation.y=hero.rotation.y+PI
				say("Lakshmana","Rama. Above the river!",1.57)
		"cast_out","burned","scattered":
			counters[result]+=1
			state(result)
			hero.stop()
			fx("promise-flight",-4.,.76 if leg==2 else 1.23)
			court.scatter(shot.landing,[Color.WHITE,Color.WHITE,Color("83e6ea"),Color("ff5c1e"),Color("edcd90")][leg])
			if leg==4:district.birds.startle(hero.position)

func shot_launch() -> void:
	lance.throw_from_hand(self)
	shot.seen=lance.start

func step_combat(dt:float) -> void:
	age+=dt
	match phase:
		"perimeter":perimeter.move(dt)
		"ward":line_watch.step(dt)
		"days":
			if age>=2.43:next_watch()
		"signal":
			if age>=warning_time():
				state("attack")
				if leg==1 and wave==1:shot_launch()
				fx("promise-flight",-9.,.81+leg*.053)
				if buffered:shoot(aim)
		"attack":
			var result:=shot.update(dt)
			if not result.is_empty():defend(result)
		"between":
			if age>=.86:warn()
		"exchange":
			if age>=1.68:next_watch()
		"cast_out":
			if age>=2.03:next_watch()
		"burned":
			if age>=1.43:next_watch()
		"scattered":
			if age>=1.73:state("calm")
		"calm":
			if age>=1.54:next_watch()
		"down":
			if age>=1.45:restart_phase()

func actors(dt:float) -> void:
	if phase=="ward":
		line_watch.acting(dt)
		return
	var gaze:Vector3=hero.position+Vector3.UP*1.58
	var other:Vector3=brother.position+Vector3.UP*1.56
	if phase in ACTIVE:gaze=focus_at()
	if phase=="perimeter":perimeter.move_brother(dt)
	elif phase=="exchange":
		brother.acting("promise/Listen",dt,age,clock,{},.0,"resolve",gaze)
		hero.acting("promise/Answer",dt,age,clock,{},.0,"resolve",other)
	else:
		brother.walk(Vector3.ZERO,dt,FIELD.EDGE,clock,{},.0,gaze)
	sage.walk(Vector3.ZERO,dt,FIELD.EDGE,clock,{},.0,FIELD.ALTAR+Vector3.UP*.77 if leg<5 else hero.position+Vector3.UP*1.52)
	paths.bodies=PackedVector2Array([Vector2(brother.position.x,brother.position.z),Vector2(sage.position.x,sage.position.z)])
	carry(brother,brother_bow,dt)
	var armed:bool=phase in ["attack","signal","perimeter"] and (drawing or clock-last_moved>.19)
	archery.bow.visible=not hero.rolling
	if armed and not hero.rolling:bow_pose(dt)
	else:carry(hero,archery.bow,dt)
	for id in COMPANY:
		view.shadow_planes[id].visible=view.quality==0
		view.sync_shadow(id)

func advance_hero(dt:float,raw:Vector2) -> void:
	if phase=="exchange":return
	var run:=view.sprinting(raw)
	var speed:float=hero.SPRINT if run else (3.86 if leg==1 else 2.7)
	var velocity:Vector3=view.axes(raw)*speed
	if raw.length()>.04:steer_to.clear()
	elif not steer_to.is_empty() and can_point_walk():velocity=destination_velocity(dt)
	if step_at_draw(velocity,dt,FIELD.EDGE):return
	if drawing or phase not in ACTIVE and phase!="perimeter" and not can_point_walk():velocity=Vector3.ZERO
	if velocity.length()>.06 or hero.rolling:last_moved=clock
	var start:Vector3=hero.position
	# Keep the draw clip advancing while planted. Starting a fresh rest
	# blend on every frame would leave the bow hand down at the hip.
	if not hero.rolling and phase in ["signal","attack","perimeter"] and (drawing or clock-last_moved>.19) and facing(focus_at()):
		if hero.travelling:hero.stop()
	else:hero.walk(velocity,dt,FIELD.EDGE,clock)
	hero.position.y=field.rise(hero.position.x)
	if hero.step_side!="":
		district.footfalls.land(hero,true,area)
		fx("leaf-step",-22. if run else -25.,.96 if hero.step_side=="l" else 1.04)
	step_sum+=hero.position.distance_to(start)

func frame(dt:float,snap:=false) -> void:
	focus_step(dt)
	if phase=="ward":line_watch.render(dt,snap)
	elif phase=="exchange":
		var mid:Vector3=hero.position.lerp(brother.position,.5)
		var span:float=hero.position.distance_to(brother.position)
		view.frame(mid+Vector3(.19,1.69,1.69+.77*span),mid+Vector3.UP*1.35,43.,dt)
	elif phase in ["cast_out","burned","scattered"]:
		var focus:Vector3=shot.landing
		if phase=="cast_out":focus+=Vector3(-8.,3.41,-14.)*smoothstep(.0,1.36,age)
		view.frame(hero.position+Vector3(-.74,1.57,2.91),focus,41.,dt)
	elif phase=="days":view.frame(Vector3(4.39,2.14,64.68),FIELD.ALTAR+Vector3.UP*.93,43.42,dt)
	else:view.frame_orbit(hero.position,dt,snap)
	court.frame()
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
	if phase in DIRECTED:director.directed_seconds+=dt
	elif phase in ["signal","attack"] or (phase=="perimeter" and perimeter.live) or (is_walking() and (raw.length()>.04 or hero.rolling or not steer_to.is_empty())):
		director.played_seconds+=dt
	if phase=="ward":
		if line_watch.started and line_watch.wrong<2:director.played_seconds+=dt
		if absf(raw.x)>.53:choose_lane(int(signf(raw.x)))
	else:advance_hero(dt,raw)
	# Keep interceptions continuous on slow frames while updating actors
	# only once per render. Never carry a failed pass into its retry.
	var left:=dt
	while left>.000001:
		var slice:=minf(left,1./60.)
		step_combat(slice)
		left-=slice
	update_goal()
	actors(dt)
	frame(dt)

# When the sixth dawn comes the first threat is falling debris over the
# fire. The two brothers take the cords of the reed screens on either
# bank. Crossing one signal with another puts both brothers into play.
class WatchLine:
	const FORM=preload("res://mithila/space/dandaka/carving.gd")
	const GOLD:=Color("eeb052")
	const BARK:=Color("6e492e")
	const TWINE:=Color("c98b54")
	const REED:=Color("9c853f")
	const CORD:=Color("fff0ba")
	const PITS:=[Vector3(-2.921,.0,60.31),Vector3(2.921,.0,60.31)]
	const FIRE:=Vector3(.0,1.128,62.34)
	const SETS:=[[0],[1],[0,1],[1,0],[1,1,0],[0,1,0,1]]
	const NAMES:=["Terrace","River"]
	var w
	var root:Node3D
	var shade:=[]
	var poles:=[]
	var ribbons:=[]
	var stones:=[]
	var stage:=0
	var passed:=0
	var chances:=0
	var result:=[]
	var offered:=[]
	var chosen:=-1
	var current:=-1
	var path:=0
	var left_stamp:=-1.
	var held:=[.0,.0]
	var status:=""
	var notice:=.0
	var warned:=false
	var scout:=-1
	var wrong:=0
	var beam:=.0
	var delay:=.0
	var saved:=0
	var pause:=.0
	var strength:=.0
	var action_time:=.0
	var until:=.0
	var lap:=.0
	var fading:=false
	var overhead:=false
	var enabled:=true
	var clean:=true
	var first:=0
	var started:=false
	var reporting:=false
	var seconds:=.0
	var completed:=false
	var clue:Vector3
	var resets:=0

	func load_seed(data:Dictionary,late:bool,goal:bool) -> void:
		var mark:Dictionary=data.get("watchline",{})
		enabled=not goal and (not late or not mark.is_empty())
		completed=mark.get("done",false)
		stage=clampi(int(mark.get("stage",0)),0,SETS.size())
		first=int(mark.get("first",0))
		saved=int(mark.get("saved",0))
		resets=int(mark.get("resets",0))
		result=mark.get("signs",[]).duplicate()
		if stage==SETS.size():completed=true

	func record() -> Dictionary:
		if not enabled:return {}
		return {"stage":stage,"done":completed,"first":first,"saved":saved,"resets":resets,"signs":result.duplicate()}

	func build(scene) -> void:
		w=scene
		if not enabled or completed or root:return
		root=Node3D.new()
		w.court.root.add_child(root)
		root.hide()
		var g:=FORM.new()
		for i in 2:
			var p:Vector3=PITS[i]
			var dir:=1. if i==0 else -1.
			var q:=p+Vector3(.0,2.091,.0)
			g.rod(p,q,.074,.049,BARK,7)
			g.rod(q,q+Vector3.UP*.673,.038,.034,GOLD,6)
			g.oval(q+Vector3.UP*.681,Vector3(.093,.144,.091),GOLD,7)
			var fabric:=FORM.new()
			for j in 7:
				var h:=j*.081
				fabric.rod(Vector3(0.,h,0.),Vector3(-dir*(.937-.041*j),h-.117,.071),.05,.051,Color("c62d28") if j not in [0,6] else GOLD,6)
			ribbons.append(fabric.finish(root,q+Vector3.UP*.091))
			var at:=Vector3(-dir*1.467,1.407,61.061)
			var joint:=Node3D.new()
			root.add_child(joint)
			joint.position=at
			shade.append(joint)
			var canopy:=FORM.new()
			for j in 12:
				var z:=j*.158-.866
				var a:=Vector3(.0,.0,z)
				canopy.rod(a,a+Vector3(1.642*dir,.0,.0),.084,.073,REED if j%3 else TWINE,6)
			for j in 4:
				var x:=dir*.512*j
				canopy.rod(Vector3(x,.016,-1.),Vector3(x,.016,1.),.041,.044,CORD,5)
			canopy.finish(joint)
			for s in [-1.,1.]:
				var foot:=at+Vector3(.0,-1.407,s*.916)
				g.rod(foot,foot+Vector3.UP*1.461,.058,.057,BARK,7)
				g.rod(foot+Vector3.UP*1.413,q,.029,.029,TWINE,6)
			var hand:Vector3=Vector3(-3.364 if i==0 else 3.118,.91,65.019)
			hand.y+=w.field.rise(hand.x)
			g.rod(hand-Vector3.UP*.914,hand+Vector3.UP*.241,.074,.061,BARK)
			g.rod(hand+Vector3.UP*.191,q+Vector3.UP*.151,.021,.021,TWINE,5)
			poles.append(hand)
		g.finish(root)
		for i in 7:
			var piece:=FORM.new()
			var k:=.183 if i==0 else .049+.027*(i%3)
			piece.oval(Vector3.ZERO,Vector3(k,k*.873,k*.792),Color("5b3325") if i%2==0 else Color("9e5439"),7)
			piece.rod(Vector3.ZERO,Vector3(.041,.014,-k*1.991),k*.49,.016,Color("ed8852"),5)
			stones.append(piece.finish(root))

	func begin() -> void:
		root.show()
		if stage==0:first=0 if w.upper else 1
		w.state("ward")
		w.lane=-1 if w.upper else 1
		w.hero.stop()
		w.brother.stop()
		w.hero.position=w.field.on_floor(Vector2(-4.217 if w.upper else 3.877,65.617))
		w.brother.position=w.field.on_floor(Vector2(3.877 if w.upper else -4.217,65.617))
		for who in [w.hero,w.brother]:who.rotation.y=PI
		w.view.manual_camera=false
		w.view.hold()
		w.view.resume_render()
		w.interact_lock=.167
		held=[.0,.0]
		resets=maxi(0,resets)
		w.text_time=.0
		w.toast_clock=.0
		started=false
		start_set()

	func start_set() -> void:
		offered.clear()
		for place in SETS[stage]:offered.append((int(place)+first)%2)
		passed=0
		chances=0
		pause=.0
		clear_run()
		if stage==0:
			status="Guard your side. Signal Rama to take the other cord."
			notice=4.61

	func clear_run() -> void:
		current=offered[passed]
		chosen=-1
		beam=.0
		strength=.0
		action_time=.0
		reporting=false
		fading=false
		overhead=false
		warned=false
		seconds=3.194 if stage<2 else 2.771 if stage<4 else 2.394
		seconds+=1.261 if w.patient else .0
		seconds*=CHALLENGE.reaction(w)
		seconds+=minf(1.481,.497*wrong)
		started=stage!=0 or passed!=0
		for stone in stones:stone.hide()
		clue=PITS[current]+Vector3.UP*2.494

	func choose(value:int) -> void:
		if value!=0:w.lane=clampi(value,-1,1)
		if not started:started=true

	func respond() -> void:
		if pause>.0 or fading or reporting:return
		if not started:
			started=true
			notice=.0
			return
		var pick:=0 if w.lane<0 else 1
		if strength<.211:
			status="Wait for the first clod to rise above the trees."
			notice=1.417
			return
		if current!=pick:
			chances+=1
			status="The other flag is moving."
			notice=1.013
			held[pick]=.471
			w.fx("promise-timbers",-14.,.891)
			return
		chosen=pick
		action_time=.681
		held[pick]=1.471
		w.fx("promise-timbers",-11.,1.093 if pick==0 else .974)
		overhead=pick==first
		notice=.0

	func step(dt:float) -> void:
		if completed or not enabled:return
		pause=maxf(.0,pause-dt)
		notice=maxf(.0,notice-dt)
		action_time=maxf(.0,action_time-dt)
		for i in 2:
			held[i]=maxf(.0,held[i]-dt)
			var sign_x:=1. if i==0 else -1.
			var flag:MeshInstance3D=ribbons[i]
			var screen:Node3D=shade[i]
			var is_open:bool=held[i]>.0
			var pull:=1. if is_open else .0
			flag.rotation.z=sign_x*(.13*sin(w.clock*4.14+i)+(.32*sin(w.clock*8.441) if current==i and started and not fading else .0))
			screen.rotation.z=lerpf(screen.rotation.z,sign_x*lerpf(-1.367,.313,pull),1.-exp(-14.817*dt))
		if not started:return
		if reporting:
			delay-=dt
			if delay<=.0:
				if stage>=SETS.size():
					completed=true
					root.hide()
					w.finish_line_watch()
				else:start_set()
			return
		if fading:
			delay-=dt
			if delay<=.0:clear_run()
			return
		if pause>.0:return
		beam+=dt
		if wrong>=2 and chosen<0 and beam>seconds*.619:beam=seconds*.619
		if chosen==current:beam+=dt*1.237
		strength=clampf(beam/seconds,.0,1.)
		if strength>.18 and not warned:
			warned=true
			w.fx("promise-flight",-12.,.7+.071*current)
		var a:=Vector3(-8.231 if current==0 else 8.131,3.217,50.191)
		var b:=FIRE+Vector3(-.947 if current==0 else .923,.421,-.663)
		var t:=smoothstep(.143,1.,strength)
		var aim:=a.lerp(b,t)+Vector3.UP*3.833*sin(t*PI)
		clue=aim
		for i in stones.size():
			var piece:Node3D=stones[i]
			var spread:=Vector3(cos(i*3.714),sin(i*7.81),.613*sin(i*4.413))
			piece.visible=strength>.156
			piece.position=aim+spread*(.691 if i else .0)*sin(PI*t)
			piece.rotation=Vector3(w.clock*4.673+i,i*.7,strength*5.971)
		if strength>=1.:contact(b)

	func contact(at:Vector3) -> void:
		for stone in stones:stone.hide()
		fading=true
		if chosen!=current:
			resets+=1
			wrong+=1
			if wrong>=2:w.lane=-1 if current==0 else 1
			status="Signal as the flag dips. Rama has caught this one."
			notice=2.3
			held[current]=.871
			w.court.scatter(at,Color("edbd6c"))
			w.fx("promise-timbers",-8.,.734)
			delay=.89
			return
		wrong=0
		w.court.scatter(at,Color("aa6a42"))
		w.fx("promise-peg",-9.,.764)
		passed+=1
		saved+=1
		result.append(current)
		delay=.343
		if passed<offered.size():return
		reporting=true
		stage+=1
		delay=1.373 if stage<SETS.size() else 1.151
		if stage==2:
			status="Both sides now. Watch the order of the flags."
			notice=3.033
		elif stage==4:
			status="They are dividing their attack. Keep both cords ready."
			notice=2.69
		elif stage==SETS.size():
			status="The wind shifts. The larger stones are coming."
			notice=1.137
		w.checkpoint()

	func acting(dt:float) -> void:
		for i in 2:
			var player=w.hero if i==first else w.brother
			var point:Vector3=poles[i]
			var dir:Vector3=point-player.position
			var lifting:bool=held[i]>.0
			var angle:=atan2(dir.x,dir.z) if lifting else PI
			player.rotation.y=lerp_angle(player.rotation.y,angle,1.-exp(-9.733*dt))
			player.acting("promise/Indicate" if lifting else player.rest_clip,dt,w.age,w.clock,{},.0,"resolve",clue)
		w.sage.walk(Vector3.ZERO,dt,w.FIELD.EDGE,w.clock,{},.0,FIRE)
		w.carry(w.hero,w.archery.bow,dt)
		w.carry(w.brother,w.brother_bow,dt)
		for id in w.COMPANY:w.view.sync_shadow(id)

	func render(dt:float,cut:bool) -> void:
		var aim:=FIRE+Vector3.UP*1.196
		var eye:=Vector3(.0,4.714,72.137)
		w.view.frame(eye,aim,55.,dt,cut)

	func prompt() -> String:
		if not started:return "Take the cord"
		if chosen>=0 or reporting or fading:return ""
		return "Raise screen" if (w.lane<0)==(first==0) else "Signal Rama"

	func instruction() -> String:
		if notice>.0:return status
		if not started:return "Choose your side. Rama takes the other."
		if reporting:return "The fire is safe."
		if chosen==current:return "Hold the screen until the shower passes."
		return "Guard the terrace on the left." if current==0 else "Guard the river on the right."

	func hud(g) -> void:
		var mid:=Vector2(g.size.x*.5,g.size.y*.214)
		var width:=289.
		var start:=mid-Vector2(width*.5,5.)
		g.draw_rect(Rect2(start,Vector2(width,9.)),Color("121b16ce"))
		g.draw_rect(Rect2(start+Vector2(width*.211,.0),Vector2(width*.789,9.)),Color("82552edc"))
		g.draw_rect(Rect2(start,Vector2(width*strength,9.)),g.MINT if chosen==current else g.GOLD)
		for i in 6:
			g.diamond(mid+Vector2((i-2.5)*23.,24.),6.,g.MINT if i<stage else g.MUTED,i<stage)
		if started and not reporting and not fading:
			var p:Vector2=w.project(PITS[current]+Vector3.UP*2.98)
			g.text_ink(NAMES[current],p,20,g.GOLD,188.,true)
			g.diamond(p+Vector2(.0,17.),7.,g.GOLD,true)
