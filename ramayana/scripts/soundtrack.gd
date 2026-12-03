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
var current_line := ""
var performances := {}
var duck := 0.

func _ready() -> void:
	add_child(speech)
	speech.finished.connect(finish_line)
	set_process(false)

func prepare_audio() -> void:
	if not beds.is_empty(): return
	var book:=FileAccess.open("res://voices/performances.json",FileAccess.READ)
	if book:
		var decoded=JSON.parse_string(book.get_as_text())
		if decoded is Dictionary: performances=decoded
	for i in 2:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		beds.append(voice)
	for i in 5:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		sfx.append(voice)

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
	return maxf(preferred,float(performances.get(id,{}).get("seconds",0.))+.38)

func speak(id: String) -> void:
	prepare_audio()
	if current_line==id and speech.playing: return
	finish_line()
	if not performances.has(id): return
	speech.stream=load("res://voices/"+id+".ogg") as AudioStream
	if speech.stream:
		current_line=id
		speech.volume_db=-1.0
		speech.play()
		set_process(true)

func finish_line() -> void:
	speech.stop()
	speech.stream=null
	current_line=""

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

func suspend(flag: bool) -> void:
	speech.stream_paused=flag
	for p in beds: p.stream_paused=flag
	for p in sfx: p.stream_paused=flag

func clear_effects() -> void:
	for p in sfx:
		p.stop()
		p.stream=null
	effects.clear()
