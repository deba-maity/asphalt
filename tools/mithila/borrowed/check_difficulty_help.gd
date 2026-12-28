extends SceneTree

const CLOCK=preload("encounter_clock.gd")
var d
var failed:=false

func _initialize() -> void:
	call_deferred("main")

func check(ok:bool,reason:String) -> void:
	if ok:return
	failed=true
	printerr("FAIL ",reason)

const LEVELS=preload("res://mithila/space/promise/challenge.gd")

func run(pad:bool) -> void:
	d.force_touch=pad
	d.profile.difficulty=2
	d.route_data={"area":"fourfronts","leg":30,"x":.0,"z":-14.,"choices":{}}
	d.start_at("fourfronts",true,0)
	var stage:=0
	for i in 525:
		if not await CLOCK.advance(d,1./14.):break
		var w=d.walk
		if w.phase=="roam":w.action()
		if w.phase!="activity" or not w.tasks.driver or w.interact_lock>.0:continue
		if w.tasks.mode!="field_lances":break
		var a=w.tasks.driver
		if stage==0:
			check(not LEVELS.offer_help(w),"Help on a new encounter")
			w.action()
			stage=1
		elif stage==1:
			if a.misses<3:
				check(not LEVELS.offer_help(w),"Early prompt")
				continue
			check(LEVELS.offer_help(w) and d.profile.difficulty==2,"Missing prompt or difficulty changed automatically")
			if not await CLOCK.advance(d,1./14.):break
			check(w.guide.help_prompt and w.guide.help_prompt.visible,"Prompt not drawn")
			var before:float=a.beat
			d.pause_game()
			await process_frame
			await process_frame
			var shortcut=d.hud.safe.find_child("AdjustDifficulty",true,false)
			if not shortcut:break
			var list=shortcut.get_parent()
			check(list.position.y+list.size.y<=720.,"Pause menu out of bounds")
			shortcut.pressed.emit()
			var easy=d.hud.safe.find_child("Choose_difficulty0",true,false)
			if not easy:break
			easy.pressed.emit()
			d.close_settings()
			check(not d.hud.safe.find_child("AdjustDifficulty",true,false),"Guidance still offered on Very Easy")
			d.unpause()
			check(d.profile.difficulty==0 and d.walk.tasks.driver==a and is_equal_approx(before,a.beat),"Lost progress during change")
			stage=2
		else:
			if a.intercepted>0:
				print("HELP touch=",pad," misses=",a.misses," switched to ",LEVELS.NAMES[d.profile.difficulty])
				return
			if not a.quiver.lifting and a.quiver.flights.is_empty():w.action()
	check(false,"No assisted hit at stage "+str(stage))

func main() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-help.cfg"
	d.profile.books={}
	d.profile.quality=0
	for skip in [false,true]:
		d.show_menu()
		await process_frame
		await run(skip)
		if failed:break
	if not failed:print("PASS optional difficulty help, desktop and touch, no automatic switch or lost position")
	await d.quit_game(1 if failed else 0)
