class_name TrialScore
extends AudioStreamPlayer

var world: TrialWorld
var synchronized=AudioStreamSynchronized.new()
static var loops: Array[AudioStreamWAV] = []
var intensity: float=0
var presence: float=0
var starts: int=0

func _ready() -> void:
	world=get_parent()
	bus="Music"
	synchronized.stream_count=2
	if loops.is_empty():
		for id in ["score_base","score_intensity"]:
			var music := load("res://assets/trial_audio/"+id+".wav") as AudioStreamWAV
			music.loop_end = roundi(music.get_length()*music.mix_rate)
			music.loop_mode = AudioStreamWAV.LOOP_FORWARD
			loops.append(music)
	for index in loops.size():
		synchronized.set_sync_stream(index,loops[index])
	synchronized.set_sync_stream_volume(0,-15)
	synchronized.set_sync_stream_volume(1,-80)
	stream=synchronized; volume_db=-80; starts=1
	if DisplayServer.get_name()!="headless": play()

func _process(delta: float) -> void:
	if not is_instance_valid(world.hero) or not is_instance_valid(world.warden): return
	var playing=Session.running and world.ui.mode=="play" and not world.won and world.hero.model.state!="dead"
	presence=move_toward(presence,1.0 if playing else 0.0,delta*.7)
	var target_intensity = 0.0 if world.arrival != null else (1.0 if world.warden.phase == 2 else .3)
	intensity=lerpf(intensity,target_intensity,1-exp(-delta*.8))
	volume_db=linear_to_db(maxf(.00001,presence))
	synchronized.set_sync_stream_volume(1,linear_to_db(maxf(.00001,intensity*.20)))

func _exit_tree() -> void:
	stop(); stream=null
