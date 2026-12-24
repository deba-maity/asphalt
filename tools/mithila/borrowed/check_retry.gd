extends SceneTree
const CLOCK=preload("encounter_clock.gd")
var d
var args:=OS.get_cmdline_user_args()
var dt:=.06666667

func _initialize() -> void:
	call_deferred("main")

func main() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in args:
		quit(1)
		return
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-dec24-routes.cfg"
	d.profile.books={}
	d.profile.quality=0
	d.show_menu()
	await process_frame
	var areas:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(d.BEYOND.WAYS)).areas
	for spec in [["skywar","wing_lift"],["firstduel","alliance_clash"],["darkcave","search_chain"],["unbrokenbough","court_orchard"],["wallwatch","embassy_safewalk"],["thunderbolt","giant_tremor"],["fortheson","bankduel_stand"],["thricearound","wheelhunt_lamplight"],["abhisheka","homecoming_crown"]]:
		var id:String=spec[0]
		var point:Dictionary=areas[id].legs.filter(func(x):return x.get("task","")==spec[1])[0]
		d.BEYOND.open(d,d.BEYOND.book_index(id))
		await process_frame
		d.route_data={"area":id,"leg":point.step,"x":point.x,"z":point.z,"choices":{"viii_gates":["east"],"ix_first":"nila","x_wheel_lines":[0,1,2,0,1,2,0,1,2]}}
		d.start_at(id,false,0)
		var ok:=false
		for i in 3200:
			if not await CLOCK.advance(d,dt):break
			var w=d.walk
			if w.tasks.mode!=spec[1] or not w.tasks.can_restart_here():break
			var scene=w.tasks.stage
			var actor_count:int=w.view.actors.size()
			var history:Array=w.solved_here.history.duplicate(true)
			var choices:Dictionary=w.tasks.opening_choices.duplicate(true)
			var old=w.tasks.driver
			for j in 9:d._process(dt)
			w.action()
			d._process(dt)
			w.chosen.viii_gates.append("west")
			w.remember(w.book.keys()[0],1)
			d.pause_game()
			var start:=Time.get_ticks_usec()
			d.retry()
			d._process(dt)
			var spent:=(Time.get_ticks_usec()-start)/1000.
			print("TIMING ",spec," ",spent," ms")
			ok=d.mode=="travel" and d.walk==w and w.tasks.driver!=old and w.tasks.stage!=scene and w.tasks.mode==spec[1] and w.tasks.age<.1 and w.view.actors.size()==actor_count and w.chosen.viii_gates==choices.viii_gates and w.solved_here.history==history and w.interact_lock>.0
			await process_frame
			if is_instance_valid(scene):ok=false
			break
		if not ok:
			print("FAIL restart ",spec," ",d.mode)
			await d.quit_game(2)
			return
		var active:WeakRef=weakref(d.walk.tasks.driver)
		d.show_menu()
		await process_frame
		await process_frame
		if active.get_ref()!=null:
			print("FAIL activity retained on exit ",spec)
			await d.quit_game(2)
			return
	print("PASS encounter retry and release across seven chapters")
	await d.quit_game()
