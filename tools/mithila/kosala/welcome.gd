extends SceneTree
# Reproduce the two positions from the sprint past Guha's party.
# The navigator stays tied to the camp even if Guha greets Bharata first.
var d

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.profile.path="user://verification-kosala-host.cfg"
	d.profile.config=ConfigFile.new()
	d.profile.quality=0
	d.focused=true
	d.route_data={"area":"ingudi","leg":20,"x":7.,"z":65.,"heading":.0}
	d.start_at("ingudi",false,0)
	for i in 5000:
		await process_frame
		d._process(1./30.)
		if d.walk.ready_to_play:break
		OS.delay_msec(5)
	var w=d.walk
	if not w.ready_to_play or w.leg!=1:
		print("FAIL: did not restore Guha's meeting")
		d.quit_game(1)
		return
	for i in 20:d._process(1./30.)
	w.hero.position=w.place(Vector2(-32.82019,58.41476))
	var host=w.view.actors.guha
	host.position=w.place(Vector2(-33.16473,57.89241))
	w.update_target()
	var point:Vector2=w.target_point
	var gap:float=w.at().distance_to(point)
	var personal:float=w.distance
	host.visible=false
	w.update_target()
	var absent:float=w.distance
	host.visible=true
	w.update_target()
	if gap<3.25 or personal>.65 or absent<=w.REACH or point!=Vector2(-35.,56.) or w.target_point!=point:
		print("FAIL: reach ",personal,", trail ",gap,", hidden ",absent)
		d.quit_game(1)
		return
	w.action()
	if w.phase!="scene" or w.passage!="intent":
		print("FAIL: Guha did not greet Bharata")
		d.quit_game(1)
		return
	print("OK host ",personal," at ",gap," from the meeting point, passage ",w.passage)
	d.quit_game(0)
