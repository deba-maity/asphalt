extends SceneTree
# Exercise the real director's resource requests without starting a renderer.
const Director := preload("res://scripts/director.gd")
const Assets := preload("res://mithila/space/assets.gd")

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	var report:={}
	var ok:=true
	for scene:String in ["janaka","thunder","wedding"]:
		var control:=Director.new()
		control.mithila_preview=true
		control.scene_id=scene
		var current:=Assets.needs(scene)
		control.resources.need(current)
		control.preload_mithila_handoff()
		var extra:=PackedStringArray()
		for path:String in control.resources.requested:
			if not current.has(path):extra.append(path)
		var expected:Array=Assets.needs("thunder") if scene=="janaka" else []
		var actual:Array=control.resources.groups.get("next_film",[])
		var matches:bool=actual==expected
		report[scene]={"extras":extra,"current_count":current.size(),"queued_count":actual.size(),"correct_next_scene":matches}
		print(scene," requests ",actual.size()," handoff resources, adding ",extra.size()," unique files")
		ok=ok and matches
		control.free()
	if not args.is_empty():
		var file:=FileAccess.open(args[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(report,"  "))
		file.close()
	quit(0 if ok else 1)
