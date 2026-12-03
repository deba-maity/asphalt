extends RefCounted

# Offline heel/toe samples map metres travelled to a point in the authored cycle.
static var curves: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/footfalls.json"))
var distance_fraction:=0.
var clip_id:=""
var landed:=""
var last_phase:=0.

func reset() -> void:
	clip_id=""
	landed=""

func advance(player: AnimationPlayer,id: String,metres: float) -> void:
	var curve: Dictionary=curves[id]
	var old:=distance_fraction
	if clip_id!=id:
		if clip_id.is_empty(): old=0.
		clip_id=id
		distance_fraction=old
		last_phase=phase(curve.phase,old)
		player.seek(last_phase*player.current_animation_length,true)
	var distance:=maxf(0.,metres)/float(curve.metres)
	distance_fraction=fposmod(old+distance,1.)
	var at:=phase(curve.phase,distance_fraction)
	var step:=at-last_phase
	if step<-.5: step+=1.
	player.advance(maxf(0.,step)*player.current_animation_length)
	last_phase=at
	landed=""
	for j in 2:
		var until:=fposmod(float(curve.strikes[j])-old,1.)
		if until>.000001 and until<=distance: landed="l" if j==0 else "r"

func phase(samples: Array,fraction: float) -> float:
	var index:=fraction*(samples.size()-1)
	var i:=clampi(floori(index),0,samples.size()-2)
	return lerpf(float(samples[i]),float(samples[i+1]),index-i)