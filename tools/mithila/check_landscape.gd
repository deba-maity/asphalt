extends SceneTree

const HILLS=preload("res://mithila/space/promise/foothills.gd")
const SKYLINE=preload("res://mithila/space/promise/skyline.gd")
const SCENERY=preload("res://mithila/space/scenery/setting.gd")
const FORTRESS=preload("res://mithila/space/borrowed/fortress.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const WARD=preload("res://mithila/space/borrowed/ward.gd")
const HOISTS=preload("res://mithila/space/borrowed/hoists.gd")
const ROAD=preload("res://mithila/space/borrowed/ratharoad.gd")
const SUVELA=preload("res://mithila/space/borrowed/suvela.gd")
const TIDE=preload("res://mithila/space/borrowed/lasttide.gd")
const STRAIT=preload("res://mithila/space/borrowed/strait.gd")
const FAULT=preload("res://mithila/space/borrowed/faultline.gd")
const ASH=preload("res://mithila/space/borrowed/ashfield.gd")
const WORKS=preload("res://mithila/space/borrowed/stonework.gd")
const BRIDGE=preload("res://mithila/space/borrowed/bridge_map.gd")
const VESSEL=preload("res://mithila/space/borrowed/pushpaka.gd")
const FLIGHT=preload("res://mithila/space/borrowed/highbanks.gd")
const LAUNCH=preload("res://mithila/space/borrowed/launchcourt.gd")
const HOMEGROVE=preload("res://mithila/space/borrowed/homegrove.gd")
const PORT=preload("res://mithila/space/borrowed/oldport.gd")
const FOOTPATHS=preload("res://mithila/space/promise/paths.gd")
const DAWN=preload("res://mithila/space/borrowed/dawnwater.gd")
const WAR=preload("res://mithila/space/borrowed/warcourt.gd")
const WATCH=preload("res://mithila/space/borrowed/saltwatch.gd")
const FRONT=preload("res://mithila/space/borrowed/frontline.gd")
const WEST=preload("res://mithila/space/borrowed/sally.gd")
const TRACE=preload("res://mithila/space/borrowed/witness.gd")
const FIELD_LIGHT=preload("res://mithila/space/borrowed/armyline.gd")

# The dummy renderer does not retain MultiMesh transforms. Inspect the
# exact arrays passed into the production batching call.
class Capture extends SCENERY:
	func group(parent:Node3D,key:String,poses:Array) -> MultiMeshInstance3D:
		var layer:=super.group(parent,key,poses)
		layer.set_meta("placements",poses.duplicate())
		return layer

# Record the lower and upper rings of each trunk while the actual stand
# is being assembled. These checks work in a headless import as well.
class Roots extends SKYLINE.Builder:
	var trunks:=[]
	func sample(start:int) -> void:
		if start==points.size():return
		var upper:=Vector3.ZERO
		var lower:=Vector3.ZERO
		for i in 5:
			lower+=points[start+2*i]
			upper+=points[start+2*i+1]
		trunks.append([lower*.2,upper*.2])

	func fir(p:Vector3,h:float,lean:float,seed:int) -> void:
		var start:=points.size()
		super.fir(p,h,lean,seed)
		sample(start)

	func palm(at:Vector3,height:float,seed:int) -> void:
		var start:=points.size()
		super.palm(at,height,seed)
		sample(start)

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

func check_awnings(points:PackedVector3Array) -> void:
	# Under-roof lamps and canopies are anchored to the sides of the seven
	# houses. Verify clearance against each roof's own elevation.
	var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/rooftops.json"))
	var misplaced:=0
	for p in points:
		var attached:=false
		for roof:Dictionary in info.roofs:
			if absf(p.z-roof.z)>roof.d*.5+1.2:continue
			if absf(p.x-roof.x)>roof.w*.5+2.28:continue
			if p.y<=roof.y-2.1 and p.y> -6.25:attached=true
		if not attached:misplaced+=1
	check(misplaced==0,"Awnings above roof clearance or off their street: "+str(misplaced))

func inspect(zone:String,detail:int,cam:Camera3D) -> void:
	var objects:=PackedVector3Array()
	for panel in SKYLINE.panels_for(zone,detail,HILLS.surface(detail,zone)):
		var points:=measure(panel,"skyline",zone)
		if panel.resource_name=="RoofAwnings":check_awnings(points)
		else:objects.append_array(points)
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
		var ordered:=true
		var width:=int(ground.size()/float(HILLS.RADII.size()))
		for j in ground.size():
			var point:=ground[j]
			if j>=width:
				var prev:=ground[j-width]
				if Vector2(point.x,point.z).length_squared()<=Vector2(prev.x,prev.z).length_squared():ordered=false
			if zone=="coast" and absf(point.x)<61. and point.y> -6.11:open=false
			if zone=="siege" and point.z>91. and absf(point.x)<68. and point.y>-.3:open=false
			if zone!="palace" and absf(point.x)<70. and absf(point.z)<81. and point.y>.015:open=false
		check(open,"Blocked passage in "+zone)
		check(ordered,"Folded terrain in "+zone)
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

func check_landmarks(cam:Camera3D) -> void:
	var kit:=Capture.new()
	var path:=SCENERY.DIRECTORY+"vista.glb"
	var atlas:=load(path) as PackedScene
	check(atlas!=null,"Missing skyline GLB")
	if not atlas:return
	kit.unpack(atlas)
	for key:String in ["TempleCrest","BeaconSpire","OuterLane"]:
		check(kit.meshes.has(key),"Missing "+key)
		if not kit.meshes.has(key):return
		var mesh:Mesh=kit.meshes[key]
		var colours:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var brightest:=.0
		for c in colours:brightest=maxf(brightest,c.a)
		check(brightest>.7 and brightest<.9,"Missing lamp intensity on "+key)
	check(kit.meshes.has("LaneShade"),"Missing street contact")
	check(path not in SCENERY.files_for("potters"),"Landmark atlas loaded in the opening defence")
	var bank:=Node3D.new()
	for place:String in SCENERY.KITS.vista:
		check(path in SCENERY.files_for(place),"Missing landmark queue for "+place)
		var hills:=HILLS.install(bank,cam,0,"sarayu")
		var district:={"view":{"hills":hills,"pigments":{"sunset":.0}}}
		SKYLINE.landmarks(district,kit,place)
		HILLS.set_dusk(hills,1.)
		HILLS.detail_for(hills,2,"sarayu")
		var silhouette:=hills.get_node("DistantScenery")
		var panels:=SKYLINE.panels_for("sarayu",2)
		check(silhouette.get_child_count()+1==panels.size(),"Missing skyline sector")
		for i in silhouette.get_child_count():
			var sector:=silhouette.get_child(i) as MeshInstance3D
			check(sector.mesh==panels[i+1] and sector.material_override==silhouette.material_override,"Stale skyline sector")
		var groups:=0
		var lanes:=0
		for layer in hills.get_children():
			check(layer.material_override.get_shader_parameter("dusk")==1.,"Daylight behind the watch in "+place)
			if not layer.has_meta("placements"):continue
			groups+=1
			var mesh:Mesh=layer.multimesh.mesh
			var copies:int=layer.multimesh.instance_count
			if mesh==kit.meshes.OuterLane:lanes+=copies
			if layer.name in ["OuterLaneEast","OuterLaneWest"]:
				var feet:=layer.get_node_or_null("LaneShade") as MultiMeshInstance3D
				check(feet!=null and feet.get_meta("placements")==layer.get_meta("placements"),"Detached street shadow")
				check(feet!=null and feet.material_override.get_shader_parameter("side_street"),"Unclipped street contact")
			check(mesh.surface_get_array_index_len(0)*copies<=54000,"Oversized skyline batch "+layer.name)
			for pose:Transform3D in layer.get_meta("placements"):
				var box:=pose*mesh.get_aabb()
				check(box.position.x>53. or box.end.x< -53. or box.end.z< -94.,"Landmark in road at "+place)
				if mesh!=kit.meshes.OuterLane:
					check(box.end.z< -105. or box.position.x>63. or box.end.x< -63.,"Tower inside palace at "+place)
		var city:bool=place in ["ayodhya","farewell","departure","bereft","homestreet","mothers","abhisheka","city","court","vigil"]
		var beacon:bool=place in ["citygate","highlanes","nightwatch","fireescape","pushpaka"]
		check(lanes==(20 if city else 0 if beacon else 5),"Missing street at "+place)
		check(groups==(4 if city else 1 if beacon else 2),"Landmark batches at "+place)
		hills.free()
	SKYLINE.spires(bank,kit,true)
	var beacons:=bank.get_node("BeaconSpire") as MultiMeshInstance3D
	check(beacons.multimesh.mesh.surface_get_array_index_len(0)*beacons.multimesh.instance_count<=54000,"Oversized roof beacons")
	var bounds:=beacons.multimesh.mesh.get_aabb()
	var peak:=.0
	for pose:Transform3D in beacons.get_meta("placements"):
		var box:=pose*bounds
		check(box.position.x>25. or box.end.x< -25. or box.end.z< -58. or box.position.z>26.,"Tower on a playable roof")
		for j in 8:peak=maxf(peak,box.get_endpoint(j).distance_to(Vector3(0,0,-16)))
	check(peak<77.,"Tower protrudes through the night sky")
	print("LANDMARKS ",SCENERY.KITS.vista.size()," locations and ",beacons.multimesh.instance_count," roof spires")
	bank.free()

func check_fortress() -> void:
	var path:=SCENERY.DIRECTORY+"rampart.glb"
	for place:String in SCENERY.KITS.strand:
		check(path in SCENERY.files_for(place),"Missing landing wall at "+place)
	var kit:=Capture.new()
	var atlas:=load(path) as PackedScene
	check(atlas!=null,"Missing ramparts")
	if not atlas:return
	kit.unpack(atlas)
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.42)
	var stage:=Node3D.new()
	stage.set_meta("location_scenery",kit)
	var gate:=YARD.rampart(stage)
	var top:Mesh=gate.get_node("SiegeGate").mesh
	var corners:=0
	for p:Vector3 in top.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(p.y-9.)<.002 and absf(p.x)>=4.398 and absf(p.z)>=2.348:corners+=1
	check(corners>=4 and absf(top.get_aabb().end.y-9.)<.002,"Lost level gate roof at 9 m")
	var deck:Mesh=kit.meshes.SiegeTurret
	var platform:=false
	for p:Vector3 in deck.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(p.y-8.301)<.002 and absf(p.z)>2.:platform=true
	check(platform,"Missing archer ledge at 8.301 m")
	var sea:=FORTRESS.walls(kit,stage,Vector3(.0,.0,41.73),Color.WHITE,true)
	var radius:=.0
	for wall in [gate,sea]:
		for layer in wall.get_children():
			var mesh:Mesh
			var poses: Array
			if layer is MultiMeshInstance3D:
				mesh=layer.multimesh.mesh
				poses=layer.get_meta("placements")
			elif layer is MeshInstance3D:
				mesh=layer.mesh
				poses=[layer.transform]
			else:continue
			var points:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var count:=int(mesh.surface_get_array_index_len(0)/3.)*poses.size()
			check(count<=18000,"Oversized rampart batch "+layer.name)
			for pose:Transform3D in poses:
				var to_field:Transform3D=wall.transform*pose
				if wall==gate:
					var bounds:=to_field*mesh.get_aabb()
					check(bounds.end.z< -30.5,"Fortification in the combat lane "+layer.name)
				else:
					# Greatest outward travel in wind_lanes and ridgeflight.
					for p in points:
						var q:=to_field*p
						radius=maxf(radius,(q+Vector3.BACK*19.).length())
						radius=maxf(radius,(q+Vector3(.0,-8.561,13.32)).length())
	check(radius<83.,"Fortification intersects the flight sky dome")
	print("RAMPART outer extent ",snappedf(radius,.01)," m at full travel")
	kit.unpack(load(SCENERY.DIRECTORY+"bivouac.glb"))
	var camp:=YARD.camp(stage)
	var tents:=0
	for layer in camp.get_children():
		var cloth:Mesh=layer.multimesh.mesh
		var rows:Array=layer.get_meta("placements")
		check(int(cloth.surface_get_array_index_len(0)/3.)*rows.size()<=18000,"Oversized camp batch "+layer.name)
		for offset:Transform3D in rows:
			var extents:AABB=offset*cloth.get_aabb()
			check(extents.end.x< -7. or extents.position.x>7.,"Blocked command lane "+layer.name)
			if cloth==kit.meshes.SiegePavilion:
				tents+=1
				check(offset.basis.z.x*offset.origin.x<.0,"Tent entrance faces away from the lane")
	check(tents==12,"Missing Suvela tents")
	stage.free()

func check_army(areas:Dictionary) -> void:
	for place:String in SCENERY.KITS.armyline:
		check(place in SCENERY.KITS.rampart or place in SCENERY.KITS.bivouac,"Unattached rear at "+place)
		check(place in SCENERY.KITS.warplain,"Missing outer defence at "+place)
		check(place in SCENERY.KITS.harbour,"Missing coastal approach at "+place)
		check(HILLS.region_for(place,{})=="siege","Wrong skyline behind "+place)
		var open:=false
		for r:Array in areas[place].get("clearings",[]):
			var zone:=Rect2(r[0],r[1],r[2],r[3])
			if zone.encloses(Rect2(-27.,-54.,54.,84.)):open=true
		check(open,"Insufficient field clearance at "+place)
	var kit:=Capture.new()
	for name:String in ["armyline","bivouac","rampart"]:
		kit.unpack(load(SCENERY.DIRECTORY+name+".glb"))
	kit.material.shader=SCENERY.FINISH
	for post_first:bool in [true,false]:
		var stage:=Node3D.new()
		stage.set_meta("location_scenery",kit)
		kit.material.set_shader_parameter("sunset",.59 if post_first else .0)
		if post_first:YARD.rampart(stage)
		var camp:=YARD.camp(stage)
		if not post_first:YARD.rampart(stage)
		var rear:=stage.get_node("ArmyRear") as Node3D
		check(stage.get_child_count()==3 and rear.get_child_count()==9,"Duplicate or incomplete rear")
		var tents:=camp.get_node("SiegePavilion") as MultiMeshInstance3D
		var back:=.0
		# At Suvela the entire command camp moves 11.436 m towards the shore.
		for pose:Transform3D in tents.get_meta("placements"):
			back=maxf(back,(pose*tents.multimesh.mesh.get_aabb()).end.z+11.436)
		var count:=0
		for layer in rear.get_children():
			var mesh:Mesh
			var poses:Array
			if layer is MultiMeshInstance3D:
				mesh=layer.multimesh.mesh
				poses=layer.get_meta("placements")
			else:
				mesh=layer.mesh
				poses=[layer.transform]
			var batch:=int(mesh.surface_get_array_index_len(0)/3.)*poses.size()
			check(batch<=18000,"Oversized rear group "+layer.name)
			count+=batch
			if String(layer.name).ends_with("Shade"):continue
			for pose:Transform3D in poses:
				var hull:=pose*mesh.get_aabb()
				check(hull.end.x< -23.45 or hull.position.x>23.45 or hull.position.z>back,
					"Stake or tower in combat lane "+layer.name)
		check(count<54000,"Rear triangle budget")
		var surface:=kit.meshes.ArmyCauseway.generate_triangle_mesh() as TriangleMesh
		for i in 5:
			for j in 3:
				var test:=Vector3((i-2)*2.042+.161,1.819,(j-1)*2.729+.171)
				var near:=surface.intersect_segment(test,test-Vector3.UP*.741)
				check(not near.is_empty() and near.position.y>1.11 and near.position.y<1.3,"Causeway gap "+str(test))
		stage.free()
		check(not is_instance_valid(rear),"Approach left behind")

func check_flanks() -> void:
	var kit:=Capture.new()
	for key:String in ["armyline","warplain"]:kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.21)
	var stage:=Node3D.new()
	stage.set_meta("location_scenery",kit)
	var leaves:=ShaderMaterial.new()
	stage.set_meta("field_canopy",leaves)
	FIELD_LIGHT.place(stage)
	FIELD_LIGHT.place(stage)
	var wings:=stage.get_node("FieldWings") as Node3D
	var limits:Array[Rect2]=[]
	FIELD_LIGHT.reserve(limits)
	var spans:=0
	var total:=0
	for item in wings.get_children():
		var mesh:Mesh
		var poses:=[]
		if item is MultiMeshInstance3D:
			mesh=item.multimesh.mesh
			poses=item.get_meta("placements")
		else:
			mesh=item.mesh
			poses=[item.transform]
		if mesh==kit.meshes.PlainWalk:spans+=poses.size()
		if mesh in [kit.meshes.PlainSprays,kit.meshes.PlainLeaves]:
			check(item.material_override==leaves,"Wrong spray material")
		var count:=floori(mesh.surface_get_array_index_len(0)/3.)*poses.size()
		total+=count
		check(count<=18000,"Overlarge ridge group "+String(item.name))
		for pose:Transform3D in poses:
			var bounds:=pose*mesh.get_aabb()
			var footprint:=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
			check(limits[0].encloses(footprint) or limits[1].encloses(footprint),"Ridge outside reserved strip "+str(footprint))
	check(spans==7 and total<65100,"Incomplete flank or excess geometry")
	var bridge:=kit.meshes.PlainWalk.generate_triangle_mesh() as TriangleMesh
	for j in 37:
		var foot:=Vector3((j-18)*.179,7.237,.0)
		check(not bridge.intersect_segment(foot,foot-Vector3.UP).is_empty(),"Gap above the arch")
	for j in 21:
		var slit:=Vector3((j-10)*.19,3.417,2.217)
		check(bridge.intersect_segment(slit,slit-Vector3.BACK*4.47).is_empty(),"Blocked arch")
	stage.free()
	check(not is_instance_valid(wings),"Field wings left behind")

func check_harbour() -> void:
	var kit:=Capture.new()
	for key:String in ["armyline","harbour"]:kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.71)
	var stage:=Node3D.new()
	stage.set_meta("location_scenery",kit)
	FIELD_LIGHT.place(stage)
	FIELD_LIGHT.place(stage)
	var coast:=stage.get_node("SeaGate") as Node3D
	var road:=kit.meshes.HarbourRoad.generate_triangle_mesh() as TriangleMesh
	var stairs:=kit.meshes.HarbourStep.generate_triangle_mesh() as TriangleMesh
	var spans:=0
	var flags:=0
	var deck:=0
	for item in coast.get_children():
		var mesh:Mesh
		var poses:=[]
		if item is MultiMeshInstance3D:
			mesh=item.multimesh.mesh
			poses=item.get_meta("placements")
		else:
			mesh=item.mesh
			poses=[item.transform]
		check(mesh.surface_get_array_index_len(0)*poses.size()<=54000,"Excess coastal geometry "+str(item.name))
		if mesh==kit.meshes.HarbourSignals:flags+=poses.size()
		for pose:Transform3D in poses:
			var box:=pose*mesh.get_aabb()
			check(box.position.z>15.9,"Coastal geometry in combat area")
			if mesh==kit.meshes.HarbourRoad:
				var expected:=FIELD_LIGHT.ROAD_START+(spans+.5)*FIELD_LIGHT.COURSE
				check(absf(pose.origin.z-expected)<.001,"Gap in coastal approach")
				for i in 5:
					for j in 6:
						var p:=Vector3((i-2)*2.042+.197,1.411,(j-2.5)*2.729+.496)
						var hit:=road.intersect_segment(p,p-Vector3.UP*.441)
						check(not hit.is_empty() and absf(hit.position.y-1.248)<.11,"Missing span surface at "+str(p))
						deck+=1
				spans+=1
	check(spans==9 and flags==8 and deck==270,"Incomplete coastal approach")
	for i in 5:
		for j in 11:
			var p:=Vector3((i-2)*2.042+.117,1.511,31.523+(j+.5)*(40.19-31.523)/11.)
			var hit:=stairs.intersect_segment(p,p-Vector3.UP*1.663)
			check(not hit.is_empty() and absf(hit.position.y-1.248*(j+1)/11.)<.003,"Gap in shore steps")
	var wash:=kit.meshes.HarbourSwell.generate_triangle_mesh() as TriangleMesh
	for i in 7:
		var p:=Vector3((i-3)*16.711,1.147,49.31)
		check(not wash.intersect_segment(p,p-Vector3.UP).is_empty(),"Missing sea under approach")
	stage.free()
	check(not is_instance_valid(coast),"Coast retained after stage cut")

func check_saltwatch() -> void:
	var kit:=Capture.new()
	for key:String in ["saltwatch","headland"]:kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.34)
	var stage:=Node3D.new()
	var coast:=WATCH.coast(kit,stage,ShaderMaterial.new())
	var measures:=kit.meshes.WatchMeasure.generate_triangle_mesh() as TriangleMesh
	var tent:=kit.meshes.WatchAwning.generate_triangle_mesh() as TriangleMesh
	var hill:=kit.meshes.WatchNotch.generate_triangle_mesh() as TriangleMesh
	var strand:={"items":[["Fig",.0,42.1],["Bed",.0,35.1],["Pad",.0,13.]],"solids":[],"water":[[42.,62.]]}
	WATCH.landscape(strand)
	check(strand.open_coast and strand.water[0][1]==82. and strand.items.size()==1,"Mainland sea obstructed")
	for path:Array in [[Vector2(-5.,18.),Vector2(-16.,37.)],[Vector2(-16.,37.),Vector2(-8.,30.)],
			[Vector2(-8.,30.),Vector2(5.,17.)],[Vector2(5.,17.),Vector2(-16.,37.)]]:
		for box:Array in strand.solids:
			var size:=Vector2(box[2],box[3])
			var block:=Rect2(Vector2(box[0],box[1])-size*.5,size).grow(.32)
			for j in 61:check(not block.has_point(path[0].lerp(path[1],j/60.)),"New camp obstruction")
	for item in coast.get_children():
		if item is MultiMeshInstance3D:
			var total:int=item.multimesh.mesh.surface_get_array_index_len(0)*item.multimesh.instance_count
			check(total<=54000,"Oversize watch batch "+str(item.name))
	# Test both pairs on their diagonal approach. Hanuman leads the
	# inner escort by more than a metre and reaches the post first.
	var probes:=0
	for i in 2:
		var home:Vector3=WATCH.NEW_SHELTERS[i]
		var awning:=WATCH.shelter(kit,stage,WATCH.RECEPTION+home,i)
		var shadow:=awning.get_node("WatchAwningShade")
		for h in [.26,.48,.83,1.]:
			awning.scale.y=h
			check(shadow.get_parent()==awning and absf(awning.scale.y-h)<.001,"Detached canopy")
		for person in 3:
			var j:int=1-i if person==2 else person
			var lead:=Vector3.FORWARD*1.087 if person==2 else Vector3.ZERO
			var from:=Vector3((3.0845 if i==1 else -3.0845)+(j-.5)*1.247,.0,5.493)-home
			var goal:=Vector3((j-.5)*1.531,.0,-.286)
			for step in 67:
				var p:=from.lerp(goal,step/66.)+lead
				for offset:float in [-.342,.0,.342]:
					var heel:=p+Vector3(offset,.054,.0)
					check(tent.intersect_segment(heel,heel+Vector3.UP*1.914).is_empty(),"Blocked reception at "+str(heel))
					probes+=1
	WATCH.plans(kit,stage)
	var eyes:=[Vector3(-17.477,1.911,35.006),Vector3(-12.93,2.147,40.416)]
	var faces:=[Vector3(-15.683,1.423,37.879),Vector3(-16.,1.236,37.)]
	for pose:Transform3D in stage.get_node("WatchMeasure").get_meta("placements"):
		var local:=pose.affine_inverse()
		for i in 2:
			check(measures.intersect_segment(local*eyes[i],local*faces[i]).is_empty(),"Measuring poles across speaker")
	var target:=Vector3(-17.129,3.539,7.883)
	WATCH.notch(kit,stage,target)
	var origin:Vector3=stage.get_node("WatchNotch").position
	for i in 12:
		var aim:=target+Vector3(.297*sin(TAU*i/12.),.297*cos(TAU*i/12.),.0)
		check(hill.intersect_segment(Vector3(-15.359,1.731,38.494)-origin,aim-origin).is_empty(),"Arrow saddle blocked")
	WATCH.spindrift(kit,stage,Vector3(-16.,.0,43.713))
	var spray:=stage.get_node("WatchMist")
	check(spray.custom_aabb.size.x>4.6,"Spray culls before the wave")
	stage.free()
	check(not is_instance_valid(coast) and not is_instance_valid(spray),"Beach briefing outlived departure")
	print("WATCH ",probes," escort probes, 4 camp routes, 2 briefing lenses and 12 arrow rays")

func check_warcourt() -> void:
	var kit:=Capture.new()
	for key:String in ["warcourt","battlegear","fallengate","rampart"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.279)
	kit.street_floor=ShaderMaterial.new()
	kit.street_floor.shader=preload("res://mithila/space/promise/avenue.gdshader")
	for layout in WAR.Layout.values():
		var stage:=Node3D.new()
		stage.set_meta("location_scenery",kit)
		var wall:=YARD.rampart(stage)
		WAR.lines(stage,layout)
		var wings:=stage.get_node("ReturnWalls")
		var count:=0
		var open:bool=layout in [WAR.Layout.TEAMS,WAR.Layout.RANKS]
		var curtain:ShaderMaterial=wall.get_node("SiegeGate").material_override
		check(curtain.get_shader_parameter("scarred")==true,"Scorched bays lost")
		check((curtain.get_shader_parameter("embers")==true)==open,"Wrong heat in council or battlefield")
		check(wall.has_node("CourtFire")==open,"Cinders outlived the fighting")
		for key:String in ["CourtClimb","CourtTorn","CourtRuin","CourtEmbers","CourtFire"]:
			if key in ["CourtEmbers","CourtFire"] and not open:continue
			var prop:=wall.get_node(key)
			var list:Array=prop.get_meta("placements") if prop is MultiMeshInstance3D else [prop.transform]
			for pose:Transform3D in list:
				var box:AABB=wall.transform*pose*kit.meshes[key].get_aabb()
				check(box.end.z< -30.831 and (box.end.x< -8.23 or box.position.x>8.23),"Damage in shooting lane "+key)
		for part in wings.get_children():
			var mesh:Mesh
			var poses:=[]
			if part is MultiMeshInstance3D:
				mesh=part.multimesh.mesh
				poses=part.get_meta("placements")
			else:
				mesh=part.mesh
				poses=[part.transform]
			check(not poses.is_empty(),"Empty field layer "+str(part.name))
			check(mesh.surface_get_array_index_len(0)*poses.size()<=54000,"Oversize court layer "+str(part.name))
			if mesh in [kit.meshes.CourtRise,kit.meshes.CourtCut]:
				count+=poses.size()
				check(part.material_override==kit.street_floor,"Broken ground continuity in "+str(part.name))
			if mesh in [kit.meshes.CourtDebris,kit.meshes.CourtScree,kit.meshes.CourtTurns]:
				check(open and mesh.get_aabb().end.y<.391,"Rubble across an active clue or command path")
				continue
			if str(part.name).ends_with("Shade"):continue
			for pose:Transform3D in poses:
				var box:=pose*mesh.get_aabb()
				check(box.position.x>14.2 or box.end.x< -14.2,"Earthwork intrudes on arena "+str(part.name))
				check(box.position.z> -31.13 and box.end.z<16.1,"Earthwork in landing or tower")
				if layout==WAR.Layout.RIVER:check(box.position.x>14.2,"Earthworks on the stream")
				if layout==WAR.Layout.CAMP:
					check(box.end.z< -17.8 or box.position.z>5.2,"Earthworks in council tent")
		var expected:=4 if layout==WAR.Layout.CAMP else 5 if layout==WAR.Layout.RIVER else 10
		check(count==expected,"Missing outer banks")
		for i in 4:
			var gate:String=YARD.SIDE[i]
			var staff:=WAR.standard(stage,Vector3.ZERO,gate) as MeshInstance3D
			check(staff.material_override.get_shader_parameter("marks")==float(i+1),"Standard lost its tally")
			for phi:float in [-1.163,-.264,.0,.264]:
				staff.rotation.z=phi
				for point:Vector3 in staff.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					if point.y>1.:
						check((staff.transform*point).y>.012,"Standard cloth through the ground")
		for i in 8:
			WAR.stone(stage,Vector3(.362,.0,-.93),i)
			var stone:=stage.get_child(-2) as MeshInstance3D
			var box:=stone.transform*stone.mesh.get_aabb()
			check(box.end.z<-.211 and box.end.y<.95,"Rock in rescue mark")
			if i%2==1:WAR.tyre(stage,Vector3(-1.397,.0,-1.413),i)
		stage.free()
		check(not is_instance_valid(wings),"Earthworks left after scene")

func check_first_line() -> void:
	var kit:=Capture.new()
	for key:String in ["frontline","battlegear","rampart","bivouac","armyline"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.587)
	var stage:=Node3D.new()
	stage.set_meta("location_scenery",kit)
	var gate:=YARD.first_line(stage)
	FRONT.line(stage,true)
	var wings:=stage.get_node("FirstAssault")
	for item in wings.get_children():
		if item is MultiMeshInstance3D:
			var mesh:=item.multimesh.mesh as Mesh
			var poses:Array=item.get_meta("placements")
			check(mesh.surface_get_array_index_len(0)*poses.size()<=54000,"Oversize defence "+str(item.name))
			if mesh in [kit.meshes.FrontScreen,kit.meshes.CourtAxle,kit.meshes.FrontBeacon]:
				for pose:Transform3D in poses:
					var box:=pose*mesh.get_aabb()
					check(box.position.x>6.17 or box.end.x< -6.17,"Early defence in centre lane")
	var wall:=-INF
	for item in gate.get_children():
		if item is MultiMeshInstance3D:
			for pose:Transform3D in item.get_meta("placements"):
				var box:AABB=gate.transform*pose*item.multimesh.mesh.get_aabb()
				wall=maxf(wall,box.end.z)
		elif item is MeshInstance3D and item.name=="SiegeGate":
			wall=maxf(wall,(gate.transform*item.mesh.get_aabb()).end.z)
	# The campaign's 7 x 3 files stay fixed, including the back row
	# at the rescue and the offsets of individual spear carriers.
	for approach:float in [-30.69,-30.611,-32.19,-30.]:
		for i in 21:
			var z:=approach-floorf(i/7.)*2.26+.34*cos(i*.68)
			check(z-wall>.79,"Rear rank behind the gate")
			check(absf(z-FIELD_LIGHT.FIRST_LINE.y)<.425*FIELD_LIGHT.FIRST_LINE.z,"Ranks inside light fade")
	var base:=Vector3(.0,.0,-19.)
	var guard:=FRONT.guard(stage)
	var sight:=guard.mesh.generate_triangle_mesh()
	for drop:float in [.0,.616]:
		guard.position.y=1.276-drop
		var ray:=Vector3(.003,1.606-guard.position.y,.481)
		check(sight.intersect_segment(ray,ray-Vector3.BACK).is_empty()==(drop>.0),"Shield cue and opening differ")
	FRONT.fallen(guard)
	var foot:=INF
	for v:Vector3 in guard.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		foot=minf(foot,(guard.transform*v).y)
	check(foot>=-.009 and foot<.013,"Overturned shield above ground")
	var colliders:=[]
	for i in 4:
		var banner:=FRONT.cover(stage,base,i,YARD.SIDE[i])
		var rock:=stage.get_child(-3) as MeshInstance3D
		colliders.append([rock.transform.affine_inverse(),rock.mesh.generate_triangle_mesh()])
		colliders.append([banner.transform.affine_inverse(),banner.mesh.generate_triangle_mesh()])
	var last:=base
	for mark:Vector3 in FRONT.MARKS:
		for i in 39:
			var centre:=last.lerp(base+mark,i/38.)
			var eye:=centre+Vector3(.0,2.924,4.912)
			for pair in colliders:
				var frame:Transform3D=pair[0]
				var mesh:TriangleMesh=pair[1]
				check(mesh.intersect_segment(frame*eye,frame*(centre+Vector3.UP)).is_empty(),
						"Covered camera at "+str(centre)+" by "+str(frame.affine_inverse().origin))
				for j in 8:
					var p:=centre+Vector3(.343*sin(j*PI*.25),.049,.343*cos(j*PI*.25))
					check(mesh.intersect_segment(frame*p,frame*(p+Vector3.UP*1.731)).is_empty(),"Blocked dash "+str(p))
		last=base+mark
	var breeze:=FRONT.leaves(stage)
	for j in 4:FRONT.gust(breeze,base,1.234*j,j)
	check(breeze.multimesh.instance_count==46,"Broken wind cue")
	stage.free()
	check(not is_instance_valid(wings) and not is_instance_valid(breeze),"First assault left behind")
	print("FRONT 84 stations, 156 camera positions, 1248 body probes and both shield states")

func check_west() -> void:
	var kit:=Capture.new()
	for key:String in ["sally","breakers","battlegear","rampart","bivouac","armyline"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.379)
	var base:=Vector3(.0,.0,-12.)
	for mode:String in ["support","supply","stone","blade","track"]:
		var stage:=Node3D.new()
		stage.set_meta("location_scenery",kit)
		if mode in ["support","supply"]:
			WEST.council(stage,base,mode)
			var camp:=stage.get_node("SuvelaCamp")
			check(FIELD_LIGHT.layout(stage)=="war-tents","Wrong council light")
			var mats:=camp.get_node("WestCot") as MultiMeshInstance3D
			var places:=[Vector3.ZERO,Vector3(-.724,.0,-.312),Vector3(1.393,.0,1.082),WEST.POLE]
			if mode=="supply":
				places=[Vector3(-4.618,.0,-3.41),Vector3(.171,.0,-5.681),Vector3(4.819,.0,-3.127)]
			else:
				var stand:=camp.get_node("WestStand") as MeshInstance3D
				var top:=(stand.transform*stand.mesh.get_aabb()).end.y
				check(absf(top-.815)<.001 and stand.position==base+WEST.POLE,"West bowl contact")
			for pose:Transform3D in mats.get_meta("placements"):
				var box:=(pose*mats.multimesh.mesh.get_aabb()).grow(.47)
				for p:Vector3 in places:
					for i in 23:check(not box.has_point(base+p*i/22.),"Canopy across west route")
			stage.free()
			check(not is_instance_valid(camp),"West council left behind")
			continue
		WEST.approach(stage,mode=="stone",mode=="blade")
		var works:=stage.get_node("WestWorks")
		var clearance:=2.7 if mode=="blade" else 15.
		for layer in works.get_children():
			if layer is MultiMeshInstance3D:
				var mesh:Mesh=layer.multimesh.mesh
				var positions:Array=layer.get_meta("placements")
				check(mesh.surface_get_array_index_len(0)*positions.size()<=54000,"Large sally batch "+str(layer.name))
				if mesh in [kit.meshes.CourtAxle,kit.meshes.SiegeLamp]:
					for pose:Transform3D in positions:
						var box:=pose*mesh.get_aabb()
						check(box.end.x< -clearance or box.position.x>clearance,"Wreck in western lane "+str(box))
		if mode!="stone":
			check(FIELD_LIGHT.layout(stage)=="war-wall","Wrong chariot light")
			stage.free()
			continue
		check(FIELD_LIGHT.layout(stage)=="war-front","Spear ranks in wrong light")
		WEST.flanks(stage,base)
		var colliders:=[]
		for i in 5:
			var post:=WEST.shelter(stage,base,i)
			var obstacle:=stage.get_node(WEST.COVER[i]) as MeshInstance3D
			for item:MeshInstance3D in [post,obstacle]:
				colliders.append([item.transform.affine_inverse(),item.mesh.generate_triangle_mesh()])
		var last:=base+Vector3(.52,.0,14.641)
		for mark:Vector2 in WEST.BANKS:
			var p:=base+Vector3(mark.x,.0,mark.y)
			for i in 61:
				var centre:=last.lerp(p,i/60.)
				var eye:=centre+Vector3(.0,3.421,5.797)
				for pair in colliders:
					var frame:Transform3D=pair[0]
					var mesh:TriangleMesh=pair[1]
					if frame.affine_inverse().origin.distance_to(centre)>7.:continue
					check(mesh.intersect_segment(frame*eye,frame*(centre+Vector3.UP)).is_empty(),
							"West cover hides "+str(centre)+" at "+str(frame.affine_inverse().origin))
					for j in 8:
						var q:=centre+Vector3(.36*sin(j*PI*.25),.042,.36*cos(j*PI*.25))
						check(mesh.intersect_segment(frame*q,frame*(q+Vector3.UP*1.82)).is_empty(),
								"West cover blocks "+str(q)+" at "+str(frame.affine_inverse().origin))
			last=p
		for key:String in ["WestStone","WestOcher","WestChip"]:
			var rock:=WEST.stone(stage,base,key,.681,.671)
			var foot:=(rock.transform*rock.mesh.get_aabb()).position.y
			check(foot<.003 and foot>-.027,"Thrown stone contact")
		stage.free()
		check(not is_instance_valid(works),"West flanks left behind")
	print("WEST five refuges, 305 carry views, 2440 body probes and water stand")

func check_signs() -> void:
	var kit:=Capture.new()
	for key:String in ["witness","bivouac"]:kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.42)
	var base:=Vector3(.0,.0,-12.)
	var stage:=Node3D.new()
	stage.set_meta("location_scenery",kit)
	var signs:=TRACE.study(stage,base)
	var cues:=[["TracePrints","","TracePrints"],["TraceCloth","TraceCloth","TraceThorn"],
			["TraceWheel","TraceWheel","TraceGouge"],["TraceBasket","TraceBasket","TraceStream"]]
	for i in 4:
		var node:Node3D=signs[i]
		for j in 3:
			var aim:Vector3=TRACE.ORIGINS[i][j]
			var look:=aim.lerp(Vector3.UP*(.82 if i==1 else .121),.243)
			var eye:=look+Vector3(-.397,.719 if i==1 else 1.886,1.823)
			var key:String=cues[i][j]
			if key.is_empty():
				var steps:=node.get_node("TracePrints") as MeshInstance3D
				for point:Vector3 in steps.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					check(absf(point.x)>.79,"Boot print inside the empty lane")
				continue
			var part:=node.get_node(key) as MeshInstance3D
			var distance:=INF
			for p:Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				distance=minf(distance,p.distance_to(aim))
			check(distance<.269,"Clue away from focus at "+str(i)+"/"+str(j)+" by "+str(distance))
			for child in node.get_children():
				if child is not MeshInstance3D or str(child.name).ends_with("Shade"):continue
				var obstacle:TriangleMesh=child.mesh.generate_triangle_mesh()
				var hit:=obstacle.intersect_segment(eye,aim)
				check(hit.is_empty() or child==part or hit.position.distance_to(aim)<.221,"Hidden sign at "+str(aim))
	var cut:=signs[2].get_node("TraceGouge") as MeshInstance3D
	var boot:=signs[2].get_node("TraceBoot") as MeshInstance3D
	check(cut.material_override.render_priority>boot.material_override.render_priority,"Axle should cross the boots")
	stage.free()
	check(not is_instance_valid(boot),"Old trail left in the next shot")
	stage=Node3D.new()
	stage.set_meta("location_scenery",kit)
	TRACE.runner(stage,base)
	for key:String in ["TraceDrop","TraceJar","TracePost"]:
		var props:=stage.get_node(key) as MultiMeshInstance3D
		check(props.multimesh.instance_count=={"TraceDrop":11,"TraceJar":3,"TracePost":4}[key],"Runner markers changed")
	stage.free()
	stage=Node3D.new()
	stage.set_meta("location_scenery",kit)
	var start:=Vector2(.0,-15.113)
	var forks:=TRACE.chase(stage,base,start)
	var road:=stage.get_node("TraceRoad") as MeshInstance3D
	var path:PackedVector3Array=road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# The outer track sweeps around a bend. Require both wheel lines
	# to be visible and at least one to reach the interaction circle.
	var boot_choices:=[Vector2(-6.51926,-15.),Vector2(9.31465,-7.51021),Vector2(-3.22713,-.44805),
			Vector2(-5.28784,12.60735),Vector2(-1.8836,15.)]
	for i in TRACE.EXIT.size():
		var q:Vector2=TRACE.EXIT[i]
		var closest:=INF
		var left:=false
		var right:=false
		var normal:=(q-start).normalized().orthogonal()
		for point in path:
			var vec:=road.transform*point-base
			var pos:=Vector2(vec.x,vec.z)
			closest=minf(pos.distance_to(q),closest)
			if pos.distance_to(start.lerp(q,.5))<1.12:
				if normal.dot(pos-start)>.287:right=true
				if normal.dot(pos-start)<-.287:left=true
		check(left and right and closest<1.746,"Rut misses its route at "+str(i))
		check(boot_choices[i].distance_to(forks[i])<.001,"Boot marks moved")
		start=q
	stage.free()
	print("SIGNS 12 cue positions, three runner roads and five track choices")

func check_siege_light() -> void:
	var kit:=Capture.new()
	for key:String in ["rampart","armyline","bivouac","suvela","dawnwater"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.32)
	kit.street_floor=ShaderMaterial.new()
	kit.street_floor.shader=preload("res://mithila/space/promise/avenue.gdshader")
	var maps:=["war-wall","war-camp","war-suvela","war-dawn","war-tents","war-front","war-watch"]
	for asset:String in maps:
		var texture=load("res://mithila/space/art/"+asset+".webp")
		check(texture and texture.get_width()==1024 and texture.get_height()==1024,"Invalid site map "+asset)
		kit.site_maps[asset]=texture
	for key:String in maps+["war-camp","war-wall"]:
		var stage:=Node3D.new()
		stage.set_meta("location_scenery",kit)
		FIELD_LIGHT.light(stage)
		check(not stage.has_meta("army_floor"),"Idle stage claimed field light")
		if key in ["war-camp","war-watch"]:YARD.camp(stage)
		if key in ["war-front","war-watch"]:YARD.first_line(stage)
		elif key!="war-tents":YARD.rampart(stage)
		if key=="war-tents":YARD.camp(stage)
		if key=="war-suvela":SUVELA.grow(stage)
		if key=="war-dawn":DAWN.shore(stage,Vector3(.0,.0,-12.),ShaderMaterial.new())
		FIELD_LIGHT.light(stage)
		var shadows:=stage.find_children("*Shade","GeometryInstance3D",true,false)
		if key=="war-tents":
			var outer:=stage.get_node("SecondWatch")
			var fringe:=outer.get_node("SiegeCampShade") as MultiMeshInstance3D
			var shade:=fringe.material_override as ShaderMaterial
			var limit:=FIELD_LIGHT.GROUND.y-FIELD_LIGHT.GROUND.z*.5
			check(shadows==[fringe] and shade.get_shader_parameter("edge")<=limit,"Reserve shade crosses traced camp")
			for layer:MultiMeshInstance3D in outer.get_children():
				var mesh:=layer.multimesh.mesh
				var poses:Array=layer.get_meta("placements")
				check(mesh.surface_get_array_index_len(0)*poses.size()<=54000,"Reserve batch too large")
				for pose:Transform3D in poses:
					var box:=pose*mesh.get_aabb()
					check(box.end.z< -20. and box.position.z> -54. and absf(box.get_center().x)<24.,"Outer tents left clearing")
		else:
			check(not stage.has_node("SecondWatch") and shadows.is_empty(),"Duplicate contact shadows in "+key)
		check(kit.street_floor.get_shader_parameter("site_light")==kit.site_maps[key],"Wrong battle light "+key)
		var bounds:=Vector3(.0,-10.,72.) if key in ["war-front","war-watch"] else Vector3(.0,-7.,68.)
		check(kit.street_floor.get_shader_parameter("site_bounds")==bounds,"Wrong battle light bounds")
		FIELD_LIGHT.retire(stage)
		check(kit.street_floor.get_shader_parameter("site_bounds")==Vector3.ZERO,"Light left on district floor")
		check(kit.street_floor.get_shader_parameter("site_light")==null,"Old light texture held")
		stage.free()

func check_fracture() -> void:
	var kit:=Capture.new()
	for key:String in ["faultline","tornsal"]:kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.027)
	var stage:=Node3D.new()
	root.add_child(stage)
	stage.set_meta("location_scenery",kit)
	var centre:=Vector3(-4.987,2.561,-16.726)
	var rock:=FAULT.ridge(stage,centre)
	var outside:=.0
	for p:Vector3 in rock.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		outside=maxf(outside,Vector2(p.x,p.z).length())
	check(outside*1.117<1.308 and outside*1.21<1.46,"Debris wider than the rescue clearances")
	var shelf:=kit.meshes.SalPerch.generate_triangle_mesh() as TriangleMesh
	var grip:=rock.mesh.generate_triangle_mesh()
	for i in 13:
		for j in 9:
			var q:=Vector3((i-6)*.046,2.7,.751+(j-4)*.053)
			var hit:=shelf.intersect_segment(q,q-Vector3.UP*.83)
			check(not hit.is_empty() and absf(hit.position.y-1.995)<.002,"Lost footing at "+str(q))
			var from:=Vector3(q.x,.08+.176*j-.566,.521)/.962
			check(grip.intersect_segment(from,from+Vector3.BACK*.7).is_empty(),"Rock obstructs lift")
	for s:float in [-1.,1.]:
		var hand:=Vector3(s*.501,.0,.552)/.962
		var hit:=grip.intersect_segment(hand+Vector3.BACK*.04,hand-Vector3.BACK*.04)
		check(not hit.is_empty() and hand.distance_to(hit.position)<.026,"Rock too far from palm")
	var sal:Mesh=kit.meshes.SalUprooted
	var bounds:=sal.get_aabb()
	check(bounds.position.y< -1.63 and bounds.end.y>6.2,"Missing roots or shoots")
	var branch:=sal.generate_triangle_mesh()
	var near:=branch.intersect_segment(Vector3.BACK,Vector3.FORWARD)
	check(not near.is_empty() and near.position.z>.19 and near.position.z<.31,"Loose grip on the sal")
	var arc:=FAULT.trail(stage)
	for p:Vector3 in arc.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var r:=Vector2(p.x,p.z).length()
		check(r>.67 and r<1.14,"Dust separated from the shock front")
	for key:String in ["FaultChip","FaultFlint","FaultBark","FaultGold"]:
		for fps in [15,30,120]:
			var burst:=FAULT.Burst.new(stage,key,Vector3.ZERO,2.081,22)
			var live:=22
			check(burst.advance(.0) and burst.batch.multimesh.visible_instance_count==22,"Premature impact cleanup")
			for step in range(2*fps):
				if not burst.advance(1./fps):break
				var remaining:=burst.batch.multimesh.visible_instance_count
				check(remaining<=live,"Debris reappeared")
				live=remaining
			check(burst.batch.is_queued_for_deletion(),"Impact did not clear")
	stage.free()
	check(not is_instance_valid(arc) and not is_instance_valid(rock),"Earthquake scenery left behind")

func check_carry(p:Vector3,yaw:float,obstacles:TriangleMesh) -> void:
	var heading:=Vector3(sin(yaw),.0,cos(yaw))
	var crossbar:=Vector3.UP.cross(heading)
	for x:float in [-.429,.0,.429]:
		for y:float in [.794,.944]:
			var handle:=p+crossbar*x+Vector3.UP*y
			check(obstacles.intersect_segment(handle-heading*1.628,handle+heading*1.628).is_empty(),
				"Litter blocked near "+str(p))
	for s:float in [-1.,1.]:
		for x:float in [-.261,.0,.261]:
			var carrier:=p+heading*s*1.381+crossbar*x
			check(obstacles.intersect_segment(carrier+Vector3.UP*.072,carrier+Vector3.UP*1.71).is_empty(),
				"Carrier obstructed near "+str(carrier))

func check_ward_road() -> void:
	var kit:=Capture.new()
	for key:String in ["faultline","ashfield","fieldcare"]:kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.54)
	var field:=Node3D.new()
	field.set_meta("location_scenery",kit)
	ASH.damage(field)
	ASH.surgery(field)
	for layer in field.get_node("AshRoad").get_children():
		if layer.name in ["AshWreck","AshPavise","AshSplinters"]:
			for pose:Transform3D in layer.get_meta("placements"):
				var box:AABB=pose*layer.multimesh.mesh.get_aabb()
				if layer.name=="AshSplinters":
					check(box.end.y<.21 and (box.position.x>7. or box.end.x< -7.),"Debris in charge")
				else:
					check(box.position.z> -32.11 and box.end.z< -30.5 and
						(box.position.x>8.26 or box.end.x< -8.26),"Wagon or shield bank intrudes")
	var tent:=field.get_node("HealersTent") as MeshInstance3D
	check((tent.transform*tent.mesh.get_aabb()).end.z< -18.43,"Tent obstructs physician")
	var poles:=ASH.litter(field,Vector3.ZERO).mesh.generate_triangle_mesh()
	for x:float in [-.378,.378]:
		for z:float in [-1.373,1.373]:
			var p:=Vector3(x,.0,z)
			var tip:=poles.intersect_segment(p+Vector3.UP*.087,p-Vector3.UP*.087)
			check(not tip.is_empty() and absf(tip.position.y-.048)<.009,"Lost litter grip")
	field.free()
	for side:float in [-1.,1.]:
		var stage:=Node3D.new()
		stage.set_meta("location_scenery",kit)
		ASH.crossing(stage)
		for s:float in [-1.,1.]:
			for k in 3:
				FAULT.boulder(stage,Vector3(s*(1.26+.984*k),.069,-15.693+.131*k),.918+.143*k)
		var from:=Vector3(.0,.0,-19.467)
		var heading:=side*PI*.5
		var route:=[Vector3(4.807*side,.0,-19.467),Vector3(5.873*side,.0,-16.071),
			Vector3(4.641*side,.0,-12.491),Vector3(.0,.0,-12.)]
		var markers:=[]
		for i in route.size():markers.append(ASH.lamp(stage,route[i],side,i))
		for i in route.size():
			var obstacles:=terrain_triangles(stage)
			var next:Vector3=route[i]
			var target:=atan2(next.x-from.x,next.z-from.z)
			for k in 39:
				var f:=k/38.
				check_carry(from,lerp_angle(heading,target,f),obstacles)
				for deviation:float in [-.205,.0,.205]:
					check_carry(from.lerp(next,f),target+deviation,obstacles)
			markers[i].free()
			heading=target
			from=next
		stage.free()

func sign_count(mesh:Mesh) -> int:
	# Count the separate raised shapes in the gold-sign material. Both cues
	# are read from the street before any labels are displayed.
	var arrays:=mesh.surface_get_arrays(0)
	var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var c:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var marks:=PackedFloat32Array()
	for i in p.size():
		if floori(c[i].a*255./16.)==13 and p[i].z>1.35:marks.append(p[i].x)
	marks.sort()
	var tally:=0
	var previous:=-INF
	for x in marks:
		if x-previous>.104:tally+=1
		previous=x
	return tally

func check_ward() -> void:
	var kit:=Capture.new()
	for key:String in ["ward","artisans","square"]:
		var path:=SCENERY.DIRECTORY+key+".glb"
		check(path in SCENERY.files_for("oldawnings"),"Missing workshop kit "+key)
		kit.unpack(load(path))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.31)
	var arch:=TriangleMesh.new()
	arch.create_from_faces(kit.meshes.SquareGate.get_faces())
	for edge:float in [-1.8,-.9,.0,.9,1.8]:
		for height:float in [.51,1.117,2.137]:
			var opening:=Vector3(edge,height,2.521)
			check(arch.intersect_segment(opening,opening+Vector3.FORWARD*5.042).is_empty(),"Ward entrance blocked")
	var beam:=Vector3(.0,.0,-13.412)
	var well:=Vector3(.0,.0,-4.831)
	var dye:=Vector3(-7.233,.0,-20.417)
	var copper:=Vector3(7.233,.0,-20.417)
	for mode:String in ["alley","opentothepeople","whatsitasaid"]:
		var stage:=Node3D.new()
		stage.set_meta("location_scenery",kit)
		var limit:=9.4
		var front:=7.37
		if mode=="alley":
			var post:=WARD.alley(stage,well,beam,dye,copper)
			var member:=post.mesh.get_aabb()
			check(absf(member.size.x-7.828)<.01,"Moved lintel ends")
			check(post.position.distance_to(beam+Vector3.UP*.256)<.001,"Moved pickup point")
			check(sign_count(kit.meshes.WardDye)==3,"Lost the three drops")
			check(sign_count(kit.meshes.WardCopper)==8,"Lost the row of studs")
			for obj in stage.get_children():
				if obj is MeshInstance3D and obj.mesh==kit.meshes.WardRubble:
					var debris:AABB=obj.transform*obj.mesh.get_aabb()
					check(debris.end.x< -5.13 or debris.position.x>5.13,"No longer room to pass the beam")
		else:
			var wide:bool=mode=="opentothepeople"
			var files:=SCENERY.files_for(mode)
			check(SCENERY.DIRECTORY+"ward.glb" in files,"Missing street at "+mode)
			check(SCENERY.DIRECTORY+"square.glb" in files,"Missing square at "+mode)
			check(SCENERY.DIRECTORY+"aisle.glb" in files,"Missing offerings at "+mode)
			check(SCENERY.DIRECTORY+"artisans.glb" not in files,"Unneeded workshop load at "+mode)
			WARD.assembly(stage,Vector3.ZERO,wide)
			limit=12.7 if wide else 9.4
			front=27.9 if wide else 15.763
		for layer in stage.get_children():
			if layer is not MultiMeshInstance3D:continue
			var part:Mesh=layer.multimesh.mesh
			if part==kit.meshes.WardHouseShade:continue
			for pose:Transform3D in layer.get_meta("placements"):
				var box:AABB=pose*part.get_aabb()
				# Front and rear gates close the far end behind the route.
				# Reserve the whole procession, including both camera offsets.
				check(box.end.z< -11.7 or box.position.z>front or box.end.x< -limit or box.position.x>limit,
					"Street blocked by "+String(layer.name)+" in "+mode+" "+str(box))
		stage.free()

func check_hoists() -> void:
	var kit:=Capture.new()
	for key:String in ["rampart","hoists"]:
		var path:=SCENERY.DIRECTORY+key+".glb"
		check(path in SCENERY.files_for("valisson"),"Missing asset for Angada's crossing "+key)
		kit.unpack(load(path))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.23)
	var stage:=Node3D.new()
	stage.set_meta("location_scenery",kit)
	var rig:=HOISTS.new()
	rig.build(stage)
	for i in 3:
		var point:Vector3=HOISTS.TOWERS[i]
		var surface:MeshInstance3D=stage.get_node(["SiegeGate","HoistTerrace","HoistLanding"][i])
		var shape:=surface.transform*surface.mesh.get_aabb()
		check(absf(shape.end.y-point.y)<.012,"Incorrect height at platform "+str(i))
		check(shape.end.z>point.z+1.92 and shape.position.z<point.z-1.92,"Platform ends before crossing "+str(i))
	check(rig.baskets.size()==4 and rig.doors.size()==2,"Missing a route over the well")
	for i in 4:
		var at:=rig.roots[i]
		var half:float=HOISTS.WIDTH[i%2]
		var deck:=rig.baskets[i].mesh.get_aabb()
		check(deck.end.x>=half+.17 and deck.position.x<= -half-.17,"Narrowed basket "+str(i))
		# Sample the entire travel of each travelling block, including both
		# high and low points, without loading the campaign or any actors.
		for j in 64:
			var phase:=TAU*j/64.
			var p:=at+Vector3(1.83*sin(phase),.31*cos(phase*2.),0.)
			rig.move_carrier(i,p)
			var cart:=rig.baskets[i].transform*rig.wheels[i].transform
			var sling:=rig.baskets[i].transform*rig.ropes[i].transform
			var pin:=cart.origin-Vector3.UP*HOISTS.SHEAVE
			check(absf(cart.origin.y-at.y-HOISTS.RAIL)<.001,"Hoist left the rail")
			check(absf(cart.origin.x)>3.1 and absf(cart.origin.x)<8.31,"Carriage past the stop")
			check(absf(p.x)+deck.end.x<8.51,"Platform strikes the pier")
			check(pin.distance_to(sling*Vector3.UP)<.001,"Disconnected hoist cable")
	for i in 2:
		var door:=rig.doors[i]
		var before:=door.transform*door.mesh.get_aabb()
		check(minf(absf(before.position.x),absf(before.end.x))<.001,"Door misses centre line")
		door.position.x=(i*2.-1.)*1.914
		var opened:=door.transform*door.mesh.get_aabb()
		check(opened.end.x< -1.91 or opened.position.x>1.91,"Hall entrance blocked")
	var supports:=[]
	var high:=HOISTS.rooftop(stage,false,supports)
	check(supports.size()==3,"Missing breakable rafters")
	for i in supports.size():
		check(supports[i].position==HOISTS.COLUMNS[i],"Rafter moved from impact point")
		var shard:=HOISTS.shard(high,supports[i].position,i)
		check(shard.mesh!=null,"Missing splinter")
	var descent:=HOISTS.rooftop(stage,true,[])
	var steps:MultiMeshInstance3D=descent.get_node("EnvoyStep")
	var poses:Array=steps.get_meta("placements")
	check(poses.size()==3,"Return route missing a landing")
	for j in poses.size():
		var goal:=HOISTS.HIGH.lerp(HOISTS.LOW,(j+1)*.25)
		check(goal.distance_to(poses[j].origin)<.001,"Step no longer under the existing jump")
		for p:Vector3 in steps.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(p.x)<3.93:check(p.y<.021,"A return lane is obstructed")
	stage.free()

func check_chariot() -> void:
	var kit:=Capture.new()
	for key:String in ["rampart","warrun"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.24)
	var curves:=[
		func(x:float)->float:return .769*sin(x*.0873)+.361*sin(x*.1324),
		func(x:float)->float:return 1.511*sin(x*.0873)+.361*sin(x*.1324),
		func(x:float)->float:return .917*sin(x*.073)+.438*sin(x*.129)]
	for mode:String in ["start","inner","night","storm"]:
		var stage:=Node3D.new()
		stage.set_meta("location_scenery",kit)
		var route:=ROAD.new()
		route.build(stage,Vector3(0.,0.,-12.),mode)
		for batch in route.layers:
			var mesh:=batch.mesh as ArrayMesh
			var box:=mesh.get_aabb()
			check(absf(box.end.z-4.)<.001 and absf(box.position.z+4.)<.001,"Wheelway ground length")
			check(mesh.surface_get_array_index_len(0)*batch.instance_count<=54000,"Wheelway ground layer budget")
			check(batch.use_colors and batch.use_custom_data,"Missing road colours or curve weights")
		var curve:Callable=curves[1 if mode=="inner" else 2 if mode=="night" else 0]
		# Cover recycled lengths and a checkpoint resuming mid-curve.
		for sample in 73:
			var metres:=sample*5.917 if sample<72 else 91.361
			route.advance(metres,curve,.0,sample*.82,1,8.)
			var occupied:={}
			for j in route.sections.size():
				var pose:=route.sections[j]
				var at:=route.metres[j]
				check(not occupied.has(at),"Two lengths occupy the same bend")
				occupied[at]=true
				check(absf(metres-at-pose.origin.z)<.001 and pose.origin.z>=-ROAD.FRONT and pose.origin.z<20.,"Runoff outside the roll")
				for offset:float in [-4.,.0,4.]:
					var local:=pose*Vector3(0,0,offset)
					var x:=local.x+route.bends[j]*(1.-offset*offset/16.)
					check(absf(x-curve.call(at-offset))<.001,"Wheelway missed the driver's curve")
				for child in route.wings[j].get_children():
					var prop:=child as MeshInstance3D
					var footprint:=prop.transform*prop.mesh.get_aabb()
					check(footprint.end.x< -10. or footprint.position.x>10.,"Rival's wheelway obstructed")
		route.display(0,{"allowed":[0,1],"preferred":1},Vector3.ZERO,true)
		var lanes:Array=route.rings[0]
		check(lanes[2][1].visible and not lanes[2][2].visible,"Missing barrier")
		check(not lanes[0][3].visible and lanes[1][3].visible,"Wrong opening highlighted")
		check(lanes[1][4].visible==(mode=="night"),"Wrong lamp signal")
		check(route.ferries.size()==(2 if mode=="inner" else 0),"Riverbank outside its course")
		check(route.rain.size()==(15 if mode=="storm" else 0),"Shafts outside their course")
		route.advance(91.361,curve,.0,2.,1,.0)
		check(not route.cloud.visible,"Dust at rest")
		stage.free()
		check(not is_instance_valid(route.cloud) and not is_instance_valid(route.road),"Orphaned chariot set")

func terrain_triangles(assembly:Node3D,with_canopy:=false) -> TriangleMesh:
	var triangles:=PackedVector3Array()
	for part in assembly.get_children():
		if String(part.name).ends_with("Shade"):continue
		if part is MultiMeshInstance3D:
			var surface:PackedVector3Array=part.multimesh.mesh.get_faces()
			var poses:Array=part.get_meta("placements")
			check(surface.size()*poses.size()<=54000,"Overlarge group "+String(part.name))
			for pose:Transform3D in poses:
				triangles.append_array(pose*surface)
		elif part is MeshInstance3D:
			triangles.append_array(part.transform*part.mesh.get_faces())
			if with_canopy and part.has_node("HillForest"):
				var cover:=part.get_node("HillForest") as MeshInstance3D
				triangles.append_array(part.transform*cover.transform*cover.mesh.get_faces())
	var model:=TriangleMesh.new()
	model.create_from_faces(triangles)
	return model

func check_dawn() -> void:
	var kit:=Capture.new()
	kit.unpack(load(SCENERY.DIRECTORY+"dawnwater.glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.147)
	kit.street_floor=ShaderMaterial.new()
	var stage:=Node3D.new()
	stage.set_meta("location_scenery",kit)
	var bank:=DAWN.shore(stage,Vector3.ZERO,ShaderMaterial.new())
	check(bank.get_node("DawnBank").material_override==kit.street_floor,"Disconnected riverbank lighting")
	var water:=kit.meshes.DawnWater.generate_triangle_mesh() as TriangleMesh
	for key:String in ["DawnPads","DawnWhite","DawnRose"]:
		for placement:Transform3D in bank.get_node(key).get_meta("placements"):
			var p:=placement.origin
			var hit:=water.intersect_segment(p+Vector3.UP,p-Vector3.UP)
			check(not hit.is_empty(),"Flower outside channel at "+str(p))
	var coast:=terrain_triangles(bank)
	var stops:=Node3D.new()
	stage.add_child(stops)
	stops.set_meta("location_scenery",kit)
	DAWN.stones(stops,Vector3.ZERO,DAWN.RIVER)
	var fins:=terrain_triangles(stops)
	# The elder approaches the previous stop on the inland side. Test
	# both routes at foot, shoulder and lens height, including the bend.
	for elder in [false,true]:
		var at:=Vector3(-1.47,.0,16.017) if elder else Vector3(.0,.0,15.717)
		for j in DAWN.RIVER.size():
			var target:Vector2=DAWN.RIVER[j]
			var next:=Vector3(target.x,.0,target.y)
			if elder:next+=Vector3(1.517,.0,.163)
			var side:=at.direction_to(next).cross(Vector3.UP)
			for k in 29:
				var p:=at.lerp(next,k/28.)
				for u:float in [-.253,.0,.253]:
					var foot:=p+side*u+Vector3.UP*.13
					check(coast.intersect_segment(foot,foot+Vector3.UP*1.745).is_empty(),"Cliff blocks walk at "+str(p))
					check(fins.intersect_segment(foot,foot+Vector3.UP*1.745).is_empty(),"Fin blocks walk at "+str(p))
				if not elder:
					var lens:=p+Vector3(0.,2.681-.31*j,5.811)
					check(coast.intersect_segment(lens,p+Vector3.UP*1.364).is_empty(),"River camera blocked at "+str(p))
			at=next
	var marks:=Node3D.new()
	stage.add_child(marks)
	marks.set_meta("location_scenery",kit)
	DAWN.ruts(marks,Vector3.ZERO,DAWN.RIDGES)
	var track:=terrain_triangles(marks)
	# The three clues can be reached in any order.
	for a:Vector2 in [Vector2(0.,15.717)]+DAWN.RIDGES:
		for b:Vector2 in DAWN.RIDGES:
			if a==b:continue
			for k in 27:
				var p:=a.lerp(b,k/26.)
				for u:float in [-.233,.0,.233]:
					var offset:=p+a.direction_to(b).orthogonal()*u
					var foot:=Vector3(offset.x,.127,offset.y)
					check(track.intersect_segment(foot,foot+Vector3.UP*1.745).is_empty(),"Rut blocked at "+str(p))
	# Cover protects the visible bank without going past its collision
	# bounds. Each lowered shelf must fit below the player's shins.
	for i in DAWN.SHELVES.size():
		var slab:=DAWN.shelter(stage,DAWN.SHELVES[i],i)
		var size:=slab.mesh.get_aabb()
		check(size.position.x>=-1.452 and size.end.x<=1.452,"Over-wide cover")
		check(size.position.z>=-.762 and size.end.z<=.65,"Cover projects into the hiding area")
		check(absf(size.end.y-1.296)<.003,"Incorrect shelter height")
		var stone:=slab.mesh.generate_triangle_mesh()
		for x:float in [-.931,-.536,.0,.536,.931]:
			var hit:=stone.intersect_segment(Vector3(x,.532,-.84),Vector3(x,.532,.841))
			check(not hit.is_empty(),"Gap in shelter "+str(i)+" at "+str(x))
		slab.scale.y=.177
		var low:AABB=slab.transform*size
		check(low.end.y<.231,"Fallen shelter still blocks a shot")
	stage.free()
	check(not is_instance_valid(bank) and not is_instance_valid(marks),"Sunrise bank left behind")

func check_suvela() -> void:
	var kit:=Capture.new()
	for key:String in ["suvela","bivouac"]:kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.48)
	var stage:=Node3D.new()
	stage.set_meta("location_scenery",kit)
	var hill:=SUVELA.grow(stage)
	var rocks:=terrain_triangles(hill)
	var council:=Vector3(.0,.0,-12.)
	var gate:=Vector3(.0,9.,-33.846)
	# Two ascent paths and the leap to the city and back. Check both
	# the feet and the lens, including the turn above the final fig.
	var paths:=[SUVELA.CLIFF,SUVELA.STEPS,[gate],[SUVELA.PEAK]]
	for j in paths.size():
		var at:Vector3=[council,council,SUVELA.PEAK,gate][j]
		var span:float=[1.143,.964,1.936,1.764][j]
		for goal:Vector3 in paths[j]:
			if goal!=gate:
				var hit:=rocks.intersect_segment(goal+Vector3.UP*1.8,goal-Vector3.UP*.031)
				check(not hit.is_empty() and goal.distance_to(hit.position)<.002,"Suvela landing "+str(goal))
			for k in 29:
				var t:=k/28.
				var p:=at.lerp(goal,t)+Vector3.UP*(15.921*.5*span*span*t*(1.-t))
				var lens:=p.lerp(goal,.413)+Vector3(.0,2.254,6.114)
				if j>=2:lens=p.lerp(goal,.184)+Vector3(6.073,3.529,-4.898 if j==3 else 4.898)
				for off:Vector3 in [Vector3.ZERO,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
					var foot:=p+off*.211+Vector3.UP*.02
					check(rocks.intersect_segment(foot,foot+Vector3.UP*1.84).is_empty(),"Suvela blocked near "+str(p))
				for y:float in [.785,1.36,1.64]:
					check(rocks.intersect_segment(lens,p+Vector3.UP*y).is_empty(),"Suvela lens blocked near "+str(p))
			at=goal
	stage.free()
	check(not is_instance_valid(hill),"Suvela left behind when the king returns")

func check_offering_bank() -> void:
	var kit:=Capture.new()
	kit.unpack(load(SCENERY.DIRECTORY+"lasttide.glb"))
	kit.material.shader=SCENERY.FINISH
	for dusk:float in [.37,.16]:
		var sea:=TIDE.SEA.new()
		var shore:=TIDE.new()
		var stage:=Node3D.new()
		root.add_child(stage)
		stage.set_meta("location_scenery",kit)
		kit.material.set_shader_parameter("sunset",dusk)
		shore.build(stage,sea,dusk)
		check(sea.root.global_position==TIDE.SEA.HIGH and sea.water.shader==TIDE.SURF,"Missing ceremonial shoreline")
		var ground:=terrain_triangles(shore.scene)
		for i in 29:
			for j in 33:
				var at:=Vector3((i-14)*.5,0.,lerpf(1.347,8.486,j/32.))
				var p:=shore.stand(TIDE.SEA.HIGH+at)-TIDE.SEA.HIGH
				check(p.y>.084 and p.y<1.137,"Dry footing missing at "+str(at))
				var probe:=ground.intersect_segment(p+Vector3.UP*1.96,p+Vector3.UP*.072)
				check(probe.is_empty(),"Rock or palm on the offering path "+str(at))
		var bearing:=Vector3(3.142,1.886,2.306) if dusk>.3 else Vector3(-3.274,2.231,3.447)
		for i in 21:
			var at:=Vector3(-.811 if dusk>.3 else .0,.0,lerpf(1.728,6.113,i*.05))
			var p:=shore.stand(TIDE.SEA.HIGH+at)-TIDE.SEA.HIGH
			for h:float in [.71,1.426]:
				var hit:=ground.intersect_segment(p+bearing,p+Vector3.UP*h)
				check(hit.is_empty(),"Offering obscured near "+str(at))
		# The vessel is lowered by 1.11 m at the most extended part of
		# the gesture. Include the full acceptance radius of the walk.
		for i in 17:
			var z:=lerpf(1.347,2.157,i/16.)
			var p:=shore.stand(TIDE.SEA.HIGH+Vector3(0,0,z))-TIDE.SEA.HIGH
			check(p.y+.945-1.11-.161<.0,"Water is out of reach at "+str(z))
		stage.free()
		check(not is_instance_valid(shore.scene) and not is_instance_valid(sea.root),"Shore left behind")

func check_clouds() -> void:
	var files=preload("res://mithila/space/assets.gd")
	for scene:String in files.CAST:
		check(files.needs(scene).count(files.CLOUD_DEPTH)==1,"Film cloud request "+scene)
	for area:String in files.QUARTERS:
		check(files.walk_assets(area).count(files.CLOUD_DEPTH)==1,"District cloud request "+area)
	check(files.woodland_assets("tataka").count(files.CLOUD_DEPTH)==1,"Missing forest clouds")
	var layer:Texture2D=load(files.CLOUD_DEPTH)
	check(layer.get_width()==2048 and layer.get_height()==320,"Wrong cloud volume dimensions")
	for shader:Shader in [preload("res://mithila/space/horizon.gdshader"),
			preload("res://mithila/space/kosala/hills.gdshader"),
			preload("res://mithila/space/borrowed/ocean_sky.gdshader"),
			preload("res://mithila/space/borrowed/lanka_panorama.gdshader"),
			preload("res://mithila/space/river.gdshader"),
			preload("res://mithila/space/promise/cistern.gdshader"),
			preload("res://mithila/space/kosala/river.gdshader")]:
		var atlas:=false
		var samples_used:=0
		for entry:Dictionary in shader.get_shader_uniform_list():
			if entry.name=="cloud_depth":atlas=true
			if entry.type==TYPE_OBJECT:samples_used+=1
		check(atlas,"Unbound low clouds "+shader.resource_path)
		check(samples_used>1 and samples_used<=8,"Sky sampler count "+shader.resource_path)
	print("CLOUDS film, woodland, city, four outdoor skies and three reflection materials")

func check_skerries() -> void:
	var kit:=Capture.new()
	kit.unpack(load(SCENERY.DIRECTORY+"skerries.glb"))
	kit.material.shader=SCENERY.FINISH
	var bank:=Node3D.new()
	bank.set_meta("location_scenery",kit)
	bank.set_meta("cloud_depth",load(preload("res://mithila/space/assets.gd").CLOUD_DEPTH))
	root.add_child(bank)
	var sea:=TIDE.SEA.new()
	var stage:=sea.build(bank,.347)
	check(sea.sky.get_shader_parameter("cloud_depth")==bank.get_meta("cloud_depth"),"Sea dropped its cloud map")
	sea.move(9.341,17.6,Vector3.ZERO,.0)
	check(sea.islands.get_shader_parameter("branches")==load(preload("res://mithila/space/assets.gd").SPRAYS),
		"Sea scrub dropped its foliage")
	var shoal:=TIDE.SEA.ISLES.shallows()
	check(shoal==sea.water.get_shader_parameter("reef_mask"),"Inconsistent reef coverage")
	var tide:=shoal.get_image()
	for id:String in TIDE.SEA.ISLES.OUTER:
		for row:Array in TIDE.SEA.ISLES.OUTER[id]:
			var p:=Vector2(row[0],row[1])
			var yaw:float=atan2(-p.x,-p.y)+row[4]
			for ledge:Vector4 in TIDE.SEA.ISLES.SHELVES[id]:
				var edge:=p+Vector2(ledge.x,ledge.y).rotated(-yaw)*float(row[2])
				var pixel:=Vector2i((edge/156.+Vector2.ONE*.5)*192.)
				check(tide.get_pixelv(pixel).r>.898,"Missing shoal at %s"%edge)
	for j in 192:
		check(tide.get_pixel(96,j).r==.0 and tide.get_pixel(96,j).g==.0,"Reef intrudes on flight path")
	var count:=0
	var clearance:=INF
	var reach:=.0
	for part in stage.get_children():
		if part is not MultiMeshInstance3D:continue
		var poses:Array=part.get_meta("placements")
		var mesh:Mesh=part.multimesh.mesh
		var points:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(mesh.surface_get_array_index_len(0)*poses.size()<=54000,"Reef batch over budget")
		for pose:Transform3D in poses:
			count+=1
			for point:Vector3 in points:
				var p:=pose*point
				clearance=minf(clearance,absf(p.x))
				reach=maxf(reach,p.length())
	check(count==13 and clearance>39.1 and reach<82.,"Reef touches wall or sky")
	var arch:=kit.meshes.ReefEye.generate_triangle_mesh() as TriangleMesh
	for x:float in [-1.,.0,1.]:
		for y:float in [.39,1.1,1.72]:
			var test:=Vector3(x,y,.0)
			check(arch.intersect_segment(test+Vector3.BACK*6.,test+Vector3.FORWARD*6.).is_empty(),"Blocked rock arch")
		var ceiling:=arch.intersect_segment(Vector3(x,1.72,.0),Vector3(x,8.,.0))
		check(not ceiling.is_empty(),"Open roof in arch")
	check(sea.islands and sea.water.get_shader_parameter("reef_mask")!=null,"Missing ocean foreground")
	check(sea.water.get_shader_parameter("ocean_view")==true and
		sea.sky.get_shader_parameter("ocean_view")==true,"Sky and water edges disagree")
	kit.unpack(load(SCENERY.DIRECTORY+"vapour.glb"))
	for style in TIDE.SEA.Bank.values():
		var model:=sea.cloud(kit,stage,Vector3.ZERO,Vector3.ONE,.123,style)
		var ink:=model.material_override as ShaderMaterial
		check(ink.get_shader_parameter("bank_type")==style,"Swapped smoke and cloud types")
		check(ink.get_shader_parameter("billows")==bank.get_meta("cloud_depth"),"Missing vapour layers")
		check(ink.get_shader_parameter("turbulence")==sea.water.get_shader_parameter("foam_map"),
			"Cloud turbulence differs from the sea")
	var cloud:Mesh=kit.meshes.CloudBank
	var limits:=cloud.get_aabb()
	check(limits.position.distance_to(Vector3(-1.,-.99,-.931))<.004 and
		limits.end.distance_to(Vector3(1.,1.07,.931))<.004,"Flight cloud limits")
	# Keep the lower lip just under the rock crests and above the guided
	# line across the seven overlapping sections of the storm front.
	for j in range(-3,4):
		var h:=4.68+.76*sin(2.73*j)
		var bottom:=h-.137+h*limits.position.y
		check(bottom>-.114 and bottom<-.068,"Cloud lip moved outside flight clearance")
	print("REEF ",count," islands, nearest X ",snappedf(clearance,.01)," m, radius ",snappedf(reach,.01)," m")
	bank.free()
	check(not is_instance_valid(stage),"Stale reef")

func check_strait() -> void:
	var kit:=Capture.new()
	for id in ["crossing","strait","lookout","skerries"]:
		kit.unpack(load(SCENERY.DIRECTORY+id+".glb"))
	kit.material.shader=SCENERY.FINISH
	var bank:=Node3D.new()
	bank.set_meta("location_scenery",kit)
	root.add_child(bank)
	var sea:=TIDE.SEA.new()
	var stage:=sea.build(bank,.138)
	var cover:=0
	for key in ["WindSpur","WindPalm","WindwardCrag"]:
		var peak:Mesh=kit.meshes[key]
		var points:PackedVector3Array=peak.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p:Vector3 in points:
			var room:=10.*sqrt(maxf(.0,1.-absf(p.x)/9.16))
			check(p.y<=room+.034,"Climb envelope "+key)
			check(12.6-absf(p.x)*.851>4.74,"Channel flank "+key)
			cover+=1
	STRAIT.sentries(kit,sea)
	var sites:=[]
	var meshes:={}
	for rock in stage.get_children():
		if not (rock is MeshInstance3D and rock.mesh==kit.meshes.LookoutRock):continue
		for part in [rock]+rock.get_children():
			var shape:Mesh=part.mesh
			if not meshes.has(shape):meshes[shape]=shape.generate_triangle_mesh()
			var to_local:Transform3D=part.global_transform.affine_inverse()*stage.global_transform
			sites.append([meshes[shape],to_local])
			if part!=rock:check(part.material_override==sea.islands,"Watch planting lacks a material")
	check(sites.size()==17,"Missing scout's ledges")
	# Test both scouts against the two shores and both heights of return.
	# Include the partial obstruction at the soles when crossing a low rock.
	var shots:=0
	for station in 2:
		var eye:Vector3=STRAIT.SEA_EYE if station==0 else STRAIT.SKY_EYE
		for side:float in [-1.,1.]:
			for high:float in [6.982,18.358]:
				for j in 181:
					var phase:=j*.117
					var x:=side*(11.613 if station==0 else 9.75)+3.*sin(phase*.853)
					var target:=Vector3(x,high+1.234*sin(phase*1.13),36.339 if station==0 else 25.145)
					for offset:float in [-.21,.0,.56]:
						for site in sites:
							var passage:TriangleMesh=site[0]
							var pose:Transform3D=site[1]
							var hit:=passage.intersect_segment(pose*eye,pose*(target+Vector3.UP*offset))
							check(hit.is_empty(),"Scout line intercepted %s to %s"%[eye,target])
						shots+=1
	var harbour:Image=sea.water.get_shader_parameter("reef_mask").get_image()
	var ocean:=TIDE.SEA.ISLES.shallows().get_image()
	check(harbour.get_pixel(96,97).r>.97 and ocean.get_pixel(96,97).r==.0,"Leaked lookout into open water")
	bank.free()
	print("STRAIT ",cover," summit vertices, ",shots," scout bearings")

func check_trikuta() -> void:
	var kit:=Capture.new()
	for key:String in ["skerries","rampart","strand","beacons"]:
		var path:=SCENERY.DIRECTORY+key+".glb"
		for place:String in SCENERY.KITS.strand:
			check(path in SCENERY.files_for(place),"Missing island "+key+" at "+place)
		kit.unpack(load(path))
	kit.material.shader=SCENERY.FINISH
	var bank:=Node3D.new()
	bank.set_meta("location_scenery",kit)
	root.add_child(bank)
	var sea:=TIDE.SEA.new()
	var stage:=sea.build(bank,.873)
	sea.ridges(kit)
	var shell:Node3D=sea.peak
	var shapes:={}
	var reach:=.0
	var floor_gap:=INF
	var headroom:=INF
	for part in shell.get_children():
		if not part is MeshInstance3D:continue
		var model:Mesh=part.mesh
		var pose:Transform3D=part.transform
		shapes[part.name]=model.generate_triangle_mesh()
		var vertices:PackedVector3Array=model.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for point in vertices:
			var p:=pose*point
			reach=maxf(reach,(p+Vector3.BACK*19.).length())
			if p.z>=30.61 and p.z<=40.76 and p.y>=.91:
				if p.y<5.12:floor_gap=minf(floor_gap,absf(p.x))
				if absf(p.x)<3.:headroom=minf(headroom,p.y)
	check(reach<81.8,"Harbour intersects the flight sky "+str(reach))
	check(floor_gap>3. and headroom>5.13,"Harbour blocks the step to Lanka")
	# The captured scout angles extend beyond the abstract bearing to
	# reach the actual flame. The balcony for the garden remains clear.
	var shots:=0
	for row in [[TIDE.SEA.TRIKUTA.SCOUT,TIDE.SEA.TRIKUTA.SIGNS,["HarbourWatch","HarbourWatch","LeaningBranches"]],
			[TIDE.SEA.TRIKUTA.LOOKOUT,TIDE.SEA.TRIKUTA.PEAKS,["","ThreeSpikes","TerraceGarden"]]]:
		for j in 3:
			var id:String=row[2][j]
			if id.is_empty():continue
			var eye:Vector3=row[0]
			var end:=eye.lerp(row[1][j],1.68)
			var body:TriangleMesh=shapes[id]
			var hit:=body.intersect_segment(eye,end)
			check(not hit.is_empty(),"Unoccupied landmark "+id)
			if hit.is_empty():continue
			var focus:Vector3=hit.position
			for item in shell.get_child(0).get_children():
				var poses:Array=[item.transform]
				var model:Mesh
				if item is MultiMeshInstance3D:
					poses=item.get_meta("placements")
					model=item.multimesh.mesh
				else:model=item.mesh
				var obstacle:=model.generate_triangle_mesh()
				for pose:Transform3D in poses:
					var local:Transform3D=(shell.get_child(0).transform*pose).affine_inverse()
					var nearest:=obstacle.intersect_segment(local*eye,local*focus)
					check(nearest.is_empty(),"Occluded "+id+" by "+str(item.name))
			shots+=1
	for anchor:Vector3 in [Vector3(.0,.0,19.),Vector3(.0,.0,-13.32),Vector3(.0,.0,17.68)]:
		shell.position=anchor
		shell.rotation.y=.0 if anchor.z==19. else PI
		sea.move(4.326,3.217,Vector3.ZERO,.0)
		var surf:Vector3=sea.water.get_shader_parameter("harbour")
		check(surf.distance_to(Vector3(anchor.z,shell.basis.z.z,anchor.y))<.001,"Harbour wash left behind")
	check_medicine_landing(stage,sea,kit)
	bank.free()
	check(not is_instance_valid(stage) and not is_instance_valid(shell),"Stale walls at sea")
	print("TRIKUTA ",shots," landmarks, nearest side ",snappedf(floor_gap,.01)," m, dome radius ",snappedf(reach,.01)," m")

func check_medicine_landing(stage:Node3D,sea,kit:Capture) -> void:
	var island:Node3D=sea.peak
	kit.unpack(load(SCENERY.DIRECTORY+"landrise.glb"))
	TIDE.SEA.TRIKUTA.landing(sea,kit)
	var surfaces:=[]
	for id in ["LandingKnoll","HerbPlinth","LandingPalm","LandingFire"]:
		var part:MeshInstance3D=island.get_node(id)
		surfaces.append([part.transform.affine_inverse(),part.mesh.generate_triangle_mesh()])
	var touch:Vector3=TIDE.SEA.TRIKUTA.TOUCHDOWN
	island.rotation.y=PI
	TIDE.SEA.TRIKUTA.arrival(sea,1.)
	var ground:=island.transform.affine_inverse()*touch
	var stone:TriangleMesh=surfaces[1][1]
	for x:float in [-.28,-.13,.0,.13,.28]:
		var hit:=stone.intersect_segment(Vector3(x,touch.y+.217,.0),Vector3(x,touch.y-.116,.0))
		check(not hit.is_empty() and absf(hit.position.y-touch.y)<.007,"Unseated final landing")
	check(absf(ground.z-float(sea.water.get_shader_parameter("landing_z")))<.001,"Floating shoreline")
	var centre:Vector3=surfaces[1][0]*ground
	check(centre.distance_to(Vector3.UP*touch.y)<.001,"Paving misses the actor's mark")
	var count:=0
	for edge:float in [-3.36,.0,3.36]:
		for i in 47:
			var actor:=Vector3(edge,2.63,.0).lerp(touch,i/46.)
			var eye:=actor+Vector3(5.137,2.141,4.177)
			for site in surfaces:
				var pose:Transform3D=site[0]*island.transform.affine_inverse()
				for h:float in [.081,1.,2.039]:
					var shape:TriangleMesh=site[1]
					check(shape.intersect_segment(pose*eye,pose*(actor+Vector3.UP*h)).is_empty(),"Obstructed descent")
					count+=1
	# The moving background may never cover a steering mark on the
	# final, lowest leg. At entry the strokes are 28 metres ahead.
	for legs in [5,6]:
		for j in 29:
			TIDE.SEA.TRIKUTA.arrival(sea,(legs-1+j/28.)/legs)
			for side:float in [-1.,1.]:
				var eye:=Vector3(-1.413,3.923,8.72)
				var end:=Vector3(side*3.5789,1.8704,j-32.13)
				for site in surfaces:
					var pose:Transform3D=site[0]*island.transform.affine_inverse()
					var shape:TriangleMesh=site[1]
					check(shape.intersect_segment(pose*eye,pose*end).is_empty(),"Hidden steering stroke")
					count+=1
	check(stage==island.get_parent(),"Detached medicine landing")
	print("LANDRISE ",count," visibility probes, five foot contacts")

func check_setu() -> void:
	var kit:=Capture.new()
	for key in ["setu","trestles","gatefoot","beaches","strand"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.171)
	# Use imported triangles, since an import-time simplification could
	# hide a clipped corner or a missing plank in the source measurements.
	var count:=0
	for id in ["SetuStone0","SetuStone1","SetuStone2","SetuLog","SetuReed","SetuLow"]:
		var mesh:Mesh=kit.meshes[id]
		var bounds:=mesh.get_aabb()
		check(bounds.size.x<=WORKS.LANE and bounds.size.z<=WORKS.SPAN,"Tile crosses seam "+id)
		check(bounds.end.y<.054,"Tile above contact shadow "+id)
		var geometry:=mesh.generate_triangle_mesh()
		for i in range(-7,8):
			for j in range(-9,10):
				var foot:=Vector3(i*.114,.06,j*.122)
				var hit:=geometry.intersect_segment(foot,foot-Vector3.UP*.236)
				check(not hit.is_empty(),"Missing support on "+id+" at "+str(foot))
				count+=1
	for day in range(1,6):
		var stage:=Node3D.new()
		root.add_child(stage)
		var sea:=TIDE.SEA.new()
		var frame:=sea.build(stage,.171,false,WORKS.WATER)
		var site:=WORKS.new()
		site.setup(kit,frame,sea.water)
		var plan:Array=BRIDGE.SHAPES[day-1]
		var states:={}
		var last:=plan.size()-1
		for j in plan.size():
			for i in 5:
				if plan[j][i]!=".":states[Vector2i(i,j)]=plan[j][i]
		site.fixed_floor(states,last)
		var seen:={}
		for layer in frame.get_children():
			if layer is not MultiMeshInstance3D:continue
			for pose:Transform3D in layer.get_meta("placements"):
				var k:=Vector2i(roundi(pose.origin.x/WORKS.LANE)+2,roundi(last*.5-pose.origin.z/WORKS.SPAN))
				check(k in states and k not in seen,"Wrong cell "+str(k))
				seen[k]=true
				check(is_equal_approx(pose.origin.y,WORKS.SHOAL if states[k]=="L" else WORKS.HEIGHT),"Unlevel span")
				var id:=WORKS.form(states[k],k.x+k.y*2)
				check(kit.meshes[id]==layer.multimesh.mesh,"Bed mismatch "+id)
		check(seen.size()==states.size(),"Missing panel")
		site.offshore(day)
		var gate_z:=(8.84 if day==5 else -13.07)-TIDE.SEA.RAMPART_Z
		if day>=4:site.landing(gate_z)
		if day>1:site.approach(WORKS.point(Vector2i(2,0),last,false),1.)
		if day<5:site.approach(WORKS.point(Vector2i(2,last),last,false),-1.,-gate_z-WORKS.LANDING_LENGTH if day==4 else 71.23)
		var wet:=0
		for j in plan.size():
			for i in 5:
				var k:=Vector2i(i,j)
				var point:=WORKS.point(k,last,false)
				var uv:=Vector2(point.x,point.z)/WORKS.MAP_STEP+Vector2(WORKS.MAP_SIZE)*.5
				if site.mask.get_pixelv(Vector2i(uv)).r>.05:wet+=1
		check(wet==states.size(),"Shadow over dry gap")
		site.wash(-.861,.0)
		site.stamp(Vector2i(2,0),last,".")
		site.wash(.771,2.61)
		check(site.foundation.get_size()==Vector2(WORKS.MAP_SIZE),"Stale tide texture")
		for layer in frame.get_children():
			if layer is MultiMeshInstance3D:
				var mesh:Mesh=layer.multimesh.mesh
				var poses:Array=layer.get_meta("placements")
				check(mesh.surface_get_array_index_len(0)*poses.size()<=54000,"Oversized bridge batch")
				for pose:Transform3D in poses:
					var box:AABB=pose*mesh.get_aabb()
					check(maxf(absf(box.position.z),absf(box.end.z))<74.,"Pier beyond sea")
					if mesh in [kit.meshes.SetuMarker,kit.meshes.SetuYard]:
						check(box.position.x>7.5 or box.end.x< -9.71,"Construction inside hoist camera")
						if day==3 and box.position.x>.0:check(box.end.z< -11. or box.position.z>16.,"Blocked rescue")
		for raft in site.floats:
			var bounds:AABB=raft.transform*raft.mesh.get_aabb()
			check(bounds.position.x>7.5 or bounds.end.x< -9.71,"Raft inside hoist camera")
			if day==3 and bounds.position.x>.0:check(bounds.end.z< -11. or bounds.position.z>16.,"Raft at rescue")
			check(absf(raft.position.y-.771)<.36,"Floating raft left the swell")
		if day==5:
			var end:=WORKS.point(Vector2i(2,last),last,false)
			check(absf(gate_z+WORKS.LANDING_LENGTH-end.z+WORKS.SPAN*.5)<.021,"Gap before steps")
			var landing:=kit.meshes.SetuStair.generate_triangle_mesh() as TriangleMesh
			var reef:=kit.meshes.RampartReef.generate_triangle_mesh() as TriangleMesh
			var shore:=kit.meshes.Shore.generate_triangle_mesh() as TriangleMesh
			for i in range(-5,6):
				var previous:=WORKS.HEIGHT
				for j in 119:
					var x:=i*.399
					var z:=11.018-.081*j
					var hit:=landing.intersect_segment(Vector3(x,5.,z),Vector3(x,.0,z))
					check(not hit.is_empty(),"Missing stair")
					if hit.is_empty():continue
					var level:float=hit.position.y
					check(level>previous-.036 and level<previous+.222,"Unreachable stair")
					previous=level
					for pair in [[reef,TIDE.SEA.RAMPART_Z-z],[shore,end.z-gate_z-z]]:
						var ground:TriangleMesh=pair[0]
						check(ground.intersect_segment(Vector3(-x,level+.021,pair[1]),
							Vector3(-x,level+1.91,pair[1])).is_empty(),"Rock above step "+str(hit.position))
					count+=1
				check(absf(previous-WORKS.GATE_RISE)<.035,"Stairs do not meet gate")
		stage.free()
		check(not is_instance_valid(site.parent),"Stale ocean stage")
	print("SETU five days, ",count," support probes")

# The same scene can be reached by different chapters and from a direct
# replay. Resolve the actual script override before checking its local kit.
func check_ganga(air:TriangleMesh) -> int:
	# Steering is independent of the route guides. Include both clamps
	# and the lowest point on the glide, even when no boat is nearby.
	var rays:=0
	for x in range(-34,35):
		for z in range(-58,49):
			var p:=Vector3(.5*x,2.491,.5*z)
			check(air.intersect_segment(p,p+Vector3.UP*8.142).is_empty(),"Ganga route obstruction "+str(p))
			check(air.intersect_segment(p+Vector3(.0,7.354,9.627),p+Vector3.UP*.786).is_empty(),"Ganga camera obstruction "+str(p))
			rays+=2
	for target:Vector3 in FLIGHT.SHORE:
		for j in 19:
			var p:=target+Vector3(sin(TAU*j/19.),.0,cos(TAU*j/19.))*2.23
			var hit:=air.intersect_segment(p,Vector3(p.x,-.382,p.z))
			check(not hit.is_empty() and absf(hit.position.y)<.002,"Fishing boat meets bank "+str(p))
			rays+=1
	return rays

func check_smoke(air:TriangleMesh) -> int:
	var rays:=0
	var lens:=Vector3(.0,25.166,36.16)
	for target:Vector3 in FLIGHT.SMOKE:
		var altar:=air.intersect_segment(target,Vector3(target.x,.0,target.z))
		check(not altar.is_empty() and altar.position.y>1.84,"Smoke source missing at "+str(target))
		check(air.intersect_segment(lens,target).is_empty(),"Smoke marker hidden at "+str(target))
		rays+=2
		for j in 23:
			var f:=j/22.
			var p:=Vector3(target.x+f*f*2.417,2.369+f*(10.12 if target==FLIGHT.SMOKE.back() else 3.68),target.z)
			var hit:=air.intersect_segment(lens,p)
			check(hit.is_empty() or hit.position.distance_to(p)<1.083,"Raised bank hides cooking smoke "+str(p))
			rays+=1
	for k in 91:
		var t:=k/90.
		var finish:Vector3=FLIGHT.SMOKE.back()
		var p:=Vector3(.0,8.1,24.).lerp(finish,smoothstep(.0,1.,t))+Vector3.UP*sin(PI*t)*2.743
		var camera:=p+Vector3(3.391,1.958,4.781)
		check(air.intersect_segment(camera,p).is_empty(),"Village above camera at "+str(p))
		check(air.intersect_segment(camera,p.lerp(finish,.213)).is_empty(),"Descent masked at "+str(p))
		check(air.intersect_segment(p+Vector3.LEFT*1.391,p+Vector3.RIGHT*1.391).is_empty(),"Trees above the flight at "+str(p))
		rays+=3
	return rays

func road_lens(paths,at:Vector3) -> Vector3:
	var offset:=Vector3(.38,3.108,4.768)
	var tail:=at
	for j in range(1,11):
		var probe:=at+offset*j*.1
		if not paths.clear_floor(Vector2(probe.x,probe.z)):break
		tail=probe
	return tail+Vector3.UP*(1.-minf(1.,tail.distance_to(at)/offset.length()))*6.87

func check_path(paths,models:TriangleMesh,start:Vector3,stop:Vector3) -> int:
	var origin:=Vector2(start.x,start.z)
	var goal:=Vector2(stop.x,stop.z)
	check(paths.clear_floor(origin) and paths.clear_floor(goal),"Stop blocked "+str(stop))
	var way:PackedVector2Array=paths.route(origin,goal)
	check(not way.is_empty(),"No path to "+str(stop))
	way.append(goal)
	var count:=0
	for point:Vector2 in way:
		var n:=maxi(1,ceili(point.distance_to(origin)*8.))
		for j in range(1,n+1):
			var spot:=origin.lerp(point,j/float(n))
			check(paths.clear_floor(spot),"Path clips a solid "+str(spot))
			var p:=Vector3(spot.x,.0,spot.y)
			var eye:=road_lens(paths,p)
			for dir:Vector3 in [Vector3.ZERO,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
				var q:=p+dir*.268
				check(models.intersect_segment(q+Vector3.UP*.107,q+Vector3.UP*1.823).is_empty(),"Prop across party "+str(q))
			check(models.intersect_segment(eye,p+Vector3.UP*1.158).is_empty(),"Road camera blocked at "+str(p))
			count+=1
		origin=point
	return count

func check_outskirts() -> void:
	var trees:=0
	for region:String in ["peaks","coast"]:
		for quality in 3:
			var hills:=HILLS.surface(quality,region)
			var ground:=hills.generate_triangle_mesh()
			var layers:=Roots.new()
			layers.ground=hills.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			layers.stride=hills.get_meta("ring_width")
			layers.random.seed=3721+absi(region.hash())
			layers.detail=mini(quality,1)
			if region=="peaks":SKYLINE.woodland(layers,region)
			else:SKYLINE.headlands(layers,false)
			layers.bake()
			check(layers.trunks.size()==150 if region=="peaks" else layers.trunks.size()>=18,"Missing trees "+region)
			for pair:Array in layers.trunks:
				var planted:=ground.intersect_segment(pair[0],pair[1])
				check(not planted.is_empty(),"Floating tree "+region+" "+str(pair[0]))
				if region=="coast":check(absf(pair[0].x)>101.,"Trunk on coastal route")
				trees+=1
			var views:=SKYLINE.panels_for(region,quality,hills)
			check(views.size()==layers.panels.size(),"Missing landscape "+region)
			for i in views.size():
				var surface:Array=views[i].surface_get_arrays(0)
				var cached:Array=layers.panels[i].surface_get_arrays(0)
				check(surface[Mesh.ARRAY_VERTEX]==cached[Mesh.ARRAY_VERTEX],"Stale "+region+" placement")
	print("OUTSKIRTS ",trees," trees checked against hills at all three qualities")

func check_copies(cam:Camera3D) -> void:
	# A transition can hold the previous district through a camera fade.
	# Emptying a cache slot must neither detach that hillside nor alter
	# the rebuilt scene when the player returns to the same river.
	var stage:=Node3D.new()
	root.add_child(stage)
	var active:=HILLS.install(stage,cam,2,"vatsa",.215)
	var hill:=active.mesh
	var crowns:MeshInstance3D=active.get_node("DistantScenery")
	var leaves:=crowns.mesh
	check(crowns.material_override.get_shader_parameter("branches")!=null,"Missing atlas")
	var shade:Texture2D=active.material_override.get_shader_parameter("bluffshade")
	check(shade!=null and shade==leaves.get_meta("bluffshade"),"Missing skyline shadows")
	for name_id:String in ["ridge","sarayu","tamasa","ganga","yamuna"]:
		var land:=HILLS.surface(2,name_id)
		SKYLINE.panels_for(name_id,2,land)
		check(HILLS.terrain.size()<=4 and SKYLINE.meshes.size()<=4,"Unbounded scenery cache")
	check(active.mesh==hill and crowns.mesh==leaves,"Broken handoff")
	check(shade==active.material_override.get_shader_parameter("bluffshade"),"Dropped active skyline shadows")
	HILLS.detail_for(active,2,"vatsa")
	check(active.mesh!=hill and crowns.mesh!=leaves,"Unreleased cache entry")
	check(crowns.mesh.get_meta("bluffshade")==active.material_override.get_shader_parameter("bluffshade"),"Stale skyline shadows")
	for pair:Array in [[active.mesh,hill],[crowns.mesh,leaves]]:
		var actual:Array=pair[0].surface_get_arrays(0)
		var original:Array=pair[1].surface_get_arrays(0)
		for channel in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			check(actual[channel]==original[channel],"View changed after cache eviction")
	stage.free()
	print("DISTANCE old and rebuilt views match, four-entry caches")

func shore_hit(surface:TriangleMesh,land:Transform3D,at:Vector3) -> float:
	var point:=land.affine_inverse()*at
	var hit:=surface.intersect_segment(point+Vector3.UP*33.,point-Vector3.UP*33.)
	if hit.is_empty():return -INF
	return (land*Vector3(hit.position)).y

func check_channels() -> void:
	const RIPARIAN=preload("res://mithila/space/scenery/riparian.gd")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	var kit:=Capture.new()
	kit.unpack(load(SCENERY.DIRECTORY+"riparian.glb"))
	kit.material.shader=SCENERY.FINISH
	var near_bank:TriangleMesh=kit.meshes.RiverBend.generate_triangle_mesh()
	var far_bank:TriangleMesh=kit.meshes.RiverReachBanks.generate_triangle_mesh()
	var contacts:=0
	var channels:=0
	var joins:=0
	for name_id:String in SKYLINE.CHANNELS:
		var level:Vector2=SKYLINE.CHANNELS[name_id]
		var water:Array=data.maps[name_id].water[0]
		check(level==Vector2(water[0],water[1]),"Wrong channel "+name_id)
		var stage:=Node3D.new()
		root.add_child(stage)
		var grove:={"canopy":ShaderMaterial.new()}
		var site:={"root":stage,"scenery":kit,"water":ShaderMaterial.new(),"terraces":{"grove":grove}}
		RIPARIAN.extend({"district":site},level)
		var near_slopes:Array=stage.get_node("RiverBend").get_meta("placements")
		var far_slopes:=[]
		var reeds:=[]
		for mesh in stage.get_children():
			if mesh is MeshInstance3D and mesh.mesh==kit.meshes.RiverReachBanks:far_slopes.append(mesh.transform)
			if mesh is MeshInstance3D and mesh.mesh==kit.meshes.RiverFringe:reeds.append(mesh.transform)
		check(reeds==far_slopes and reeds.size()==2,"Reeds displaced from bank")
		for tag:String in ["RiverGrove","BendGrove"]:
			var near_view:=tag=="RiverGrove"
			var poses:Array=stage.get_node(tag).get_meta("placements")
			check(poses.size()==(4 if near_view else 24),"Tree count "+tag)
			for i in poses.size():
				var t:Transform3D=poses[i]
				var land:Transform3D=near_slopes[i] if near_view else far_slopes[floori(i/12.)]
				for foot:Vector3 in RIPARIAN.ROOTS:
					var p:=t*foot
					var top:=shore_hit(near_bank if near_view else far_bank,land,p)
					check(top>.08 and top>p.y-1.39*t.basis.y.length(),"Unsupported river tree "+name_id+str(p)+" on "+str(top))
					contacts+=1
		for detail in 3:
			var terrain:=HILLS.surface(detail,name_id).generate_triangle_mesh()
			for land:Transform3D in far_slopes:
				var sign_x:=signf(land.origin.x)
				for j in range(79,128,2):
					var p:=Vector3(j*sign_x,.0,(level.x+level.y)*.5)
					check(shore_hit(terrain,Transform3D.IDENTITY,p)<-.26,"Slope in channel "+name_id+str(p))
					channels+=1
				for j in range(31):
					var z:=lerpf(level.x,level.y,(j+.5)/31.)
					var closed:=false
					for x in [141.6,143.7,145.7,147.8,149.8]:
						var end:=Vector3(x*sign_x,.0,z)
						if maxf(shore_hit(far_bank,land,end),shore_hit(terrain,Transform3D.IDENTITY,end))>-.13:
							closed=true
							break
					check(closed,"Uncovered water end "+name_id+" "+str(z))
					joins+=1
		stage.free()
	print("RIVERS ",contacts," roots, ",channels," open samples and ",joins," seams")

func check_spindrift(sky:Node3D,expected:int) -> void:
	var haze:MultiMeshInstance3D=sky.get_node("HighSpindrift")
	var placement:Array=haze.get_meta("placements")
	check(placement.size()==expected,"Sky bands missing")
	for pose:Transform3D in placement:
		for v:Vector3 in haze.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			check((pose*v).length()<81.,"Spindrift outside the sky")

func check_snowline() -> void:
	var kit:=Capture.new()
	kit.unpack(load(SCENERY.DIRECTORY+"himalayan.glb"))
	var mountains=preload("res://mithila/space/scenery/alpine.gd")
	var sky:=Node3D.new()
	root.add_child(sky)
	sky.position=Vector3.UP*184.
	var stage:={"root":sky,"dawn":.107}
	mountains.skyline(kit,stage,true)
	check_spindrift(sky,13)
	check(not sky.has_node("FrostRun"),"Wrong lower valley at herb lookout")
	var rim:Mesh=sky.get_node("SnowCircuit").mesh
	var peaks:Mesh=sky.get_node("ThreeSummits").mesh
	for mesh:Mesh in [rim,peaks]:
		check(mesh.surface_get_array_index_len(0)<=54000,"Overweight mountain")
		for p:Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			check(p.length()<81.,"Mountain outside the sky dome")
	var belt:=rim.generate_triangle_mesh()
	var stone:=peaks.generate_triangle_mesh()
	var garden:=kit.meshes.HerbShelf.generate_triangle_mesh() as TriangleMesh
	for i in 360:
		var d:=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/360.)
		var top:=d*58.+Vector3.UP*47.
		check(not belt.intersect_segment(top,top-Vector3.UP*67.).is_empty(),"Hole in the eastern pass")
	var eye:=Vector3(1.013,7.079,10.311)
	var points:PackedVector3Array=peaks.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for tip:Vector3 in [Vector3(-20.,14.95,-25.),Vector3(-1.4,7.21,-18.),Vector3(18.1,17.86,-30.)]:
		var gap:=INF
		for vertex in points:gap=minf(gap,vertex.distance_to(tip))
		check(gap<.005,"Lost peak bearing "+str(tip))
		for mesh:TriangleMesh in [belt,stone,garden]:
			check(mesh.intersect_segment(eye,tip.lerp(eye,.001)).is_empty(),"Summit cue hidden "+str(tip))
	for j in 4:
		var bloom:=Vector3(-3.642+1.41*j,4.631+cos(j*2.281),-15.23)
		check(stone.intersect_segment(eye,bloom).is_empty(),"Herb covered by rock")
		check(garden.intersect_segment(eye,bloom).is_empty(),"Herb hidden by the ledge")
		var below:=garden.intersect_segment(bloom,bloom-Vector3.UP*1.456)
		check(not below.is_empty() and below.position.y<=bloom.y-.48,"Loose herb shelf")
	sky.free()
	sky=Node3D.new()
	stage.root=sky
	mountains.mountains(kit,stage,true)
	check_spindrift(sky,16)
	check(sky.has_node("SnowCircuit") and not sky.has_node("ThreeSummits"),"Wrong pass layers")
	var col:=sky.get_node("SnowPass").mesh.generate_triangle_mesh() as TriangleMesh
	var ice:Mesh=sky.get_node("FrostRun").mesh
	check(ice.get_aabb().end.y< -3.5,"Crevasse clips climbing ledges")
	var glacier:=ice.generate_triangle_mesh()
	for i in 37:
		for side:float in [-6.,-.0,6.]:
			var at:=Vector3(side,3.+i*.341,16.-i)
			check(not glacier.intersect_segment(at,at-Vector3.UP*36.).is_empty(),"Glacier splits under the pass")
			for mesh:TriangleMesh in [belt,col,glacier]:
				check(mesh.intersect_segment(at,at+Vector3.UP*4.).is_empty(),"Glacier across the climb")
	sky.free()
	print("PASSAGE 360 ridge contacts, three summits, four herb cues, 29 mist bands and 111 climbing probes")

func check_oldport() -> void:
	check(SCENERY.KITS.oldport==["messenger"] and "messenger" in SCENERY.KITS.flotilla,"Unscoped river landing")
	check(SCENERY.GROUND_LIGHT["old-mooring"]==Vector3(-29.,47.,44.),"Wrong landing bounds")
	check(SCENERY.LIGHT_MAPS.get("old-mooring",[])==["messenger"],"Wrong landing queue")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	var layout:Dictionary=data.maps.ganga
	layout.lightmap="kosala-ganga"
	layout.crowd=[]
	PORT.reserve(layout)
	var paths:=FOOTPATHS.new()
	paths.build("messenger",layout,7)
	var kit:=Capture.new()
	for key:String in ["oldport","flotilla"]:kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	var stage:=Node3D.new()
	root.add_child(stage)
	PORT.build(kit,stage)
	var craft:Resource=load("res://mithila/space/art/kosala-craft.res")
	for key:String in ["riverboat","reed_mat"]:kit.meshes[key]=craft.get_meta(key)
	kit.prop(stage,"riverboat",Vector3(-23.,-.133,27.124),PI*.5)
	kit.prop(stage,"reed_mat",PORT.RIVER+Vector3(.814,.014,-1.451))
	var town:=terrain_triangles(stage)
	var route:=0
	for j in range(1,PORT.FERRY.size()):
		route+=check_path(paths,town,PORT.FERRY[j-1],PORT.FERRY[j])
	var sight:=0
	var guide:Vector3=PORT.FERRY[1]+Vector3(-1.128,.0,.876)
	var king:=PORT.RIVER+Vector3(-1.082,.0,-.614)
	var messenger:=PORT.RIVER+Vector3(.612,.0,.368)
	var elder:=PORT.RIVER+Vector3(-1.214,.0,1.563)
	for pos:Vector3 in [guide,king,messenger,elder]:
		check(paths.clear_floor(Vector2(pos.x,pos.z)),"Landing actor in wall "+str(pos))
		check(town.intersect_segment(pos+Vector3.UP*.137,pos+Vector3.UP*1.79).is_empty(),"Boat gear clips "+str(pos))
	for j in 17:
		var approach:Vector3=PORT.FERRY[1]
		if j>0:approach+=Vector3(.854,.0,.0).rotated(Vector3.UP,j*TAU/16.)
		for pair:Array in [[approach,guide],[guide,approach],[king,messenger],[messenger,king]]:
			if j>0 and pair[0] in [king,messenger]:continue
			var gaze:Vector3=(pair[1]-pair[0]).normalized()
			var focus:Vector3=pair[0]+Vector3.UP*1.447
			for sign_side:float in [-1.,1.]:
				var eye:=focus+gaze*2.16+Vector3.UP.cross(gaze)*1.15*sign_side+Vector3.UP*.278
				check(town.intersect_segment(eye,focus).is_empty(),"View obstructed at landing "+str(focus))
				sight+=1
	var roof:=stage.get_node("GuhaEaves")
	stage.free()
	check(not is_instance_valid(roof),"Port persists into the flight")
	print("LANDING ",route," walking positions, ",sight," speaker views and two stops")

func check_homegrove() -> void:
	check("holyroad" in SCENERY.LIGHT_MAPS.get("homegrove",[]),"Missing orchard map")
	check(SCENERY.GROUND_LIGHT.get("homegrove")==Vector3(17.,62.,48.),"Orchard yard misaligned")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	var layout:Dictionary=data.maps.yamuna
	layout.lightmap="kosala-yamuna"
	layout.crowd=[]
	HOMEGROVE.reserve(layout)
	var paths:=FOOTPATHS.new()
	paths.build("holyroad",layout,7)
	var kit:=Capture.new()
	for key:String in ["gurukula","homegrove","orchard","ashram"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.343)
	var stage:=Node3D.new()
	root.add_child(stage)
	HOMEGROVE.shared(kit,stage)
	HOMEGROVE.plant(kit,stage,ShaderMaterial.new())
	var cottage:Resource=load("res://mithila/space/art/kosala-craft.res")
	for label:String in HOMEGROVE.CRAFT:
		kit.meshes[label]=cottage.get_meta(label)
		kit.prop(stage,label,HOMEGROVE.COTTAGE+HOMEGROVE.mark(label))
	for label in ["ForestPlinth","LeafToran","WovenGables"]:kit.prop(stage,label,HOMEGROVE.COTTAGE)
	check(not stage.has_node("Mangoes"),"Fruit before the blessing")
	HOMEGROVE.ripen(kit,stage)
	var orchard:=terrain_triangles(stage)
	var fruit:Array[Node3D]=[]
	HOMEGROVE.fruit(kit,stage,fruit)
	var prev:Vector3=HOMEGROVE.ASHRAM
	var marks:=0
	for j in HOMEGROVE.TREES.size():
		var spot:Vector3=HOMEGROVE.TREES[j]
		marks+=check_path(paths,orchard,prev,spot)
		var target:=spot+Vector3(.0,1.39,-.633)
		check(fruit[j].position.distance_to(target)<.001,"Fruit outside authored reach")
		var eye:=spot+Vector3(-2.083,1.841,.618)
		var hit:=orchard.intersect_segment(eye,target)
		check(hit.is_empty() or hit.position.distance_to(target)<.139,"Harvest hidden by foliage at "+str(spot))
		check(orchard.intersect_segment(eye,spot+Vector3.UP*1.458).is_empty(),"Picking camera clipped")
		prev=spot
	for center:Vector3 in [HOMEGROVE.ASHRAM,HOMEGROVE.TREES[2]]:
		var rama:=center+Vector3(-.782,.0,.317)
		var visitor:=center+(Vector3(1.042,.0,-.861) if center==HOMEGROVE.ASHRAM else Vector3(1.271,.0,.439))
		for pair:Array in [[rama,visitor,1.],[visitor,rama,-1.],[rama,visitor,-1.]]:
			var p:Vector3=pair[0]+Vector3.UP*1.447
			var gaze:Vector3=(pair[1]-pair[0]).normalized()
			var eye:Vector3=p+gaze*2.16+Vector3.UP.cross(gaze)*1.15*pair[2]+Vector3.UP*.278
			check(orchard.intersect_segment(eye,p).is_empty(),"Orchard hides a speaker "+str(p))
	stage.free()
	check(not is_instance_valid(fruit[0]),"Fruit still present outside grove")
	print("GROVE ",marks," walking positions, three pickup frames, two conversations")

func check_launch() -> void:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	var layout:Dictionary=data.maps.vatsa.duplicate(true)
	LAUNCH.reserve(layout)
	var removed:=0
	for old:Array in data.maps.vatsa.items:
		if LAUNCH.LOT.has_point(Vector2(old[1],old[2])):
			check(old not in layout.items,"Vatsa prop on launch court "+str(old))
			removed+=1
	check(layout.items.size()+removed==data.maps.vatsa.items.size(),"Unrelated woods cleared")
	check(layout.water==data.maps.vatsa.water,"Vatsa river moved for the landing")
	for row:Array in layout.solids:
		var gap:=Vector2(absf(row[0])-row[2]*.5,absf(row[1]+9.446)-row[3]*.5)
		check(gap.x>4.446 or gap.y>4.431,"Hidden collider in invitation route "+str(row))
	var kit:=Capture.new()
	for key in ["vessel","citadel","orchard","launchcourt"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.274)
	var stage:=Node3D.new()
	root.add_child(stage)
	LAUNCH.court(kit,stage,ShaderMaterial.new())
	var floor_layer:=ShaderMaterial.new()
	floor_layer.shader=preload("res://mithila/space/promise/avenue.gdshader")
	var map:Texture2D=load("res://mithila/space/art/launchcourt.webp")
	check(map and map.get_width()==1024 and map.get_height()==1024,"Invalid landing atlas")
	kit.site_maps.launchcourt=map
	LAUNCH.light(kit,floor_layer)
	check(floor_layer.get_shader_parameter("site_light")==map,"Missing hull contact map")
	check(floor_layer.get_shader_parameter("site_bounds")==Vector3(.0,-14.,44.),"Launch light misregistered")
	var architecture:=terrain_triangles(stage)
	var hull:=VESSEL.ship(kit,stage,LAUNCH.SHIP) as MeshInstance3D
	var boards:=TriangleMesh.new()
	var faces:=hull.transform*hull.mesh.get_faces()
	for piece:MeshInstance3D in hull.get_children():
		faces.append_array(piece.global_transform*piece.mesh.get_faces())
	boards.create_from_faces(faces)
	var rays:=0
	for j in 17:
		for k in 18:
			var p:=Vector3(lerpf(-4.09,4.13,j/16.),.0,lerpf(-13.502,-5.39,k/17.))
			for q:Vector3 in [p,p+Vector3.RIGHT*.317,p+Vector3.LEFT*.317,p+Vector3.BACK*.334,p+Vector3.FORWARD*.334]:
				check(architecture.intersect_segment(q+Vector3.UP*.024,q+Vector3.UP*2.117).is_empty(),"Launch court intrusion")
			var eye:=p+Vector3(.0,4.584,6.664)
			check(architecture.intersect_segment(eye,p+Vector3.UP*1.227).is_empty(),"Garden hides the invitation")
			rays+=1
	for pose:Vector3 in [Vector3(-4.434,PI*.5,-10.572),Vector3(.0,PI,-7.837),Vector3(-1.672,.0,-13.4)]:
		var basis:=Basis(Vector3.UP,pose.y)
		for y:float in [1.23,1.53,1.723]:
			var p:=Vector3(pose.x,y,pose.z)
			var eye:=p+basis*Vector3(-1.15,.278,2.093)
			check(architecture.intersect_segment(eye,p).is_empty(),"Garden hides a speaker")
			check(boards.intersect_segment(eye,p).is_empty(),"Ship hides a speaker")
			rays+=1
	var lens:=Vector3(-8.,4.618,-9.25)
	for j in 14:
		var start:=Vector3(.891*sin(TAU*j/14.),.0,-13.4+.891*cos(TAU*j/14.))
		start.z=maxf(-13.502,start.z)
		for k in 42:
			var p:=start.lerp(LAUNCH.SHIP+Vector3.BACK*3.791,k/41.)
			p.y=VESSEL.boarding_height(p.z-LAUNCH.SHIP.z)
			var aim:=p+Vector3.UP*1.371
			if p.y>.108:
				var support:=boards.intersect_segment(p+Vector3.UP*.163,p+Vector3.DOWN*.123)
				check(not support.is_empty() and p.distance_to(support.position)<.112,"Missing boarding tread "+str(p))
			check(architecture.intersect_segment(lens,aim).is_empty(),"Garden crosses boarding shot")
			check(boards.intersect_segment(p+Vector3.UP*.143,aim).is_empty(),"Boarding clips roof")
			rays+=1
	LAUNCH.retire(floor_layer)
	check(floor_layer.get_shader_parameter("landing")==false and
		floor_layer.get_shader_parameter("site_light")==null,"Launch light active in flight")
	stage.free()
	check(not is_instance_valid(hull),"Vessel survives into the sky")
	print("LAUNCH ",rays," view rays, 306 traversable marks and 14 boarding starts")

func check_basin(place:Node3D,sky,key:String) -> void:
	var ocean:=key=="span"
	check(sky.sky.get_shader_parameter("ocean_view")==ocean,"Flight sky horizon "+key)
	check(sky.water.get_shader_parameter("ocean_view")==ocean,"Flight water horizon "+key)
	var edges:=PackedVector3Array()
	for ridge in ["DistantDivide","FarPlateau"]:
		check(place.has_node(ridge)!=ocean,"Flight divide "+key)
		if not place.has_node(ridge):continue
		var edge:=place.get_node(ridge) as MeshInstance3D
		var section:PackedVector3Array=edge.transform*edge.mesh.get_faces()
		edges.append_array(section)
		var radius:=.0
		for p:Vector3 in section:radius=maxf(radius,p.length())
		check(radius<82.5,"Outer ridge clips sky "+key+" "+ridge)
	if ocean or edges.is_empty():return
	var horizon:=TriangleMesh.new()
	horizon.create_from_faces(edges)
	# A full turn from four different elevations catches missing segments
	# and a raised shoreline. Ignore any foreground peaks and vegetation.
	for j in 144:
		var angle:=j*TAU/144.
		var ray:=Vector3(sin(angle),.0,cos(angle))*82.5
		for y:float in [.0,1.5,3.91,7.164]:
			var start:=Vector3(.0,y,.0)
			check(not horizon.intersect_segment(start,start+ray).is_empty(),"Gap in "+key+" at "+str(ray))

func check_flight() -> void:
	var kit:=Capture.new()
	for key in ["vessel","village","estuary","citadel","vista","orchard","homecoast","kishkindha","ridgetown","remembrance","ashram","homedelta","riverbank"]:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	var district:={"scenery":kit,"terraces":{"grove":{"canopy":ShaderMaterial.new()}}}
	var shots:=0
	for key in ["span","kishkindha","memories","riverflight","tracks"]:
		var stage:=Node3D.new()
		root.add_child(stage)
		var sky:=TIDE.SEA.new()
		var place:=sky.build(stage,.28,false,FLIGHT.WATER)
		var vista:=FLIGHT.new()
		vista.setup(sky,district,key)
		check_basin(place,sky,key)
		var air:=terrain_triangles(place,true)
		if key in ["riverflight","tracks"]:
			vista.move(4.714,null)
			shots+=check_ganga(air) if key=="riverflight" else check_smoke(air)
			stage.free()
			check(not is_instance_valid(vista.root),"Ganga bank failed to retire")
			continue
		var ship:=VESSEL.ship(kit,place,Vector3(.0,9.166,15.42)) as MeshInstance3D
		vista.move(4.714,ship)
		if key in ["span","memories"]:
			var marks:=FLIGHT.SPAN if key=="span" else FLIGHT.HUTS
			for target:Vector3 in marks:
				for lens:Vector3 in [Vector3(.0,33.,29.),target+Vector3(2.94,3.779,7.971)]:
					var hit:=air.intersect_segment(lens,target+Vector3.UP*.191)
					check(hit.is_empty() or (key=="memories" and target.distance_to(hit.position)<3.33),"Flight memory hidden at "+str(target))
					shots+=1
		else:
			ship.position=Vector3(.0,1.294+VESSEL.DECK_HEIGHT,.0)
			vista.move(5.812,ship)
			var boards:=TriangleMesh.new()
			var hull:=ship.transform*ship.mesh.get_faces()
			for part:MeshInstance3D in ship.get_children():
				hull.append_array(ship.transform*part.transform*part.mesh.get_faces())
			boards.create_from_faces(hull)
			for j in range(131):
				var t:=j/130.
				var p:=Vector3(.01,1.294,7.56).lerp(Vector3(.324,1.294,4.673),t)
				p.y+=VESSEL.boarding_height(p.z)
				var support:=air.intersect_segment(p+Vector3.UP*.201,p-Vector3.UP*.119)
				var step:=boards.intersect_segment(p+Vector3.UP*.201,p-Vector3.UP*.119)
				if not step.is_empty():support=step
				check(not support.is_empty() and p.distance_to(support.position)<.112,"Stair contact lost at "+str(p))
				check(boards.intersect_segment(p+Vector3.UP*.117,p+Vector3.UP*1.786).is_empty(),"Boarding route clipped")
				for y:float in [.924,1.49]:
					var aim:=p+Vector3.UP*y
					var lens:=Vector3(7.731,6.182,10.17)
					check(air.intersect_segment(lens,aim).is_empty(),"Landing bank obstructs the camera")
					check(boards.intersect_segment(lens,aim).is_empty(),"Vessel obstructs the boarding route")
					shots+=1
			for at in [Vector3(-1.39,.0,3.764),Vector3(.892,.0,3.601),Vector3(1.793,.0,1.245),
					Vector3(-2.,.0,-.114),Vector3(-2.88,.0,1.24),Vector3(3.028,.0,-.885),Vector3(-.11,.0,2.776)]:
				var p:Vector3=ship.position+at
				check(boards.intersect_segment(p+Vector3.UP*.158,p+Vector3.UP*1.939).is_empty(),"Pavilion intrudes on "+str(at))
		stage.free()
		check(not is_instance_valid(vista.root) and not is_instance_valid(ship),"Flight failed to retire")
	print("FLIGHT ",shots," view rays, 2304 horizon probes, 131 boarding samples and seven deck marks")

func check_borrowed_files(area:String,leg:Dictionary) -> void:
	var task:String=leg.get("task","")
	var script:String=leg.get("script",task.get_slice("_",0))
	var mode:=task.get_slice("_",1)
	var needs:=[]
	match script:
		"cloudroad","wheelhunt":needs=["warrun","rampart"]
		"field","ambush","bankduel","golden","scatter","trident","giant_tremor":needs=["rampart"]
		"night","embassy_lane":needs=["rampart","bivouac"]
		"bridge":
			if mode=="bank":needs=["rampart","bivouac"]
		"siege":needs=["rampart"] if mode=="cover" else ["rampart","bivouac"]
		"embassy_eaves":needs=["hoists","rampart"]
		"embassy":
			if mode in ["roof","flight"]:needs=["hoists","rampart"]
			elif mode in ["ascent","crown","wrestle"]:needs=["rampart","bivouac","suvela"]
			elif mode not in ["parley","grasp"]:needs=["rampart","bivouac"]
		"giant":
			if mode in ["counsel","armour"]:needs=["rampart"]
			elif mode not in ["wake","weight","grief"]:needs=["rampart","bivouac"]
		"spear":
			if mode not in ["word","turn"]:needs=["rampart","bivouac"]
		"summit":
			if mode in ["watch","bear","advice","ready","leap","breath","rise","healer","awake"]:needs=["rampart","bivouac"]
		"mirage":needs=["rampart"] if mode in ["hostage","blade"] else ["bivouac"]
		"proof":needs=["bivouac"] if mode in ["compare","supply"] else ["rampart"]
		"nik","banyan","underwood","indrajit":
			if mode in ["embrace","care"]:needs=["bivouac"]
			elif mode!="lanka" and area in ["blacksoil","nikumbhila","fallenaxle","arrowofindra"]:needs=["nikumbhila"]
		"kings","lastfield","last_arrow":
			needs=["rampart"]
			if task in ["kings_arise","kings_gift","kings_sun","kings_agastya","lastfield_mount","lastfield_team","lastfield_landing"]:needs.append("bivouac")
		"aftermath":
			if mode in ["brother","queen","rites","farewell","vessel","request"]:needs=["rampart","bivouac"]
			if mode in ["linen","south"]:needs=["rampart"]
			if mode in ["water","sea"]:needs=["lasttide"]
			if mode in ["names","signs","second","doors"]:needs=["rampart","ward","artisans","square"]
		"assembly","testimony":
			if mode in ["father","rise","flight","gifts"]:needs=["bivouac"]
			if mode in ["procession","walk","gate","agni","words","oath","gods","reply"]:needs=["ward","square","aisle"]
	if area in ["fivefigures","threewatches","nalasline"]:needs.append_array(["saltwatch","headland"])
	if task in ["summit_peaks","summit_ascent","summit_gleam","summit_search","summit_roots",
		"summit_raise","secondflight_remember","secondflight_ridge","secondflight_doubt","secondflight_shake"]:
		needs.append("himalayan")
	if script in ["siege","night","ambush","field"]:needs.append_array(["frontline","battlegear"])
	if script in ["mirage","proof","scatter"]:needs.append_array(["battlegear","sally"])
	if task in ["mirage_hostage","mirage_blade"]:needs.append("bivouac")
	if script=="scatter":needs.append("breakers")
	if script=="proof":needs.append_array(["witness","bivouac"])
	if task=="refuge_brothers":
		needs.append("assembly")
		check(area in SCENERY.LIGHT_MAPS["lanka-gallery"],"Brothers missing hall light")
	if task.begins_with("bridge_") and mode not in ["plans","bank"]:
		var day:=2 if mode=="beams" else BRIDGE.day(mode)
		needs.append("setu")
		if day in [1,5]:needs.append("beaches")
		if day in [2,3]:needs.append("trestles")
		if day>=4:needs.append_array(["rampart","strand","beacons","gatefoot"])
		needs.append("skerries")
	if task in ["sampati_sight","ocean_shore","ocean_scout","returnsky_foam","summit_descent","secondflight_landing"]:
		needs.append_array(["rampart","strand","beacons"])
	if task in ["summit_descent","secondflight_landing"]:needs.append("landrise")
	if (task.begins_with("ocean_") and mode not in ["remember","spring","ascent"]) or task in [
		"sampati_race","sampati_shade","sampati_sight","returnsky_foam","returnsky_friend",
		"returnsky_homewind","returnsky_flight","returnsky_signal","summit_water","summit_descent",
		"secondflight_cloud","secondflight_landing","aftermath_water","aftermath_sea"]:
		needs.append("skerries")
	if script in ["giant","giant_tremor"] or (script=="spear" and mode not in ["word","turn"]):
		needs.append("faultline")
		if script!="giant" or mode not in ["wake","weight","counsel","armour","grief"]:needs.append("ashfield")
		if script=="spear" and mode in ["lift","path","carry","pulse"]:needs.append("fieldcare")
	if task in ["giant_boulder","giant_storm"]:needs.append("tornsal")
	if task in ["homecoming_departure","homecoming_span","homecoming_memories","homecoming_kishkindha",
		"homecoming_bring","homecoming_embrace","homecoming_give","homecoming_release"]:
		needs.append("vessel")
	if task=="homecoming_span":needs.append_array(["homecoast","village","citadel","estuary","vista"])
	if task=="homecoming_departure":
		needs.append_array(["launchcourt","orchard","citadel","vista"])
		check(area in SCENERY.LIGHT_MAPS.get("launchcourt",[]),"Missing launch light")
	if task in ["homecoming_blessing","homecoming_commission","homecoming_fruit"]:
		needs.append_array(["ashram","gurukula","homegrove","orchard"])
	if task=="homecoming_kishkindha":needs.append_array(["kishkindha","ridgetown","estuary"])
	if task in ["bankduel_stand","lastfield_sun","lastfield_tracks"]:needs.append("dawnwater")
	if script in ["bankduel","lastfield","kings","last_arrow","trident","golden"]:
		needs.append_array(["warcourt","fallengate","battlegear"])
	if script=="aftermath" and mode in ["brother","queen","rites","farewell","vessel","request","linen","south"]:
		needs.append("fallengate")
	if task=="homecoming_memories":needs.append_array(["remembrance","ashram","orchard","estuary"])
	if task=="homecoming_riverflight":needs.append_array(["homedelta","riverbank","village","vista","estuary","orchard"])
	if task=="homecoming_tracks":needs.append_array(["homedelta","riverbank","village","vista","estuary","orchard","vapour"])
	for key:String in needs:
		check(area in SCENERY.KITS[key],"Direct replay "+area+"/"+task+" needs "+key)
	if area in SCENERY.KITS.armyline:
		var light:=""
		if script=="scatter":light="war-front"
		elif task in ["mirage_hostage","mirage_blade"] or (script=="proof" and mode not in ["compare","supply"]):light="war-wall"
		elif "frontline" in needs:light="war-watch" if "bivouac" in needs else "war-front"
		elif "suvela" in needs:light="war-suvela"
		elif task in ["lastfield_sun","bankduel_stand"]:light="war-dawn"
		elif "bivouac" in needs:light="war-camp" if "rampart" in needs else "war-tents"
		elif "rampart" in needs and script not in ["cloudroad","wheelhunt","embassy_eaves"]:light="war-wall"
		if not light.is_empty():
			check(area in SCENERY.LIGHT_MAPS.get(light,[]),"Direct replay "+area+"/"+task+" needs "+light)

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
		if volume=="borrowed":check_army(data.areas)
		for area:String in data.areas:
			if volume=="borrowed":
				for leg:Dictionary in data.areas[area].legs:check_borrowed_files(area,leg)
			var map_id:String=data.areas[area].map
			var name_id:=HILLS.region_for(area,{"lightmap":"kosala-"+map_id})
			check(not name_id.is_empty(),"Unknown map "+area)
			districts[name_id]=int(districts.get(name_id,0))+1
			areas+=1
	for area:String in ["city","court","vigil","ford","tataka","siddhashrama"]:
		var layout:={} if area not in ["tataka","siddhashrama"] else {"lightmap":"ford"}
		check(not HILLS.region_for(area,layout).is_empty(),"Missing map "+area)
	for zone:String in HILLS.RELIEF.keys()+HILLS.INLAND+["roofs","shoals","palace"]:
		for level in 3:inspect(zone,level,cam)
	check_road(cam)
	check_landmarks(cam)
	check_fortress()
	check_flanks()
	check_harbour()
	check_saltwatch()
	check_snowline()
	check_warcourt()
	check_first_line()
	check_west()
	check_signs()
	check_siege_light()
	check_fracture()
	check_ward_road()
	check_skerries()
	check_strait()
	check_trikuta()
	check_clouds()
	check_setu()
	check_launch()
	check_homegrove()
	check_oldport()
	check_channels()
	check_outskirts()
	check_copies(cam)
	check_flight()
	check_ward()
	check_hoists()
	check_chariot()
	check_dawn()
	check_suvela()
	check_offering_bank()
	check(terrain_max<=15000 and skyline_max<=18000,"Geometry budget")
	print("DISTRICTS ",areas," mapped ",districts," samples ",samples," max triangles / layer ",terrain_max," + ",skyline_max)
	print("MEMORY ",OS.get_static_memory_usage()," bytes after checking every quality level")
	if failures==0:print("PASS landscape coverage, edges, sky clearance, parallax and mesh sizes")
	cam.queue_free()
	quit(0 if failures==0 else 1)
