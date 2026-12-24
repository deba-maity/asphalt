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

	d.profile.mithila_visits={"tataka":true}
	d.profile.pilgrimage={"area":"tataka","leg":4}
	var story:Dictionary=d.profile.pilgrimage.duplicate(true)
	for n in [4,5]:
		d.mithila_goal.start(d,n)
		var wave:=-1
		var passed:=false
		for i in 2500:
			d._process(dt)
			if d.mithila_goal.active=="":
				print("CHECKPOINTS ",d.mithila_goal.completed," ",d.mithila_goal.result," ",d.mithila_goal.report)
				passed=d.mithila_goal.success and d.profile.pilgrimage==story
				break
			var w=d.walk
			if not w or not w.ready_to_play:
				await process_frame
				OS.delay_msec(3)
				continue
			var a=w.shower
			if w.clock>62. or w.phase=="down":break
			if w.interact_lock>.0:continue
			if w.phase=="flank":
				w.choose_lane(-1)
				continue
			if a.wave!=wave:
				wave=a.wave
				print("CHECKPOINTS ",n," ",wave," ",a.strikes," ",a.rescued," ",a.companions," hits ",w.battle.counters.hits)
			if n==4 and a.token>0 and not a.support:
				if a.companions==0:
					var key:=InputEventKey.new()
					key.keycode=KEY_X
					key.pressed=true
					w.handle(key)
				elif a.companions==1:
					var pad:=InputEventJoypadButton.new()
					pad.pressed=true
					pad.button_index=JOY_BUTTON_X
					w.handle(pad)
				else:w.guide.support_btn.pressed.emit()
			if a.relay==a.LIFT and a.tell-a.age<.2 and not w.drawing and w.can_draw():
				if a.token==0 or a.kind in ["friend","fork","curtain"]:w.action()
			if a.relay==a.AIR and w.can_draw() and a.token==0:
				var focus=a.lock_on(w)
				if focus and focus!=a.helper_target and not focus.decoy:w.action()
			if i%15==0:await process_frame
		if not passed:
			print("FAIL ",n," ",wave," ",d.mode)
			await d.quit_game(2)
			return
	print("PASS both eight-volley trials with isolated results and partner signals")
	await d.quit_game()
