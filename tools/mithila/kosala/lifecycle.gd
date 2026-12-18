extends SceneTree
# Exercise pause and return to title both during loading and after assembly.
# Use the normal campaign resource queue and a private checkpoint.
const AREAS:=["ayodhya","departure","hermitage","monsoon","ganga","brothers","nandigrama"]
var d
var broken:=false
var cycles:=4

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cycles="):cycles=clampi(int(arg.split("=")[1]),1,20)
	call_deferred("begin")

func check(ok:bool,problem:String) -> void:
	if ok or broken:return
	broken=true
	print("FAIL: ",problem)
	d.quit_game(1)

func tick() -> void:
	d.focused=true
	d._process(1./30.)

func load_area(area:String,interrupt:int) -> void:
	d.route_data={}
	d.start_at(area,true,0)
	var start:=Time.get_ticks_msec()
	while not broken:
		await process_frame
		tick()
		if Time.get_ticks_msec()-start>45000 or not is_instance_valid(d.walk):
			check(false,"No arrival in "+area)
			return
		if d.walk.ready_to_play or (interrupt>=0 and d.walk.build_step>=interrupt):break
	if interrupt<0:
		for i in 17:
			await process_frame
			tick()
		var played:float=d.played_seconds
		var directed:float=d.directed_seconds
		var mapped:bool=d.walk.phase=="roam"
		if mapped:
			d.walk.toggle_map()
			d.walk.guide.flip_map()
			await process_frame
			tick()
			check(d.walk.show_map and d.walk.guide.regional,"Map failed to open")
			if broken:return
		# The map keeps UI timers running. The pause menu also freezes
		# those timers. Neither should advance the campaign or dialogue.
		var stamp:float=d.walk.clock
		d.pause_game()
		for i in 4:
			await process_frame
			tick()
		check(d.mode=="pause" and d.walk.clock==stamp,"Paused clock moved in "+area)
		if broken:return
		d.unpause()
		if mapped:
			check(d.walk.show_map and d.played_seconds==played and d.directed_seconds==directed,"Map or campaign advanced across pause")
			if broken:return
			d.walk.toggle_map()
	else:
		d.pause_game()
		check(d.mode=="pause","Cannot interrupt load in "+area)
		if broken:return
	d.show_menu()
	check(not is_instance_valid(d.walk) and d.mode=="menu","Old walk retained")
	if broken:return
	for i in 4:
		await process_frame
		tick()

func readings() -> Dictionary:
	return {"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"memory":int(OS.get_static_memory_usage())}

func begin() -> void:
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-kosala-lifecycle.cfg"
	d.profile.ayodhya={}
	d.profile.checkpoint="court"
	d.profile.quality=0
	var first:={}
	for cycle in cycles:
		for area in AREAS:
			for stage in [0,2,-1]:
				await load_area(area,stage)
				if broken:return
		# Let delayed button frees and pending audio voices retire.
		for i in 42:
			await process_frame
			tick()
		var end:=readings()
		print("CYCLE ",cycle," ",JSON.stringify(end))
		if cycle==0:first=end
		check(d.profile.checkpoint=="court","Lost Chapter I")
		check(d.resources.pending.is_empty() and d.resources.active.is_empty(),"Release incomplete")
		if broken:return
		for key in ["nodes","orphans","resources"]:
			var budget:=6 if key=="resources" else 0
			check(end[key]<=first[key]+budget,"Growing "+key)
			if broken:return
	print("OK ",cycles*AREAS.size()*3," visits")
	d.quit_game(0)
