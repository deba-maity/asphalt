extends SceneTree

func _initialize() -> void:
	var cache:=ProjectSettings.globalize_path("res://../tools/cache")
	if DirAccess.make_dir_recursive_absolute(cache)!=OK:
		push_error("Could not create the chapter audit output directory: "+cache)
		quit(1)
		return
	call_deferred("audit")
