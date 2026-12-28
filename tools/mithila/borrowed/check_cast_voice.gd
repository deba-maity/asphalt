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

func run(language:String,area:String,leg:int,body:String,role:String) -> void:
	d.profile.speech_language=language
	d.audio.prepare_audio()
	d.audio.select_language(language)
	d.route_data={"area":area,"leg":leg,"x":.0,"z":-12.,"choices":{}}
	d.start_at(area,true,0)
	var peak:=.0
	var changes:=0
	var last:=.0
	var samples:=0
	for i in 105:
		if not await CLOCK.advance(d,1./30.):break
		var w=d.walk
		if w.phase=="roam":w.action()
		if w.phase!="activity" or not w.tasks.driver:continue
		var person=w.view.actors[body]
		var speech:Dictionary=d.audio.active_take
		if speech.is_empty() or speech.speaker.to_lower()!=role:break
		check(person.speaking_as==role and d.audio.speech.playing,"No active speaker "+role)
		check(speech.get("bank","en")==language,"Wrong voice "+role)
		var face=person.face_acting
		var open:=.0
		for slot in face.mouth_slots:
			if slot>=0:open=maxf(open,face.last[slot])
		peak=maxf(peak,open)
		if absf(open-last)>.012:changes+=1
		last=open
		samples+=1
		if samples>=45:
			w.tasks.retire_driver()
			check(person.speaking_as==body and not d.audio.speech.playing,"Role leaked after release "+role)
			break
		await process_frame
		OS.delay_msec(21)
	print("ROLE ",language," ",role," peak=",peak," changes=",changes," samples=",samples)
	check(peak>.06 and changes>=4 and samples>=45,"Insufficient lip motion for "+role)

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
	d.profile.path="user://verification-aliases.cfg"
	d.profile.books={}
	d.profile.quality=0
	for language in ["en","hi"]:
		for sample in [["indrascar",20,"prince","matali"],["standardsoflanka",50,"warden","ravana"]]:
			d.show_menu()
			await process_frame
			await run(language,sample[0],sample[1],sample[2],sample[3])
			if failed:break
		if failed:break
	if not failed:print("PASS bilingual Matali and Ravana dialogue, mouth activity and return to original roles")
	await d.quit_game(1 if failed else 0)
