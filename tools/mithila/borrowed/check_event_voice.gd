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

const SCENES:=[
	["falsepath",10,"Rama"],
	["skywar",10,"Sita"],
	["questions",10,"Hanuman"],
	["mahendra",10,"Angada"],
	["citygate",10,"Guardian of Lanka"],
	["sitasring",35,"Sita"],
	["fireescape",10,"A guard"],
	["nalasline",10,"Nala"],
	["wreckwatch",30,"Jambavan"]
]

func run(language:String,spec:Array) -> void:
	var place:String=spec[0]
	d.profile.speech_language=language
	d.audio.select_language(language)
	d.route_data={"area":place,"leg":spec[1],"x":.0,"z":-12.,"choices":{}}
	d.start_at(place,true,0)
	var heard:=""
	var duration:=.0
	var age:=.0
	var step:=1./30.
	# Leave time for the longer Hindi lines and the spaces between them.
	for frame in 1350:
		if not await CLOCK.advance(d,step):break
		var w=d.walk
		if w.phase=="roam":w.action()
		if w.phase!="activity" or not w.tasks.driver:continue
		if place=="falsepath":
			# Exercise a mistaken track followed by the true footprint. Both
			# messages are built during play, outside the story script.
			var trail=w.tasks.driver.scene
			if not check_trail(trail,language):return
		if heard.is_empty() and d.audio.current_line.is_empty():
			if place=="sitasring" and w.interact_lock<=.0:w.action()
			continue
		if heard.is_empty():
			heard=d.audio.current_line
			var info:Dictionary=d.audio.active_take
			print("EVENT ",place," ",language," ",heard," ",info.get("speaker",""))
			check(heard.begins_with("combat-") and info.get("speaker","")==spec[2],"Wrong event at "+place)
			check(info.get("bank","")==language and d.audio.speech.playing,"No playback at "+place)
			duration=info.get("seconds",.0)
			if place!="nalasline":return
			# The bridge scene runs to its natural next line. The third
			# sentence is longer than the old text-based display window.
		if d.audio.current_line==heard:
			age+=step
			continue
		if d.audio.current_line.is_empty():
			check(age+.05>=duration,"Ended early "+place)
			continue
		check(age+.05>=duration,"Interrupted recording "+place)
		heard=d.audio.current_line
		age=.0
		duration=d.audio.active_take.get("seconds",.0)
		if d.audio.active_take.get("speaker","")=="Hanuman":
			print("BRIDGE completed three timed lines ",language)
			return
	check(false,"No event or incomplete sequence in "+place)

func check_trail(trail,language:String) -> bool:
	if trail.mode!="hunt_listen":
		check(false,"Wrong hunt stage")
		return false
	trail.selected=trail.echo
	d.walk.hero.position=trail.choices[trail.selected]
	trail.act()
	var wrong:String=d.audio.current_line
	check(wrong==d.audio.event_lines.get("Rama\nThe call repeats, but the soil is smooth.") and not wrong.is_empty(),"Silent false clue")
	check(d.audio.active_take.get("bank","")==language and d.audio.speech.playing,"Silent false clue in "+language)
	trail.selected=trail.real
	d.walk.hero.position=trail.choices[trail.selected]
	trail.act()
	check(d.audio.current_line==d.audio.event_lines.get("Rama\n"+trail.clue) and d.audio.current_line!=wrong,"Silent correct clue")
	return not failed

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
	d.profile.path="user://verification-scenes.cfg"
	d.profile.books={}
	d.profile.quality=0
	d.audio.prepare_audio()
	for language in ["en","hi"]:
		for spec in SCENES:
			d.show_menu()
			await process_frame
			await run(language,spec)
			if failed:break
		if failed:break
	if not failed:print("PASS 18 event launches, false and true clues, both languages and uninterrupted bridge dialogue")
	await d.quit_game(1 if failed else 0)
