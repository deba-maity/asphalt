extends Node

var beds: Array[AudioStreamPlayer] = []
var sfx: Array[AudioStreamPlayer] = []
var active := 0
var cue := ""
var fade := 1.
var effects := {}
var pointer := 0
var bed_volume := -11.0
var speech := AudioStreamPlayer.new()
var dialogue_mode := speech.playback_type
var current_line := ""
var sample_start_usec := -1
var sample_pause_usec := -1
var performances := {}
var language:="en"
var mounted:={}
var hindi:={}
var field_lines:={}
var event_lines:={}
var english:={}
var active_take:={}
# A polled caption can outlive its clip. Remember its own language and
# length until the next cue, skip, retry or explicit scene teardown.
var event_id:=""
var event_seconds:=.0
var staging_voice:=false
var pending_voice:=false
var web_clips:={}
var web_banks:={}
var web_prefix:="/tmp/mithila-"
var duck := 0.

func _ready() -> void:
	add_to_group("campaign_audio")
	add_child(speech)
	dialogue_mode=speech.playback_type
	speech.finished.connect(release_voice)
	set_process(false)

func prepare_audio() -> void:
	if not beds.is_empty(): return
	var book:=FileAccess.open("res://voices/performances.json",FileAccess.READ)
	if book:
		var decoded=JSON.parse_string(book.get_as_text())
		if decoded is Dictionary: performances=decoded
	english=performances.duplicate()
	mount_voices()
	for i in 2:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		beds.append(voice)
	for i in 5:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		sfx.append(voice)

func read_index(file:String) -> Dictionary:
	var path:="res://voices/"+file+".json"
	if not FileAccess.file_exists(path):return {}
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

# A streamed chapter may arrive long after the title music has started.
# Check at scene boundaries. Never parse a bank index on the animation path.
func mount_voices() -> void:
	var changed:=false
	for file:String in ["dandaka-acting","borrowed-en","road-field-en","road-field-hi",
			"road-hi","kosala-hi","dandaka-hi","borrowed-hi",
			"dandaka-field-en","dandaka-field-hi","borrowed-home-en","borrowed-home-hi","borrowed-field-en","borrowed-field-hi"]:
		if mounted.has(file) or file.ends_with("-hi") and language!="hi":continue
		var index:=read_index(file)
		if index.is_empty():continue
		mounted[file]=true
		if file=="road-field-en":
			for id:String in index:field_lines[index[id].caption]=id
		elif file.ends_with("-field-en") or file.ends_with("-home-en"):
			for id:String in index:
				var rec:Dictionary=index[id]
				event_lines[str(rec.speaker)+"\n"+str(rec.caption)]=id
		if file.ends_with("-hi"):hindi.merge(index,true)
		else:english.merge(index,true)
		changed=true
	if changed:apply_voices()

func apply_voices() -> void:
	performances=english.duplicate()
	if language=="hi":performances.merge(hindi,true)

func select_language(id:String) -> void:
	language="hi" if id=="hi" else "en"
	# The title can change language before the first scene. Let prepare_audio
	# load the base English index first, then merge the selected voice banks.
	# Otherwise those banks are marked mounted and lost at first playback.
	if beds.is_empty():return
	mount_voices()
	apply_voices()

func take(id:String) -> Dictionary:
	if current_line==id and not active_take.is_empty():return active_take
	return performances.get(id,{})

func field_line(words:String,seconds:float) -> float:
	var id:String=field_lines.get(words,"")
	if id.is_empty():return seconds
	speak(id)
	return line_seconds(id,seconds)

func event_line(who:String,words:String,seconds:float) -> float:
	var id:String=event_lines.get(who+"\n"+words,"")
	if id.is_empty():return seconds
	speak(id)
	return line_seconds(id,seconds)

# A section can remain on screen after its voice finishes. Begin once per
# line and keep the active language's duration across an options change.
func event_span(row:Array,minimum:float) -> float:
	var id:String=event_lines.get(str(row[0])+"\n"+str(row[1]),"")
	if id.is_empty():return minimum
	if event_id!=id:
		speak(id)
		event_id=id
		event_seconds=float(take(id).get("seconds",.0))+.38
	return maxf(minimum,event_seconds)

func receive_voices(part:String) -> bool:
	if not part.begins_with("speech-") or not part.is_valid_filename():return false
	if web_banks.has(part):return true
	var file:=FileAccess.open(web_prefix+part+".voice",FileAccess.READ)
	if file==null or file.get_length()<4:return false
	var size:=file.get_32()
	if size<=0 or size>file.get_length()-4:return false
	var directory=JSON.parse_string(file.get_buffer(size).get_string_from_utf8())
	if not directory is Array:return false
	var start:=file.get_position()
	var entries:={}
	for item in directory:
		if not item is Array or item.size()!=2 or not item[0] is String:return false
		var count:=int(item[1])
		if count<=0 or entries.has(item[0]) or web_clips.has(item[0]):return false
		entries[item[0]]=[part,start,count]
		start+=count
	if start!=file.get_length():return false
	web_banks[part]=entries.keys()
	web_clips.merge(entries)
	return true

func release_voices(part:String) -> void:
	if not part.begins_with("speech-") or not part.is_valid_filename():return
	# An active line already owns its Ogg buffer. Release the section
	# without interrupting a voice carrying over a scene cut.
	for key in web_banks.get(part,[]):web_clips.erase(key)
	web_banks.erase(part)
	DirAccess.remove_absolute(web_prefix+part+".voice")

func stream_for(id:String) -> AudioStream:
	var record:Dictionary=performances.get(id,{})
	if record.has("bank"):
		var bank:="res://voices/"+str(record.volume)+"-"+str(record.bank)+".voice"
		var offset:=int(record.offset)
		var fragment:Array=web_clips.get(record.get("key",""),[])
		if not fragment.is_empty():
			bank=web_prefix+str(fragment[0])+".voice"
			offset=fragment[1]
			if fragment[2]!=int(record.length):return null
		var file:=FileAccess.open(bank,FileAccess.READ)
		if file:
			var length:=int(record.length)
			file.seek(offset)
			if length>0 and file.get_position()+length<=file.get_length():
				return AudioStreamOggVorbis.load_from_buffer(file.get_buffer(length))
		if OS.has_feature("web"):push_error("Missing campaign voice "+id)
		return null
	var path:="res://voices/"+id+".ogg"
	return load(path) as AudioStream if ResourceLoader.exists(path) else null

func request_music(id: String) -> void:
	if cue==id: return
	prepare_audio()
	cue=id
	var next:=1-active
	beds[next].stop()
	beds[next].stream=null
	if id!="":
		var path:="res://audio/"+id+".ogg"
		var stream:=load(path) as AudioStreamOggVorbis
		if stream:
			stream.loop=true
			beds[next].stream=stream
			beds[next].volume_db=-55.
			beds[next].play()
	active=next
	fade=0.
	set_process(true)

func _process(delta: float) -> void:
	fade=minf(1.,fade+delta/1.1)
	duck=move_toward(duck,1. if speech.playing else 0.,delta*(5.5 if speech.playing else 2.2))
	var level:=bed_volume-duck*4.8
	beds[active].volume_db=linear_to_db(maxf(.001,fade))+level
	beds[1-active].volume_db=linear_to_db(maxf(.001,1.-fade))+level
	if fade>=1.:
		beds[1-active].stop()
		beds[1-active].stream=null
		if not speech.playing and duck<=.001: set_process(false)

func line_seconds(id: String,preferred: float) -> float:
	prepare_audio()
	return maxf(preferred,float(take(id).get("seconds",0.))+.38)

# Godot's Web sample position reporter stays reset for the first second,
# even as the browser plays the voice. Keep speakers and listeners on the
# same clock from play() through the last syllable, excluding menu time.
func dialogue_seconds(fallback:float) -> float:
	if sample_start_usec>=0:
		var now:=sample_pause_usec if sample_pause_usec>=0 else Time.get_ticks_usec()
		return minf((now-sample_start_usec)*.000001,speech.stream.get_length())
	return speech.get_playback_position() if speech.playing else fallback

# Articulated beaks and jaws have a single hinge. Use the recorded
# 24 Hz envelope between samples, with no motion on a listener.
func jaw_opening(role:String,fallback:float) -> float:
	if active_take.is_empty():return fallback
	if not speech.playing or active_take.get("speaker","")!=role:return .0
	var samples:Array=active_take.get("mouth",[])
	if samples.is_empty():return fallback
	var frame:=maxf(.0,dialogue_seconds(.0)*24.)
	var low:=floori(frame)
	if low>=samples.size():return .0
	var high:=mini(low+1,samples.size()-1)
	return sqrt(lerpf(float(samples[low]),float(samples[high]),frame-low)/255.)

func speak(id: String) -> void:
	prepare_audio()
	if current_line==id and speech.playing: return
	finish_line()
	if not performances.has(id): return
	speech.stream=stream_for(id)
	if speech.stream:
		current_line=id
		active_take=performances[id]
		# Decode Rama's and Sita's short lines once on the web audio thread. The web
		# stream mixer can underrun when a close-up takes longer than its
		# audio buffer, stretching the recorded syllables out of time.
		if OS.has_feature("web") and str(performances[id].get("speaker","")).to_lower() in ["rama","sita"]:
			speech.playback_type=AudioServer.PLAYBACK_TYPE_SAMPLE
		speech.volume_db=-1.0
		pending_voice=true
		if not staging_voice:play_staged_voice()

# An opening may create its first cue while the GPU is uploading the
# scene. Decode it then, but start playback with the subtitle clock.
func play_staged_voice() -> void:
	if not pending_voice:return
	pending_voice=false
	speech.play()
	if OS.has_feature("web") and speech.playback_type==AudioServer.PLAYBACK_TYPE_SAMPLE:
		sample_start_usec=Time.get_ticks_usec()
	set_process(true)

func finish_line() -> void:
	event_id=""
	event_seconds=.0
	release_voice()

func release_voice() -> void:
	pending_voice=false
	sample_start_usec=-1
	sample_pause_usec=-1
	speech.stop()
	speech.stream=null
	if speech.playback_type!=dialogue_mode:speech.playback_type=dialogue_mode
	current_line=""
	active_take={}

func effect(id: String, db: float=-8., pitch: float=1.) -> void:
	prepare_audio()
	if not effects.has(id):
		effects[id]=load("res://audio/"+id+".ogg")
	if effects[id]==null: return
	pointer=(pointer+1)%sfx.size()
	var p:=sfx[pointer]
	p.stream=effects[id]
	p.volume_db=db
	p.pitch_scale=pitch
	p.play()

func pause_dialogue(flag: bool) -> void:
	if sample_start_usec>=0:
		if flag and sample_pause_usec<0:
			sample_pause_usec=Time.get_ticks_usec()
		elif not flag and sample_pause_usec>=0:
			sample_start_usec+=Time.get_ticks_usec()-sample_pause_usec
			sample_pause_usec=-1
	speech.stream_paused=flag

func suspend(flag: bool) -> void:
	pause_dialogue(flag)
	for p in beds: p.stream_paused=flag
	for p in sfx: p.stream_paused=flag

func clear_effects() -> void:
	for p in sfx:
		p.stop()
		p.stream=null
	effects.clear()
