extends SceneTree
const Files=preload("res://mithila/space/assets.gd")
func _initialize() -> void:
	var base:Animation=load("res://mithila/space/promise-performance.res").get_animation("PacePiper")
	var still:Animation=load(Files.MOTION).get_animation("RestSita")
	for clip in [base,still]:
		print(clip.resource_name," ",clip.get_track_count()," ",clip.length)
		for i in clip.get_track_count():
			var key:=str(clip.track_get_path(i).get_concatenated_subnames())
			if key in ["pelvis","root","spine_01","thigh_l","calf_l","ball_l","upperarm_l"]:
				print(i," ",clip.track_get_path(i)," ",clip.track_get_type(i)," ",clip.track_get_key_count(i)," ",clip.track_get_key_value(i,0))
	quit()