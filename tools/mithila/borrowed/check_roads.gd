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
	d.BEYOND.open(d,4)
	await process_frame
	for path in ["east","west"]:
		d.route_data={"area":"wallwatch","leg":25,"x":0.,"z":-12.,"choices":{"viii_gates":["east","north"],"vii_residents":["potter","ferryman"],"viii_brief":"families"}}
		d.start_at("wallwatch",true,0)
		var ok:=false
		var signaled:=false
		var swapped:=false
		for i in 1200:
			d._process(dt)
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(2)
				continue
			if w.tasks.mode!="embassy_safewalk":
				print("CHECKPOINTS ",path," exit ",w.tasks.mode," ",w.chosen)
				ok=w.tasks.mode=="embassy_council" and w.chosen.get("viii_clear","")==path and w.chosen.viii_corridor.size()==3 and signaled
				break
			var a=w.tasks.driver
			w.test_move=true
			w.manual_move=Vector2.ZERO
			if w.interact_lock>.0:continue
			if a.state=="road":a.point(w.size*Vector2(.7 if path=="west" else .3,.704))
			elif a.state=="wait":
				if a.number==0 and not signaled:
					w.roll()
					signaled=true
				elif a.number==1 and not swapped:
					w.manual_move=Vector2.RIGHT if path=="east" else Vector2.LEFT
					swapped=true
				elif a.clear:w.action()
			elif a.state=="shelter":w.action()
			if i%14==0:await process_frame
		if not ok:
			var info:={}
			d.walk.tasks.sample(info)
			print("FAIL ",info)
			await d.quit_game(2)
			return
	print("PASS both roads")
	await d.quit_game()
