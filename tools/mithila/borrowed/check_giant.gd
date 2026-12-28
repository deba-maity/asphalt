extends SceneTree
const CLOCK=preload("encounter_clock.gd")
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
	for arg:String in args:
		if arg.begins_with("--difficulty="):d.profile.difficulty=clampi(int(arg.get_slice("=",1)),0,4)
	d.show_menu()
	await process_frame

	# Use normal commands all the way from the guard to the fallen standard.
	d.route_data={}
	d.start_at("drumsbelow",true,0)
	var height:=false
	var gate:=false
	var far:=.0
	var areas:={}
	var waited:=.0
	var last:=""
	var saw_fall:=false
	for i in 16000:
		if not await CLOCK.advance(d,dt):break
		var w=d.walk
		w.test_move=true
		w.manual_move=Vector2.ZERO
		var a:={}
		if w.phase=="scene" and w.line_clock>.31:w.next_line()
		if w.phase=="roam":
			if w.distance<=w.REACH:w.action()
			else:w.manual_move=w.at().direction_to(w.target_point).rotated(w.view.yaw)
		if w.phase=="activity" and w.tasks.driver:
			w.tasks.driver.sample(a)
			areas[w.tasks.mode]=true
			if w.tasks.mode=="giant_armour":
				var scene=w.tasks.driver.scene
				var model=scene.giant
				if not height and a.state=="weapon":
					far=w.view.camera.far
					var min_height:=INF
					for side in ["foot_l","foot_r"]:
						var joint:Vector3=model.rig.to_global(model.rig.get_bone_global_pose(model.rig.find_bone(side)).origin)
						min_height=minf(min_height,joint.y-model.global_position.y)
					print("ANKLE ",min_height)
					height=min_height>=1.9
					if not height:break
				if a.state=="dialogue" and a.time>2.47:
					gate=model.eye_position().y>780. and w.view.camera.is_position_in_frustum(model.eye_position()) and scene.tremors>=4
					if not gate:
						print("FAIL gate ",model.eye_position()," ",scene.tremors)
						break
				if a.state=="dialogue" and a.time<=2.47:continue
			if w.tasks.mode=="giant_rally" and not is_equal_approx(w.view.camera.far,far):
				print("FAIL lens not restored")
				break
			if a.get("bow",false) and a.get("clear",false) and a.get("lifting",false) and a.pull>.96:
				if not w.view.camera.is_position_in_frustum(w.tasks.driver.scene.glint):
					print("FAIL target outside camera ",w.tasks.mode)
					break
			if w.tasks.mode=="giant_storm" and a.state=="collapse":saw_fall=true
			act(w,a)
		var label:=str(w.area," ",w.phase," ",w.tasks.mode," ",a.get("state",""))
		if label!=last:
			waited=.0
			last=label
		waited+=dt
		if waited>43.:break
		if w.area=="thunderbolt" and w.phase=="out":
			if height and gate and saw_fall and areas.size()==18 and w.chosen.get("ix_safe_order",[]).size()==3:
				print("PASS Kumbhakarna from the sleeping hall to the fallen standard, ",areas.size()," activities")
				await d.quit_game()
				return
			break
		if i%8==0:await process_frame
	print("FAIL ",last," ",height," ",gate," ",saw_fall," ",areas)
	await d.quit_game(2)

func act(w,a) -> void:
	if w.interact_lock>.0:return
	if w.tasks.mode=="giant_tremor":
		var wave=w.tasks.driver
		if a.state=="reach" and not wave.guide_on:w.roll()
		if wave.close_call:w.action()
		return
	if a.state=="dialogue":
		if a.time>.263:w.action()
		return
	match a.state:
		"screen":
			if a.swap:w.roll()
			elif not a.lifting or a.pull>.99 and a.clear:w.action()
		"wheel":
			if not a.lifting or a.pull>.99 and a.clear:w.action()
		"makeway","answer","weapon","march":w.action()
		"station":
			if not a.near or a.ready:w.action()
		"lead":
			if a.ready:w.action()
		"gather","danger","pick","land","line","ridge","align":w.action()
		"dodge","heave":
			if a.pick==a.correct:w.action()
			else:w.manual_move=Vector2.LEFT if a.correct==0 else Vector2.RIGHT
		"jump","reach","brace","wake","spring":
			if a.ready:w.action()
		"breakout":
			if a.pick==a.counter:w.action()
			else:w.manual_move=Vector2.LEFT if a.counter==0 else Vector2.RIGHT
		"draw","peak","final":
			if not a.lifting or a.pull>.969 and a.clear:w.action()
		"scramble":
			if a.pick!=a.pad:w.manual_move=Vector2.LEFT if a.pad==0 else Vector2.RIGHT
			elif a.ready:w.action()
		"regroup":w.action()
		"son","block","shelter","lower":w.action()
		"invoke":
			if a.pick==1:w.action()
			else:w.manual_move=Vector2.RIGHT
		"contest","pierce":
			if not a.lifting or a.pull>.969 and a.clear:w.action()
