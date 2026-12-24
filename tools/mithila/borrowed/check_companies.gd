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
	d.BEYOND.open(d,5)
	await process_frame
	for road in ["west","east",""]:
		d.profile.books.crossing={"choices":{"viii_clear":road} if road!="" else {}}
		d.route_data={"area":"fourfronts","leg":60,"x":0.,"z":-21.,"choices":d.BEYOND.received(d,5)}
		d.start_at("fourfronts",true,0)
		var ok:=false
		var checked:=false
		for i in 720:
			d._process(dt)
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(2)
				continue
			if w.tasks.mode!="siege_return":
				ok=w.chosen.get("ix_rescued",[]).size()==3 and checked
				print("CHECKPOINTS ",road," ",w.chosen)
				break
			var a=w.tasks.driver
			if w.interact_lock>.0:continue
			if not checked:
				var need:=["east","west"].find(road)
				if a.safe_company!=need:
					print("FAIL ",w.chosen, " ",a.safe_company)
					break
				if need<0 or a.position_index<0:checked=true
				else:continue
			if a.free_path and not a.move and i%4==0:w.action()
			if i%14==0:await process_frame
		if not ok:
			print("FAIL ",road)
			await d.quit_game(2)
			return
	print("PASS protected companies and legacy saves")
	await d.quit_game()
