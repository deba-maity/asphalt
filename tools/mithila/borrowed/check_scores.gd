extends SceneTree
var d
var args:=OS.get_cmdline_user_args()
var dt:=.06666667

func _initialize() -> void:
	call_deferred("main")

func main():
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

	d.profile.path="user://verification-list-%d.cfg"%Time.get_ticks_usec()
	d.profile.checkpoint="siddhashrama"
	d.profile.mithila_visits={"tataka":true,"siddhashrama":true}
	d.profile.ayodhya={"solved":{"visits":{"ayodhya":{"choices":{}}}}}
	d.profile.dandaka={"solved":{"visits":{"viradha":{"choices":{}}}}}
	for volume in d.BEYOND.BOOKS:
		var id:String=volume.areas[0]
		var entry:={"step":10,"title":"A trial","practice":{"goal":"Test the route"}}
		var visits:={id:{"moments":{"10":entry}}}
		d.profile.books[volume.key]={"solved":{"visits":visits}}
	var first=d.trials.entries(d)
	print("CHECKPOINTS ",first.size()," goals")
	if first.size()!=19:
		quit(2)
		return
	d.campaign_save=false
	d.show_menu()
	await process_frame
	if not click("Practice   ·"):return
	await process_frame
	var chapters:=[]
	var ids:=[]
	for row in first:
		if row[1] in ids:return fail_case()
		ids.append(row[1])
		if row[0] not in chapters:chapters.append(row[0])
	if chapters.size()!=10 or not click("Still to clear"):return fail_case()
	await process_frame
	if "siddhashrama/spear" not in ids or "viradha/spear" not in ids:return fail_case()
	d.trials.record(d,"siddhashrama/spear",true)
	if d.trials.scores.has("viradha/spear"):return fail_case()
	d.trials.record(d,"stones",true)
	d.trials.record(d,"stones",true)
	var isolated=load("res://mithila/space/promise/practice_book.gd").new()
	isolated.read_scores(d)
	if isolated.scores.get("stones",[])!=[2,2,2] or FileAccess.file_exists(d.profile.path):return fail_case()
	isolated.record(d,"stones",false)
	d.trials.file=""
	d.trials.open(d,true)
	await process_frame
	if d.trials.scores.stones!=[3,2,0]:return fail_case()
	for b in d.hud.safe.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text.begins_with("Break every stone"):return fail_case()
	if not click("Show all"):return fail_case()
	await process_frame
	if not click("Break every stone"):return fail_case()
	for i in 2300:
		d._process(dt)
		if d.walk and d.walk.ready_to_play:
			if d.mithila_goal.active!="stones" or d.campaign_save or not d.trials.browsing:return fail_case()
			d.mithila_goal.finish(d)
			await process_frame
			var next=d.trials.next_open(d)
			if next.is_empty() or next[1]!="tree" or not click("Next uncleared goal"):return fail_case()
			for j in 2200:
				d._process(dt)
				if d.walk and d.walk.ready_to_play:break
				await process_frame
				OS.delay_msec(3)
			if not d.walk or not d.walk.ready_to_play or d.mithila_goal.active!="tree" or d.campaign_save:return fail_case()
			d.mithila_goal.finish(d)
			await process_frame
			if not click("All practice goals"):return fail_case()
			await process_frame
			if d.trials.scores.stones!=[4,2,0] or FileAccess.file_exists(d.profile.path):return fail_case()
			print("PASS practice across ",chapters.size()," chapters, isolated spears, next goal, filter and reload")
			await d.quit_game()
			return
		await process_frame
		OS.delay_msec(3)
	fail_case()

func click(label:String) -> bool:
	for b in d.hud.safe.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text.begins_with(label):
			b.pressed.emit()
			return true
	print("FAIL missing ",label)
	quit(2)
	return false

func fail_case():
	print("FAIL ",d.mode," ",d.trials.scores)
	quit(2)
