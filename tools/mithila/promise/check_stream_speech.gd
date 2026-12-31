extends SceneTree

# Run in the empty project created by check_stream_speech.py. No banks
# from a local development project should be visible to the player here.
var failed:=false
var audio_player
var tested:={}
var split:=false
var args:=OS.get_cmdline_user_args()

func _initialize() -> void:
	call_deferred("check_build")

func check(ok:bool,what:String) -> void:
	if not ok:
		printerr("FAIL ",what)
		failed=true

func audition(lang:String) -> void:
	audio_player.select_language(lang)
	for key:String in audio_player.performances:
		var rec:Dictionary=audio_player.performances[key]
		if rec.get("bank","")!=lang:continue
		if split and rec.volume in ["kosala","dandaka","borrowed","borrowed-home","borrowed-field"] and not audio_player.web_clips.has(rec.key):continue
		var id:String=rec.volume+"-"+lang
		if tested.has(id):continue
		audio_player.speak(key)
		var voice:AudioStreamPlayer=audio_player.speech
		check(voice.playing and audio_player.current_line==key,"Silent streamed cue "+key)
		if voice.stream:
			check(absf(voice.stream.get_length()-float(rec.seconds))<.03,"Clip length "+key)
		tested[id]=key
		audio_player.finish_line()

func check_sections(base:String,sections:Array) -> void:
	# The empty fixture has the actual exported GDScript and no original
	# voice data to fall back to. Open only one real section at a time.
	audio_player.web_prefix=base.path_join("mithila-")
	var cues:={}
	for lang:String in ["en","hi"]:
		audio_player.select_language(lang)
		for cue:String in audio_player.performances:
			var rec:Dictionary=audio_player.performances[cue]
			if rec.get("bank","")==lang:cues[rec.key]=[lang,cue]
	var checked:=0
	for name:String in sections:
		if not audio_player.receive_voices(name):
			check(false,"Cannot mount "+name)
			return
		for key:String in audio_player.web_clips:
			if not cues.has(key):
				check(false,"Unindexed "+key)
				continue
			var row:Array=cues[key]
			if row[0]!=audio_player.language:audio_player.select_language(row[0])
			var clip:AudioStream=audio_player.stream_for(row[1])
			var seconds:=float(audio_player.performances[row[1]].seconds)
			check(clip!=null and absf(clip.get_length()-seconds)<.03,"Stream "+key)
			checked+=1
		audition("en")
		audition("hi")
		audio_player.release_voices(name)
		check(audio_player.web_clips.is_empty() and audio_player.web_banks.is_empty(),"Stale "+name)
		check(not FileAccess.file_exists(audio_player.web_prefix+name+".voice"),"Retained "+name)
	print("Decoded ",checked," clips from ",sections.size()," sections")

func check_build() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in args:
		quit(1)
		return
	var base:=ProjectSettings.globalize_path("res://").path_join("..")
	check(not FileAccess.file_exists("res://voices/performances.json"),"Use the empty project")
	var sections:Array=JSON.parse_string(FileAccess.get_file_as_string(base.path_join("sections.json")))
	split=not sections.is_empty()
	for pack in ["title","road","kosala","dandaka","borrowed"]:
		if not ProjectSettings.load_resource_pack(base.path_join(pack+".pck")):
			check(false,"Cannot mount "+pack)
			break
		if pack=="title":
			var soundtrack=load("res://scripts/soundtrack.gd")
			if not soundtrack:
				check(false,"No soundtrack in title pack")
				break
			audio_player=soundtrack.new()
			root.add_child(audio_player)
			audio_player.select_language("hi")
			audio_player.prepare_audio()
			check(audio_player.hindi.is_empty(),"Hindi bulk audio in title")
			continue
		audio_player.mount_voices()
		audition("hi")
		audition("en")
		print("MOUNT ",pack," ",tested.keys())
		audio_player.select_language("hi")
		await process_frame
	if not failed and split:check_sections(base,sections)
	if not failed:
		check(audio_player.field_lines.size()==54,"Opening events")
		check(audio_player.event_lines.size()==728,"Later event lookups")
		if "--partial" not in args:
			check(tested.size()==13,"Missing volumes")
			var active:=0
			for rows:Array in audio_player.read_index("procession").values():
				active+=rows.size()
			check(active>=37 and audio_player.hindi.size()==1423+active+audio_player.event_lines.size()+audio_player.field_lines.size(),"Missing Hindi cues")
			for id:String in audio_player.hindi:
				if id not in audio_player.english:
					check(false,"Missing English equivalent "+id)
					break
		if not failed:print("PASS mounted ",tested.size()," volumes and played one cue per volume, ",audio_player.hindi.size()," Hindi cues")
	if audio_player:
		audio_player.finish_line()
		# Let the dummy mixer retire stopped decoders before exit.
		await create_timer(.22).timeout
		audio_player.queue_free()
		await process_frame
	quit(1 if failed else 0)
