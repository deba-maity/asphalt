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
	d.profile.path="user://verification-dec24-routes.cfg"
	d.profile.books={}
	d.profile.quality=0
	d.show_menu()
	await process_frame

	d.profile.path="user://khara-%d.cfg"%Time.get_ticks_usec()
	d.profile.dandaka={"solved":{"visits":{"khara":{"choices":{"thread":true}}}}}
	var before=d.profile.dandaka.duplicate(true)
	for style in ["mixed","rolls","six","hit"]:
		var key:="barrage" if style in ["mixed","rolls"] else "mace"
		var won:bool=style in ["mixed","six"]
		var phases:=[]
		var ok:=false
		d.KOSALA.VISITS.GOALS.start(d,key)
		for i in 3600:
			d._process(dt)
			if d.mode=="chapters":
				var score=d.trials.scores.get(key,[])
				print("CHECKPOINTS ",style," ",score," ",phases)
				ok=score==([1,1,1] if won else [2,1,0]) and before==d.profile.dandaka and not FileAccess.file_exists(d.profile.path)
				if key=="mace":ok=ok and phases==["mace","tree","last"]
				break
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(3)
				continue
			if not w.replay_goal or d.campaign_save:break
			if i%12==0:await process_frame
			var a=w.tasks
			if a.mode not in phases:
				phases.append(a.mode)
				if style=="hit" and a.mode!="mace" and a.hearts!=2:break
			w.test_move=true
			w.manual_move=Vector2.ZERO
			if not a.ready() or w.interact_lock>.0:continue
			match a.mode:
				"barrage":
					if style=="mixed":w.manual_move=a.duel.input_target()
					if (style=="rolls" or a.count==2) and a.window() and a.cycle>.725:w.action()
				"mace":
					if style=="hit" and a.hearts==3:continue
					w.manual_move=a.duel.input_target()
					if a.window():w.action()
				"tree":
					if not a.aligned():w.manual_move=(a.footing()-w.at()).limit_length(1.)
					elif a.window():w.action()
				"last":
					match a.duel.phase:
						"windup":
							if a.duel.attack>.781:w.action()
						"back":w.action()
						"open":
							if not a.astra.active() or a.window():w.action()
		if not ok:
			var info:={}
			if d.walk:d.walk.tasks.sample(info)
			print("FAIL ",style," ",phases," ",str(info).left(600))
			await d.quit_game(2)
			return
		d.show_menu()
		await process_frame
	print("PASS Khara, both dodges, three linked attacks, health and separate results")
	await d.quit_game()
