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
	d.profile.path="user://verify-chase27.cfg"
	d.profile.books={}
	d.profile.quality=0
	d.show_menu()
	await process_frame

	for sprint in [true,false]:
		d.route_data={"area":"weaponofbrahma","leg":20,"x":.0,"z":-12.,"choices":{}}
		d.start_at("weaponofbrahma",true,0)
		var crossed:=false
		var bonus:=false
		var finished:=false
		var took_shots:=0
		for i in 4600:
			d._process(dt)
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(3)
				continue
			if i%8==0:await process_frame
			w.test_move=true
			w.manual_move=Vector2.ZERO
			var a=w.tasks.driver
			if not a or w.interact_lock>.0:continue
			if w.tasks.mode=="cloudroad_final":
				if a.finished:continue
				a.point(w.size*Vector2((a.target+.5)/3.,.5))
				if a.speed_request==1 and a.pace!=(2 if sprint else 1):w.action()
				if a.lead>0.:crossed=true
			elif w.tasks.mode=="golden_last":
				if a.flanked!=sprint or w.chosen.x_drive_final.overtake!=sprint:break
				if sprint and a.course==0 and a.ready and a.turn<.59:bonus=true
				if not a.good and not a.shot_pending:
					if not a.flanked or a.course>=2:
						if a.side*a.roll_dir<1.1:
							w.roll()
							continue
					if not a.quiver.lifting or a.quiver.ready() and a.opening():w.action()
				took_shots=maxi(took_shots,a.course+1)
			elif w.tasks.mode=="kings_silence":
				print("TIMING sprint ",sprint," ",w.chosen.x_drive_final," first opening ",bonus)
				finished=sprint==crossed and bonus==sprint and took_shots>=6
				break
		if not finished:
			print("FAIL ",sprint," ",d.walk.tasks.mode," ",d.walk.chosen," ",took_shots," ",crossed," ",bonus)
			await d.quit_game(2)
			return
	print("PASS both chariot outcomes, including all six bow targets")
	await d.quit_game()
