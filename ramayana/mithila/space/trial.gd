extends Node

const SPACE:=preload("res://mithila/space/world.gd")
const FILES:=preload("res://mithila/space/assets.gd")
const MOTION:=preload("res://scripts/ceremonial_bow.gd")
var director
var view
var hero
var bow
var stage_id:="lift"
var entry_mark:=0
var prepared:=false
var build_phase:=0
var use_qa_move:=false
var qa_move:=Vector2.ZERO
var touch_move:=Vector2.ZERO
var part:=0
var clock:=0.
var held:=false
var ready_for_press:=true
var braced:=false
var thunder:=false
var suspended:=false
var elapsed:=0.
var near_stand:=false
var strike:AudioStreamPlayer
var father_turn:=.0
var lens:=preload("res://mithila/space/promise/bow_camera.gd").new()
var effort_speed:=0.
var approach_path:=PackedVector3Array()
var approach_index:=0

func prepare_next() -> void:
	if not view:
		view=SPACE.new()
		add_child(view)
		view.make(director,"lift")
	else:
		view.build(director.resources.active)
		if view.prepared:
			hero=view.actors.rama
			bow=view.bow
			prepared=true
	build_phase+=1

func preparation_progress() -> float: return minf(1.,build_phase/6.)

func begin_play() -> void:
	suspended=false
	view.resume_render()
	view.frame_orbit(hero.position,0.,true)
	perform(0.,true)
	show_hint()

func apply_quality(tier: int) -> void:
	if view: view.apply_quality(tier)

func step(dt: float) -> void:
	if suspended: return
	elapsed+=dt
	if not braced: approach(dt)
	if braced:
		if part<2:
			var floor_time:=0. if part==0 else MOTION.LATCH
			var limit:=MOTION.LATCH if part==0 else MOTION.BREAK
			var resistance:=smoothstep(.53,1.09,clock)*(1.-smoothstep(1.35,1.83,clock)) if part==0 else smoothstep(2.30,3.10,clock)
			var before:=clock
			var drive:=1.065-.29*resistance if held else (-.79 if ready_for_press else 0.)
			effort_speed=move_toward(effort_speed,drive,dt*(6.9 if held else 8.8))
			clock=clampf(clock+dt*effort_speed,floor_time,limit)
			if held and before<.74 and clock>=.74: director.audio.effect("bow-creak",-19.,.78)
			if held and before<2.18 and clock>=2.18: director.audio.effect("bow-creak",-12.,.91)
			if held and clock>=limit:
				effort_speed=0.
				if part==0:
					part=1
					held=false
					ready_for_press=false
					director.audio.effect("stone-step",-20.,.76)
				else:
					part=2
					thunder=true
					director.audio.clear_effects()
					director.audio.effect("bow-thunder",-3.)
					strike=director.audio.sfx[director.audio.pointer]
			if part==0 and clock<=.0001 and not held and (view.movement()+touch_move).length()>.14:
				braced=false
		else:
			clock+=dt
			if clock>=MOTION.END:
				director.stage_complete()
				return
	perform(dt)
	show_hint()

func approach(dt: float) -> void:
	var raw: Vector2=qa_move if use_qa_move else (view.movement()+touch_move).limit_length(1.)
	var wish: Vector3=view.axes(raw)*(2.85 if director.profile.held(KEY_SHIFT) else 1.70)
	var offset: Vector3=SPACE.STANCE-hero.position
	var gap:=offset.length()
	if held:
		if approach_path.is_empty():
			approach_path=hero.walk_clearance.approach_route(hero.position,SPACE.STANCE,SPACE.COURT_BOUNDS)
			approach_index=0
		if not approach_path.is_empty():
			while approach_index<approach_path.size()-1 and hero.position.distance_squared_to(approach_path[approach_index])<.075*.075:
				approach_index+=1
			var waypoint:=approach_path[approach_index]-Vector3(hero.position)
			wish=waypoint.normalized()*minf(1.90,minf(sqrt(4.9*waypoint.length()),waypoint.length()/maxf(.001,dt)))
		else: wish=Vector3.ZERO
		if gap<.12:
			# The last foot plants before the shoulders line up with the grip.
			hero.stop()
			hero.position=hero.position.move_toward(SPACE.STANCE,dt*.69)
			hero.rotation.y=lerp_angle(hero.rotation.y,SPACE.STANCE_YAW,1.-exp(-14.*dt))
			hero.walk(Vector3.ZERO,dt,SPACE.COURT_BOUNDS,elapsed)
			if hero.position.distance_to(SPACE.STANCE)<.009 and absf(angle_difference(hero.rotation.y,SPACE.STANCE_YAW))<.06:
				hero.position=SPACE.STANCE
				hero.rotation.y=SPACE.STANCE_YAW
				hero.stop()
				braced=true
			return
	hero.walk(wish,dt,SPACE.COURT_BOUNDS,elapsed)
	near_stand=hero.position.distance_to(SPACE.STANCE)<1.1
	if hero.step_side!="": director.audio.effect("stone-step",-25.,1.02 if hero.step_side=="l" else .94)

func perform(dt: float,immediate:=false) -> void:
	var shock:=clock-MOTION.BREAK if braced else -2.
	view.public_gallery.alarm=shock
	view.bow_table.drop(shock-.644)
	if is_instance_valid(strike) and strike.playing:
		# The sharp attack gives way to a brief, local loss of sound. The
		# hall tail returns as the broken halves come back into focus.
		var silence:=smoothstep(.086,.167,shock)*(1.-smoothstep(.493,.79,shock))
		strike.volume_db=-3.-57.*silence
	if braced:
		hero.pose("chapter/CeremonialLift",clock,.18)
		var load_amount:=smoothstep(2.19,3.07,clock)*(1.-smoothstep(MOTION.BREAK,MOTION.BREAK+.08,clock))
		hero.take_weight(load_amount,elapsed)
		var gaze: Vector3=hero.to_global(Vector3(.11,.61,.49)).lerp(hero.to_global(Vector3(.02,1.51,4.15)),smoothstep(.79,1.96,clock))
		hero.finish_pose(dt,elapsed,{},0.,"alarm" if part==2 else "resolve",gaze)
		view.grip_bow(clock)
	var look: Vector3=hero.eye_position()
	for id: String in ["janaka","sita"]:
		var actor=view.actors[id]
		var clip: String="chapter/Witness"+id.capitalize() if braced else actor.rest_clip
		var sample_dt: float=view.performance_delta(id,dt,part==2)
		if sample_dt<0.: continue
		if braced:
			var object:Vector3=bow.to_global(bow.grip)
			var turn:=.0
			if id=="janaka":
				# His first check is his daughter's face. The two pieces
				# draw his attention only after she is visibly all right.
				turn=smoothstep(.11,.426,shock)*(1.-smoothstep(.816,1.298,shock))
				var daughter:Vector3=view.actors.sita.eye_position()
				actor.rotation.y=.735-.326*turn
				object=object.lerp(daughter,turn)
				look=look.lerp(daughter,turn)
				father_turn=turn
			actor.combat.trial.witness(object,turn)
		actor.acting(clip,sample_dt,clock if braced else elapsed+(0. if id=="janaka" else .61),elapsed,{},maxf(0.,clock-MOTION.BREAK),"alarm" if part==2 else "warm",look,not braced)
		view.sync_shadow(id)
	view.sync_shadow("rama")
	lens.play(self,dt,immediate)
	view.render(dt)

func grip_error() -> float: return hero.palm(true,true).distance_to(bow.to_global(bow.grip))
func string_error() -> float: return hero.palm(false).distance_to(bow.to_global(bow.nock))

func show_hint() -> void:
	if part==0:
		var detail:="Hold to take the bow’s weight." if braced or near_stand else "Walk around the courtyard. Hold Lift to approach the bow."
		director.hud.game_hint("Shiva’s bow",detail,"Lift",clock/MOTION.LATCH,false)
	elif part==1:
		director.hud.game_hint("The court falls silent","Hold to draw the bow." if ready_for_press else "Release, then hold again to draw.","Draw",(clock-MOTION.LATCH)/(MOTION.BREAK-MOTION.LATCH),false)
	else: director.hud.game_hint("","[A crack rolls through the hall.]","",-1.,false)

func action(pressed: bool) -> void:
	if not pressed:
		approach_path.clear()
		held=false
		ready_for_press=true
	elif ready_for_press and part<2:
		held=true

func clear_input() -> void:
	approach_path.clear()
	touch_move=Vector2.ZERO
	qa_move=Vector2.ZERO
	held=false
	ready_for_press=true
	if hero: hero.stop()

func suspend_stage(flag: bool) -> void:
	suspended=flag
	if view:
		if flag: view.hold()
		else: view.resume_render()

func stop_audio() -> void: pass
func takes_pointer_aim() -> bool: return false
func look(relative: Vector2) -> void:
	if view: view.look(relative)
func listen() -> void: pass
func state_description() -> String: return "Mithila courtyard · "+(["lift","draw","break"][part] if braced else "approach")
