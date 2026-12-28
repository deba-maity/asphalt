extends SceneTree

const CLOCK=preload("encounter_clock.gd")
var d
const STEP:=.06666667

func _initialize() -> void:
	call_deferred("run")

func change_during_duel(level:int) -> bool:
	var actor=d.walk.tasks.driver
	var pass_id:int=actor.course
	d.pause_game()
	d.settings(true)
	for control in ["game","difficulty"+str(level)]:
		var button=d.hud.safe.find_child("Choose_"+control,true,false)
		if not button:return false
		button.pressed.emit()
	d.close_settings()
	d.unpause()
	if not await CLOCK.advance(d,STEP):return false
	return d.mode=="travel" and d.profile.difficulty==level and actor==d.walk.tasks.driver and actor.course==pass_id

func run() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.profile.path="user://verification-boss-modes.cfg"
	d.profile.books={}
	d.profile.quality=0
	d.profile.speech_language="en"
	d.audio.select_language("en")
	d.focused=true
	await process_frame
	for difficulty in 5:
		d.profile.difficulty=difficulty
		d.route_data={"area":"weaponofbrahma","leg":30,"x":.0,"z":-12.,"choices":{}}
		d.start_at("weaponofbrahma",true,0)
		var fired:=0
		var finished:=false
		var incoming:=false
		var changed:=false
		var highest:=0
		for i in 1600:
			if not await CLOCK.advance(d,STEP):break
			var w=d.walk
			w.test_move=true
			w.manual_move=Vector2.ZERO
			if i%16==0:await process_frame
			if w.tasks.mode!="golden_last":
				finished=w.tasks.mode=="kings_silence" and highest==5
				break
			var a=w.tasks.driver
			if difficulty==2 and not changed and a.course==2 and not a.good:
				if not await change_during_duel(0) or a.quiver.draw_time>=.4 or not await change_during_duel(2) or not is_equal_approx(a.quiver.draw_time,.623):
					print("FAIL difficulty switch while defending")
					await d.quit_game(2)
					return
				changed=true
				print("PASS switched Medium to Very Easy and back from pause at target ",a.course+1)
				continue
			highest=maxi(highest,a.course)
			fired=maxi(a.quiver.fired,fired)
			if w.interact_lock>.0 or a.good or a.shot_pending:continue
			if difficulty==4 and not incoming:
				if a.exchange.harm>0.:incoming=true
				continue
			if difficulty>0 and a.side*a.roll_dir<1.1:
				w.roll()
				continue
			if not a.quiver.lifting or difficulty>0 and a.quiver.ready() and a.opening():
				w.action()
		if not finished or fired<[6,6,6,8,10][difficulty] or difficulty==4 and not incoming or difficulty==2 and not changed:
			print("FAIL Ravana difficulty ",difficulty," shots ",fired," highest ",highest," task ",d.walk.tasks.mode)
			await d.quit_game(2)
			return
		print("PASS Ravana difficulty ",difficulty," shots ",fired," highest ",highest)
		d.show_menu()
	await d.quit_game()
