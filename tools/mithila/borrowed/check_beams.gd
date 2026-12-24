extends SceneTree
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
	d.profile.path="user://verification-dec24-beams.cfg"
	d.profile.books={}
	d.profile.quality=0
	d.show_menu()
	await process_frame
	d.BEYOND.open(d,4)
	await process_frame
	for strategy in ["lever","hands"]:
		d.route_data={"area":"stonecauseway","leg":55,"x":-16.,"z":37.,"choices":{"setu_haul":strategy}}
		d.start_at("stonecauseway",true,0)
		var sim:=.0
		var missed:=false
		var ok:=false
		for i in 1700:
			d._process(dt)
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(2)
				continue
			if w.tasks.mode!="bridge_beams":
				print("CHECKPOINTS ",strategy," exit ",w.tasks.mode," time ",sim," ",w.chosen)
				ok=w.tasks.mode=="bridge_join" and w.chosen.get("setu_beams",false) and w.chosen.get("setu_beam_turns",0)==4 and (strategy!="lever" or missed)
				break
			var a=w.tasks.driver
			sim+=dt
			if w.interact_lock>.0:continue
			if a.state in ["lift","set"]:
				if a.held<=.0:w.action()
			elif a.state=="try":
				missed=true
				w.manual_move=Vector2.ZERO
			elif a.state=="carry":
				w.test_move=true
				w.manual_move=Vector2.ZERO
				if strategy=="lever" and not missed and a.crossing_gap:
					w.manual_move=Vector2.RIGHT
				elif a.guide and not a.crossing_gap:pass
				elif not a.guide and a.clock>.23:
					if strategy=="hands":a.point(w.size*Vector2(.5,.23))
					else:w.roll()
			if i%15==0:await process_frame
		if not ok:
			var info:={}
			d.walk.tasks.sample(info)
			print("FAIL ",info)
			await d.quit_game(2)
			return
		print("TIMING ",strategy," misstep ",missed," ",sim)
	print("PASS timber crossings")
	await d.quit_game()
