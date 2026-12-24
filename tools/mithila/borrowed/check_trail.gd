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

	# Exercise the same path with all content local. The separate release
	# browser test checks actual transfer, caching and pack mounting.
	d.packages.opening_trail=true
	d.scene_id="tataka"
	d.campaign_save=true
	d.route_data={}
	d.start_walk("tataka")
	var ticks:=0
	var w=d.walk
	var reached_boundary:=false
	for i in 3300:
		d._process(dt)
		if not w.ready_to_play:
			if w.loading!="":break
			await process_frame
			OS.delay_msec(3)
			continue
		ticks+=1
		if ticks==4:
			print("CHECKPOINTS actors ",w.view.actors.keys()," position ",w.at())
			if w.view.actors.size()!=2 or not w.trail_only:break
		if ticks==100:
			if w.walking_trail or w.cast_requested:break
			print("CHECKPOINTS idle approach left rest of cast unloaded")
			w.test_move=true
		if ticks>=100:
			w.manual_move=Vector2(.95,-1.).normalized() if w.at().x<1.25 else Vector2.UP
			if w.trail_only and w.at().y<68.55:break
			if w.at().y<68.61:reached_boundary=true
		if w.phase=="string":
			if w.trail_only or not w.sage or not w.foe or w.view.actors.size()!=4:break
			w.manual_move=Vector2.ZERO
			w.action()
			for j in 80:d._process(dt)
			print("CHECKPOINTS ",w.leg," ",w.phase," ",w.at()," ",w.view.actors.keys())
			if w.leg<1 or not reached_boundary:break
			print("PASS reached the ridge and started the first exchange")
			await d.quit_game()
			return
		if i%4==0:
			await process_frame
			OS.delay_msec(3)
		if ticks>1600:break
	print("FAIL ",w.loading," ",ticks," ",w.phase)
	quit(1)
