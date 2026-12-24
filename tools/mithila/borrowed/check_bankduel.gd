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
	d.route_data={"area":"fortheson","leg":55,"x":0.,"z":-12.,"choices":{"x_shield":"right"}}
	d.start_at("fortheson",true,0)
	var ok:=false
	var duration:=.0
	for i in 2020:
		d._process(dt)
		var w=d.walk
		if not w or not w.ready_to_play:
			await process_frame
			OS.delay_msec(2)
			continue
		if w.tasks.mode!="bankduel_stand":
			var styles:Array=w.chosen.get("x_bank_methods",[])
			print("CHECKPOINTS exit ",w.tasks.mode," ",w.chosen," time ",duration)
			ok=w.tasks.mode=="kings_wheels" and styles.size()==9 and "intercept" in styles and "shelter" in styles and "evade" in styles
			break
		var a=w.tasks.driver
		w.test_move=true
		w.manual_move=Vector2.ZERO
		duration+=dt
		if w.interact_lock>.0:continue
		if a.good or a.shot_pending:continue
		if a.course==0 and not a.returned:
			if a.current_shelter<0:w.manual_move=Vector2.LEFT
		elif a.returned or not a.broadside:
			if not a.quiver.lifting or a.ready and a.quiver.ready():w.action()
		elif a.fired and a.turn-a.delay>a.travel-.33:w.roll()
		if i%12==0:await process_frame
	if not ok:
		var info:={}
		d.walk.tasks.sample(info)
		print("FAIL ",info)
		await d.quit_game(2)
		return
	print("PASS Rama on foot")
	await d.quit_game()
