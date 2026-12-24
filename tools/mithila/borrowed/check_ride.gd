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

	d.profile.ayodhya={"solved":{"visits":{"ayodhya":{"choices":{}}}}}
	var road=load("res://mithila/space/borrowed/homecoming_words.gd")
	for mode in ["story","ride","crossing"]:
		if mode=="story":
			d.route_data={"area":"ayodhya","leg":10,"choices":{"watch":{"stage":"ride","wave":6,"road":0,"broken":[0,1,2,3,4,5]}}}
			d.start_at("ayodhya",true,0)
		else:
			d.KOSALA.VISITS.GOALS.start(d,mode)
		var ok:=false
		var waited:=0.
		var restored:=false
		var turning:=-1
		var touched:=0
		for i in 4100:
			d._process(dt)
			if d.mode=="chapters":
				ok=d.trials.scores.get(mode,[0,0])[1]>0
				break
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(2)
				continue
			var s=w.tasks.settlement
			if not s or s.missed>0:break
			if s.state=="dismount":
				var passed:Dictionary=d.BEYOND.received(d,6)
				if passed.get("road_help",[])!=["dyer","miller"]:break
				ok=restored and road.lines("flowers",passed)[0][0]=="Dyer" and road.lines("quay",passed)[0][0]=="Miller"
				break
			if s.state=="ride":
				w.test_move=true
				var steer:=clampf((float(s.ROUTE[s.road_index])-s.position_x)*1.544,-1.,1.)
				w.manual_move=Vector2(steer,-1.).normalized()
				var a=s.crossing
				if turning!=s.road_index:
					turning=s.road_index
					print("CHECKPOINTS ",mode," ",turning," help ",a.answered)
				if a.holding>=0:
					waited+=dt
					if a.timer>.0 and s.pace>.01:break
				elif mode!="ride" and a.offer(s)>=0:
					w.action()
					touched+=1
				elif mode=="story" and not restored and a.answered.size()==1:
					d.route_data=d.profile.ayodhya.duplicate(true)
					d.start_at("ayodhya",true,0)
					restored=true
			if i%10==0:await process_frame
		if not ok or touched!=(0 if mode=="ride" else 2):
			var packet:={}
			if d.walk:packet={"leg":d.walk.leg,"activity":d.walk.tasks.mode,"phase":d.walk.phase,"route":d.walk.chosen}
			print("FAIL ",mode," ",touched," ",d.mode," ",str(packet).left(440))
			await d.quit_game(2)
			return
		print("PASS ",mode," crossings ",touched," held ",waited)
		d.show_menu()
		await process_frame
	await d.quit_game()
