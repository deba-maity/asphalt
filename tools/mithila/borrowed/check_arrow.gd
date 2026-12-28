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

	for style in ["stick","tap","steady"]:
		if style=="steady" and d.profile.difficulty==4:continue
		d.route_data={"area":"weaponofbrahma","leg":50,"x":.0,"z":-12.,"choices":{"x_shield":"right" if style=="tap" else "left"}}
		d.start_at("weaponofbrahma",true,0)
		var passed:=false
		var sent:=false
		var saw_return:=false
		for i in 3000:
			if not await CLOCK.advance(d,dt):break
			var w=d.walk
			if w.tasks.mode!="kings_last":
				if w.chosen.get("x_last",false):
					print("CHECKPOINTS ",style," ",w.chosen.x_final_aim)
					passed=sent and (saw_return or style=="steady") and w.chosen.x_final_aim.corrections==1
				break
			var a=w.tasks.driver
			if not a or a.elapsed>28.:break
			if w.interact_lock>.0 or a.lock>.0:continue
			w.test_move=true
			if not a.drawn:w.action()
			elif not a.directed:
				if a.corrections==0:
					w.action()
					if a.fired or a.directed:break
				elif style=="steady" and not a.patient:w.roll()
				elif style=="tap" and a.hand.length()>.19:a.point(w.guide.projected(a.aim))
				elif style=="stick":w.manual_move=Vector2(-a.hand.x,a.hand.y).limit_length()
				if a.settled>=a.SETTLE:
					w.manual_move=Vector2.ZERO
					if style=="tap":a.point(w.guide.projected(a.aim))
					else:w.action()
			else:
				if a.fired:sent=true
				if a.index==1 and a.last.visible:saw_return=true
				if style=="steady":w.action()
			if i%15==0:await process_frame
		if not passed:
			var data:={}
			if d.walk:d.walk.tasks.sample(data)
			print("FAIL ",style," ",data)
			await d.quit_game(2)
			return
	print("PASS final arrow, deliberate release, return and skip")
	await d.quit_game()
