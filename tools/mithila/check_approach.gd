extends SceneTree

const STANCE:=preload("res://mithila/space/world.gd").STANCE
const CORNERS:=[Vector3(-4.5,0.,-4.1),Vector3(.1,0.,-3.4),Vector3(-2.8,0.,-3.7),Vector3(5.5,0.,-3.1),Vector3(-.39,0.,3.45)]

func _initialize() -> void: call_deferred("measure")

func floor_height(view,mesh_name: String,material: String) -> float:
	var mesh: MeshInstance3D=view.set_root.find_child(mesh_name,true,false)
	if not mesh: return INF
	for i in mesh.mesh.get_surface_count():
		if mesh.mesh.surface_get_material(i).resource_name.to_lower()!=material: continue
		var points: PackedVector3Array=mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		return mesh.to_global(points[0]).y
	return INF

func measure() -> void:
	var director=load("res://main.tscn").instantiate()
	root.add_child(director)
	director.replay("road")
	var timeout:=Time.get_ticks_msec()+35000
	while (director.mode!="story" or director.opening_pending) and Time.get_ticks_msec()<timeout:
		await process_frame
	if director.mode!="story" or director.opening_pending:
		push_error("Mithila's road did not load")
		quit(1)
		return
	var path_height:=floor_height(director.hud.film.view,"Riverbank","path")
	director.replay("lift")
	timeout=Time.get_ticks_msec()+35000
	while director.mode!="stage" and Time.get_ticks_msec()<timeout:
		await process_frame
	if director.mode!="stage":
		push_error("Mithila's playable trial did not load")
		quit(1)
		return
	director.set_process(false)
	var stage=director.stage
	stage.use_qa_move=true
	var hero=stage.hero
	var results: Array=[]
	var inlay_height:=floor_height(stage.view,"MarbleCourt","inlay")
	var failures:=int(absf(path_height)>.0005 or absf(inlay_height)>.0005)
	if failures: push_error("The visible set and the foot contact plane are misaligned")
	for rate in [30,60]:
		for origin: Vector3 in CORNERS:
			hero.stop()
			hero.position=origin
			hero.rotation.y=PI
			stage.braced=false
			stage.action(false)
			stage.action(true)
			var clearance:=INF
			var frames:=0
			while not stage.braced and frames<rate*15:
				stage.approach(1./rate)
				for footprint: Vector3 in hero.walk_clearance.obstacles:
					var center:=Vector3(footprint.x,0.,footprint.z)
					clearance=minf(clearance,hero.position.distance_to(center)-footprint.y)
				frames+=1
			var ok: bool=stage.braced and hero.position.distance_to(STANCE)<.009 and clearance>-.002
			if not ok: failures+=1
			results.append({"rate":rate,"start":[origin.x,origin.z],"seconds":float(frames)/rate,
				"clearance_m":snappedf(clearance,.0001),"reached":stage.braced})
	print("MITHILA_APPROACH ",JSON.stringify({"failures":failures,"road_height_m":path_height,"ceremonial_floor_height_m":inlay_height,"paths":results}))
	await director.quit_game(0 if failures==0 else 1)
