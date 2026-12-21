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

func old_routes() -> void:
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
	check(d.walk.phase=="range","Practice still available on original route")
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

func run() -> void:
	await setup()
	while frame<22000 and not problem and elapsed<174.:
		frame+=1
		if d.mode!="travel":break
		if not w.ready_to_play:
			d._process(dt)
			OS.delay_msec(1)
			await process_frame
			continue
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
		if w.phase=="exposed" and w.leg<=2:limbs[w.leg]=w.clearing.guard.mounts[w.leg-1].visible
		if w.phase=="counter":
			check(not w.clearing.guard.mounts[1].visible,"Unbroken shoulder")
			if w.battle.age>2.66:
				check(w.clearing.counter_hit and w.brother.position.distance_to(w.foe.position)<1.84,"Brother reached the exposed flank")
		act()
		if d.mode!="travel":break
		d._process(dt)
		if frame%24==0:await process_frame
	check(d.scene_id=="road" and d.mode!="travel","Handoff to the road")
	check(d.profile.checkpoint=="road" and d.profile.pilgrimage.get("area","")!="tataka","Road checkpoint")
	check(d.profile.ayodhya==saved_start.ayodhya and d.profile.dandaka==saved_start.dandaka,"Preserve II and III")
	if not skip:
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
	print("FAIL" if problem else "PASS"," Tataka ",checks," checks touch=",touch," mouse=",mouse," tactics=",tactics," reload=",reloads)
	quit(1 if problem else 0)
