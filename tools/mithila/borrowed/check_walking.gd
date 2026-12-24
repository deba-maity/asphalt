extends SceneTree

# Follow the live paths without test_move, including a long city street,
# a forest approach and an explicit fork. No interaction is automatic.
var game
const DT:=1./30.

func _initialize() -> void:
	call_deferred("run")

func act(w,device:int) -> void:
	if device==0:
		var key:=InputEventKey.new()
		key.keycode=KEY_E
		key.pressed=true
		game._input(key)
	elif device==1:
		w.guide.button_act.pressed.emit()
	else:
		var pad:=InputEventJoypadButton.new()
		pad.button_index=JOY_BUTTON_A
		pad.pressed=true
		game._input(pad)

func follow(area:String,step:int,device:int) -> bool:
	game.force_touch=device==1
	game.route_data={"area":area,"leg":step,"choices":{}}
	if area=="ford" and step==10:
		game.route_data.x=31
		game.route_data.z=9
	game.start_at(area,false,0)
	for i in 2600:
		game._process(DT)
		if game.walk and game.walk.ready_to_play and game.walk.interact_lock<=.0:break
		await process_frame
		OS.delay_msec(2)
	var w=game.walk
	if not w or not w.ready_to_play or w.phase!="roam":return false
	if area=="ford" and step<=6 or area=="vigil":
		return not w.can_follow()
	if w.options.size()>1:
		if w.can_follow():return false
		w.toggle_map()
		w.pin_route(1)
		if w.pinned!=1:return false
	var start:Vector2=w.at()
	var order:Dictionary=w.chosen.duplicate(true)
	var goal:Vector2=w.target_point
	var leg:int=w.leg
	w.guide.refresh()
	if not w.can_follow() or not w.guide.button_act.text.begins_with("Follow trail"):return false
	act(w,device)
	if not w.guiding():return false
	for i in 16:game._process(DT)
	act(w,device)
	if not w.steer_to.is_empty():return false
	act(w,device)
	w.toggle_map()
	if w.guiding() or not w.show_map:return false
	w.toggle_map()
	act(w,device)
	# A person steps onto the centre of the long straight street
	# after the player sets out. Stay outside the clearance radius.
	var guest:=Vector2(.0,45.)
	var straight:PackedVector2Array=w.paths.route(start,goal)
	for i in 3000:
		if area=="farewell" and i>5:w.paths.bodies.append(guest)
		game._process(DT)
		if area=="farewell" and w.at().distance_to(guest)<.619:return false
		if i%15==0:await process_frame
		if not w.guiding():break
	print("WALK ",area," goal ",goal," reached ",w.at()," gap ",w.distance," after ",start.distance_to(w.at())," m")
	if area=="farewell":
		if not w.last_detour.is_finite() or w.paths.route(start,goal)!=straight:return false
		print("DETOUR ",w.last_detour," around ",guest," grid restored")
	if w.leg!=leg or w.chosen!=order or w.phase!="roam" or w.target_point!=goal:return false
	if w.guiding() or w.distance>w.REACH:return false
	return w.guide.button_act.visible and not w.guide.button_act.text.begins_with("Follow trail")

func run() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.focused=true
	game.profile.quality=0
	for row in [["ford",3,0],["ford",6,0],["ford",10,0],["vigil",0,0],
			["city",8,1],["court",8,2],["farewell",20,0],["vatsa",20,1],["agastya",30,2]]:
		if not await follow(row[0],row[1],row[2]):
			print("FAIL ",row)
			await game.quit_game(1)
			return
	print("PASS guided walks on keyboard, touch button and gamepad with no automatic choices")
	await game.quit_game()
