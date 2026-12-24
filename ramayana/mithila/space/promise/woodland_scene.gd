extends "res://mithila/space/promise/forest_bow.gd"

# The two bookends of the journey use the normal director, travel
# camera and body rigs. Local retries never rebuild the set or cast.
const FIELD=preload("res://mithila/space/promise/woodland_road.gd")
const OVERLAY=preload("res://mithila/space/promise/woodland_guide.gd")
var field:=FIELD.new()
var family:=preload("res://mithila/space/kosala/family.gd").new()
var hands:=preload("res://mithila/space/kosala/grip.gd").new()
var props:Dictionary={}
var roster:Dictionary={}
var age:=.0
var end_leg:=0
var pause_at:=-1.
var destination:=Vector2.ZERO
var stage:=Node3D.new()

func cast_list() -> Dictionary:return {}
func cues(_canvas) -> void:pass
func verb() -> String:return ""
func note() -> String:return ""
func dress() -> void:pass
func compose(_dt:float) -> void:pass
func perform(_dt:float) -> void:pass
func restart_phase() -> void:pass
func is_walking() -> bool:return ready_to_play and phase=="approach"
func can_point_walk() -> bool:return is_walking()
func press_anywhere() -> bool:return false
func step_id() -> int:return leg

# Keep the loaded silhouette, body, veil and sari rig on the same costume.
func outfit_for(role:String) -> String:
	return "wedding" if area=="homeward" and role=="sita" else FILES.costume(role)

func begin(owner_director,id:String) -> void:
	director=owner_director
	area=id
	touch=director.force_touch or DisplayServer.is_touchscreen_available()
	paths=field
	roster=cast_list()
	var save:Dictionary=director.route_data
	if save.get("area","")==id:leg=clampi(int(save.get("leg",0)),0,end_leg)
	add_child(view)
	view.make(director,"road")
	view.picture.hide()
	view.clear_party=true
	district.attach(view,id,field.clearing(id))
	district.crowd.paths=paths
	district.crowd.party=view.actors
	district.root.add_child(stage)
	guide=OVERLAY.new()
	add_child(guide)
	guide.build(self)
	var required:=FILES.walk_assets("ford",false)
	for role:String in roster.values():
		var list:=FILES.files(role,outfit_for(role))
		list.append(FILES.silhouette_path(list[0]))
		for path in list:
			if not required.has(path):required.append(path)
	props.hands=hands
	family.w=self
	director.resources.need(required)
	director.audio.request_music("promise-breeze")
	checkpoint()

func chapter_heading() -> String:return "I     /     THE JOURNEY"

func prepare() -> void:
	loading=director.resources.failure("film")
	if loading!="":
		guide.failure("Could not load the road. Pause to retry, or skip the scene.")
		return
	var steps:=roster.size()
	guide.progress(.56*director.resources.progress("film")+.43*build_step/(steps+6.))
	if not director.resources.ready():return
	var cache:Dictionary=director.resources.active
	if build_step==0:district.prepare(cache)
	elif build_step<=steps:
		var id:String=roster.keys()[build_step-1]
		district.character(id,cache,"" if id==roster[id] else roster[id],outfit_for(roster[id]))
		view.actors[id].show()
	elif build_step==steps+1:
		hero=view.actors.rama
		hero.walk_clearance=field
		hero.controlled=true
		brother=view.actors.lakshmana
		archery.w=self
		archery.hero=hero
		archery.shaft_ink=FINISH.paint(view.pigments.sunset)
		dress()
		district.birds.arrive(district.root,"ford",field,true)
	elif build_step==steps+2:
		restart_phase()
		view.frame_orbit(hero.position,.0,true)
		render(.0)
	elif build_step<=steps+5:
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

func checkpoint() -> void:
	current_checkpoint={"area":area,"leg":leg}
	director.route_data=current_checkpoint.duplicate(true)
	director.save_checkpoint()

func reset_scene() -> void:
	cancel_draw()
	press_at=Vector2.INF
	steer_to.clear()
	view.hold()
	view.resume_render()
	hands.restore()
	family.restore()
	for body in view.actors.values():
		body.stop()
		body.roll_until=.0
		body.brace_until=-1.
		body.mobility.reset()
	view.manual_camera=false
	text_time=.0
	toast_clock=.0
	guide.confirm_until=-1.
	age=.0

func set_part(next:String) -> void:
	phase=next
	age=.0
	interact_lock=.207
	steer_to.clear()
	guide.confirm_until=-1.
	toast_clock=.0
	text_time=.0

func change(next:String,step:int) -> void:
	set_part(next)
	if leg!=step:
		leg=step
		checkpoint()

func walk_to_mark() -> void:
	goal=destination
	steer_to=field.route(at(),goal)
	stuck_for=.0

func roll() -> void:
	if not is_walking():return
	var axis:=view.axes(direction())
	if hero.start_roll(axis,FIELD.EDGE,clock):
		steer_to.clear()
		fx("promise-tumble",-11.)
	elif hero.brace_until>clock:toast("No room to roll.",.81)

func face_threat() -> void:
	if not is_walking():return
	var d:=destination-at()
	hero.rotation.y=atan2(d.x,d.y)
	view.recenter()

func move(dt:float) -> void:
	var raw:=direction()
	if raw.length()>.07:steer_to.clear()
	var run:=view.sprinting(raw)
	var speed:Vector3=view.axes(raw)*(hero.SPRINT if run else 1.89)
	if not steer_to.is_empty():speed=destination_velocity(dt)
	var before:Vector3=hero.position
	hero.walk(speed,dt,FIELD.EDGE,clock)
	if hero.step_side!="":
		district.footfalls.land(hero,true,area)
		fx("leaf-step",-21. if run else -24.)
	if hero.rolling or hero.position.distance_squared_to(before)>.00001:director.played_seconds+=dt
	step_sum+=hero.position.distance_to(before)

func gaze(body,where:Vector3,dt:float,take:String="",mood:="warm",duration:=-1.) -> void:
	var clip:String=body.rest_clip if take.is_empty() else take
	body.acting(clip,dt,age if duration<.0 else duration,clock,{},.0,mood,where,take.is_empty())

func place_at(body,spot:Vector3,yaw:float) -> void:
	body.position=spot
	body.rotation.y=yaw

func render(dt:float) -> void:
	target_point=destination
	distance=at().distance_to(destination)
	target={"task":phase,"title":page_name(),"x":destination.x,"z":destination.y}
	compose(dt)
	for id in view.actors:
		view.shadow_planes[id].visible=view.quality==0 and view.actors[id].visible
		if view.actors[id].visible:view.sync_shadow(id)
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
	interact_lock-=dt
	text_time-=dt
	age+=dt
	hands.restore()
	family.restore()
	if is_walking():move(dt)
	perform(dt)
	if not skipped:render(dt)
