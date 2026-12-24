extends RefCounted

# A slow import or a busy machine must not consume the input budget
# of an encounter before the player can see it. Each call still advances
# exactly one ready frame. Broken loads have a separate wall-clock bound.
static func advance(d,dt:float) -> bool:
	var deadline:=Time.get_ticks_msec()+90000
	while true:
		d._process(dt)
		if d.walk and d.walk.ready_to_play:return true
		if d.mode=="error" or Time.get_ticks_msec()>=deadline:
			print("FAIL loading ",d.scene_id," mode ",d.mode)
			return false
		await d.get_tree().process_frame
		OS.delay_msec(3)
	return false
