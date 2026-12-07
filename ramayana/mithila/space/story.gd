extends Control

const SPACE:=preload("res://mithila/space/world.gd")
const FILES:=preload("res://mithila/space/assets.gd")
const PAIR:=preload("res://scripts/paired_performance.gd")
var director
var view
var viewport: SubViewport
var actors: Dictionary={}
var location:=""
var line_index:=-1
var active:=false
var held_frame:=false
var since_pose:=0.
var clock:=0.
var resume_clock:=0.
var gate_view_drawn:=false
var opening_submitted:=false
var opening_presented:=false
var road_note:=""
var coverage:=-1
var touch_forward:=false
var touch_back:=false
var gate:=false
var departing:=false
var departure_time:=0.
var world_time:=0.

func attach(owner_director) -> void:
	director=owner_director
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func shot(id: String,line: int) -> void:
	if location!=id:
		if is_instance_valid(view):
			remove_child(view)
			view.queue_free()
		location=id
		line_index=-1
		coverage=-1
		active=false;opening_presented=false;opening_submitted=false
		gate_view_drawn=false
		world_time=0.;gate=false;road_note="";departing=false;departure_time=0.
		view=SPACE.new()
		add_child(view)
		view.make(director,id)
		viewport=view.viewport
		view.picture.hide()
		actors=view.actors
		director.resources.need(FILES.needs(id))
	view.resume_render()
	if line!=line_index:
		line_index=line
		clock=0.
		for actor in actors.values(): actor.face_acting.cue()

func prepare_opening(dt: float) -> bool:
	if opening_presented: return true
	if not director.resources.ready(): return false
	if not view.prepared:
		view.build(director.resources.active)
		return false
	if not opening_submitted:
		if location=="road" and not gate_view_drawn and DisplayServer.get_name()!="headless":
			# A reverse angle exposes the river and gate materials before the first interactive pan.
			# The establishing painting stays on screen until the actual opening camera has drawn.
			view.camera.position=Vector3(.3,3.1,11.)
			view.camera.look_at(Vector3(0.,1.1,-2.5),Vector3.UP)
			view.camera.fov=83.
			view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
			opening_submitted=true
			RenderingServer.frame_post_draw.connect(gate_drawn.bind(view),CONNECT_ONE_SHOT)
			return false
		active=true
		compose(.0,.0,.0,true)
		view.render(dt)
		opening_submitted=true
		if DisplayServer.get_name()=="headless": first_drawn()
		else: RenderingServer.frame_post_draw.connect(first_drawn.bind(view),CONNECT_ONE_SHOT)
	return opening_presented

func gate_drawn(expected) -> void:
	if expected==view:
		gate_view_drawn=true
		opening_submitted=false

func first_drawn(expected=null) -> void:
	if expected!=null and expected!=view: return
	opening_presented=is_visible_in_tree()
	opening_submitted=opening_presented
	if opening_presented: view.picture.show()

func tick(dt: float,total: float,line_seconds: float) -> void:
	if not active: return
	world_time+=dt;clock+=dt
	compose(minf(dt,.085),total,line_seconds,false)
	view.render(dt)
	since_pose=0.

func compose(dt: float,total: float,line_seconds: float,first: bool) -> void:
	var speaker: String=str(director.STORY.SCENES[location][4][line_index][0]).to_lower()
	var voice: Dictionary=director.audio.performances.get(location+"-"+str(line_index),{})
	var speech_time: float=director.audio.speech.get_playback_position() if director.audio.speech.playing else line_seconds
	if location=="road":
		road(dt,total,speaker,voice,speech_time,first)
	elif location=="wedding":
		wedding(dt,total,speaker,voice,speech_time,first)
	else:
		court(dt,total,speaker,voice,speech_time,first)

func road(dt: float,total: float,speaker: String,voice: Dictionary,speech_time: float,first: bool) -> void:
	var hero=actors.rama
	var raw: Vector2=view.movement()
	raw.y+=float(touch_back)-float(touch_forward)
	var sprint:=Input.is_physical_key_pressed(KEY_SHIFT)
	var wish: Vector3=view.axes(raw.limit_length(1.))*(2.77 if sprint else 1.70)
	var listener_partner: String = "vishvamitra" if speaker == "rama" else speaker
	var gaze: Vector3 = actors[listener_partner].eye_position()
	hero.spoken_line=line_index if speaker=="rama" else -1
	hero.walk(wish,dt,SPACE.ROAD_BOUNDS,total,voice if speaker=="rama" else {},speech_time,gaze)
	view.sync_shadow("rama")
	if hero.step_side!="": director.audio.effect("leaf-step",-22. if sprint else -25.,1.04 if hero.step_side=="l" else .95)
	var to_gate: Vector3=(Vector3(0.,0.,-8.6)-hero.position).normalized()
	var across:=Vector3(-to_gate.z,0.,to_gate.x)
	for id: String in ["lakshmana","vishvamitra"]:
		var companion=actors[id]
		var offset: Vector3=(-across*1.12-to_gate*.94) if id=="lakshmana" else (across*.91+to_gate*2.12)
		var mark: Vector3=hero.position+offset
		mark.x=clampf(mark.x,-2.88,2.9);mark.z=clampf(mark.z,-7.95,10.85)
		var gap: Vector3=mark-companion.position
		var speed:=minf(2.96,gap.length()*1.82) if gap.length()>.13 else 0.
		var follow: Vector3=gap.normalized()*speed
		var sample_dt: float=view.performance_delta(id,dt,speaker==id)
		if sample_dt<0.: continue
		companion.spoken_line=line_index if speaker==id else -1
		companion.walk(follow,sample_dt,SPACE.ROAD_BOUNDS,total,voice if speaker==id else {},speech_time,hero.eye_position() if speed<.45 else Vector3.INF)
		view.sync_shadow(id)
	view.sync_staff()
	gate=hero.position.z< -6.85 and absf(hero.position.x)<2.8
	var note:="At the gates of Mithila" if gate else "Follow the road to the palace gate"
	if road_note!=note:
		road_note=note
		director.hud.road_instruction(note)
	if not view.manual_camera and (not departing or departure_time<1.75):
		if raw.length()>.05 or world_time>2.45: departing=true
		if departing: departure_time+=dt
		view.orbit_input(dt)
		var cut:=smoothstep(0.,1.75,departure_time)
		var angle:=lerpf(2.32,.08,cut)
		var focus: Vector3=hero.position+Vector3.UP*lerpf(1.25,1.08,cut)+Vector3(.09,0,0)
		var eye:=focus+Vector3(sin(angle)*3.05,lerpf(.34,.61,cut),cos(angle)*3.05)
		view.frame(view.clear_sight(focus,eye),focus,lerpf(42.,48.,cut),dt,first)
	else: view.frame_orbit(hero.position,dt,first)

func court(dt: float,total: float,speaker: String,voice: Dictionary,speech_time: float,first: bool) -> void:
	var talking: String=speaker if actors.has(speaker) else "janaka"
	for id: String in actors:
		var actor=actors[id]
		var subject:=id==speaker
		var clip: String=actor.rest_clip
		var pose_time:=clock
		if location=="thunder" and line_index==0:
			if id=="rama": clip="chapter/ReturnTheBow"
			elif id in ["janaka","sita"]:
				clip="chapter/Witness"+id.capitalize()
				pose_time+=4.96
		elif subject:
			clip={"janaka":"chapter/Welcome" if line_index==0 else "chapter/KeepTheBow","rama":"chapter/Answer","vishvamitra":"chapter/RestVishvamitra","sita":"chapter/SitaInCourt"}.get(id,"Speak")
		var listener: String=("janaka" if talking=="rama" else "rama") if id==talking else talking
		var focus: Vector3=actors[listener].eye_position()
		var sample_dt: float=view.performance_delta(id,dt,subject or location=="thunder" and line_index==0 and id=="rama")
		if sample_dt<0.: continue
		actor.acting(clip,sample_dt,pose_time,total,voice if subject else {},speech_time,"wonder" if location=="thunder" and line_index==0 else "warm",focus,clip==actor.rest_clip or clip=="Speak")
		view.sync_shadow(id)
	view.sync_staff()
	if location=="thunder":
		var palm: Vector3=view.bow.to_local(actors.rama.palm(true,true))
		view.bow.at_rest_after_break(clock if line_index==0 else 3.5,palm)
	if view.manual_camera:
		view.frame_orbit(actors[talking].position,dt,first)
		return
	view.orbit_input(dt)
	var eye: Vector3
	var focus: Vector3
	var lens:=39.
	var beat:=smoothstep(.25,3.6,clock)
	if line_index==0 and (clock<2.1 or location=="thunder"):
		eye=Vector3(3.11,1.62,4.04).lerp(Vector3(2.78,1.46,3.68),beat)
		focus=Vector3(-.72,.99,-.78)
		lens=43.
	else:
		var lead=actors[talking]
		var forward: Vector3=lead.global_basis.z.normalized()
		var right: Vector3=lead.global_basis.x.normalized()
		eye=lead.position+forward*(2.83-.20*beat)+right*.94+Vector3.UP*1.57
		focus=lead.position+Vector3.UP*1.23+right*.12
		lens=37.
	var take:=line_index+1
	if line_index==0 and (clock<2.1 or location=="thunder"): take=0
	frame_performance(take,eye,focus,lens,dt,first)

func frame_performance(take: int,eye: Vector3,focus: Vector3,lens: float,dt: float,opening: bool) -> void:
	# A cut across the court preserves the eyeline; the dolly within a shot stays continuous.
	var cut:=opening or coverage!=take
	coverage=take
	view.frame(eye,focus,lens,dt,cut)

func wedding(dt: float,total: float,speaker: String,voice: Dictionary,speech_time: float,first: bool) -> void:
	for id: String in actors:
		var actor=actors[id]
		var partner=actors["sita" if id=="rama" else "rama"]
		var subject:=speaker==id
		var clip: String=actor.rest_clip
		if line_index==3 and id!="janaka": clip="chapter/"+("GiveHand" if id=="sita" else "TakeHand")
		elif subject and id=="rama": clip="chapter/Answer"
		var sample_dt: float=view.performance_delta(id,dt,subject or line_index==3 and id!="janaka")
		if sample_dt<0.: continue
		var gaze: Vector3=partner.eye_position()
		if line_index==3 and id!="janaka":
			var regard:=smoothstep(.11,.97,clock)*(1.-smoothstep(2.50,4.35,clock))
			gaze=gaze.lerp((actor.palm(false)+partner.palm(false))*.5,regard)
		actor.acting(clip,sample_dt,clock,total,voice if subject else {},speech_time,"vow" if line_index==3 else "tender",gaze,clip==actor.rest_clip or clip=="Speak")
		view.sync_shadow(id)
	if view.manual_camera:
		view.frame_orbit(Vector3.ZERO,dt,first)
		return
	view.orbit_input(dt)
	var beat:=smoothstep(0.,4.,clock)
	var eye:=Vector3(1.38,1.61,3.36)
	var focus:=Vector3(0.,1.08,-.01)
	var lens:=41.
	if line_index==0:
		eye=Vector3(-2.33,1.70,4.35).lerp(Vector3(-1.80,1.59,3.95),beat)
		focus=Vector3(0.,.98,-.39)
	elif line_index==3:
		eye=Vector3(.21,1.46,2.40).lerp(Vector3(.38,1.42,2.19),beat)
		focus=Vector3(0.,1.28,.08)
		lens=37.
	elif speaker=="sita":
		eye=Vector3(1.1,1.52,2.38);focus=actors.sita.position+Vector3.UP*1.27
	else:
		eye=Vector3(-1.12,1.54,2.47);focus=actors.rama.position+Vector3.UP*1.31
	frame_performance(line_index,eye,focus,lens,dt,first)

func reached_gate() -> bool: return gate

func set_road_touch(direction: int,pressed: bool) -> void:
	if direction>0: touch_forward=pressed
	else: touch_back=pressed

func handle_input(event: InputEvent) -> void:
	if not active or not view: return
	if (event is InputEventKey and event.pressed and event.keycode==KEY_V) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_RIGHT_STICK):
		view.recenter()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT: view.hand_drag=event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			view.zoom_by(-1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.)
	elif event is InputEventMouseMotion and view.hand_drag and event.device!=InputEvent.DEVICE_ID_EMULATION:
		view.look(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if event.position.y<118 or director.hovered_button(): return
			if event.double_tap and event.position.x>director.hud.root.size.x*.5:
				view.recenter()
				return
			if event.position.x>director.hud.root.size.x*.50 and view.orbit_finger<0: view.orbit_finger=event.index
			elif location=="road" and view.move_finger<0:
				view.move_finger=event.index
				view.touch_origin=event.position
		else:
			if view.orbit_finger==event.index: view.orbit_finger=-1
			if view.move_finger==event.index:
				view.move_finger=-1
				view.touch_axes=Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index==view.orbit_finger: view.look(event.relative)
		elif event.index==view.move_finger: view.touch_axes=((event.position-view.touch_origin)/70.).limit_length(1.)

func clear_input() -> void:
	touch_forward=false;touch_back=false
	if view:
		view.hold()
		if actors.has("rama"): actors.rama.stop()

func apply_quality(tier: int) -> void:
	if view: view.apply_quality(tier)
