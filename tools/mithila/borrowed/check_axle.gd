extends SceneTree

const CLOCK=preload("encounter_clock.gd")
var game

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.focused=true
	game.profile.quality=0
	await process_frame
	var data=JSON.parse_string(FileAccess.get_file_as_string(game.BEYOND.WAYS))
	var row:Dictionary=data.areas.fallenaxle.legs.filter(func(x):return x.get("task","")=="banyan_wheels")[0]
	game.route_data={"area":"fallenaxle","leg":row.step,"x":row.x,"z":row.z,"choices":{}}
	game.start_at("fallenaxle",false,0)
	var ok:bool=await chase()
	if ok:print("PASS both wheels, canopy, four allies and pursuit")
	else:print("FAIL: chariot handoff in ",game.scene_id)
	await game.quit_game(0 if ok else 2)

func chase() -> bool:
	var broken:=false
	var crossover:=false
	var panels:=[]
	for frame in 1500:
		if not await CLOCK.advance(game,1./30.):return false
		var w=game.walk
		var actor=w.tasks.driver
		match w.tasks.mode:
			"banyan_wheels":
				if actor.collapsed and not broken:
					for piece in actor.wagon.cloth+actor.wagon.flags:
						if piece.get_parent()!=w.tasks.stage or not piece.get_surface_override_material(0):return false
						panels.append(weakref(piece))
					broken=panels.size()==4
				if w.interact_lock<=.0 and actor.moving<0 and actor.active and actor.order_index<4:
					actor.point(w.size*Vector2((actor.command[actor.order_index]+.5)/4.,.5))
			"nik_return":
				crossover=broken and w.chosen.get("ix_axle",[]).size()==4
				if w.interact_lock<=.0:w.action()
			"indrajit_pursuit":
				await process_frame
				for panel in panels:
					if panel.get_ref()!=null:return false
				return crossover
			_:return false
		if frame%2==0:await process_frame
	return false
