extends SceneTree

const HILLS=preload("res://mithila/space/promise/foothills.gd")
const SKYLINE=preload("res://mithila/space/promise/skyline.gd")
var failures:=0
var tris:=0
var vertices:=0
var terrain_max:=0
var skyline_max:=0
var samples:=0

func _initialize() -> void:
	call_deferred("run")

func check(condition:bool,what:String) -> void:
	if not condition:
		failures+=1
		if failures<=8:printerr("FAIL ",what)

func measure(mesh:ArrayMesh,kind:String,zone:String) -> PackedVector3Array:
	var count:=mesh.surface_get_array_len(0)
	var index_count:=mesh.surface_get_array_index_len(0)
	var bounds:=mesh.get_aabb()
	check(count>150 and index_count%3==0 and index_count>=count,"Empty "+zone+" "+kind)
	check(bounds.position.is_finite() and bounds.size.is_finite(),"Invalid bounds "+zone)
	if kind=="terrain":terrain_max=maxi(terrain_max,int(index_count/3.))
	else:skyline_max=maxi(skyline_max,int(index_count/3.))
	tris+=int(index_count/3.)
	vertices+=count
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func inspect(zone:String,detail:int,cam:Camera3D) -> void:
	var parts:=SKYLINE.mesh_for(zone,detail)
	var objects:=measure(parts,"skyline",zone)
	var local:=zone in ["shoals","roofs"]
	var min_radius:=INF
	var max_radius:=.0
	var inside:=0
	var nearest:=Vector3.ZERO
	for p in objects:
		var around:=p-Vector3(.0,.0,-16.) if zone=="roofs" else p
		var distance:=Vector2(around.x,around.z).length()
		if distance<min_radius:
			min_radius=distance
			nearest=p
		max_radius=maxf(max_radius,around.length())
		if zone=="roofs" and absf(around.x)<10. and absf(around.z)<24. and p.y> -3.7:inside+=1
		elif zone=="shoals" and absf(p.x)<21.:inside+=1
		elif not local and zone!="palace" and absf(p.x)<67. and absf(p.z)<80.:inside+=1
	check(inside==0,"Intrusion in "+zone+" "+str(inside)+" vertices")
	if local:
		check(max_radius<(77. if zone=="roofs" else 83.),"Clipped at sky dome "+zone)
	else:
		var ground:=measure(HILLS.surface(detail,zone),"terrain",zone)
		var open:=true
		for point in ground:
			if zone=="coast" and absf(point.x)<61. and point.y>-.3:open=false
			if zone!="palace" and absf(point.x)<70. and absf(point.z)<81. and point.y>.015:open=false
		check(open,"Blocked passage in "+zone)
	# Project a fixed vertex and a point on the same sightline beyond it.
	# A flat camera backdrop would move both by the same number of pixels.
	var start:=Vector3(.0,1.7,-16. if zone=="roofs" else .0)
	cam.position=start
	cam.look_at(nearest,Vector3.UP)
	var behind:=start+(nearest-start)*2.
	var origin:=cam.unproject_position(nearest)
	cam.position+=cam.global_basis.x*4.
	var shift:=origin.distance_to(cam.unproject_position(nearest))
	var distant:=origin.distance_to(cam.unproject_position(behind))
	check(shift>1. and distant>0. and absf(shift/distant-2.)<.04,"Missing parallax in "+zone)
	samples+=1

func check_road(cam:Camera3D) -> void:
	var bank:=Node3D.new()
	root.add_child(bank)
	var hills:=HILLS.install(bank,cam,0)
	HILLS.plant_bank(hills,0,ShaderMaterial.new())
	for detail in 3:
		HILLS.detail_for(hills,detail,"")
		check(hills.mesh==HILLS.surface(detail),"Stale slope mesh")
		var ground:=measure(hills.mesh,"terrain","approach")
		var vectors:PackedVector3Array=hills.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		check(ground.size()==vectors.size(),"Missing slope normals")
		for n in vectors:
			if not n.is_finite() or n.y<-.001 or absf(n.length_squared()-1.)>.01:
				check(false,"Invalid normal "+str(n))
				break
		var closest:=INF
		var blocked:=false
		var exposed:=0
		var forest_tris:=0
		for layer in 2:
			var stand:=hills.get_node("RiverWoods"+str(layer)) as MultiMeshInstance3D
			var trees:=stand.multimesh
			check(trees==HILLS.road_woods(detail)[layer],"Stale tree detail")
			var form:PackedVector3Array=trees.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			forest_tris+=int(form.size()/3.)*trees.instance_count
			# The headless renderer discards instance buffers. Check the
			# actual positions fed to the renderer before upload.
			var poses:=HILLS.bank_poses(detail,layer)
			check(poses.size()==trees.instance_count,"Missing trees")
			for pose in poses:
				for vertex in form:
					var point:=pose*vertex
					var line:=Vector2(point.x,point.z)
					closest=minf(closest,line.length())
					if line.normalized().dot(Vector2(-.64,-.768))>.72:blocked=true
					if point.y>3.:exposed+=1
		check(closest>30. and not blocked,"Tree inside the road or city view")
		check(exposed>500,"No treetops on the bank")
		skyline_max=maxi(skyline_max,forest_tris)
		print("ROAD ",detail," nearest ",snappedf(closest,.1)," m forest triangles ",forest_tris)
		samples+=1
	bank.queue_free()

func run() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.far=512.
	await process_frame
	var districts:={}
	var areas:=0
	for volume in ["kosala","dandaka","borrowed"]:
		var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/"+volume+"-ways.json"))
		for area:String in data.areas:
			var map_id:String=data.areas[area].map
			var name_id:=HILLS.region_for(area,{"lightmap":"kosala-"+map_id})
			check(not name_id.is_empty(),"Unknown map "+area)
			districts[name_id]=int(districts.get(name_id,0))+1
			areas+=1
	for area:String in ["city","court","vigil","ford","tataka","siddhashrama"]:
		var layout:={} if area not in ["tataka","siddhashrama"] else {"lightmap":"ford"}
		check(not HILLS.region_for(area,layout).is_empty(),"Missing map "+area)
	for zone:String in HILLS.RELIEF.keys()+["roofs","shoals","palace"]:
		for level in 3:inspect(zone,level,cam)
	check_road(cam)
	check(terrain_max<=15000 and skyline_max<=18000,"Geometry budget")
	print("DISTRICTS ",areas," mapped ",districts," samples ",samples," max triangles / layer ",terrain_max," + ",skyline_max)
	print("MEMORY ",OS.get_static_memory_usage()," bytes with all quality levels cached")
	if failures==0:print("PASS landscape coverage, edges, sky clearance, parallax and mesh sizes")
	cam.queue_free()
	quit(0 if failures==0 else 1)
