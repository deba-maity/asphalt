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
	d.BEYOND.open(d,6)
	await process_frame
	var lines:=[]
	for night in [false,true]:
		var area:="thricearound" if night else "returningtide"
		d.route_data={"area":area,"leg":45 if night else 55,"x":0.,"z":-12.,"choices":{"x_wheel_lines":lines,"x_forecast":"outer","x_bank_skill":"evade"}}
		d.start_at(area,true,0)
		var ok:=false
		var duration:=.0
		var missed:=false
		for i in 2200:
			d._process(dt)
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(2)
				continue
			if not w.tasks.mode.begins_with("wheelhunt_"):
				print("CHECKPOINTS ",area," exit ",w.tasks.mode," ",w.chosen," time ",duration)
				lines=w.chosen.get("x_wheel_lamps" if night else "x_wheel_lines",[])
				ok=lines.size()==9 and w.tasks.mode==("golden_wind" if night else "cloudroad_open") and (night or missed)
				break
			var a=w.tasks.driver
			duration+=dt
			if w.interact_lock>.0 or a.good:continue
			if a.approaching:
				if not night and not missed:
					if a.retries>0:missed=true
				elif a.desired!=a.line:
					if night:a.point(w.size*Vector2((a.line+.5)/3.,.44))
					else:w.roll()
			elif not a.shot_pending:
				if not a.quiver.lifting or a.ready and a.quiver.ready():w.action()
			if i%18==0:await process_frame
		if not ok:
			var info:={}
			d.walk.tasks.sample(info)
			print("FAIL ",info)
			await d.quit_game(2)
			return
	print("PASS both chariot pursuits")
	await d.quit_game()
