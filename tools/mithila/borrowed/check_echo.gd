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

	for route in ["listen","interrupt","legacy"]:
		d.profile.dandaka={"choices":{} if route=="legacy" else {"heard_string":true}}
		d.profile.books={}
		var choices=d.BEYOND.received(d,0)
		choices.iv_ford="reeds" if route=="interrupt" else "log"
		d.route_data={"area":"borrowedcry","leg":10,"x":-8.,"z":-10.,"choices":choices}
		d.start_at("borrowedcry",true,0)
		var ok:=false
		var tried:=false
		var traced:=false
		var replay:=false
		var advanced:=false
		var original:={}
		for i in 4300:
			d._process(dt)
			if d.mode=="chapter_end":
				await process_frame
				if not replay or advanced:break
				for b in d.hud.safe.find_children("*","Button",true,false):
					if b.is_visible_in_tree() and b.text=="Next moment":
						advanced=true
						b.pressed.emit()
						break
				if not advanced:break
				continue
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(3)
				continue
			if i%12==0:await process_frame
			if w.interact_lock>.0:continue
			if advanced and w.phase=="activity":
				ok=w.tasks.mode=="hunt_guard" and w.tasks.driver.scene.marked and d.profile.books==original and not d.campaign_save
				break
			if w.phase=="roam":
				if w.target.task=="hunt_leave":
					var mem=d.BEYOND.MOMENTS.snapshot(d,0,"borrowedcry",15)
					var card=w.solved_here.visits.borrowedcry.moments["15"].practice
					print("CHECKPOINTS ",route," ",w.chosen," ",card)
					ok=traced==(route=="listen") and mem.choices.get("iv_bow_silence",false)==traced and card.met==(route!="legacy") and not mem.choices.has("iv_listened")
					if ok and route=="listen":
						ok=false
						replay=true
						original=d.profile.books.duplicate(true)
						d.BEYOND.MOMENTS.play(d,0,"borrowedcry",10)
						continue
					break
				if w.distance<=w.REACH:w.action()
				elif w.steer_to.is_empty():
					w.goal=w.target_point
					w.steer_to=w.paths.route(w.at(),w.goal)
				continue
			if w.phase!="activity":continue
			var a=w.tasks.driver.scene
			if a.mode=="hunt_echo":
				if a.state=="quiet":
					if route=="interrupt" and a.listening>.3:w.action()
				elif a.state=="echo":
					if a.calls==1 and a.distance<1.61 and not tried:
						if a.secondary().is_empty()!=(route=="legacy"):break
						tried=true
						if route!="legacy":
							w.roll()
							continue
					if not a.moving_to.is_finite() or a.distance<1.61:w.action()
			elif a.mode=="hunt_guard":
				if a.state=="stand":w.action()
				elif a.state=="listen" and a.beat>1.67:
					traced=a.trail_span>2.
					var pick:int=(a.echo+1)%3 if route=="legacy" and not a.mistakes else a.echo
					a.point(a.cursor(a.choices[pick])*w.size)
		if not ok or not tried:
			var data:={}
			d.walk.tasks.sample(data)
			print("FAIL ",route," ",d.walk.phase," ",d.walk.target," ",data)
			await d.quit_game(2)
			return
	print("PASS cave memory, interrupted listen, legacy save, echo practice and next moment")
	await d.quit_game()
