extends Control

const GATE=preload("res://mithila/space/promise/gate_road.gd")
const FILES=preload("res://mithila/space/assets.gd")
const WORLD=preload("res://mithila/space/world.gd")
const GARDENS=preload("res://mithila/space/promise/district.gd")
const PATHS=preload("res://mithila/space/promise/paths.gd")
const HUD=preload("res://mithila/space/promise/guide.gd")
const ACT=preload("res://mithila/space/promise/blocking.gd")
const NAMES:={"ford":"The river crossing","city":"The procession","court":"The palace gardens","vigil":"The wedding road"}
const NEXT:={"ford":"city","city":"court","court":"janaka","vigil":"wedding"}
const MUS:={"ford":"breeze","city":"breeze","court":"breeze","vigil":"lights"}
const REACH:=2.57
var archery:=preload("res://mithila/space/promise/archery.gd").new()
var district:=GARDENS.new()
var paths:=PATHS.new()
var view:=WORLD.new()
var acting:=ACT.new()
var guide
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
var voiced_last_frame:=false
var acting_clock:=0.
var after_time:=0.
var message:=""
var toast_clock:=0.
var route:=PackedVector2Array()
var inlays
var show_map:=false
var arrows:=true
var last_position:=Vector2.INF
var plan_time:=0.
var interact_lock:=.0
var checkpoint_pos:=Vector2.ZERO
var crossing:=0
var current_checkpoint: Dictionary={}
var return_heading:=PI
var stitch
var city_silk:ShaderMaterial
var lights
var welcome:=preload("res://mithila/space/promise/guest_water.gd").new()
var crossing_party:=preload("res://mithila/space/promise/river_party.gd").new()
var market:=preload("res://mithila/space/promise/street_help.gd").new()
var reveal:=preload("res://mithila/space/promise/flow.gd").new()
var guide_time:=0.
var footpath:=PackedVector3Array()
var manual_move:=Vector2.ZERO
var test_move:=false
var press_at:=Vector2.INF
var steer_to:=PackedVector2Array()
var guided_goal:=Vector2.INF
var last_detour:=Vector2.INF
var goal:=Vector2.INF
var stuck_for:=0.
var solved_here: Dictionary={}
var step_sum:=0.
var optional_range:=false
var return_pose:=Transform3D.IDENTITY
var saved_camera:=Vector3.ZERO
var current:AudioStreamPlayer
var next_call:=randf_range(5.,11.)
var bird_call:=randi_range(0,3)

func listen(dt:float)->void:
	if current:
		var bank:=INF
		for span in district.layout.water:
			bank=minf(bank,absf(hero.position.z-clampf(hero.position.z,span[0],span[1])))
		var gain:float=(1.-smoothstep(.0,14.,bank))*(.08 if phase=="scene" or phase=="reveal" else .2)
		current.volume_linear=lerpf(current.volume_linear,gain,1.-exp(-3.*dt))
	if area not in ["ford","court"] or phase!="roam":return
	next_call-=dt
	if next_call<=0.:
		bird_call=(bird_call+randi_range(1,3))%4
		director.audio.effect("promise-chirp%d"%bird_call,randf_range(-20.,-15.),randf_range(.93,1.05))
		next_call=randf_range(11.,26.)

func begin(owner_director,id: String) -> void:
	director=owner_director
	area=id
	touch=director.force_touch or DisplayServer.is_touchscreen_available()
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	book=JSON.parse_string(FileAccess.get_file_as_string("res://voices/procession.json"))
	rows=data.routes[id]
	var layout: Dictionary=data.maps["city" if id=="vigil" else id]
	var saved: Dictionary=director.route_data
	GATE.open(area,layout,rows,saved)
	if area=="vigil":
		lights=preload("res://mithila/space/promise/wedding_lights.gd").new()
		lights.configure(rows,saved)
		lights.clear_lane(layout)
	var resuming: bool=saved.get("area","")==area
	# Steps are stable across chapter revisions. Resume a retired stop at the
	# next story beat without losing the saved position or a drained channel.
	var step:=int(saved.get("leg",0)) if resuming else 0
	while leg<rows.size()-1 and rows[leg].step<step: leg+=1
	crossing=int(saved.get("crossing",0)) if resuming else 0
	if area=="ford":
		# The first stop used to force the range. Both new entries and old
		# practice saves now open beside it, facing the two crossings.
		if leg==0:leg=1
		crossing|=5
		if rows[leg].step>6: crossing|=2
	chosen=saved.get("choices",{}).duplicate()
	if area=="vigil" and chosen.get("welcome","")=="riders":welcome.advance_gate(rows)
	solved_here=saved.get("solved",{}).duplicate() if resuming else {}
	paths.build(id,layout,crossing)
	checkpoint_pos=Vector2(-22,-76) if area=="vigil" else Vector2(0,75.64 if area=="ford" else 78.)
	if resuming:
		var candidate:=Vector2(float(saved.get("x",checkpoint_pos.x)),float(saved.get("z",checkpoint_pos.y)))
		if candidate.is_finite() and paths.can_stand(candidate): checkpoint_pos=candidate
		return_heading=float(saved.get("heading",PI))
	elif area=="vigil": return_heading=0.
	add_child(view)
	view.make(director,"road")
	view.clear_party=true
	view.picture.hide()
	district.attach(view,id,layout)
	inlays=preload("res://mithila/space/kosala/trail.gd").new()
	inlays.build(self)
	district.crowd.paths=paths
	district.crowd.party=view.actors
	guide=HUD.new()
	add_child(guide)
	guide.build(self)
	director.resources.need(FILES.walk_assets(id))
	director.audio.request_music("promise-"+MUS[id])
	if not resuming: checkpoint()

func chapter_heading() -> String:return "M I T H I L A"
func page_name() -> String: return NAMES[area]
func at() -> Vector2: return Vector2(hero.position.x,hero.position.z) if hero else checkpoint_pos
func place(p: Vector2) -> Vector3: return Vector3(p.x,0,p.y)
func key_down() -> bool: return director.profile.held(KEY_E) or director.profile.held(KEY_SPACE)
func is_walking() -> bool: return phase=="roam" and not show_map

func checkpoint() -> void:
	director.route_data={"area":area,"leg":rows[leg].step,"choices":chosen.duplicate(),"crossing":crossing,
		"x":checkpoint_pos.x,"z":checkpoint_pos.y,"heading":return_heading,"solved":solved_here.duplicate()}
	director.save_checkpoint()

func drawing_opening() -> bool:
	if not view.programs.active:return false
	if not view.programs.advance(view):guide.progress(view.programs.progress())
	return true

func prepare() -> void:
	if drawing_opening():return
	if director.resources.failure("film")!="":
		guide.failure("An area could not load. Pause and retry the checkpoint.")
		return
	var total: int=FILES.COMPANY[area].size()
	# New arrivals stand by the invitation. A resume can also start on
	# the east bank itself. The checkpoint is stable during the rehearsal.
	var rehearse:=OS.has_feature("web") and area=="ford" and (
		checkpoint_pos.distance_to(Vector2(.0,78.))<5. or
		checkpoint_pos.distance_to(Vector2(archery.RANGE.LINE.x,78.))<5.)
	guide.progress(.66*director.resources.progress("film")+.34*float(build_step)/(total+(5. if rehearse else 3.)))
	if not director.resources.ready(): return
	if build_step==0:
		district.prepare(director.resources.active)
		if area=="city":
			GATE.paving(district.root)
			if float(rows[-1].z)>=GATE.OLD_SILK.y-.01:
				city_silk=GATE.blue_silk(district.root,float(rows[-1].z))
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
		if lights:lights.build(self)
		if area in ["city","vigil"]:market.build(self)
		if area=="court":
			stitch=preload("res://mithila/space/promise/gold_stitch.gd").new()
			stitch.build(self)
		if area=="ford":
			archery.build(self)
			reveal.passage.setup(district,bool(crossing&2))
			current=AudioStreamPlayer.new()
			add_child(current)
			var recording:=load("res://audio/promise-current.ogg") as AudioStreamOggVorbis
			recording.loop=true
			current.stream=recording
			current.volume_db=-65.
			current.play()
		choose_objective(true)
		district.birds.arrive(district.root,area,paths,area=="ford")
		preview.load_stage(self)
	elif rehearse and build_step==total+2:
		# Draw the held bow at the real firing line under the loading card.
		# The player has not opted into practice. Never start its timer,
		# advance a checkpoint, hide a companion on reveal or play a sound.
		preview.end(view)
		return_pose=hero.transform
		archery.begin(false)
		district.terraces.frame(view)
		view.render(.0)
	elif build_step==total+(3 if rehearse else 2):
		if rehearse:
			archery.end()
			archery.marks.clear()
			archery.hit.clear()
			hero.transform=return_pose
		else:preview.end(view)
		acting.update(.0,true)
		district.effects(.0,crossing,step_id())
		view.frame_orbit(hero.position,.0,true)
		district.terraces.frame(view)
		view.render(.0)
		view.programs.begin(view,guide.fill,.995)
	elif rehearse and build_step==total+4:
		# WebGL can present one frame behind the script. Submit the travel
		# camera once more before releasing the controls.
		view.picture.show()
		view.render(.0)
	else:
		view.resume_render()
		acting.portrait.plane.hide()
		view.picture.show()
		phase="roam"
		ready_to_play=true
		if area=="city":market.ready(self)
		if area=="ford":crossing_party.reopen(self)
		if area=="vigil":welcome.restore(self)
		guide.reveal()
		if area=="ford" and leg==1 and nearby_range()==1:
			message_for("Walk past the targets to the river, or stay to practise.",4.72)
	build_step+=1

func step_id() -> int:
	return int(rows[mini(leg,rows.size()-1)].step)

func choose_objective(first:=false) -> void:
	options=rows[leg].get("options",[rows[leg]])
	target_index=-1
	update_target()
	acting.change_cast(first)
	interact_lock=.31
	guide_time=0.

func nearest_option() -> int:
	distance=INF
	var pick:=-1
	for i in options.size():
		var p:=Vector2(options[i].x,options[i].z)
		var d:=at().distance_to(p)
		if d<distance:
			distance=d
			pick=i
	return pick

func update_target() -> void:
	var pick:=nearest_option()
	if pick!=target_index:
		target_index=pick
		target=options[pick]
		target_point=Vector2(target.x,target.z)
		last_position=Vector2.INF
		plan_time=0.
	if plan_time<=0. and last_position.distance_to(at())>.48:
		route=lights.trail(self,target_point) if lights else paths.route(at(),target_point)
		plan_time=.41
		last_position=at()

# Point to the accessible end of each crossing, even when walking
# there makes the direct distance to the final objective increase.
func ford_waypoint() -> Dictionary:
	if area!="ford" or options.size()!=1:return {}
	var p:=at()
	if step_id()==6 and p.y>23.7:
		var boats:bool=chosen.get("ford","")=="bridge"
		var exit_x:float=-33. if boats else 33.
		var approach:bool=p.y>=40. and absf(p.x-exit_x)>1.29
		return {"via":true,"x":exit_x,"z":41. if approach else 22.5,
			"action":"Cross the pontoon bridge" if boats else "Cross the stepping stones"}
	if step_id()==10:
		if p.y> -19.3:
			var approach:bool=p.y>=5. and absf(p.x-31.)>1.68
			return {"via":true,"x":31.,"z":6. if approach else -20.6,"action":"Cross the open causeway"}
		if p.y> -62.3:
			var approach:bool=p.y>= -48. and absf(p.x+22.)>1.68
			return {"via":true,"x":-22.,"z":-46.8 if approach else -63.5,
				"action":"Reach the northern crossing" if approach else "Cross to the city bank"}
	return {}

func guiding() -> bool:
	return guided_goal==goal and goal.is_finite() and not steer_to.is_empty()

func can_follow() -> bool:
	# The ford's two crossings, sluice and the wedding lamps require
	# deliberate movement. Beyond the sluice the north road is safe.
	if area not in ["city","court"] and not (area=="ford" and step_id()>6 and at().y<23.):return false
	return ready_to_play and is_walking() and arrows and distance>REACH and not hero.rolling and not welcome.active \
		and not crossing_party.active and options.size()==1 and nearby_range()==0

func follow_trail() -> void:
	if guiding():
		steer_to.clear()
		hero.stop()
		return
	var way:=paths.route(at(),target_point)
	if way.is_empty() or way[-1].distance_to(target_point)>REACH-.43:
		message_for("Move closer to the gold trail.")
		return
	steer_to=way
	goal=way[-1]
	guided_goal=goal
	last_detour=Vector2.INF
	stuck_for=.0

# A short tap/click on visible ground sets a destination. Dragging the
# view, tapping a button and double-tapping to recenter never issue a move.
func move_to_screen(screen:Vector2) -> void:
	if guide.hits_button(screen) or screen.y<115.: return
	var ray:Vector3=view.camera.project_ray_normal(screen*Vector2(view.viewport.size)/size)
	if ray.y>=-.04:return
	var eye:=view.camera.position
	var point:=eye-ray*(eye.y/ray.y)
	var p:=Vector2(point.x,point.z)
	if at().distance_to(p)>34. or not paths.can_stand(p): return
	var path:=paths.route(at(),p)
	if path.is_empty() or path[-1].distance_to(p)>.84: return
	goal=p
	guided_goal=Vector2.INF
	steer_to=path
	steer_to[-1]=goal
	stuck_for=0.

func destination_velocity(dt:float) -> Vector3:
	if test_move or steer_to.is_empty():return Vector3.ZERO
	if guiding() and (distance<=REACH-.46 or not arrows or target_point.distance_to(goal)>REACH):
		steer_to.clear()
		return Vector3.ZERO
	if hero.velocity.length()<.08: stuck_for+=dt
	else: stuck_for=0.
	if stuck_for>.51 and guiding() and at().distance_squared_to(last_detour)>4.:
		last_detour=at()
		var alternate:=paths.around_people(at(),goal)
		if not alternate.is_empty() and alternate[-1].distance_to(goal)<.3:
			steer_to=alternate
			stuck_for=.0
	if stuck_for>.8 or at().distance_to(goal)<.25:
		if guiding() and distance>REACH:message_for("The path is blocked. Step aside and try Follow trail again.")
		steer_to.clear()
		return Vector3.ZERO
	while steer_to.size()>1 and at().distance_to(steer_to[0])<.43:
		steer_to.remove_at(0)
	var vector:=steer_to[0]-at()
	var speed:=minf(hero.SPRINT,at().distance_to(goal)*3.4)
	if steer_to.size()>1:speed=minf(speed,maxf(1.25,vector.length()*2.))
	return place(vector.normalized())*speed

func roll()->void:
	if not is_walking() or not ready_to_play or welcome.active:return
	if hero.start_roll(view.axes(view.movement()),PATHS.LIMITS,clock):
		steer_to.clear()
		director.audio.effect("promise-tumble",-12.)

func toggle_map() -> void:
	if phase!="roam" or hero.rolling: return
	steer_to.clear()
	show_map=not show_map
	if current: current.stream_paused=show_map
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

func nearby_range()->int:
	if not ready_to_play or area!="ford" or leg==0 or phase!="roam":return 0
	if at().distance_to(Vector2(0,78))<3.3 or at().distance_to(Vector2(archery.RANGE.LINE.x,78))<3.36:return 1
	if leg==3 and at().distance_to(archery.WOOD.FAR_LINE)<3.85:return 2
	return 0

func action() -> void:
	if not ready_to_play or director.mode!="travel" or interact_lock>0.: return
	if welcome.active and not show_map:
		welcome.action(self)
		return
	if phase=="street":
		market.action(self)
		return
	if phase=="kindle":
		lights.shield()
		return
	if phase=="reveal":
		reveal.finish(self)
		return
	if phase=="scene":
		next_line()
		return
	if show_map:
		toggle_map()
		return
	if phase!="roam" or hero.rolling: return
	if guiding():
		follow_trail()
		return
	if crossing_party.active:
		crossing_party.command(self)
		return
	if crossing_party.available(self):
		crossing_party.start(self)
		return
	var help:=market.offer(self)
	if help!="":
		market.start(self,help)
		return
	var station:=nearby_range()
	if station!=0:
		optional_range=true
		return_pose=hero.transform
		saved_camera=Vector3(view.yaw,view.pitch,view.distance)
		start_shooting(false,station==2)
		return
	if distance>REACH:
		if can_follow():
			follow_trail()
			return
		arrows=true
		message_for("Follow the gold trail to "+target.title+".")
		return
	steer_to.clear()
	hero.stop()
	view.hold()
	view.resume_render()
	if options.size()>1: chosen[area]=target.task
	if lights and target.task in lights.WAYS:
		lights.start(self)
		return
	lines=book.get(target.scene,[])
	if target.scene=="palace": lines=lines.slice(0,1)
	if not lines.is_empty() and not solved_here.has(str(leg)+"_"+target.scene):
		phase="scene"
		acting_clock=0.
		line=0
		acting.begin_shot()
		if target.scene=="blue":
			# This first beat belongs to the needle. Keep line zero ready
			# for the first spoken word, including when Next is pressed.
			interact_lock=.165
			line_clock=0.
			line_time=stitch.PRELUDE
			director.audio.finish_line()
			acting.speech=""
			for person in view.actors.values():person.face_acting.cue()
			guide.refresh()
		else:cue()
		# Present the new marks through the scene camera on the input frame.
		acting.update(.0)
		acting.frame_scene(.0)
	else: do_task()

func stitching_silently() -> bool:
	return stitch!=null and stitch.introducing

func cue() -> void:
	interact_lock=.165
	line_clock=0.
	voiced_last_frame=false
	var data: Array=lines[line]
	line_time=preload("res://mithila/space/promise/speech_timing.gd").duration(data)
	director.audio.speak(data[2])
	if director.audio.take(data[2]).has("bank"):
		line_time=director.audio.line_seconds(data[2],line_time)
	for person in view.actors.values(): person.face_acting.cue()
	acting.speaker_changed()
	guide.refresh()

func next_line() -> void:
	if phase!="scene": return
	if stitching_silently():
		stitch.introducing=false
		cue()
		return
	line+=1
	if line>=lines.size(): end_scene()
	else: cue()

func end_scene() -> void:
	if welcome.active and not show_map:
		welcome.finish(self,true)
		return
	if crossing_party.active and phase=="roam" and not show_map:
		crossing_party.end(self,false)
		return
	if phase=="street":
		market.finish(self,false)
		return
	if phase=="kindle":
		lights.finish(self)
		return
	if phase=="range":
		finish_shooting(true)
		return
	if phase=="reveal":
		reveal.finish(self)
		return
	if phase!="scene": return
	director.audio.finish_line()
	solved_here[str(leg)+"_"+target.scene]=true
	acting.end_shot()
	do_task()

func do_task() -> void:
	if area=="vigil" and target.scene=="return" and not chosen.has("welcome"):
		welcome.begin(self)
	elif target.task=="sluice":
		start_shooting(true,false)
	else:
		complete_objective()

func start_shooting(gate:bool,swinging:bool)->void:
	steer_to.clear()
	phase="range"
	view.hold()
	view.resume_render()
	hero.stop()
	archery.begin(gate,swinging)
	guide.refresh()

func finish_shooting(skipped:=false) -> void:
	if phase!="range" or (skipped and archery.sluice): return
	archery.end()
	if optional_range:
		optional_range=false
		phase="roam"
		hero.transform=return_pose
		view.yaw=saved_camera.x
		view.pitch=saved_camera.y
		view.distance=saved_camera.z
		view.frame_orbit(hero.position,0.,true)
		interact_lock=.36
		if not skipped:
			var key:="swing_best" if archery.moving else "score"
			var best:=maxi(archery.score,int(chosen.get(key,0)))
			if key=="score" and archery.score>=best:chosen["shots"]=archery.shots
			chosen[key]=best
			message_for("Range   %d / 30      ·      Best   %d / 30"%[archery.score,best])
			checkpoint()
		guide.refresh()
		return
	var sluice: bool=archery.sluice
	if sluice:
		crossing|=2
		paths.update(crossing)
	elif not skipped:
		chosen["score"]=archery.score
		chosen["shots"]=archery.shots
	complete_objective()
	if sluice:
		reveal.after_task(self)
	else:
		view.recenter()
		view.distance=3.81
		view.frame_orbit(hero.position,0.,true)
		message_for(guide.travel_hint(),7.)

func footstep_sound() -> String:
	return "leaf-step" if area=="ford" else "stone-step"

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
	if area=="city" and previous=="Under the flower strings":market.advertise(self)
	choose_objective()
	return_heading=atan2(target_point.x-at().x,target_point.y-at().y)
	if lights and step_id()==5 and not lights.old:return_heading=lights.DEPART
	checkpoint()
	guide.stamp(previous)
	guide.refresh()

func next_area() -> void:
	director.enter(NEXT[area])

func tick(dt: float) -> void:
	if not ready_to_play:
		prepare()
		return
	if not director.focused: return
	clock+=dt
	if city_silk:city_silk.set_shader_parameter("air",clock)
	plan_time-=dt
	toast_clock-=dt
	interact_lock-=dt
	if inlays:inlays.tick(dt)
	if show_map: return
	listen(dt)
	if phase=="offer":
		welcome.frame(self,dt)
		return
	if phase=="street":
		market.frame(self,dt)
		return
	if phase=="kindle":
		lights.frame(self,dt)
		return
	if area=="ford":
		reveal.passage.tick(self,dt)
		if not (phase=="range" and archery.moving):archery.swing(dt)
	if phase=="range":
		archery.tick(dt)
		district.effects(dt,crossing,step_id())
		guide.refresh()
		view.render(dt)
		return
	if phase=="out":
		after_time+=dt
		district.grade.set_shader_parameter("cut",smoothstep(.0,.49,after_time))
		if after_time>.53: next_area()
		return
	if phase=="scene":
		acting_clock+=dt
		if stitching_silently():
			if acting_clock>=stitch.PRELUDE:next_line()
		else:line_clock+=dt
		director.directed_seconds+=dt
		acting.update(dt)
		acting.frame_scene(dt)
		if not stitching_silently() and preload("res://mithila/space/promise/speech_timing.gd").ready(self):next_line()
	elif phase=="roam":
		acting.portrait.plane.hide()
		guide_time+=dt
		var raw: Vector2=manual_move if test_move else view.movement()
		var running:=view.sprinting(raw)
		var velocity:Vector3=view.axes(raw)*(hero.SPRINT if running else 1.62)
		hero.cautious=area=="ford" and hero.position.x>26. and hero.position.z<40.55 and hero.position.z>23.61
		if raw.length()>.05: steer_to.clear()
		elif not steer_to.is_empty():
			velocity=destination_velocity(dt)
			running=velocity.length()>2.34
		if hero.cautious: velocity=velocity.limit_length(1.38)
		if area=="city" and GATE.street(hero.position.x,hero.position.z)>.087:
			velocity*=1.14 if running else 1.412
		var before: Vector3=hero.position
		hero.spoken_line=-1
		hero.step_side=""
		if welcome.active:welcome.grip.restore()
		hero.walk(velocity,dt,PATHS.LIMITS,clock)
		if welcome.active:welcome.hold(self,dt)
		if hero.step_side!="":
			var effect: String=footstep_sound()
			district.footfalls.land(hero,effect=="leaf-step",area)
			director.audio.effect(effect,-21. if running else -24.,.96 if hero.step_side=="l" else 1.04)
		if hero.rolling or hero.travelling or hero.pivot_span>0. or view.hand_drag or view.orbit_finger>=0:
			director.played_seconds+=dt
		step_sum+=hero.position.distance_to(before)
		if footpath.is_empty() or hero.position.distance_squared_to(footpath[-1])>.095:
			footpath.append(hero.position)
			if footpath.size()>52: footpath.remove_at(0)
		update_target()
		if lights:lights.approach(self)
		if crossing_party.active:crossing_party.update(self,dt)
		if target.task in ["bridge","stones"] and (distance<=REACH or at().y<=40.):
			chosen[area]=target.task
			complete_objective()
			message_for("Follow the pale stones across." if chosen[area]=="stones" else "The boats are lashed together. Cross on the planks.")
		acting.update(dt)
		if area=="city":
			for body in view.actors.values():GATE.step(body)
		view.frame_orbit(hero.position,dt)
	view.sync_shadow(view.lead)
	district.crowd.direct(phase=="scene")
	district.effects(dt,crossing,step_id())
	if crossing_party.active:crossing_party.surface(self)
	if phase=="reveal":
		reveal.roll(self,dt)
		district.terraces.frame(view)
	guide.refresh()
	view.render(dt)

func handle(event: InputEvent) -> void:
	if not ready_to_play: return
	guide.input_device(event)
	if phase=="offer" and welcome.handle(self,event):return
	if phase=="street" and market.handle(self,event):return
	if phase=="range":
		archery.handle(event)
		return
	if event is InputEventKey and event.pressed:
		if event.echo: return
		match event.keycode:
			KEY_R: roll()
			KEY_M,KEY_TAB: toggle_map()
			KEY_G,KEY_H: toggle_path()
			KEY_V: view.recenter()
			KEY_E,KEY_SPACE,KEY_ENTER: action()
			KEY_F: end_scene()
			_: return
		get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B: roll()
			JOY_BUTTON_A: action()
			JOY_BUTTON_X: end_scene()
			JOY_BUTTON_BACK: toggle_map()
			JOY_BUTTON_Y: toggle_path()
			JOY_BUTTON_RIGHT_STICK: view.recenter()
			_: return
		get_viewport().set_input_as_handled()
	if not is_walking(): return
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.pressed:
				if guide.hits_button(event.position):return
				view.hand_drag=true
				press_at=event.position if event.button_index==MOUSE_BUTTON_LEFT else Vector2.INF
			else:
				if view.hand_drag and press_at.distance_to(event.position)<7.: move_to_screen(event.position)
				view.hand_drag=false
				press_at=Vector2.INF
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			view.zoom_by(-1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.)
	elif event is InputEventMouseMotion and view.hand_drag and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if press_at.distance_to(event.position)>7.:press_at=Vector2.INF
		view.look(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if guide.hits_button(event.position) or event.position.y<108: return
			if (event.position.x>size.x*.50)!=director.profile.left_handed:
				if event.double_tap:
					steer_to.clear()
					press_at=Vector2.INF
					view.recenter()
				elif view.orbit_finger<0:
					view.orbit_finger=event.index
					press_at=event.position
			elif view.move_finger<0:
				view.move_finger=event.index
				view.touch_origin=event.position
		else:
			if view.move_finger==event.index:
				view.move_finger=-1
				view.touch_axes=Vector2.ZERO
			if view.orbit_finger==event.index:
				if press_at.distance_to(event.position)<12.:move_to_screen(event.position)
				view.orbit_finger=-1
				press_at=Vector2.INF
	elif event is InputEventScreenDrag:
		if event.index==view.move_finger: view.touch_axes=((event.position-view.touch_origin)/85.).limit_length(1.)
		elif event.index==view.orbit_finger:
			if press_at.distance_to(event.position)>12.:press_at=Vector2.INF
			view.look(event.relative)

func suspend() -> void:
	if current: current.stream_paused=true
	steer_to.clear()
	press_at=Vector2.INF
	if phase=="range": archery.cancel()
	if phase=="offer":welcome.flow=false
	view.hold()
	if hero and not hero.rolling: hero.stop()
	hide()

func resume() -> void:
	if current: current.stream_paused=show_map
	show()
	move_to_front()
	view.resume_render()
	interact_lock=.24

func release() -> void:
	view.hold()
	director.audio.finish_line()
