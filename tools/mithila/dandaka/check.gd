extends SceneTree
# Run against an isolated staging project or game pack. Never touch a
# player's profile. Movement uses the same path solver and input handlers.
var d
var fast:=false
var skip:=false
var east:=false
var done:=false
var route:=PackedVector2Array()
var goal:=Vector2.INF
var prior:=""
var ticks:=0
var time:=.0
var checkpoint:=.0
var place:=""
var amount:=0
var segments:Dictionary={}
var sessions:Dictionary={}
var encounters:Dictionary={}
var opening:=""
var stop_before:=""
var max_grasp:Dictionary={}
var last:=Vector2.INF
var stuck:=.0

var checks:=0
var manual:=false
var reloads:=false
var resumed:Dictionary={}
var chapter
var focus_ticks:=0
var scripted:=false
var defeat:=false
var maps:=false
var visited:=false
var revisiting:=false
var initial_save:Dictionary={}
var hash_before:=""
var papers:Dictionary={}

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-dandaka.cfg"
	d.profile.checkpoint="city"
	d.profile.pilgrimage={"area":"ford","leg":2}
	d.profile.ayodhya={"area":"regency","play":1397.}
	d.profile.dandaka={}
	d.profile.quality=0
	var args:=OS.get_cmdline_user_args()
	fast="--warp" in args
	skip="--skip" in args
	east="--east" in args
	manual="--manual" in args
	reloads="--reload" in args
	scripted="--voices" in args
	defeat="--defeat" in args
	maps="--maps" in args
	visited="--revisit" in args
	chapter=d.DANDAKA
	var first:String=chapter.AREAS[0]
	for arg in args:
		if arg.begins_with("--from="):first=arg.split("=")[1]
		if arg.begins_with("--until="):stop_before=arg.split("=")[1]
		if arg.begins_with("--label=dandaka"):d.profile.path="user://verification-"+arg.get_slice("=",1).validate_filename()+".cfg"
	opening=first
	if first==chapter.AREAS[0]:chapter.begin(d,true)
	else:
		d.route_data={}
		d.start_at(first,true,0)

func fail(message:String) -> void:
	if done:return
	print("FAIL ",message," ",place," ",prior)
	done=true
	d.quit_game(1)

func check(valid:bool,why:String) -> void:
	checks+=1
	if not valid:fail(why)

func _process(_delta:float) -> bool:
	if not d or done or revisiting:return false
	var dt:=.092 if fast else 1./30.
	for n in (7 if fast else 1):
		if done:break
		d.focused=true
		if d.mode=="chapter_end":
			finish()
			break
		if d.mode!="travel":
			fail("Unexpected mode "+d.mode)
			break
		var w=d.walk
		if not is_instance_valid(w) or not w.director or not w.guide:
			fail("No journey")
			break
		if w.ready_to_play:
			time+=dt
			drive(w,dt)
			focus_ticks=0
		else:
			OS.delay_msec(3)
			focus_ticks+=1
			if focus_ticks>5400:
				fail("Cannot load "+w.area+" "+str(w.build_step))
				break
		if done or w!=d.walk:break
		d._process(dt)
		ticks+=1
		if not is_instance_valid(w) or not w.ready_to_play or w!=d.walk:break
	return false

func move(w,p:Vector2,dt:float) -> void:
	var at:Vector2=w.at()
	if goal!=p or route.is_empty() or stuck>.72:
		goal=p
		route=w.paths.route(at,p)
		if route.is_empty():
			fail("No route "+str([at,p]))
			return
		stuck=.0
	if last.distance_to(at)<.004:stuck+=dt
	else:stuck=.0
	while route.size()>1 and at.distance_to(route[0])<.48:route.remove_at(0)
	var seek:Vector2=route[0]-at if route.size()>1 else goal-at
	w.manual_move=seek.normalized().rotated(w.view.yaw)
	last=at

func press(w,key:int) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	w.handle(event)

func play(w) -> void:
	var a=w.tasks
	var sample:Dictionary={}
	w.sample_activity(sample)
	if not sample.has("activity"):
		fail("No combat sample")
		return
	var event=sample.activity
	var mode:String=event.mode
	if event.has("grasp"):
		for i in 2:
			var pair:=mode+str(i)
			max_grasp[pair]=maxf(max_grasp.get(pair,.0),event.grasp[i])
	if defeat and mode in ["spear","tree","barrage"] and event.attempts==0:return
	encounters[mode]=true
	if event.attempts>5 and mode!="build":
		fail("Too many retries "+str(event))
		return
	if mode=="build":w.manual_move=(Vector2(event.adjust[0],event.adjust[1])*4.61).limit_length(1.)
	if mode in a.PASSAGE:
		w.manual_move=Vector2(clampf((event.rail-event.x)*2.14,-.82,.82),-1.).normalized()
		press(w,KEY_E)
		return
	if not event.aligned:
		var next:=Vector2(event.footing[0],event.footing[1])
		w.manual_move=(next-Vector2(event.x,event.z)).limit_length(1.)
	if mode=="barrage":
		if event.phase>.81 and event.ready:press(w,KEY_R)
		return
	if not event.ready or not event.aligned:return
	if not event.open and not event.get("need_draw",false):return
	if manual and a.bow_ready:
		var tap:=InputEventScreenTouch.new()
		tap.position=w.size*Vector2(event.goal[0],event.goal[1])
		tap.index=1
		tap.pressed=true
		w.handle(tap)
		tap.pressed=false
		w.handle(tap)
	else:press(w,KEY_E)

func drive(w,dt:float) -> void:
	w.test_move=true
	w.manual_move=Vector2.ZERO
	var key:String=w.area+"-"+str(w.leg)
	if place!=w.area:
		if w.area==stop_before:
			print("PASS section before ",w.area," objectives=",amount," contacts=",max_grasp)
			done=true
			d.quit_game()
			return
		place=w.area
		print("AREA ",place," saved=",d.profile.dandaka.get("area",""))
		check(d.profile.dandaka.area==place,"Arrival checkpoint")
		check(w.paths.clear_floor(w.at()),"Spawn in obstacle "+str(w.at()))
		check(w.view.actors.has(w.view.lead),"Missing player")
		for row in w.rows:
			for item in row.get("options",[row]):
				check(w.paths.clear_floor(Vector2(item.x,item.z)),"Blocked target "+item.title)
				if item.scene!="":check(w.book.has(item.scene),"Scene missing "+item.scene)
		segments[place]=true
	if maps and not papers.has(place) and w.phase=="roam" and w.interact_lock<=.0:
		papers[place]=true
		w.toggle_map()
		check(w.show_map,"Map did not open")
		w.guide.flip_map()
		check(w.guide.regional,"Regional map did not open")
		w.guide.flip_map()
		if w.options.size()>1:w.pin_route(1 if east else 0)
		else:w.toggle_map()
		check(not w.show_map,"Map did not close")
	if key!=prior and w.phase!="out":
		print("  ",key," ",w.target.title," ",w.phase," ",roundi(time))
		amount+=1
		goal=Vector2.INF
		prior=key
		checkpoint=time
		check(d.profile.dandaka.leg==w.rows[w.leg].step,"Objective not saved")
		check(w.hero.position.is_finite(),"Nonfinite foot position")
		if reloads and not resumed.has(w.area) and w.leg==1:
			resumed[w.area]=true
			var id:String=d.profile.path
			var disk=load("res://scripts/profile.gd").new()
			disk.restore(true,true)
			check(disk.path==id,"Test path mismatch")
			for field in d.profile.dandaka:
				var before=d.profile.dandaka[field]
				var after=disk.dandaka.get(field)
				if before is float and after is float:check(is_equal_approx(before,after),"Save precision "+field)
				else:check(before==after,"Save field mismatch "+str([field,before,after]))
			check(disk.ayodhya.area=="regency","Ayodhya overwritten")
			check(disk.pilgrimage.area=="ford","Mithila overwritten")
			d.profile.dandaka=disk.dandaka
			chapter.begin(d)
			return
	if time-checkpoint>148.:
		var state:Dictionary={}
		w.sample_activity(state)
		fail("No progress at "+str([w.phase,w.at(),w.target_point,w.distance,state]))
		return
	match w.phase:
		"scene":
			if scripted:check(d.audio.performances.has(w.lines[w.line][2]),"Missing take "+w.passage)
			sessions[w.passage]=true
			if skip and w.line_clock>.13:press(w,KEY_F)
		"roam":
			var row:Dictionary=w.options[-1] if east else w.options[0]
			var p:=Vector2(row.x,row.z)
			if w.at().distance_to(p)<=w.REACH-.28:
				if w.interact_lock<=.0:press(w,KEY_E)
			else:move(w,p,dt)
		"activity":play(w)
		"out":pass
		_:fail("Unknown phase "+w.phase)

func finish() -> void:
	done=true
	var save:Dictionary=d.profile.dandaka
	var reached:int=save.solved.visits.size()
	var expected:int=chapter.AREAS.size()-chapter.AREAS.find(opening)
	if save.area!=chapter.END or reached!=expected:
		print("FAIL end ",save.area," places=",reached)
		quit(1)
		return
	print("PASS objectives=",amount," places=",reached," encounters=",encounters.size()," scenes=",sessions.size()," restore=",resumed.size()," checks=",checks," time=",time," active=",save.play," film=",save.film," ticks=",ticks)
	print("CHOICES ",save.choices)
	if visited:revisit(save)
	else:d.quit_game()

func revisit(save:Dictionary) -> void:
	revisiting=true
	done=false
	hash_before=FileAccess.get_sha256(d.profile.path)
	initial_save=save.duplicate(true)
	chapter.VISITS.open(d)
	for id in chapter.AREAS:
		if not segments.has(id):continue
		chapter.VISITS.start(d,id)
		check(not d.campaign_save and d.walk.area==id,"Revisit moved the campaign")
		var frames:=0
		while not d.walk.ready_to_play and frames<9800:
			await process_frame
			OS.delay_msec(4)
			d.focused=true
			d._process(.033)
			frames+=1
		check(d.walk.ready_to_play,"Revisit load timeout "+id)
		if done:return
		check(d.walk.leg==0,"Revisit did not start at the beginning")
		check(d.walk.chosen==initial_save.solved.visits[id].choices,"Choice restored at wrong point")
		if d.walk.phase=="scene":press(d.walk,KEY_F)
		d.walk.checkpoint()
		check(FileAccess.get_sha256(d.profile.path)==hash_before,"Revisit changed disk")
		check(d.profile.dandaka==initial_save,"Revisit changed profile")
		if done:return
	print("REVISIT PASS ",segments.size()," places, ",checks," total checks")
	done=true
	d.quit_game()
