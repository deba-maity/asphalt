extends SceneTree
# Drive a private staged project, including the normal title, walk,
# input dispatch, save file, pause menu and handoff to the original road.
var d
var w
var touch:=false
var tactics:=false
var reloads:=false
var full:=false
var skip:=false
var mouse:=false
var marks:={}
var elapsed:=.0
var age:=.0
var saved:={}
var prev:=""
var dt:=1./30.
var frame:=0
var checks:=0
var inputs:=0
var held:={}
var keyboard:=false
var worst:=0.
var counter:={}
var touching:=false
var limbs:={}
var pause_checked:=false
var restarted:=false
var down_at:=.0
var saved_start:={}
var label:="tataka"
var problem:=false

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,why:String) -> bool:
	checks+=1
	if not ok:
		printerr("FAIL ",why," at ",elapsed,"  ",prev)
		problem=true
	return ok

func click(caption:String) -> void:
	for b in d.hud.root.find_children("*","Button",true,false):
		if b.text==caption and b.is_visible_in_tree():
			b.pressed.emit()
			inputs+=1
			return
	check(false,"Missing button "+caption)

func key(code:int,down:=true) -> void:
	var e:=InputEventKey.new()
	e.pressed=down
	e.keycode=code
	d._input(e)
	inputs+=1

func finger(i:int,point:Vector2,down:bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=i
	e.position=point
	e.pressed=down
	d._input(e)
	inputs+=1

func steer(v:Vector2) -> void:
	if touch:
		var origin:=Vector2(132.,w.size.y-132.)
		if v.length()<.05:
			if touching:finger(2,origin,false)
			touching=false
			return
		if not touching:finger(2,origin,true)
		touching=true
		var e:=InputEventScreenDrag.new()
		e.index=2
		e.position=origin+v.limit_length(1.)*81.
		d._input(e)
		return
	if keyboard:
		var wanted:={KEY_W:v.y<-.3,KEY_S:v.y>.3,KEY_A:v.x<-.3,KEY_D:v.x>.3}
		for code:int in wanted:
			if held.get(code,false)==wanted[code]:continue
			var press:=InputEventKey.new()
			press.physical_keycode=code
			press.keycode=code
			press.pressed=wanted[code]
			Input.parse_input_event(press)
			inputs+=1
			held[code]=wanted[code]
		Input.flush_buffered_events()
		return
	w.test_move=true
	w.manual_move=v.limit_length(1.)

func fire(hold:=false,release:=false,point:=Vector2.INF) -> void:
	if not point.is_finite():point=w.project(w.focus_at())
	if touch:
		if not release:finger(1,point,true)
		if not hold:finger(1,point,false)
	elif mouse:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.device=0
		e.position=point
		if not release:
			e.pressed=true
			d._input(e)
		if not hold:
			e.pressed=false
			d._input(e)
	else:
		if hold or release:key(KEY_SPACE,hold)
		else:key(KEY_E)

func action() -> void:
	if touch:w.guide.button_act.pressed.emit()
	else:key(KEY_E)

func title_layout() -> void:
	var rectangles:Array[Rect2]=[]
	for b in d.hud.screen.find_children("*","Button",true,false):
		if not b.visible:continue
		var rect:Rect2=b.get_global_rect()
		if b.text=="Begin with Tataka":print("TITLE ",rect," area ",d.hud.screen.size)
		check(rect.position.x>=.0 and rect.position.y>=.0 and rect.end.y<=d.hud.screen.size.y+1. and rect.end.x<=d.hud.screen.size.x+1.,"Title outside viewport "+b.text)
		for other in rectangles:check(not rect.intersects(other),"Overlapping title option "+b.text)
		rectangles.append(rect)

func controls() -> void:
	var rects:Array[Rect2]=[]
	for b in w.guide.controls:
		if not b.visible:continue
		var rect:Rect2=b.get_global_rect()
		check(Rect2(Vector2.ZERO,w.size).encloses(rect),"Button outside game "+b.text)
		for other in rects:check(not rect.intersects(other),"Controls overlap "+b.text)
		rects.append(rect)

func setup() -> void:
	var args:=OS.get_cmdline_user_args()
	touch="--touch" in args
	tactics="--tactics" in args
	reloads="--reload" in args
	full="--legacy" in args
	skip="--skip" in args
	mouse="--mouse" in args
	keyboard="--keys" in args
	if "--slow" in args:dt=1./14.
	if "--sixty" in args:dt=1./60.
	if "--wide" in args:root.size=Vector2i(1560,720)
	else:root.size=Vector2i(1280,720)
	for arg in args:
		if arg.begins_with("--label="):label=arg.get_slice("=",1).validate_filename()
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-"+label+".cfg"
	d.profile.checkpoint="road"
	d.profile.pilgrimage={"film":4.}
	d.profile.quality=1 if "--hd" in args else 0
	d.profile.ayodhya={"area":"departure","play":490.,"solved":{"visits":{"departure":{}}}}
	d.profile.dandaka={"area":"viradha","play":502.,"solved":{"visits":{"viradha":{}}}}
	saved_start={"ayodhya":d.profile.ayodhya.duplicate(true),"dandaka":d.profile.dandaka.duplicate(true)}
	d.show_menu()
	await process_frame
	await process_frame
	title_layout()
	click("Begin with Tataka")
	if is_instance_valid(d.hud.restart_panel):click("Restart chapter")
	check(d.mode=="travel" and d.scene_id=="tataka","New prologue dispatch")
	w=d.walk

func verify_save() -> void:
	check(d.profile.checkpoint=="tataka" and d.profile.pilgrimage.area=="tataka","Prologue save")
	check(int(d.profile.pilgrimage.leg)==w.leg,"Saved phase")
	check(d.profile.ayodhya==saved_start.ayodhya and d.profile.dandaka==saved_start.dandaka,"Cross-chapter save changed")
	check(d.profile.last_error=="","Profile write")
	var recorded:=ConfigFile.new()
	check(recorded.load(d.profile.path)==OK,"Read checkpoint from disk")
	check(recorded.get_value("journey","scene")=="tataka","Stored scene id")
	saved=recorded.get_value("journey","mithila_v2").duplicate(true)
	check(saved.leg==w.leg,"Stored leg")
	marks[w.leg]=snappedf(elapsed,.01)

func tally() -> void:
	for name in w.battle.counters:
		counter[name]=int(counter.get(name,0))+int(w.battle.counters[name])

func reload() -> void:
	tally()
	steer(Vector2.ZERO)
	var old:int=w.leg
	d.show_menu()
	await process_frame
	d.profile=d.PROFILE.new()
	d.profile.restore(true,true)
	check(d.profile.pilgrimage==saved,"Disk resume mismatch")
	d.show_menu()
	await process_frame
	click("Continue Mithila")
	w=d.walk
	check(w and w.leg==old,"Reload phase changed")
	check(w.checkpoint_pos.distance_to(Vector2(saved.x,saved.z))<.01,"Reload position changed")
	prev=""

func pause_check() -> void:
	var before:float=w.clock
	d.pause_game()
	check(d.mode=="pause","Pause")
	d._process(dt)
	check(w.clock==before,"Paused clock advanced")
	d.unpause()
	check(d.mode=="travel","Resume")
	if reloads:
		d.pause_game()
		d.retry()
		check(d.walk==w and w.leg==1 and w.phase=="guard" and d.mode=="travel","Pause retry reuses the current clearing")
	pause_checked=true

func act() -> void:
	var b=w.battle
	var live:bool=w.flight.ready()
	if w.phase not in ["approach","escort","lesson"]:steer(Vector2.ZERO)
	match w.phase:
		"approach":
			var dx:float=(5.2 if tactics else -2.21)-w.hero.position.x
			steer(Vector2(clampf(dx*1.2,-1.,1.),-.65) if absf(dx)>.16 else Vector2.UP)
		"string":
			if age>.7 and w.drawing:fire(false,true)
			elif age>.16 and not w.drawing:fire(true)
		"guard":
			if age>.42:action()
		"flank":
			if age>.39 and w.interact_lock<=.0:
				var side:=1 if tactics else -1
				if touch:w.guide.lanes[side+1].pressed.emit()
				else:key(KEY_2+side)
		"barrage":
			var rain=w.shower
			if rain.relay==rain.AIR and live and rain.age>.109 and w.can_draw():action()
		"escort":
			steer(Vector2.UP)
		"flight":
			if w.leg==0:return
			if tactics and w.leg==1:
				if b.counters.blocks<2:return
				if age>.14 and not w.hero.rolling and age<.32:
					if touch:w.guide.button_roll.pressed.emit()
					else:key(KEY_R)
				return
			if tactics and w.leg==2 and b.protect and b.counters.hits==0:return
			if age>.19 and live:fire()
		"exposed":
			if tactics and w.leg==1:
				if b.counters.blocks<2 or b.counters.dodges==0 or w.hero.rolling:return
				if age>.41 and live:
					if not w.drawing:fire(true)
					elif w.clock-w.draw_start>.47:fire(false,true)
				return
			if age>.34 and live:
				if w.leg==3:
					var pick:int=b.lane
					if tactics and b.counters.misread==0:pick=0 if pick!=0 else 1
					if mouse or touch:
						fire(false,false,w.project(b.echo(pick)))
						return
					key(KEY_2+pick)
				fire()
		"charge":
			if tactics and not restarted:return
			if b.charge_open() and live:fire()
		"down":
			if down_at==.0:down_at=elapsed
		"lesson":
			var offset:Vector2=w.target_point-w.at()
			steer(offset.normalized())
		"grant":
			if age>.55:action()
		"invoke":
			if age>.39 and live:fire()
		"outbound":
			if age>.64 and (w.recall.attempts>1 or not tactics):action()
		"return":
			if age>.51:
				tally()
				action()

func await_playable() -> void:
	for i in 3700:
		d._process(dt)
		if d.mode=="story" and not d.opening_pending:return
		if d.mode=="travel" and is_instance_valid(d.walk) and d.walk.ready_to_play:return
		OS.delay_msec(1)
		await process_frame
	check(false,"Waited for "+d.scene_id)

func check_revisit() -> void:
	var record:Dictionary=d.profile.pilgrimage.duplicate(true)
	var file_before:=FileAccess.get_file_as_bytes(d.profile.path)
	d.show_menu()
	await process_frame
	click("Revisit Mithila")
	await process_frame
	click("Guard the fire")
	await await_playable()
	check(d.scene_id=="siddhashrama" and not d.campaign_save,"Independent Revisit")
	d.show_menu()
	await process_frame
	click("Revisit Mithila")
	await process_frame
	click("Tataka’s forest")
	await await_playable()
	check(d.scene_id=="tataka" and d.walk.leg==0 and not d.campaign_save,"Replay prologue")
	check(d.profile.pilgrimage==record and d.profile.checkpoint=="road","Narrative save")
	check(d.profile.ayodhya==saved_start.ayodhya and d.profile.dandaka==saved_start.dandaka,"Other saves")
	check(file_before==FileAccess.get_file_as_bytes(d.profile.path),"Revisit changed the save file")
	print("REVISIT prologue and rite unchanged on disk")

func old_routes() -> void:
	await check_revisit()
	d.show_menu()
	await process_frame
	click("Begin in Mithila")
	await await_playable()
	check(d.scene_id=="road" and d.mode!="travel" and d.profile.checkpoint=="road","Original Begin in Mithila")
	d.show_menu()
	await process_frame
	d.start_at("ford",false,0)
	await await_playable()
	check(d.walk and d.walk.ready_to_play and d.walk.area=="ford","Direct ford route")
	check(d.walk.phase=="roam" and d.walk.nearby_range()==1,"Optional practice from the ford")
	for i in 18:d._process(dt)
	key(KEY_E)
	check(d.walk.phase=="range" and d.walk.optional_range,"Practice still available on original route")
	click("Leave range")
	check(d.walk.phase=="roam" and d.walk.leg==1,"Practice exit lost the ford")
	check(d.profile.checkpoint=="road","Direct scene overwrote campaign")
	d.show_menu()
	await process_frame
	d.profile.checkpoint="ford"
	d.profile.pilgrimage={"area":"ford","leg":2,"crossing":5}
	d.resume_journey()
	await await_playable()
	check(d.walk and d.walk.area=="ford" and d.walk.step_id()>=2,"Prior ford checkpoint")
	d.show_menu()
	await process_frame
	d.replay("road")
	await await_playable()
	check(d.scene_id=="road" and not d.campaign_save,"Existing direct road replay")
	print("LEGACY road, practice, direct and old ford checkpoint")

var tried_weak:=false
var wrong_wind:=false
var pauses:=0
var reopens:=0
var last_reload:=-1
var outcomes:={}
var late_time:=-1.
var high:=false

func click_lane(side:int) -> void:
	if touch:w.guide.lanes[0 if side<0 else 1].pressed.emit()
	else:key(KEY_2+side)

func trial_pass() -> void:
	var side:int=-w.shot.side if w.leg==3 else w.wind
	if w.leg==4 and tactics and not wrong_wind:side=-side
	var mark:Vector3=w.focus_at()
	if w.leg==3:mark=w.shot.prediction(w.hero.position+Vector3.UP*1.46)
	if w.leg==4:mark=w.shot.gate(side)
	if w.leg>=3 and side!=w.lane:click_lane(side)
	var fraction:float=w.shot.time/w.shot.span
	if w.leg==1:
		if w.wave==1:
			if tactics and not restarted:return
			if tactics or reloads:
				if fraction>.23 and not w.hero.rolling and not w.lance.clear_of(w):
					if touch:w.guide.button_roll.pressed.emit()
					else:key(KEY_R)
			elif w.can_draw():
				if not w.drawing:fire(true,false,w.project(w.shot.seen))
				elif w.clock-w.draw_start>.47:fire(false,true,w.project(w.shot.seen))
			return
		if w.can_draw() and fraction>.27:
			if touch or mouse:fire(false,false,w.project(mark))
			else:action()
	elif w.can_draw():
		if not w.drawing and fraction<.45:
			if touch or mouse:fire(true,false,w.project(mark))
			else:fire(true)
		elif w.drawing and w.leg==2 and tactics and not tried_weak:
			fire(false,true,w.project(mark))
			tried_weak=true
		elif w.drawing and fraction>.223 and w.clock-w.draw_start>.46:
			fire(false,true,w.project(mark))
			if w.leg==4:wrong_wind=true

func watch() -> void:
	w=d.walk
	check(d.scene_id=="siddhashrama" and d.profile.checkpoint==d.scene_id,"Enter the rite, not an outcome caption")
	if not w:return
	var limit:=elapsed+461.
	var last:=""
	var first:={}
	var clock:=.0
	var got_high:=false
	var carry:={}
	# Returning to the road can free the arena at the next process_frame.
	# The final assertion only needs the counters, never the scene graph.
	var result:Dictionary=w.counters
	restarted=false
	while d.mode=="travel" and d.scene_id=="siddhashrama" and not problem and elapsed<limit:
		if not w.ready_to_play:await await_playable()
		if problem:break
		if w.phase=="approach" and w.age==.0:
			action()
			check(not w.steer_to.is_empty(),"Lost first press on Approach to the rite")
		d._process(dt)
		var now:=str(w.leg,"/",w.phase,"/",w.wave)
		if now!=last:
			print("RITE ",snappedf(elapsed,.01)," ",now," ",w.at()," lead=",w.hero.actor," counters=",w.counters)
			if w.phase in ["cast_out","burned","scattered"]:
				check(not outcomes.has(w.phase),"Double resolution")
				outcomes[w.phase]=elapsed
			if w.phase=="down":
				check(tactics and w.leg==1 and not restarted,"Unexpected defeat "+w.cause)
				late_time=elapsed
			elif late_time>.0:
				check(elapsed-late_time<1.99 and w.wave==0 and w.leg==1,"Local retry time")
				late_time=-1.
				restarted=true
			controls()
			clock=.0
			last=now
		check(w.lead()==w.hero.actor and w.view.lead==w.hero.actor,"Wrong playable brother")
		if w.leg==1 and w.wave!=1 and w.phase in ["signal","attack"]:
			var rock:MeshInstance3D=w.court.stone
			var centre:Vector3=rock.transform*rock.get_aabb().get_center()
			check(rock.visible and centre.distance_to(w.shot.seen)<.001,"Rock and interception path agree")
			if w.phase=="signal":
				var ranks=w.court.ranks
				var who:=2 if w.shot.side<0 else 3
				var pose:Transform3D=ranks.bodies[who]
				var palm:Vector3=pose*ranks.GRIP
				if ranks.sky.armed(who):
					# Measure from the animated hand independently of the
					# projectile. The old rank pivot is only for the fallback.
					var rig:Skeleton3D=ranks.sky.actors[who].rig
					var wrist:=rig.find_bone("hand_r")
					if not check(wrist>=0,"Slinger has an articulated hand"):return
					var local:Transform3D=ranks.root.global_transform.affine_inverse()*rig.global_transform
					palm=(local*rig.get_bone_global_pose(wrist)*ranks.sky.sockets[who]).origin
					check(not ranks.sky.grips[who].visible,"No fitted lance through held stone")
				check(ranks.grips[who].origin.y<.0,"No lance through held stone")
				check(centre.distance_to(palm)<.166,"Stone contacts throwing hand before release")
				carry[w.wave]=centre
			else:
				check(carry.has(w.wave) and carry[w.wave].distance_to(w.shot.at(.0))<.001,"Stone leaves the exact last held position")
				check(w.shot.at(w.shot.span).distance_to(w.shot.FIRE)<.001,"Throw ends on altar")
		if not first.has(w.leg):
			first[w.leg]=elapsed
			var pilgrim:Dictionary=d.profile.pilgrimage
			check(pilgrim.area=="siddhashrama" and pilgrim.leg==w.leg,"Rite phase checkpoint")
			check(pilgrim.maricha_alive and pilgrim.maricha_cast_out==(w.leg>2),"Manava result")
			check(pilgrim.subahu_defeated==(w.leg>3) and pilgrim.host_dispersed==(w.leg>4),"Elemental results")
			if reloads:
				last_reload=w.leg
				d.show_menu()
				await process_frame
				d.profile=d.PROFILE.new()
				d.profile.restore(true,true)
				d.show_menu()
				await process_frame
				click("Continue Mithila")
				w=d.walk
				check(w and d.scene_id=="siddhashrama" and w.leg==last_reload,"Disk reopen at rite")
				last=""
				reopens+=1
				continue
		match w.phase:
			"approach":
				var p:Vector2=w.FIELD.HIGH if high else w.FIELD.LOW
				if w.at().distance_to(p)>1.08:steer((p-w.at()).normalized())
				else:
					steer(Vector2.ZERO)
					if w.hero.velocity.length()<.07:
						got_high=w.hero.position.y>.62
						action()
			"perimeter":
				var ring=w.perimeter
				if not ring.live:
					if w.interact_lock<=.0:
						click_lane(1 if high else -1)
						action()
				elif ring.pick and not ring.pick.tag and ring.open(ring.pick):
					if not w.drawing and w.can_draw():action()
					elif w.drawing and w.clock-w.draw_start>.418:action()
			"ward":
				var cords=w.line_watch
				if not cords.started:action()
				elif cords.strength>.33 and cords.chosen<0 and not cords.fading and not cords.reporting:
					click_lane(-1 if cords.current==0 else 1)
					action()
			"stand":
				if w.leg==1 and restarted and not w.patient:w.guide.aid.pressed.emit()
				if clock>.38:action()
			"signal":
				if pauses<w.leg and clock>.32:
					action()
					check(w.drawing,"Active draw")
					var before:float=w.clock
					d.pause_game()
					d._process(dt)
					check(w.clock==before and not w.drawing,"Held draw on pause")
					d.unpause()
					if w.leg==1:
						var ident=d.walk
						var arena=w.court
						d.pause_game()
						d.retry()
						check(w==ident and w.court==arena and w.phase=="stand","In-place pause retry")
					pauses+=1
			"attack":trial_pass()
			"return":
				if clock>.59:action()
		elapsed+=dt
		clock+=dt
		frame+=1
		if frame%24==0:await process_frame
	if not reloads:check(result.passed==1 if tactics else result.deflected==1,"Counter the spear once")
	check(got_high==high,"Position on terrace")
	check(first.size()==6 and pauses==4,"All watches and handoff")
	check(outcomes.keys()==["cast_out","burned","scattered"],"Order of the weapons")
	if reloads:check(reopens==6,"All disk checks")
	if tactics:check(tried_weak and wrong_wind and restarted,"Miss, wrong wind and retry")
	print("RITE END ",first," outcomes=",outcomes," reopens=",reopens," terrace=",got_high," retry=",restarted)

# Contact checks at the fork use the normal director, collision checks
# and animated skeleton. Only the spawn points are fixtures.
func mobility_trials() -> void:
	await await_playable()
	var body=w.hero
	for fps in [14,20,30,60]:
		var delta:float=1./fps
		w.restart_phase()
		var post:=Vector3(-2.72,.0,72.443)
		var glance:=Vector3(-2.32449,.0,72.23186)
		check(w.field.slide(post,post+Vector3.FORWARD*2.6*delta)==post,"A direct step crossed a root")
		var offset:Vector3=w.field.slide(glance,glance+Vector3.FORWARD*2.6*delta)
		check(offset.x>glance.x and offset.z<glance.z,"Shoulder caught at tree root")
		body.position=Vector3(-4.19,.0,73.74)
		w.test_move=true
		w.manual_move=Vector2.UP
		for i in fps:d._process(delta)
		check(body.position.z>72.9,"Root arch admitted a standing character")
		if touch:w.guide.duck_btn.pressed.emit()
		else:key(KEY_C)
		var max_height:=.0
		var attempted:=false
		for i in 3*fps:
			d._process(delta)
			if w.field.BOUGH.has_point(w.at()):
				var h:float=body.eye_position().y+.144
				max_height=maxf(max_height,h)
				if not attempted:
					key(KEY_C)
					check(body.mobility.crouched,"Stood inside the roots")
					attempted=true
			if body.position.z<70.62:break
		print("ARCH ",fps," crown ",max_height," exit ",body.position.z)
		check(attempted and max_height<1.506 and body.position.z<70.62,"Crouch route")
		w.manual_move=Vector2.ZERO
		key(KEY_C)
		for i in fps:d._process(delta)
		check(body.mobility.low<.01 and body.eye_position().y>1.5,"Did not stand on clear ground")
		for dist in [1.21,.501,1.78]:
			w.restart_phase()
			body.position=Vector3(2.83,.0,w.field.LOG.get_center().y+dist)
			w.manual_move=Vector2.ZERO
			for n in ceili(fps*.45):d._process(delta)
			w.manual_move=Vector2.UP
			if touch:w.guide.leap_btn.pressed.emit()
			else:key(KEY_Q)
			var vault:bool=body.mobility.airborne and body.mobility.vault
			var highest:=.0
			var clearance:=INF
			for i in 2*fps:
				d._process(delta)
				highest=maxf(highest,body.position.y)
				for foot in 2:
					for heel in [true,false]:
						var p:Vector3=body.feet.mark(foot,heel)
						var dz:float=p.z-w.field.LOG.get_center().y
						if absf(dz)<.278:
							var surface:=.247+sqrt(.278*.278-dz*dz)
							clearance=minf(clearance,p.y-surface)
				if not body.mobility.airborne:break
			print("VAULT ",fps," distance ",dist," peak ",highest," nearest ",clearance," landing ",body.position)
			check(vault and highest>.74 and absf(body.position.y)<.001 and body.position.z<72.11,"Log crossing")
			check(clearance>=-.025,"Foot through log")
		w.restart_phase()
		body.position=Vector3(7.92,.0,66.)
		w.manual_move=Vector2.RIGHT
		var before:Vector3=body.position
		key(KEY_Q)
		check(not body.mobility.airborne,"Jump into river")
		key(KEY_R)
		check(body.brace_until>w.clock and not body.rolling,"No brace at wall")
		w.manual_move=Vector2.ZERO
		for i in fps:d._process(delta)
		check(body.position.distance_to(before)<.01,"Moved away from requested dodge")
		w.restart_phase()
		body.position=Vector3(6.94,.0,66.)
		w.manual_move=Vector2.RIGHT
		key(KEY_R)
		check(body.rolling and body.short_step and body.roll_vector.x>.47,"Short step replaced by roll")
		w.manual_move=Vector2.ZERO
		for i in fps:d._process(delta)
		check(body.position.x<8.2 and body.position.x>7.49,"Short evade landing")
		w.test_move=false
		await process_frame
	w.restart_phase()
	print("MOBILITY ",checks," checks")

func hospitality() -> void:
	w=d.walk
	if not check(w and d.scene_id=="ahalya","Enter Ahalya’s hermitage"):return
	var seen:={}
	var deadline:=elapsed+40.
	var last:=""
	var bowed:=false
	var stayed:=false
	var water_gap:=.0
	var feet_gap:=.0
	var low_knee:=INF
	var worst_foot:=.0
	var return_distance:=.0
	var paused:=false
	while d.mode=="travel" and d.scene_id=="ahalya" and not problem and elapsed<deadline:
		if not w.ready_to_play:await await_playable()
		if problem:break
		if w.phase=="approach" and w.age==.0:
			action()
			check(not w.steer_to.is_empty(),"Lost first press on Approach at Ahalya")
		d._process(dt)
		if last!=w.phase:
			controls()
			print("WELCOME ",w.phase," ",w.at()," time=",snappedf(elapsed,.01))
			last=w.phase
		if not seen.has(w.leg):
			seen[w.leg]=elapsed
			check(d.profile.pilgrimage.area=="ahalya" and d.profile.pilgrimage.leg==w.leg,"Hermitage save")
			if reloads:
				var mark:int=w.leg
				d.show_menu()
				await process_frame
				d.profile=d.PROFILE.new()
				d.profile.restore(true,true)
				d.show_menu()
				await process_frame
				click("Continue Mithila")
				w=d.walk
				check(w and w.area=="ahalya" and w.leg==mark,"Restore hospitality")
				continue
		match w.phase:
			"approach":
				if w.age>.35 and (w.distance<=1.51 or w.steer_to.is_empty()):action()
			"welcome":
				if w.age>.57:action()
			"respect":
				if w.age>1.44 and w.age<2.09:
					for role in [w.hero,w.brother]:
						for side in 2:
							var skeleton:Skeleton3D=role.rig
							var bone:=skeleton.find_bone("calf_l" if side==0 else "calf_r")
							low_knee=minf(low_knee,skeleton.to_global(skeleton.get_bone_global_pose(bone).origin).y)
							worst_foot=maxf(worst_foot,absf(role.feet.mark(side,false).y))
				if w.greeted[0] and w.greeted[1]:
					bowed=true
					feet_gap=maxf(feet_gap,w.touch_gap)
			"water":
				if w.offering and w.age>.764:water_gap=maxf(water_gap,w.offering.error)
				if w.age>2.06:
					action()
			"reflection":
				if not paused:
					var phase_time:float=w.look_time
					d.pause_game()
					d._process(dt)
					d.unpause()
					check(w.look_time==phase_time,"Petals advanced during pause")
					paused=true
				if w.age>1.86:
					check(w.offering.cascade.visible and w.offering.mirror.get_shader_parameter("reflected"),"Missing reflection")
					action()
			"linger":
				if w.age>.46:
					if tactics:
						click("Skip scene")
						check(w.phase=="linger","First tap skipped")
						click("Confirm skip")
					else:action()
			"reunion":
				stayed=w.stayed and w.gautama.visible
				if w.age>4.61:
					var host:Vector2=w.project(w.hostess.eye_position())
					var sage:Vector2=w.project(w.gautama.eye_position())
					check(Rect2(Vector2.ZERO,w.size).has_point(host) and Rect2(Vector2.ZERO,w.size).has_point(sage),"Both faces on return")
					return_distance=maxf(return_distance,host.distance_to(sage)/w.size.x)
			"farewell":
				if w.age>.67:action()
		elapsed+=dt
		frame+=1
		if frame%24==0:await process_frame
	print("WATER marks=",seen," contact=",feet_gap," palms=",water_gap," stayed=",stayed)
	print("FLOOR knee ",low_knee," foot ",worst_foot," reunion ",return_distance)
	check(low_knee>.052 and low_knee<.17 and worst_foot<.012,"Knees or toes lost the ground")
	check(tactics or return_distance>.219,"Returning ascetic hidden")
	check(feet_gap<.01 and water_gap<.01,"Missed ankle or bowl contact")
	check(bowed and paused and seen.size()==4 and stayed!=tactics,"Missing hospitality or reunion")
	check(d.scene_id=="road","Departure after hermitage")

func homeward() -> void:
	var taps:bool="--taps" in OS.get_cmdline_user_args()
	if taps:
		d.profile.tap_draw=true
		d.profile.large_text=true
		d.profile.left_handed=true
	d.close_walk()
	d.scene_id="wedding"
	d.route_data={"choices":{"ford":"rope1","score":23}}
	d.finish_mithila()
	await process_frame
	click("The road home")
	if not check(d.scene_id=="homeward" and d.mode=="travel","Coda dispatch"):return
	w=d.walk
	var contact:=.0
	var last:=""
	var seen:={}
	var fumble:=0
	var paused:=false
	var lane:=1 if tactics else -1
	var misses:=0
	var cast_ok:=false
	var shot:=.0
	var lay:=false
	var down:=Vector2(649.,379.)
	while d.mode=="travel" and not problem and elapsed<94.:
		if not w.ready_to_play:await await_playable()
		if problem:break
		d._process(dt)
		if last!=w.phase:
			controls()
			print("CODA ",w.phase," ",w.at()," time=",snappedf(elapsed,.01))
			last=w.phase
		if not cast_ok:
			check(w.sita.visible and w.father.visible and w.outfit_for("sita")=="wedding","Missing travelling party")
			check(w.archery.bow.wood[0].mesh.get_blend_shape_count()==1,"Bow missing draw blend")
			cast_ok=true
		if not seen.has(w.leg):
			seen[w.leg]=elapsed
			check(d.profile.checkpoint=="homeward" and d.profile.pilgrimage.leg==w.leg,"Homeward save")
			if reloads:
				var mark:int=w.leg
				d.show_menu()
				await process_frame
				d.profile=d.PROFILE.new()
				d.profile.restore(true,true)
				d.show_menu()
				await process_frame
				click("Continue Mithila")
				w=d.walk
				check(w and w.area=="homeward" and w.leg==mark,"Restore road home")
				continue
		match w.phase:
			"shelter":
				var canopy=w.cover
				if canopy.mode==canopy.TAKE:
					if canopy.route!=lane:click_lane(lane)
					else:action()
				elif canopy.mode==canopy.ARRIVED:action()
				elif canopy.order!=canopy.signed:click_lane(canopy.signed)
			"approach":
				if w.age>.41 and (w.distance<=1.32 or w.steer_to.is_empty()):action()
			"challenge":
				if w.age>.88:action()
			"receive":
				if w.age>1.18:contact=maxf(contact,w.give_gap)
			"brace":
				if w.age>.36 and not w.drawing and w.interact_lock<=.0:
					if taps and touch:click("String bow")
					elif taps:fire(false,false,down)
					else:fire(true,false,down)
				if w.drawing and w.clock-w.draw_start>.157 and fumble==0:
					if taps and touch:click("Lower")
					elif taps:key(KEY_Z)
					else:fire(false,true,down)
					check(not w.drawing and w.firm==.0 and w.phase=="brace","Incomplete draw strung bow")
					fumble=1
				elif w.firm>.272 and not paused:
					var moment:float=w.wind.travel
					d.pause_game()
					d._process(dt)
					d.unpause()
					fire(false,true,down)
					check(not w.drawing and w.firm==.0 and moment==w.wind.travel,"Held string on pause")
					paused=true
			"question":
				if w.age<.317:fire(false,true,down)
				if w.age>.69:
					click_lane(lane)
					check(w.selected==0 and not w.released,"Pre-empted answer")
					action()
			"answer":
				if w.age>.37 and w.age<.53:
					action()
					check(w.phase=="answer","Skipped speaker")
				if w.age>1.49:action()
			"aim_away":
				if w.age<.32:pass
				elif misses==0:
					fire(true,false,down)
					fire(false,true,down)
					check(not w.released,"Unguided release")
					click_lane(lane)
					misses=1
				elif misses==1 and w.selected!=0 and w.age>.61:
					var target:Vector2=w.project(w.open_sky(lane))
					print("SKY ",target," guest ",w.project(w.challenger.eye_position()))
					check(Rect2(Vector2.ZERO,w.size).has_point(target),"Sky mark outside viewport")
					if taps and tactics:click("Draw")
					elif taps:fire(false,false,target)
					else:fire(true,false,target)
					if w.drawing:misses=2
				elif misses==2 and w.clock-w.draw_start>.55:
					if taps and tactics:click("Loose")
					elif taps:fire(false,false,w.project(w.open_sky(lane)))
					else:fire(false,true,w.project(w.open_sky(lane)))
			"release":
				shot=w.shot_safe
				if w.age>2.61:check(w.wind.strength<.02 and not w.flight.arrow.visible,"Storm still active")
			"peace":
				if w.age>1.23:action()
			"farewell":
				lay=w.laid_down and w.archery.bow.to_global(w.archery.bow.grip).y<.133
				if w.age>.51:action()
		elapsed+=dt
		frame+=1
		if frame%18==0:await process_frame
	print("JOURNEY marks=",seen," hands=",contact," aim clearance=",shot," surrendered=",lay)
	check(fumble==1 and paused and lay and seen.size()==5,"Missing coda beat")
	check(contact<.012 and shot>1.21,"Grip and arrow clearance")
	check(d.mode=="chapter_end" and d.profile.checkpoint=="end","Return to chapter card")
	check(d.profile.pilgrimage.choices.score==23,"Overwrote ford")
	check(d.profile.ayodhya==saved_start.ayodhya and d.profile.dandaka==saved_start.dandaka,"Preserve II and III")
	if problem:return
	var file_before:=FileAccess.get_file_as_bytes(d.profile.path)
	d.show_menu()
	await process_frame
	click("Revisit Mithila")
	await process_frame
	click("The road home    ·    Vishnu’s bow")
	await await_playable()
	w=d.walk
	check(d.scene_id=="homeward" and not d.campaign_save and w.leg==0,"Independent Revisit")
	click("Skip scene")
	check(d.mode=="travel","Single tap skipped coda")
	click("Confirm skip")
	check(d.mode=="chapter_end" and file_before==FileAccess.get_file_as_bytes(d.profile.path),"Replay changed save")
	await process_frame
	click("Continue to Ayodhya")
	check(d.scene_id=="departure" or d.scene_id in d.KOSALA.AREAS,"Onward to II")

func access_layout() -> void:
	await process_frame
	var rects:Array[Rect2]=[]
	for btn:Button in d.hud.safe.find_children("*","Button",true,false):
		if not btn.visible:continue
		var r:=btn.get_global_rect()
		check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(r),"Settings overflow "+btn.text)
		for other in rects:check(not r.intersects(other),"Settings buttons overlap "+btn.text)
		rects.append(r)

func access_checks() -> void:
	await await_playable()
	d.pause_game()
	click("Display and sound")
	await access_layout()
	click("Aiming and movement")
	await access_layout()
	click("Draw the bow     ·     Hold")
	click("Move stick     ·     Left")
	click("Aim assistance     ·     Standard")
	click("Automatic low vault     ·     Off")
	click("Look sensitivity     ·     100%")
	click("Touch aim offset     ·     0%")
	check(d.profile.aim_assist==1.45 and d.profile.auto_vault and d.profile.left_handed and d.profile.tap_draw,"Assistance toggles")
	key(KEY_ESCAPE)
	click("Captions and motion")
	click("Reduced camera motion     ·     Off")
	click("High contrast warnings     ·     Off")
	click("Reduce flashes     ·     Off")
	click("Larger captions     ·     Off")
	click("Back")
	click("Keyboard bindings")
	await access_layout()
	click("Dodge      ·      R")
	key(KEY_C)
	check(d.profile.key(KEY_C)==KEY_R and d.profile.key(KEY_R)==KEY_C,"Swap occupied key")
	click("Interact      ·      E")
	key(KEY_G)
	click("Combat keys")
	await access_layout()
	click("Focus      ·      Tab")
	key(KEY_ESCAPE)
	check(d.profile.key(KEY_TAB)==KEY_TAB,"Cancel remap")
	click("Camera keys")
	await access_layout()
	click("Look left      ·      J")
	key(KEY_A)
	click("Sprint      ·      Shift")
	key(KEY_B)
	check(d.profile.key(KEY_J)==KEY_A and d.profile.key(KEY_A)==KEY_J,"Free look and movement swap")
	check(d.profile.key(KEY_SHIFT)==KEY_B,"Sprint remap")
	click("Travel keys")
	await access_layout()
	click("Back")
	click("Back")
	click("Retry checkpoint")
	await await_playable()
	for i in 11:d._process(dt)
	var yaw:float=w.view.yaw
	for code in [KEY_J,KEY_A,KEY_B]:
		var press:=InputEventKey.new()
		press.physical_keycode=code
		press.keycode=code
		press.pressed=true
		Input.parse_input_event(press)
		Input.flush_buffered_events()
		var moving:Vector2=w.view.movement()
		w.view.orbit_input(dt)
		if code==KEY_J:
			check(moving.x<-.8 and absf(w.view.yaw-yaw)<.0001,"Remapped strafe turned camera")
		elif code==KEY_A:
			check(moving.length()<.0001 and absf(w.view.yaw-yaw)>.014,"Remapped camera moved feet")
		else:check(w.view.sprinting(Vector2.UP),"Remapped sprint")
		var lift:=press.duplicate() as InputEventKey
		lift.pressed=false
		Input.parse_input_event(lift)
		Input.flush_buffered_events()
	check(not w.view.sprinting(Vector2.UP) and w.view.movement()==Vector2.ZERO,"Remapped release stuck")
	if not touch:
		check(w.guide.hint_text("Try again   [E]")=="Try again   [G]","Action label after swap")
		check(w.guide.hint_text(w.guide.aid_label(false))=="Longer warning   [E]","Remapped aid twice")
		var axis:=InputEventJoypadMotion.new()
		axis.axis=JOY_AXIS_RIGHT_X
		axis.axis_value=.08
		w.handle(axis)
		check(not w.guide.pad_hints,"Stick drift replaced keyboard labels")
		axis.axis_value=.67
		w.handle(axis)
		check(w.guide.pad_hints and w.guide.hint_text("Draw   [E]")=="Draw   [A]","Pad action label used remapped A")
		check(w.guide.hint_text(w.guide.aid_label(false))=="Longer warning   [X]","Controller assist label")
		check(w.guide.hint_text("Jump   [Q]")=="Jump   [RB]","Controller jump label")
	key(KEY_R)
	check(not w.guide.pad_hints and (touch or w.guide.hint_text("Dodge   [R]")=="Dodge   [C]"),"Keyboard regained its remapped hints")
	check(w.hero.mobility.crouched,"R did not crouch after swap")
	key(KEY_R)
	for i in 13:d._process(dt)
	w.test_move=true
	w.manual_move=Vector2.UP
	w.hero.position=Vector3(2.82,.0,w.field.LOG.get_center().y+2.11)
	w.view.yaw=.0
	var lifted:=false
	for i in 72:
		d._process(dt)
		if w.hero.mobility.airborne and w.hero.mobility.vault:lifted=true
	print("VAULT ",w.hero.position," airborne=",lifted," crouched=",w.hero.mobility.crouched)
	check(lifted and w.hero.position.z<71.5,"No auto vault")
	w.manual_move=Vector2.ZERO
	if touch:
		check(w.guide.button_roll.position.x<w.size.x*.22,"Mirrored dodge")
		var anchor:Vector2=d.profile.stick_rest(w.size)
		finger(6,anchor,true)
		check(w.view.move_finger==6,"Right-side movement stick")
		finger(6,anchor,false)
	d.show_menu()
	await process_frame
	d.profile=d.PROFILE.new()
	d.profile.restore(true,true)
	d.show_menu()
	await process_frame
	var p=d.profile
	print("ACCESS ",p.bindings," tap=",p.tap_draw," assist=",p.aim_assist," offset=",p.aim_height," vault=",lifted)
	check(p.key(KEY_R)==KEY_C and p.key(KEY_C)==KEY_R and p.key(KEY_E)==KEY_G,"Bindings restore")
	check(p.key(KEY_J)==KEY_A and p.key(KEY_A)==KEY_J and p.key(KEY_SHIFT)==KEY_B,"Camera and sprint persistence")
	check(p.key(KEY_G)==KEY_E,"Remapping G stranded the guide action")
	var raw:=InputEventKey.new()
	raw.physical_keycode=KEY_G
	raw.keycode=KEY_V
	check(p.translate(raw).keycode==KEY_E,"Physical key preference")
	check(p.large_text and p.reduce_motion and p.contrast and p.steady_light and p.aim_assist==1.45 and p.sensitivity==1.25,"Access restore")
	d.route_data={"area":"ford","leg":0,"crossing":5,"x":.0,"z":78.}
	d.start_at("ford",true,0)
	w=d.walk
	await await_playable()
	for i in 18:d._process(dt)
	check(w.leg==1 and w.phase=="roam" and w.nearby_range()==1,"Legacy optional practice")
	var home:Vector3=w.hero.position
	key(KEY_E)
	check(w.phase=="roam","Original binding active")
	key(KEY_G)
	check(w.phase=="range" and w.optional_range,"Remapped interact")
	if "--pad-latch" in OS.get_cmdline_user_args():
		var right:=InputEventJoypadMotion.new()
		right.axis=JOY_AXIS_TRIGGER_RIGHT
		right.device=1
		right.axis_value=.73
		d._input(right)
		check(w.archery.holding,"Trigger did not begin draw")
		d.pause_game()
		check(not w.archery.holding,"Bow held across pause")
		d.unpause()
		for pressure:float in [.84,.72,.51,.67,.94]:
			right.axis_value=pressure
			d._input(right)
			d._process(dt)
		check(not w.archery.holding and not w.archery.pending,"A held trigger redrew after resume")
		right.axis_value=.0
		d._input(right)
		right.axis_value=.78
		d._input(right)
		check(w.archery.holding,"Fresh trigger pull ignored")
		key(KEY_Z)
		right.axis_value=.91
		d._input(right)
		check(not w.archery.holding and not w.archery.pending,"Cancel redrew a held trigger")
		right.axis_value=.0
		d._input(right)
		w.archery.cancel()
	var place:Vector2=w.archery.projected(0)*w.size-Vector2(.0,p.aim_height*w.size.y)
	finger(1,place,true)
	finger(1,place,false)
	for i in 26:d._process(dt)
	check(w.archery.holding and w.archery.pull==1. and w.archery.shots==0,"Single tap should keep bow drawn")
	click("Lower bow")
	check(not w.archery.holding and not w.archery.pending,"Cancel touch draw")
	for i in 2:
		finger(1,place,true)
		finger(1,place,false)
	for i in 49:d._process(dt)
	check(w.archery.shots==1 and w.archery.hits==1,"Second tap should fire one accurate arrow")
	click("Leave range")
	check(w.phase=="roam" and w.leg==1 and w.hero.position.distance_to(home)<.01,"Leave optional range")
	check(d.profile.ayodhya==saved_start.ayodhya and d.profile.dandaka==saved_start.dandaka,"Access changed later save")
	d.show_menu()

func gate_walk(way:PackedVector2Array) -> void:
	var index:=0
	var time:=.0
	var start:float=d.played_seconds
	var previous:Vector2=w.at()
	var idle:=.0
	var raised:=.0
	var angle:=.0
	var steps:=0
	var pressed:=false
	var peak:=.0
	var street:String=w.area
	while time<84. and not problem and w.phase=="roam":
		while index<way.size()-1 and w.at().distance_to(way[index])<.363:index+=1
		var offset:Vector2=way[index]-w.at()
		var fast:bool=tactics and w.distance>3.72 and offset.length()>1.71
		if fast!=pressed and keyboard:
			var event:=InputEventKey.new()
			event.physical_keycode=KEY_SHIFT
			event.keycode=KEY_SHIFT
			event.pressed=fast
			Input.parse_input_event(event)
			Input.flush_buffered_events()
			pressed=fast
		if w.distance<1.67:
			steer(Vector2.ZERO)
			if w.interact_lock<=.0:action()
		else:
			angle=w.view.yaw
			steer(offset.normalized().rotated(angle)*(1. if fast else .74))
		d._process(dt)
		peak=maxf(peak,w.hero.velocity.length())
		var stride:=previous.distance_to(w.at())
		if street=="city" and w.hero.position.y>.08:raised+=stride
		if stride<.007:idle+=dt
		else:idle=.0
		if idle>2.1:
			check(false,"Blocked "+street+" at "+str(w.at())+" going to "+str(way[index]))
		previous=w.at()
		time+=dt
		steps+=1
		if steps%25==0:await process_frame
	steer(Vector2.ZERO)
	print("WALK ",street," seconds=",snappedf(time,.01)," control=",snappedf(d.played_seconds-start,.01)," raised=",snappedf(raised,.01)," peak=",peak," frame=",dt)
	check(w.phase=="scene" and w.distance<2.17,"Entered the wrong scene")
	check(peak>4.43 if tactics else peak<2.68,"Walk or sprint driver lost correct speed")
	if street=="city":check(raised>28.,"Missed the raised street")
	check(time<60.,"Long approach "+street)

func entry_paths() -> void:
	const GATE=preload("res://mithila/space/promise/gate_road.gd")
	var visits:=[
		["ford",10,23.96,-66.,Vector2(.0,-76.)],
		["city",8,-22.,-53.,Vector2(-22.,-72.)],
		["city",8,-22.,-7.5,GATE.OLD_SILK],
		["court",8,.0,-33.,Vector2(.0,-77.)],
		["city",8,.0,63.3,GATE.SILK],
		["court",8,-36.78,45.1,GATE.HALL]
	]
	for visit in visits:
		d.show_menu()
		await process_frame
		d.profile.checkpoint=visit[0]
		d.profile.pilgrimage={"area":visit[0],"leg":visit[1],"x":visit[2],"z":visit[3],"crossing":7}
		d.resume_journey()
		w=d.walk
		await await_playable()
		if problem:return
		check(w.step_id()==visit[1] and w.area==visit[0],"Entry changed step")
		var goal:Vector2=visit[4]
		check(w.target_point.distance_to(goal)<.05,"Wrong destination after load "+str(w.target_point)+" at "+str(visit))
		var start:=Vector2(visit[2],visit[3])
		var way:PackedVector2Array=w.paths.route(w.at(),w.target_point)
		var length:=.0
		var raised:=.0
		for i in range(1,way.size()):
			var count:=ceili(way[i].distance_to(way[i-1])*5.)
			var span:=way[i].distance_to(way[i-1])
			length+=span
			for j in count:
				var at:=way[i-1].lerp(way[i],float(j)/count)
				if w.area=="city" and GATE.street(at.x,at.y)>.08:raised+=span/count
				check(w.paths.clear_floor(at),"Entered scenery at "+str(at))
		print("GATE ",visit[0]," from ",start," restored ",w.at()," target ",w.target_point," walk ",length," raised ",raised," corners ",way.size())
		check(way.size()>=2 and w.at().distance_to(start)<.01,"Load or path shifted at "+str(visit))
		if goal==GATE.SILK:
			check(raised>29. and length<89.,"Trail missed raised avenue "+str(way))
		if goal==GATE.HALL:check(length<72.,"Detour to assembly "+str(way))
		if goal in [GATE.HALL,GATE.SILK] and not problem:
			await gate_walk(way)
		if problem:break

func progress_at_ford() -> void:
	var local:bool="--outlet" in OS.get_cmdline_user_args()
	d.route_data={"area":"ford","leg":6,"x":31.,"z":9.,"choices":{"ford":"bridge"},"crossing":5} if local else {}
	d.start_at("ford",true,0)
	var last:=""
	var start:=.0
	var ready_time:=.0
	var held_at:=-1.
	var side:=1 if tactics else -1
	var shots:=0
	var water:=false
	var wet:=false
	var lowered:=false
	var saw_stop:=false
	var first_target:=false
	var last_pt:=Vector2.INF
	var at_rest:=.0
	var before_gate:=.0
	var from_gate:=.0
	var served:=false
	var passed:=false
	var route:={}
	while not problem and elapsed<485. and d.scene_id in ["ford","city","court"]:
		w=d.walk
		if not w.ready_to_play:await await_playable()
		if problem:break
		d._process(dt)
		if not is_instance_valid(w) or d.walk!=w:continue
		var now:=str(w.area,"/",w.step_id(),"/",w.phase)
		if last!=now:
			controls()
			start=elapsed
			last=now
			print("RIVER ",now," ",w.at()," T ",snappedf(elapsed,.01)," play ",snappedf(d.played_seconds,.01))
			route[now]=snappedf(elapsed,.01)
		var spent:=elapsed-start
		if w.area=="ford":
			var r=w.reveal.passage
			if r.crossing:
				if r.porter.pose.origin.z<4.99 and r.stream.position.y>.0:wet=true
				if r.porter.pose.origin.z<.0:served=true
			if r.passed:passed=true
		match w.phase:
			"roam":
				if w.area=="ford" and w.leg==1 and not first_target and not tactics:
					if spent>.468:
						check(w.nearby_range()==1,"Range invitation")
						first_target=true
						action()
				elif w.options.size()==1 and w.distance<=2.18 and w.interact_lock<=.0:
					action()
				else:
					var goal:Vector2=w.target_point
					if w.area=="ford" and w.leg==1:goal=Vector2(side*33.,41.)
					if w.steer_to.is_empty() or goal!=w.goal:
						w.goal=goal
						w.steer_to=w.paths.route(w.at(),goal)
						w.stuck_for=.0
						check(not w.steer_to.is_empty(),"Failed path "+now)
					if last_pt.distance_to(w.at())>.24:
						last_pt=w.at()
						at_rest=.0
					else:
						at_rest+=dt
						if at_rest>2.89:
							print("STUCK ",now," at ",w.at()," goal ",goal," directions ",w.steer_to.slice(0,4))
							check(false,"Travel blocked")
			"range":
				var a=w.archery
				if a.sluice:
					check(not a.backstop.is_finite(),"Firing toward gate with range clamp")
				else:
					check(a.backstop.is_finite() and a.backstop.distance_to(a.RANGE.STOP)<.011,"Missing backstop")
					for i in 3:
						if a.faces[i].global_position.distance_to(a.marks[i])>.01:check(false,"Moved target without its body")
				if shots==0 and not a.sluice and not saw_stop:
					var edge:=Vector2(82.,271.)
					fire(true,false,edge)
					fire(false,true,edge)
					saw_stop=true
				elif a.finish_in<.0 and not a.pending and a.release_time<.0 and spent>.31:
					var i:int=a.hit.find(false)
					if i>=0:
						var screen:Vector2=a.projected(i)*w.size
						if not a.holding:
							if a.shots==1 and not a.sluice:check(a.straw_hit,"Practice miss passed the bank")
							held_at=elapsed
							fire(true,false,screen)
						elif elapsed-held_at>.57:
							fire(false,true,screen)
							shots+=1
							check(shots<9,"Unreachable target")
			"scene":
				if spent>.462 and tactics:w.end_scene()
			"reveal":
				var r=w.reveal.passage
				if not water:
					before_gate=r.stream.position.y
					water=true
				if spent>1.414 and not lowered:
					check(r.stream.position.y<before_gate and r.flotsam[1].position.distance_to(r.homes[1])>.94,"Channel failed to drain")
					lowered=true
					var moment:float=r.clock
					d.pause_game()
					d._process(dt)
					d.unpause()
					check(r.clock==moment,"Carrier moved during pause")
					if tactics:
						click("Skip scene")
						check(r.passed and r.washed and r.porter.pose.origin.z< -20.,"Skipping left carrier in channel")
						served=r.passed and r.washed and r.porter.pose.origin.z< -20.
		elapsed+=dt
		frame+=1
		if frame%23==0:await process_frame
		if local and passed:break
	print("CHANNEL ",lowered," covered=",served," crossed=",passed," early=",wet," targets=",shots)
	check(lowered and served and passed and not wet,"Carrier crossing or flood state")
	if not local:check(d.scene_id=="janaka","Did not reach Janaka")

func garden_stitch() -> void:
	var language:="hi" if "--hindi" in OS.get_cmdline_user_args() else "en"
	d.profile.speech_language=language
	d.audio.select_language(language)
	d.route_data={"area":"court","leg":1,"x":-35.42,"z":47.19,"choices":{"ford":"bridge"}}
	d.start_at("court",true,0)
	w=d.walk
	await await_playable()
	if problem:return
	for i in 24:d._process(dt)
	check(w.target.scene=="blue" and w.phase=="roam" and w.distance<2.42,"Garden arrival")
	var centre:Vector2=w.guide.size*.5
	for height:float in [169.,344.,420.,522.]:
		var eyes:=centre-Vector2.UP*(-height*.45)
		var foot:=eyes+Vector2.DOWN*height
		for offset:float in [-38.,.0,24.]:
			var q:=eyes+Vector2(offset,60.)
			var safe:Vector2=w.guide.clear_hero(q,eyes,foot)
			check(absf(safe.x-eyes.x)>height*.24 or safe.y<=eyes.y-height*.17,"Diamond over Rama")
			check(w.guide.clear_hero(eyes+Vector2(233.,59.),eyes,foot)==eyes+Vector2(233.,59.),"Clear marker moved")
	var needle=w.stitch
	check(needle.nearby and needle.stopped_early,"Stitch should pause on approach")
	var screen=needle.set_piece
	var root_at:Vector3=w.hero.position
	var court_music:String=d.audio.cue
	action()
	var shots:={}
	var heard:=[]
	var quiet:=.0
	var advance:bool="--next-stitch" in OS.get_cmdline_user_args()
	var paused:=false
	var high:=.0
	var eye:=Vector3.ZERO
	var wide:=.0
	var frames:=0
	while w.phase=="scene" and not problem and elapsed<24.:
		d._process(dt)
		if w.phase!="scene":break
		if needle.introducing:
			quiet+=dt
			check(w.line==0 and w.line_clock==.0 and d.audio.current_line.is_empty() and not d.audio.speech.playing,"Voice during needle close-up")
			check(d.audio.cue=="promise-garden" and d.audio.beds[d.audio.active].playing,"Missing textile score")
			if advance and quiet>1.35:w.action()
		if not needle.introducing and not heard.has(w.line):
			check(d.audio.current_line=="promiseblue-"+str(w.line) and d.audio.speech.playing and d.audio.active_take.get("bank","en")==language,"Wrong line after stitch")
			heard.append(w.line)
		if not shots.has(needle.track):
			shots[needle.track]=snappedf(elapsed,.01)
			print("SHOT ",needle.track," t=",needle.elapsed," eye=",w.view.camera.position," face ",needle.daughter.eye_position())
		high=maxf(high,screen.tension if needle.elapsed<1.78 else .0)
		if not paused and needle.elapsed>.84:
			var time_now:float=needle.elapsed
			var anchor:Vector3=screen.anchor
			d.pause_game()
			d._process(dt)
			d.unpause()
			check(time_now==needle.elapsed and screen.anchor==anchor,"Paused needle moved")
			paused=true
		if needle.elapsed>3.28 and needle.elapsed<3.46:eye=needle.daughter.eye_position()
		if needle.elapsed>7.97:wide=maxf(wide,needle.fold)
		if tactics and needle.elapsed>1.08:click("Skip scene")
		elapsed+=dt
		frames+=1
		if frames%19==0:await process_frame
	print("STITCH poses=",shots," left_gap=",needle.grip_gap," right_gap=",needle.hold_gap," pinch=",needle.thumb_gap," opening=",wide," contact=",needle.contact_time," wet=",screen.floating," gardener=",needle.gardener_gap," brush=",screen.brush_gap)
	check(paused and not needle.active and not needle.daughter.visible and w.leg==2 and w.phase=="roam","Return from banner conversation")
	check(root_at.distance_to(w.hero.position)<.04 and d.profile.pilgrimage.leg==8,"Returned to Rama at blue pool")
	check(screen.parted==1. and screen.brushed and not screen.stitch.visible,"Finished banner state")
	check(quiet>1. and not needle.introducing and d.audio.cue==court_music and d.audio.current_line.is_empty(),"Garden left audio or intro behind")
	if advance:
		check(quiet<1.5 and heard==[0,1,2],"Next must leave line zero intact")
		return
	if tactics:check(heard.is_empty(),"Skip during stitch started a line")
	if not tactics:
		check(absf(quiet-needle.PRELUDE)<dt*2. and heard==[0,1,2],"Prelude or conversation incomplete")
		check(shots.size()==6 and needle.notched and needle.lifted>.999 and high>.87,"Missing stitch or gardener lift")
		check(needle.contact_time>8.15 and screen.floating>=2 and wide>.98,"Jasmine did not reach the pool")
		check(needle.grip_gap<.009 and needle.hold_gap<.008 and needle.thumb_gap<.021,"Hand contact during stitch")
		check(needle.gardener_gap<.029 and screen.brush_gap<.039,"Gardener or cloth missed the jasmine")
		check(eye.y>1.25,"Sita left her mark")
		d.show_menu()
		await process_frame
		d.profile=d.PROFILE.new()
		d.profile.restore(true,true)
		d.show_menu()
		click("Continue Mithila")
		await await_playable()
		w=d.walk
		check(w.leg==2 and w.stitch.saved and w.stitch.set_piece.parted==1.,"Checkpoint reverted mended banner")

func prologue() -> void:
	if "--movement" in OS.get_cmdline_user_args():
		await mobility_trials()
		skip=true
	high=touch or reloads
	var hospitality_only:bool="--hermitage" in OS.get_cmdline_user_args()
	var watch_only:bool="--watch" in OS.get_cmdline_user_args()
	if hospitality_only:d.start_at("ahalya",true,0)
	elif watch_only:d.start_at("siddhashrama",true,0)
	while frame<32000 and not problem and elapsed<299.:
		frame+=1
		if d.mode!="travel" or d.scene_id!="tataka":break
		if not w.ready_to_play:
			d._process(dt)
			OS.delay_msec(1)
			await process_frame
			continue
		if "--patient" in OS.get_cmdline_user_args() and w.leg in [1,2,3,4]:
			if w.leg==1 and not marks.has(1):
				check(not w.battle.patient and w.guide.aid.visible,"Assist must be offered before first throw")
				if touch:w.guide.aid.pressed.emit()
				else:key(KEY_G)
			check(w.battle.patient and w.battle.windup()>=1.79 and w.battle.charge_warning()>1.5,"Longer warnings lost")
		if not marks.has(w.leg):
			verify_save()
			if reloads:
				await reload()
				continue
		elapsed+=dt
		age+=dt
		var now:=str(w.leg,"/",w.phase)
		if now!=prev:
			if prev.ends_with("down"):
				worst=elapsed-down_at
				check(worst<1.99 and w.leg==4 and w.battle.hp==3,"Local retry")
				restarted=true
			age=.0
			prev=now
			controls()
			print("PHASE ",snappedf(elapsed,.01)," ",now," ",w.at().snapped(Vector2.ONE*.1)," hp=",w.battle.hp," dir=",w.battle.lane)
		if skip:
			click("Skip to road")
			check(d.mode=="travel","Premature skip")
			click("Confirm skip")
			break
		if not pause_checked and w.leg==1 and w.phase=="windup":pause_check()
		if w.leg==0 and w.phase=="answer":
			var age_s:float=w.battle.age
			if age_s>.42 and age_s<.9:check(not w.foe.visible and w.clearing.first_steps>0,"No footfall before reveal")
			if age_s>2.:
				check(w.clearing.first_steps==3 and w.foe.visible,"Missing ridge entrance")
				check(w.clearing.shadow>.3 and w.foe.position.distance_to(w.battle.RIDGE)<.025,"Ridge lighting or footing")
		if w.leg==1:check(is_zero_approx(w.clearing.shadow),"Ridge lighting leaked into fight")
		if w.phase=="exposed" and w.leg<=2:limbs[w.leg]=w.clearing.guard.mounts[w.leg-1].visible
		if w.phase=="counter":
			check(not w.clearing.guard.mounts[1].visible,"Unbroken shoulder")
			if w.battle.age>2.66:
				check(w.clearing.counter_hit and w.brother.position.distance_to(w.foe.position)<1.84,"Brother reached the exposed flank")
		act()
		if d.mode!="travel" or d.scene_id!="tataka":break
		d._process(dt)
		if frame%24==0:await process_frame
	if not skip and not problem and not hospitality_only:await watch()
	if not skip and not problem:await hospitality()
	check(d.scene_id=="road" and d.mode!="travel","Handoff to the road")
	check(d.profile.checkpoint=="road" and d.profile.pilgrimage.get("area","")!="tataka","Road checkpoint")
	check(d.profile.ayodhya==saved_start.ayodhya and d.profile.dandaka==saved_start.dandaka,"Preserve II and III")
	if not skip and not watch_only and not hospitality_only:
		check(not counter.is_empty(),"No completed prologue")
		check(marks.size()==7 and pause_checked,"All saved phases")
		check(limbs.size()==2 and limbs[1] and limbs[2],"Arm targets")
		if tactics:
			check(counter.blocks==2 and counter.dodges>0,"Both branches and dodge")
			check(counter.hits>=4 and counter.misread==1 and restarted,"Failed protection, missed echo and defeat")
		else:check(counter.intercepts>=6 and counter.hits==0,"Clean intercept route")
	print("CHECKPOINTS ",marks," retry ",worst," counters ",counter)
	print("TIMING active=",d.played_seconds," directed=",d.directed_seconds," elapsed=",elapsed," inputs=",inputs)
	if not problem:
		await await_playable()
		check(d.mode=="story" and d.scene_id=="road","Road film did not open")
		if full:await old_routes()

func lift_input(down:bool) -> void:
	if touch:finger(6,d.hud.action_button.get_global_rect().get_center(),down)
	elif mouse:
		var press:=InputEventMouseButton.new()
		press.button_index=MOUSE_BUTTON_LEFT
		press.position=Vector2(603.,328.)
		press.pressed=down
		d._input(press)
		inputs+=1
	else:key(KEY_SPACE,down)

func hall() -> void:
	d.start_at("lift",true,0)
	for i in 3000:
		if d.mode=="stage":break
		d._process(dt)
		OS.delay_msec(1)
		await process_frame
	if not check(d.mode=="stage" and d.stage.stage_id=="lift","Load Shiva's bow"):return
	var stage=d.stage
	var table=stage.view.bow_table
	check(d.audio.cue.is_empty(),"No score during bow trial")
	var opening:float=table.bottom
	var b:=false
	var loose:=false
	var raised:=false
	var paused:=false
	var turned:=false
	var fallen:=false
	var hushed:=false
	var loud:=false
	var quiet:=.0
	var peak:=.0
	var string:=.0
	var positions:={}
	var start:=.0
	lift_input(true)
	while d.mode=="stage" and elapsed<23. and not problem:
		d._process(dt)
		elapsed+=dt
		if d.mode!="stage":break
		if elapsed>.33 and not stage.held and stage.part==0 and not b:check(false,"Cannot hold lift")
		if not stage.braced:continue
		var clock:float=stage.clock
		if start==.0:start=elapsed
		if not positions.has(stage.lens.last):positions[stage.lens.last]=clock
		if stage.part<2:
			check(absf(table.bottom-opening)<.001,"Flowers fell before break")
			if clock>=1.16:peak=maxf(peak,stage.grip_error())
			if clock>=2.29:string=maxf(string,stage.string_error())
		if stage.part==0 and tactics and not b and clock>.48:
			lift_input(false)
			b=true
		elif stage.part==0 and b and not loose and clock<.15:
			loose=true
			lift_input(true)
		elif stage.part==1 and not raised:
			check(not stage.ready_for_press and not stage.held,"Latch lost")
			lift_input(false)
			lift_input(true)
			raised=true
		elif stage.part==2:
			if not paused:
				lift_input(false)
				d.pause_game()
				var mark:float=table.bottom
				d._process(dt)
				d.unpause()
				paused=true
				check(stage.clock==clock and table.bottom==mark,"Pause advanced the shock")
			var dt_break:float=clock-3.22
			if dt_break>.246 and dt_break<.451:
				if is_instance_valid(stage.strike) and stage.strike.volume_db< -48.:
					hushed=true
					quiet+=dt
			if dt_break>.85 and is_instance_valid(stage.strike) and stage.strike.volume_db> -8.:loud=true
			if stage.father_turn>.972:
				turned=true
				check(table.bottom>.149,"Garland moved before Janaka turned")
			if dt_break>1.34:fallen=table.bottom<.038 and stage.father_turn<.052
		frame+=1
		if frame%18==0:await process_frame
	print("BOW cuts=",positions," grip=",peak," string=",string," landing=",table.bottom," turn=",turned," trough=",quiet," tail=",loud," time=",elapsed-start)
	check(raised and paused and turned and fallen and (not tactics or loose),"Missing garland, turn, pause or weight")
	check(peak<.016 and string<.026,"Hand lost the bow")
	check(hushed and loud,"Missing silence or return of the echo")
	check(d.scene_id=="thunder" and d.profile.checkpoint=="thunder","Bow transition")
	if problem:return
	await await_playable()
	check(d.mode=="story" and d.hud.film.view.bow_table.resting,"The fallen flowers floated back")

func inspect_string() -> void:
	await await_playable()
	var intro=w.first_string
	check(intro.active and w.view.directed_frame,"Start with binding")
	check(w.text_time<=.0 and not w.hero.travelling,"Do not spend the warning before we move")
	controls()
	if tactics:
		if mouse:
			var b:=InputEventMouseButton.new()
			b.device=0
			b.button_index=MOUSE_BUTTON_RIGHT
			b.pressed=true
			b.position=Vector2(630,290)
			d._input(b)
			var m:=InputEventMouseMotion.new()
			m.device=0
			m.relative=Vector2(20,30)
			d._input(m)
		else:steer(Vector2.UP)
		d._process(dt)
		if mouse:check(w.view.manual_camera and absf(w.view.yaw)>.03,"First frame camera ignored")
		else:check(w.hero.travelling or w.hero.position.z<78.,"First frame walk ignored")
		steer(Vector2.ZERO)
	else:
		var lowest:=INF
		var highest:=.0
		var count:=0
		while intro.active and count<830:
			if count==9:
				var stamp:float=intro.age
				var point:Vector3=intro.pad
				pause_check()
				check(intro.age==stamp and intro.pad==point,"Pause changed knot pose")
			d._process(dt)
			count+=1
			if intro.active:
				var distance:float=w.hero.palm(true).distance_to(w.archery.bow.to_global(w.archery.bow.grip))
				check(distance<.003,"Bow grip lost")
				if intro.age>2.78 and intro.age<3.98:
					var h:float=intro.reed.position.y
					lowest=minf(lowest,h)
					highest=maxf(highest,h)
				if intro.age>.53 and intro.age<1.89:
					# Test the pose against camera pixels in addition to IK error.
					var mark:Vector2=w.project(intro.felt)/w.size
					check(mark.x>.225 and mark.x<.775 and mark.y>.20 and mark.y<.78,"Knot outside framing")
				if count%13==0:await process_frame
				if count%12==0 and intro.age<4.1:
					print("SERVING ",intro.age," point=",intro.felt," thumb=",intro.pad," catch=",intro.caught)
		print("KNOT thread gap=",intro.thread_gap," catch gap=",intro.catch_gap," descent=",highest-lowest," age=",intro.age)
		print("CATCH thumb axis separation ",intro.shaft_gap)
		check(intro.shaft_gap>.003 and intro.shaft_gap<.019,"Thumb missed shaft")
		check(intro.tightened and intro.thread_gap<.012,"Thumb missed binding")
		check(intro.saved and intro.catch_gap<.013 and highest-lowest>.22,"Arrow was not caught")
	check(not intro.active and not intro.tail.visible and not intro.reed.visible,"Interrupted pose left props")
	check(not w.view.directed_frame and w.view.camera_eye.distance_to(w.hero.position)>3.,"Still in close shot")
	check(w.text_time>5. and w.caption.begins_with("Tataka"),"No warning")
	check(w.leg==0 and w.phase=="approach" and d.mode=="travel","Idle skipped gameplay")
	controls()

func minimum_touch(place:String) -> void:
	# Scale 1280 by 720 logical UI units into the requested CSS viewport.
	# Do not rely on the desktop touch simulator's pixel density.
	await process_frame
	await process_frame
	var css:=minf(667./d.hud.screen.size.x,375./d.hud.screen.size.y)
	var boxes:Array[Rect2]=[]
	var names:Array[String]=[]
	var small:=INF
	for control:Control in d.hud.safe.find_children("*","Control",true,false):
		if not control is Button and not control is HSlider:continue
		if not control.is_visible_in_tree():continue
		var caption:String=control.text if control is Button else "Master volume"
		var r:=control.get_global_rect()
		small=minf(small,minf(r.size.x,r.size.y)*css)
		check(minf(r.size.x,r.size.y)*css>=44.,"Touch under 44px %s %s "%[place,caption]+str(r))
		check(Rect2(Vector2.ZERO,d.hud.screen.size+Vector2.ONE).encloses(r),"Outside %s %s "%[place,caption]+str(r))
		for j in boxes.size():
			check(not r.intersects(boxes[j]),"Touch overlap "+caption+" "+names[j]+" "+str(r)+" "+str(boxes[j]))
		boxes.append(r)
		names.append(caption)
	print("PHONE ",place," controls=",boxes.size()," smallest=",small)
	check(boxes.size()>0,"Empty menu "+place)

func phone_checks() -> void:
	await await_playable()
	d.pause_game()
	await minimum_touch("pause")
	click("Display and sound")
	await minimum_touch("settings")
	for tab in ["Aiming and movement","Captions and motion","Keyboard bindings"]:
		click(tab)
		await minimum_touch(tab)
		if tab=="Keyboard bindings":
			for group in ["Combat keys","Camera keys"]:
				click(group)
				await minimum_touch(group)
		click("Back")
	click("Back")
	click("Return to title")
	for area:String in d.KOSALA.AREAS:d.profile.ayodhya.solved.visits[area]={}
	for area:String in d.DANDAKA.AREAS:d.profile.dandaka.solved.visits[area]={}
	for checkpt in ["homeward","end"]:
		d.profile.checkpoint=checkpt
		d.show_menu()
		await minimum_touch("All chapters "+checkpt)
		for name in ["Revisit Mithila","Revisit a place","Revisit Dandaka"]:
			click(name)
			await minimum_touch(name)
			click("Back")
	d.profile.ayodhya={}
	d.profile.dandaka={}
	d.profile.mithila_visits={}
	d.profile.checkpoint=""
	d.show_menu()
	await minimum_touch("No progress")
	click("Credits")
	await minimum_touch("Credits")
	click("Engine notices")
	await minimum_touch("Engine notices")
	click("Back")
	click("Back")
	d.route_data={"area":"vigil","choices":{"ford":"rope1","score":26},"play":720.,"film":163.}
	d.scene_id="wedding"
	d.hud.mithila_end()
	await minimum_touch("End of Mithila")

func archery_contacts() -> void:
	d.route_data={}
	d.start_at("ford",true,0)
	w=d.walk
	await await_playable()
	for i in 20:d._process(dt)
	check(w.nearby_range()==1,"Near the east invitation")
	action()
	var a=w.archery
	if not check(w.phase=="range","No range available"):return
	var marks:={"miss":1.16,"precise":.83,"assist":.83,"normal":.62,"gold":.0}
	var n:=0
	for kind:String in marks:
		d.profile.aim_assist=1.45 if kind in ["assist","miss"] else .70 if kind=="precise" else 1.
		var index:=1 if kind in ["normal","gold"] else 0
		var aim:Vector3=a.marks[index]+Vector3.RIGHT*float(marks[kind])
		var p:Vector2=w.view.camera.unproject_position(aim)*w.size/Vector2(w.view.viewport.size)
		for delay in 15:d._process(dt)
		fire(true,false,p)
		for hold in ceili(.63/dt):d._process(dt)
		fire(false,true,p)
		n+=1
		var saved:=Vector3.INF
		for tries in ceili(2.22/dt):
			d._process(dt)
			if a.release_time>=.0:
				if not saved.is_finite():saved=a.velocity
				check(saved==a.velocity,"In-flight correction")
			if a.travel==a.duration and not a.flight and a.shots==n and a.release_time<.0:break
		var r:float=a.position_at(a.duration).distance_to(a.marks[index])
		print("RIM ",kind," target=",index," result=",a.struck," correction=",a.correction," contact=",r," feedback=",a.feedback)
		check(a.shots==n,"Expected one shot")
		if kind in ["miss","precise"]:check(a.struck<0 and a.correction==.0 and a.straw_hit,"Air counted as a hit")
		else:
			check(a.struck==index and r<=a.rim(),"Lodged outside visible straw")
			check(a.correction>.14 if kind=="assist" else a.correction<.001,"Wrong correction")
			var lodged:Node3D=a.lodged.back()
			var tip:=lodged.to_global(Vector3.BACK*.79)
			check(tip.distance_to(a.marks[index])<=a.rim()+.001,"Visible tip outside scored face")
		if problem:break
	click("Leave range")
	check(w.phase=="roam" and w.leg==1,"Optional range not left")


# Sample the action ring over both approaches and the outer corners.
# Use the live flight solver and its per-tick collision check, without
# repeatedly starting the loose audio or changing the campaign save.
func watch_windows() -> void:
	d.route_data={"area":"siddhashrama","leg":2}
	d.start_at("siddhashrama",true,0)
	w=d.walk
	await await_playable()
	if not check(w.leg==2 and w.phase=="stand","Window fixture"):return
	var s=w.shot
	var total:=0
	for leg in [1,2,3,4]:
		w.leg=leg
		w.wave=0
		for side in [-1,1]:
			for longer in [false,true]:
				w.patient=longer
				s.prepare(side)
				for spot:Vector2 in [w.FIELD.HIGH,w.FIELD.LOW,Vector2(-7.6,59.6),Vector2(7.6,74.9)]:
					var at:Vector3=w.field.on_floor(spot)+Vector3.UP*1.46
					var open:=0
					var closed:=false
					for i in 101:
						s.time=i*.01*s.span
						s.seen=s.at(s.time)
						var phase:int=s.timing(at)
						if phase==1:closed=true
						if phase!=0:continue
						if not check(not closed,"Reopened after window"):return
						s.origin=at
						s.target=s.prediction(at)
						s.duration=s.flight_time(s.origin,s.target)
						s.strike=true
						s.elapsed=.0
						var result:=""
						for j in 140:
							result=s.update(1./60.)
							if not result.is_empty():break
						if not check(result==s.HIT[leg],"Misleading ring on leg %d from %s at %d%%, got %s"%[leg,at,i,result]):return
						open+=1
					if not check(open>21 and closed,"No usable opening"):return
					total+=open
		await process_frame
	print("WATCH viable shots=",total," touch=",touch," both lanes and both reaction settings")

func shot_steps() -> void:
	for leg in [1,2]:
		for side:float in [-1.,1.]:
			d.route_data={"area":"siddhashrama","leg":leg,"upper":side>.0,"start":1,"wind":1}
			d.start_at("siddhashrama",true,0)
			w=d.walk
			await await_playable()
			if not check(w.leg==leg and w.phase=="stand","Draw footwork fixture"):return
			w.test_move=true
			for i in ceili(.4/dt):d._process(dt)
			action()
			for i in ceili(.21/dt):d._process(dt)
			fire(true)
			var from:Vector3=w.hero.position
			var furthest:=.0
			var slow:float=1.34 if leg==1 else .91
			var toe:=100.
			var high:=-100.
			var wrist:=.0
			var timer:=.0
			var stride=w.archery.footing
			while timer<1.89 and not problem:
				w.manual_move=Vector2(side if timer<1.07 else -side,.0)
				d._process(dt)
				timer+=dt
				var body=w.hero
				var delta:float=Vector2(body.position.x-from.x,body.position.z-from.z).length()
				furthest=maxf(furthest,delta)
				var front:=0.
				var base:=100.
				for i in 2:
					var foot:Vector3=body.feet.midpoint(i)
					base=minf(base,foot.y-w.field.rise(foot.x))
					front=maxf(front,foot.y-w.field.rise(foot.x))
				toe=minf(toe,base)
				high=maxf(high,front)
				var bow=w.archery.bow
				var palm:Vector3=body.rig.to_global(body.rig.get_bone_global_pose(body.wrist_l)*w.archery.HAND.marker(w.archery.HAND.FIELD_RADIUS))
				wrist=maxf(wrist,palm.distance_to(bow.to_global(bow.grip)))
				check(w.drawing and body.motion=="range/Shoot","Draw cancelled by movement")
				check(body.velocity.length()<=slow+.005 and w.field.EDGE.has_point(w.at()),"Exceeded aim speed or bounds")
				if ceili(timer/dt)%13==0:await process_frame
			w.manual_move=Vector2.ZERO
			print("AIMSTEP ",leg," side=",side," steps=",stride.steps," peak=",stride.peak," slip=",stride.slip," pace=",furthest," toe=",toe," high=",high," grip=",wrist)
			check(furthest>slow*.74 and stride.steps>=5,"No space gained")
			check(stride.peak>.065 and high>.036 and toe>-.029,"Grounding on the drawn step")
			check(stride.slip<.042 and wrist<.003,"Foot slide or hand detached")
			if problem:return
			if side<.0:
				key(KEY_Z)
				check(not stride.active and not w.drawing,"Cancel failed")
			else:
				fire(false,true)
				check(not stride.active and not w.drawing,"Release failed")
				for i in ceili(.85/dt):d._process(dt)
				check(w.counters.intercept==1 if leg==1 else w.counters.cast_out==1,"Missed while moving")
			await process_frame

func light_walk() -> void:
	var locals:bool="--quick" in OS.get_cmdline_user_args()
	var path:="market" if tactics else "avenue"
	var seed:={"area":"vigil","leg":2,"x":-20. if tactics else 2.,"z":-31.3,"heading":.0}
	d.route_data=seed if locals or full else {}
	if full:d.route_data={"area":"vigil","leg":5,"x":.0,"z":55.}
	d.start_at("vigil",true,0)
	w=d.walk
	await await_playable()
	var previous:=""
	var last:=.0
	var lamp_seen:=false
	var restored:=false
	var reach:=.0
	var arrive:=.0
	var road:=.0
	var lamps:=0
	var passed_stalls:=false
	var carrier:=false
	var thrown:=false
	var deliberate:=false
	if full:
		check(w.lights.old and w.step_id()==5 and w.rows.size()==6,"Sent legacy save backwards")
		check(w.rows[3].x==-44. and w.rows[4].x==44.,"Legacy family route changed")
		return
	while elapsed<245. and not problem and d.scene_id=="vigil":
		elapsed+=dt
		d._process(dt)
		if not is_instance_valid(w) or d.walk!=w:break
		var id:int=w.step_id()
		var now:=str(id,"/",w.phase)
		if now!=previous:
			last=elapsed
			previous=now
			controls()
			print("LAMP ",now," at=",w.at()," count=",w.lights.row," elapsed=",snappedf(elapsed,.01))
		check(w.hero.position.is_finite(),"Invalid light step")
		if w.lights.row>lamps:
			lamps=w.lights.row
			var pair:=1 if tactics else 2
			var row:int=lamps
			if row>=1:
				var mask:int=3<<(pair*2)
				check((w.district.lanterns.lit[row]&mask)==mask,"Lamps not on selected street")
		if elapsed-last>69.:
			check(false,"Stalled at "+now+" "+str(w.at()))
			break
		if w.phase=="roam":
			if id==5:
				check(w.chosen.get("vigil")==path and w.lights.row>0,"Lost selected street")
				if locals:
					if "--pass-guard" in OS.get_cmdline_user_args():
						var avoid:=Vector2(2.77+w.lights.place,-24.)
						var nearest:=INF
						var limit:=.0
						steer(Vector2.UP)
						while w.lights.row<2 and limit<16.:
							d._process(dt)
							limit+=dt
							nearest=minf(nearest,w.at().distance_to(avoid))
							if int(limit*30.)%24==0:await process_frame
						steer(Vector2.ZERO)
						print("PASSED guard ",w.at()," margin ",nearest," time ",limit," thumb ",w.lights.thumb_gap)
						check(nearest>=.615 and w.at().y> -16. and w.lights.row==2,"Stuck on shoulder")
						check(w.lights.thumb_gap<.03 and w.lights.thumb_gap>.006,"Grasp missed taper")
					break
				if reloads and not restored and lamps>=3:
					var selected:int=d.profile.pilgrimage.choices.lights
					var mark:Vector2=w.at()
					d.show_menu()
					await process_frame
					d.profile=d.PROFILE.new()
					d.profile.restore(true,true)
					d.show_menu()
					await process_frame
					click("Continue Mithila")
					await await_playable()
					w=d.walk
					check(w.lights.row==selected and w.chosen.get("vigil")==path,"Restored wrong lights")
					check(w.at().distance_to(mark)<.26,"Lost the checkpoint position")
					restored=true
					continue
			if id==6:
				check(w.target.x==(-22. if tactics else 22.),"Host took the wrong street")
				carrier=w.view.actors.dasharatha.visible
			if id==12:
				thrown=w.view.actors.janaka.visible and w.view.actors.dasharatha.visible
			var p:Vector2=w.target_point
			if id==2:p=Vector2(-19.92 if tactics else 2.08,-30.)
			if id==5 and tactics and not passed_stalls:
				p=Vector2(-22.,48.)
				passed_stalls=w.at().distance_to(p)<.86
				if w.at().y< -28.:check(w.route.size()>1 and w.route.has(p),"Guide left the market")
			if w.at().distance_to(p)<1.64 and w.distance<1.65 and w.interact_lock<=.0:
				if id==2:check(w.guide.button_act.visible,"No light action on touch")
				action()
			elif w.goal!=p or w.steer_to.is_empty():
				w.goal=p
				w.steer_to=w.paths.route(w.at(),p)
				w.stuck_for=.0
				if w.at().distance_to(p)>2.:check(not w.steer_to.is_empty(),"Unreachable "+now)
		elif w.phase=="scene":
			if tactics or elapsed-last>.52:w.end_scene()
		elif w.phase=="offer":
			var water=w.welcome
			if w.interact_lock<=.0:
				if water.complete() or water.amount<.035:action()
				elif water.pours[water.selected*3+water.cup]>.701:
					var dest:int=water.unfilled()
					if touch:w.guide.street_controls[dest].pressed.emit()
					else:key(KEY_1+dest)
				elif not water.flow:action()
		elif w.phase=="kindle":
			var ceremony=w.lights
			if not deliberate and ceremony.age>=.41:
				var t:float=ceremony.age
				d.pause_game()
				d._process(dt)
				d.unpause()
				check(ceremony.age==t and not ceremony.guarded,"Pause changed flame")
				deliberate=true
			if skip:
				w.end_scene()
				continue
			if w.interact_lock<=.0 and not ceremony.guarded and elapsed-last>.933:
				check(w.guide.button_act.visible,"No shield action")
				action()
			if ceremony.lit:
				lamp_seen=true
				reach=maxf(reach,ceremony.gap)
				arrive=ceremony.contact
			check(w.paths.clear_floor(w.at()),"Lamp stance intersects a stall")
		road=maxf(road,w.step_sum)
		frame+=1
		if frame%27==0:await process_frame
	print("LAMPS path=",path," gesture=",lamp_seen," palm=",reach," flame=",arrive," road=",road," saved=",restored)
	if not skip:check(lamp_seen and reach<.022 and arrive<.016,"Failed handoff")
	if locals:return
	check(not reloads or restored,"No save checked")
	check(lamps==5 and carrier and thrown,"Family or lit rows missing")
	check(d.scene_id=="wedding","Did not reach wedding")
	check(d.profile.ayodhya==saved_start.ayodhya and d.profile.dandaka==saved_start.dandaka,"Cross-save corruption")

func if_goal(index:int,win:bool) -> void:
	var id:String=d.mithila_goal.CARDS[index][0]
	var forest:=index<2
	if not is_instance_valid(d.walk):return
	w=d.walk
	await await_playable()
	check(w.leg==1 and not d.campaign_save and d.mithila_goal.active==id,"Replay first exchange")
	if problem:return
	var phase:=""
	var start:=elapsed
	tactics=index==1
	restarted=true
	reloads=index==2 and win
	while d.mode=="travel" and elapsed-start<127. and not problem:
		age+=dt
		elapsed+=dt
		var now:=str(w.leg,"/",w.phase)
		if phase!=now:
			controls()
			age=.0
			phase=now
			print("GOAL ",id," ",phase)
		if forest:
			if w.leg>=2:tactics=false
			act()
		else:
			if w.phase=="stand" and age>.37:action()
			if w.phase=="attack":trial_pass()
		d._process(dt)
		if frame%30==0:await process_frame
		frame+=1
	if problem:return
	check(d.mode=="chapters" and d.mithila_goal.completed==id,"No goal result "+id)
	check(d.mithila_goal.success==win,"Expected goal "+id+" "+str(win)+" "+d.mithila_goal.result)
	check(not d.walk and d.mithila_goal.active.is_empty(),"Left replay running")
	print("REVISIT ",id," reached=",d.mithila_goal.success," ",d.mithila_goal.result," ",d.mithila_goal.report)
	if touch:await minimum_touch("Goal outcome")

func score_goals() -> void:
	d.show_menu()
	d.profile.mithila_visits={"tataka":true,"siddhashrama":true}
	d.profile.save()
	var disk:=FileAccess.get_file_as_bytes(d.profile.path)
	var data:Dictionary=d.profile.pilgrimage.duplicate(true)
	await process_frame
	click("Revisit Mithila")
	await process_frame
	click("Optional goals")
	await process_frame
	if touch:await minimum_touch("Optional goals")
	click("Stand your ground")
	w=d.walk
	await await_playable()
	click("Leave goal")
	click("Confirm skip")
	check(not d.walk and d.mode=="chapters","Goal skip started road")
	await process_frame
	for index:int in [2,3,0,1]:
		if problem:return
		click(d.mithila_goal.CARDS[index][2])
		if index==2:
			await if_goal(index,false)
			if problem:return
			await process_frame
			click("Try again")
		await if_goal(index,true)
		if problem:return
		check(d.profile.ayodhya==saved_start.ayodhya and d.profile.dandaka==saved_start.dandaka,"Damaged another chapter")
		check(d.profile.pilgrimage==data and FileAccess.get_file_as_bytes(d.profile.path)==disk,"Changed story save")
		await process_frame
		click("Optional goals")
		await process_frame

func forest_camera(hz:float) -> void:
	var view=w.view
	var body=w.hero
	var trees=w.clearing
	var aim:=Vector3(2.42,1.65,48.22)
	var trunk:Vector2=w.paths.TREE
	check(trees.canopies>=3,"Missing close leaf materials")
	body.position=Vector3(2.42,.0,58.74)
	view.yaw=.0
	view.pitch=.035
	view.shoulder_weight=1.
	var drift:=.0
	var last:=INF
	for i in int(hz):
		trees.shoulder(1./hz)
		view.frame_orbit(body.position,1./hz,i==0)
		trees.foreground()
		var screen:Vector2=w.project(aim)
		if is_finite(last):drift=maxf(drift,absf(screen.x-last))
		last=screen.x
		check(w.facing(aim) and not view.camera.is_position_behind(aim),"Lost target during shoulder change")
		check(view.camera.position.distance_to(body.eye_position())>2.17,"Camera inside face")
	check(view.shoulder_side<-.95,"No clear shoulder")
	check(drift<.16*w.size.x,"Camera jumped during sidestep")
	# With the camera directly behind a trunk the actor still needs to
	# read. When facing back into cover the trunk has to come back.
	body.position=Vector3(trunk.x,.0,trunk.y-1.61)
	view.shoulder_weight=.0
	trees.shoulder(1./hz)
	view.frame_orbit(body.position,1./hz,true)
	trees.foreground()
	check(not trees.branches[0].visible and not trees.branches[1].visible,"Cover occluded player")
	view.yaw=PI
	view.frame_orbit(body.position,1./hz,true)
	trees.foreground()
	check(trees.branches[0].visible and trees.branches[1].visible,"Cover disappeared when in front")
	check(w.paths.reach_cover(body.eye_position(),body.eye_position()+Vector3.BACK*7.)<1.,"Shot passed through visible cover")
	d.profile.reduce_motion=true
	view.yaw=.0
	view.shoulder_weight=1.
	body.position=Vector3(2.42,.0,58.74)
	trees.shoulder(1./hz)
	check(view.shoulder_side==1.,"Reduced motion moved shoulder")
	d.profile.reduce_motion=false
	view.shoulder_weight=.0
	print("CANOPY rate=",hz," drift=",drift," fade=",trees.canopies)

func stone_check() -> void:
	d.route_data={"area":"tataka","leg":1,"x":5.24,"z":68.29}
	d.start_at("tataka",true,0)
	w=d.walk
	await await_playable()
	if problem:return
	var rock=w.flight
	var enemy=w.battle
	var mark=rock.marks
	var body=w.hero
	for hz in [14.,20.,30.,60.]:
		dt=1./hz
		forest_camera(hz)
		for plan:String in ["oak","intercept","strafe","hit","roll","queued"]:
			steer(Vector2.ZERO)
			w.checkpoint_pos=Vector2(5.24 if plan=="oak" else -2.16,68.29)
			w.restart_phase()
			var tick:=.0
			var seen:=false
			var pressed:=false
			var before:Dictionary=enemy.counters.duplicate()
			var pin:=Vector3.ZERO
			var landed:=.0
			var released:=.0
			var stuck:=.0
			while tick<4.:
				tick+=dt
				d._process(dt)
				if w.phase=="guard" and enemy.age>=.33:action()
				elif w.phase=="windup" and not pressed:
					if plan=="oak" and enemy.age>=.29:
						fire()
						pressed=true
					if plan=="hit" and enemy.age>=.76:
						fire(true)
						pressed=true
					if plan=="queued" and enemy.age>=enemy.windup()-.15:
						fire()
						pressed=true
				elif w.phase=="flight":
					if not seen:
						pin=rock.impact
						seen=true
						released=tick
					check(pin==rock.impact,"Redirected throw")
					check(mark.shadow.visible and absf(mark.shadow.position.y-.024)<.001,"Lost shadow")
					if not pressed:
						if plan=="intercept" and rock.elapsed>=.17:
							fire()
							pressed=true
						if plan=="strafe" and rock.elapsed>=.08:
							steer(Vector2.RIGHT)
							pressed=true
						if plan=="roll" and rock.elapsed>=.25:
							w.roll()
							pressed=true
				elif seen and w.phase in ["exposed","recover"]:
					landed=tick
					steer(Vector2.ZERO)
					break
			var after:Dictionary=enemy.counters
			var total:int=0
			for k in ["intercepts","blocks","dodges","hits"]:total+=int(after[k])-int(before[k])
			check(total==1 and after.throws-before.throws==1,"Duplicate or lost impact "+plan)
			check(not mark.shadow.visible and not rock.stone.visible,"Stone and shadow remained live")
			check(seen and pressed and landed>released,"No input or launch "+plan)
			match plan:
				"oak":
					check(after.blocks-before.blocks==1 and w.field.remaining==1,"Cover did not stop the stone")
					check(mark.tree==1 and mark.arrows[0].get_parent()==w.clearing.branches[1],"Shaft did not follow trunk")
					var p:Vector3=mark.arrows[0].position
					for n in ceili(1.15*hz):
						d._process(dt)
						stuck=maxf(stuck,mark.arrows[0].position.distance_to(p))
					check(stuck<.002 and not mark.arrows[0].is_visible_in_tree(),"Arrow detached as trunk fell")
				"intercept","queued":check(after.intercepts-before.intercepts==1 and enemy.perfect,"Counter not registered")
				"hit":
					check(after.hits-before.hits==1 and not w.drawing and enemy.hp==2,"Hit preserved a held draw")
					fire(false,true)
					check(rock.lifetime<.0,"Button release fired after hit")
				"strafe","roll":check(after.dodges-before.dodges==1 and enemy.hp==3,"Committed path followed player "+plan)
			print("IMPACT ",hz," ",plan," flight interval=",snappedf(landed-released,.001)," remaining=",w.field.remaining," slips=",stuck)
			await process_frame
			if problem:return
	w.leg=3
	w.restart_phase()
	w.battle.start_exchange()
	w.battle.warning()
	var look:float=w.view.yaw
	key(KEY_TAB)
	check(not w.focus_locked and look==w.view.yaw,"Invisible target captured by focus")
	check(d.profile.ayodhya==saved_start.ayodhya,"Cross-save in test")

func run() -> void:
	await setup()
	if "--stone-check" in OS.get_cmdline_user_args():await stone_check()
	elif "--goals" in OS.get_cmdline_user_args():await score_goals()
	elif "--lights" in OS.get_cmdline_user_args():await light_walk()
	elif "--window" in OS.get_cmdline_user_args():await watch_windows()
	elif "--footing" in OS.get_cmdline_user_args():await shot_steps()
	elif "--rim" in OS.get_cmdline_user_args():await archery_contacts()
	elif "--phone" in OS.get_cmdline_user_args():await phone_checks()
	elif "--string" in OS.get_cmdline_user_args():await inspect_string()
	elif "--hall" in OS.get_cmdline_user_args():await hall()
	elif "--banner" in OS.get_cmdline_user_args():await garden_stitch()
	elif "--entrances" in OS.get_cmdline_user_args():await entry_paths()
	elif "--outlet" in OS.get_cmdline_user_args() or "--journey" in OS.get_cmdline_user_args():await progress_at_ford()
	elif "--access" in OS.get_cmdline_user_args():await access_checks()
	elif "--homeward" in OS.get_cmdline_user_args():await homeward()
	else:await prologue()
	d.show_menu()
	for i in 90:
		d._process(dt)
		if d.resources.pending.is_empty() and d.in_flight.is_empty():break
		await process_frame
	for player in d.audio.find_children("*","AudioStreamPlayer",true,false):player.stop()
	d.audio.set_process(false)
	for n in 4:
		OS.delay_msec(32)
		await process_frame
	print("FAIL" if problem else "PASS"," Tataka ",checks," checks touch=",touch," mouse=",mouse," tactics=",tactics," reload=",reloads," frames=",Engine.get_process_frames())
	quit(1 if problem else 0)
