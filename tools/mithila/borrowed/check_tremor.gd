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
	for first in ["nila","mainda"]:
		d.route_data={"area":"thunderbolt","leg":35,"x":0.,"z":-12.,"choices":{"ix_first":first,"ix_rescued":[2,0,1] if first=="nila" else []}}
		d.start_at("thunderbolt",true,0)
		var ok:=false
		var duration:=.0
		var hops:=0
		var given:=false
		for i in 1900:
			d._process(dt)
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(2)
				continue
			if w.tasks.mode!="giant_tremor":
				print("CHECKPOINTS ",first," exit ",w.tasks.mode," ",w.chosen," time ",duration)
				ok=w.tasks.mode=="giant_storm" and w.tasks.driver.scene.guarded and w.chosen.get("ix_safe_order",[]).size()==3 and hops>0 and w.chosen.ix_leaps>0 and (first=="nila" or w.chosen.ix_stumbles>0)
				break
			var a=w.tasks.driver
			duration+=dt
			if w.interact_lock>.0:continue
			if a.state=="reach" and not a.guide_on:w.roll()
			if first=="mainda" and not given and a.struck:given=true
			if a.close_call and (first=="nila" or given):
				w.action()
				hops+=1
			if i%14==0:await process_frame
		if not ok:
			var info:={}
			d.walk.tasks.sample(info)
			print("FAIL ",info)
			await d.quit_game(2)
			return
	print("PASS the three climbers")
	await d.quit_game()
