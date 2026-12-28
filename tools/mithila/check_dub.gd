extends SceneTree

# Verify actual Ogg playback and the face channel values in the live campaign.
const CLOCK=preload("borrowed/encounter_clock.gd")
var d
var failed:=false

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,message:String) -> void:
	if not ok:
		push_error(message)
		failed=true

# Check both Godot resource paths for every line in the bilingual campaign.
# English also carries older material from scenes outside the current route.
func check_all_dialogue() -> void:
	d.audio.prepare_audio()
	d.audio.select_language("hi")
	var ids:Array=d.audio.hindi.keys()
	# The offline tools also keep a longer version of the procession.
	var active:Dictionary={}
	for rows:Array in d.audio.read_index("procession").values():
		for row:Array in rows:active[row[2]]=true
	check(active.size()>=37 and ids.size()==1423+active.size()+d.audio.event_lines.size()+d.audio.field_lines.size(), "Incomplete Hindi dialogue index")
	for key:String in active:check(d.audio.hindi.has(key),"No Hindi procession take "+key)
	for lang:String in ["en","hi"]:
		d.audio.select_language(lang)
		var opened:=0
		for id:String in ids:
			var take:Dictionary=d.audio.performances.get(id,{})
			if take.is_empty() or take.get("bank","en")!=lang:
				check(false,"Missing take "+lang+" "+id)
				continue
			var stream:AudioStream=d.audio.stream_for(id)
			if not stream or absf(stream.get_length()-float(take.seconds))>.03:
				check(false,"Invalid stream or length "+lang+" "+id)
				continue
			check(take.speaker==d.audio.hindi[id].speaker,"Speaker mismatch "+id)
			opened+=1
		print("OPENED ",lang," ",opened," of ",ids.size()," campaign recordings")

func run() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.profile.path="user://verification-dub.cfg"
	d.profile.config=ConfigFile.new()
	d.profile.books={}
	d.profile.quality=0
	d.focused=true
	await process_frame
	if "--all-dialogue" in OS.get_cmdline_user_args():check_all_dialogue()
	for lang in ["en","hi"]:
		d.profile.speech_language=lang
		d.audio.prepare_audio()
		d.audio.select_language(lang)
		var volumes:={}
		for id:String in d.audio.performances:
			var take:Dictionary=d.audio.performances[id]
			if not take.has("volume"):continue
			var volume:String=take.volume
			if volumes.has(volume):continue
			volumes[volume]=true
			d.audio.speak(id)
			check(d.audio.speech.playing and d.audio.current_line==id and d.audio.active_take.bank==lang,"Bad take "+id)
			if d.audio.speech.stream:
				check(absf(d.audio.speech.stream.get_length()-float(take.seconds))<.03,"Bad duration "+id)
		check(volumes.size()==(8 if lang=="hi" else 5),"Missing banks for "+lang+" "+str(volumes))
		d.audio.finish_line()
		d.start_at("road",false,0)
		var until:=Time.get_ticks_msec()+70000
		var peak:=.0
		var variations:=0
		var samples:=0
		var last:=.0
		while Time.get_ticks_msec()<until and samples<55:
			d._process(1./30.)
			await process_frame
			if d.mode=="error":break
			if d.audio.current_line!="road-0" or not d.hud.film or not d.hud.film.active:
				OS.delay_msec(6)
				continue
			var face=d.hud.film.actors.lakshmana.face_acting
			var opening:=.0
			for index:int in face.mouth_slots:
				if index>=0:opening=maxf(opening,face.last[index])
			if absf(last-opening)>.01:variations+=1
			last=opening
			peak=maxf(peak,opening)
			samples+=1
			OS.delay_msec(20)
		check(samples==55 and variations>=5 and peak>.05,"No visible speech motion on road "+lang)
		check(d.audio.active_take.get("bank","en")==lang,"Wrong opening voice "+lang)
		print("ROAD ",lang," samples ",samples," mouth changes ",variations," peak ",peak)
		d.show_menu()
		await process_frame
		d.route_data={"area":"abhisheka","leg":290,"x":.0,"z":-12.,"choices":{}}
		d.start_at("abhisheka",true,0)
		var heard:=false
		for i in 80:
			if not await CLOCK.advance(d,.0666667):break
			if d.walk.tasks.mode!="homecoming_crown":continue
			heard=d.audio.speech.playing and d.audio.current_line.begins_with("home-") and d.audio.active_take.get("bank","")==lang
			if heard:
				check(d.walk.tasks.driver.sentence_length>=float(d.audio.active_take.seconds),"Short coronation cue")
				print("CROWN ",lang," ",d.audio.current_line," ",d.audio.active_take.speaker)
				break
		check(heard,"Silent coronation "+lang)
		d.show_menu()
		await process_frame
	if not failed:print("PASS dialogue packs, face motion and coronation audio in English and Hindi")
	await d.quit_game(1 if failed else 0)
