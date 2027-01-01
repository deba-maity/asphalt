extends SceneTree
# Extract the actual day-time building placements, including additional
# scenery models and substitutions made by the district. No game or cast.
const FILES=preload("res://mithila/space/assets.gd")
const GROVE=preload("res://mithila/space/promise/grove.gd")
const TERRACES=preload("res://mithila/space/promise/terraces.gd")
const SETTING=preload("res://mithila/space/scenery/setting.gd")
const RIVER_SITES:=["chitrakuta","prayaga","sarayu","ganga","tamasa","vatsa"]
const IGNORE=["Ring","Ember","Spring","Pad","Shoal","Grass","Rock","Stand","Ferry","Verge","Cascade","Nymphaea"]
var directory:String
var failed:=false

func _initialize() -> void:
	run.call_deferred()

func geometry(label:String,mesh:Mesh,poses:Array,manifest:Array) -> void:
	if label in IGNORE or poses.is_empty():return
	var path:=directory.path_join(label+".tri")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	var count:=0
	for i in mesh.get_surface_count():
		var surface:=mesh.surface_get_arrays(i)
		var vertices:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=surface[Mesh.ARRAY_INDEX] if surface[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty():
			for j in vertices.size():indices.append(j)
		file.store_32(vertices.size())
		file.store_32(indices.size())
		file.store_buffer(vertices.to_byte_array())
		file.store_buffer(indices.to_byte_array())
		count+=indices.size()
	file.close()
	if count==0 or count%3!=0:
		push_error("Invalid faces "+label)
		failed=true
	var records:=[]
	for t:Transform3D in poses:
		var row:=[]
		for v:Vector3 in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
			row.append_array([v.x,v.y,v.z])
		records.append(row)
	if records.size()>1 and records.all(func(row):return row==records[0]):
		push_error("Coincident instances in "+label)
		failed=true
	manifest.append([label,records])

func gather(place:String,cache:Dictionary) -> void:
	var field
	var layout:Dictionary
	if place in SETTING.KITS.forestpass:
		match place:
			"tataka":
				field=preload("res://mithila/space/promise/tataka_field.gd").new()
				layout=field.clearing()
			"siddhashrama":
				field=preload("res://mithila/space/promise/ashram_field.gd").new()
				layout=field.grove()
			_:
				field=preload("res://mithila/space/promise/woodland_road.gd").new()
				layout=field.clearing(place)
	elif place in ["janasthana","trishira","khara","viradha"]:
		var campaign:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/dandaka-ways.json"))
		var charts:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
		var region:Dictionary=campaign.areas[place]
		layout=charts.maps[region.map]
		layout.lightmap="kosala-"+region.map
		var forest:=preload("res://mithila/space/dandaka/forest.gd").new()
		forest.landscape({"segment":region,"area":place,"layout":layout,"rows":region.legs,
			"district":{"scenery":SETTING.new()}})
	elif place in ["kingofbirds","fallenwheel"]:
		var stories:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
		var maps:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
		var segment:Dictionary=stories.areas[place]
		layout=maps.maps[segment.map]
		layout.lightmap="kosala-"+segment.map
		var woods:=preload("res://mithila/space/borrowed/forest.gd").new()
		woods.landscape({"segment":segment,"area":place,"layout":layout,"rows":segment.legs,
			"district":{"scenery":SETTING.new()}})
	elif place in RIVER_SITES:
		var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
		var tag:String=info.areas[place].map
		layout=info.maps[tag]
		layout.lightmap="kosala-"+tag
		if place=="prayaga":preload("res://mithila/space/borrowed/homegrove.gd").reserve_shared(layout)
		GROVE.plant(place,layout)
	else:
		var kosala:=place in ["ayodhya","nandigrama"]
		var book:="kosala-ways" if kosala else "quarters"
		var index:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/"+book+".json"))
		var address:="saket" if place=="nandigrama" else ("kosala" if kosala else place)
		layout=index.maps[address]
		if kosala:layout.lightmap="kosala-"+address
		GROVE.plant(place,layout)
	var scenery:=SETTING.new()
	var terraces:=TERRACES.new()
	var view:={"pigments":{"sunset":.0},"environment_meshes":0,"hills":null,"clear_party":true}
	var stage:=Node3D.new()
	root.add_child(stage)
	var template:Node3D=cache[FILES.KIT].instantiate()
	stage.add_child(template)
	var pieces:={}
	for part:MeshInstance3D in template.find_children("*","MeshInstance3D",true,false):
		pieces[str(part.name)]=part
	var batches:={}
	for item:Array in layout.items:
		var pose:=Transform3D(Basis(Vector3.UP,item[3]).scaled(Vector3.ONE*float(item[4])),Vector3(item[1],item[5],item[2]))
		if not batches.has(item[0]):batches[item[0]]=[]
		batches[item[0]].append(pose)
	terraces.interiors(cache,FILES)
	terraces.grove.begin(cache,place,layout,0.)
	terraces.grove.naturalise(batches)
	var district:={"batches":batches,"layout":layout,"view":view,"area":place,"scenery_id":place,"terraces":terraces,
		"pieces":pieces,"root":stage,"template":template,"scenery":scenery}
	for path in SETTING.files_for(place):
		if not cache.has(path):cache[path]=load(path)
	for path in SETTING.light_for(place):
		if not cache.has(path):cache[path]=load(path)
	if not district.has("ground"):district.ground=ShaderMaterial.new()
	if not district.has("stone"):district.stone=ShaderMaterial.new()
	scenery.dress(district,cache,place)
	var manifest:=[]
	# Keep architectural repeats as instances. A shared mesh appears once
	# in the package even on streets with hundreds of lamps or trees.
	var props:={}
	for child in stage.get_children():
		if child is MeshInstance3D:
			var kind:=str(child.name)
			# The second side tower is assigned an automatic node name.
			for key in scenery.meshes:
				if scenery.meshes[key]==child.mesh:
					kind=key
					break
			if not props.has(kind):props[kind]=[]
			props[kind].append(child.transform)
	for kind:String in props:geometry(kind,scenery.meshes[kind],props[kind],manifest)
	for kind:String in batches:
		if kind in IGNORE:continue
		terraces.add(view,stage,pieces,kind,batches[kind])
		var row=terraces.rows.back()
		geometry(kind,row.body.mesh,batches[kind],manifest)
	if place=="vatsa":
		const GROVE_SITE=preload("res://mithila/space/kosala/vatsa.gd")
		geometry("Bower",scenery.meshes.Bower,[Transform3D(Basis.IDENTITY,GROVE_SITE.TREE)],manifest)
	if place=="nandigrama":hamlet(scenery,layout,stage,manifest)
	if field!=null:clearing(place,field,district,manifest)
	if place in ["kingofbirds","fallenwheel","viradha"]:
		sal_trees(place,scenery,manifest)
	if place in ["chitrakuta","prayaga"]:fixed_homes(place,stage,district,manifest)
	if place in RIVER_SITES or place in ["kingofbirds","fallenwheel","janasthana","trishira","khara","viradha"]:
		var posed:=scenery_poses(stage,scenery)
		for key in posed:
			# Ignore the template and each batch’s alternate distance mesh.
			if key.ends_with("Far") or key in props or key in batches:continue
			geometry(key,scenery.meshes[key],posed[key],manifest)
	var labels:=[]
	for entry in manifest:labels.append(entry[0])
	var unplaced:=[]
	for key:String in scenery.meshes:
		if key in ["SunCourt","LotusCourt","SunWing","LotusWing","SunGate","LotusGate","Spice","Dyer","Copper"] and key not in labels:
			unplaced.append(key)
	if not unplaced.is_empty():
		push_error("Missing architecture "+str(unplaced))
		failed=true
	var output:=FileAccess.open(directory.path_join(place+".json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(manifest,"",true,true))
	output.close()
	print(place," architecture groups ",manifest.size()," geometry batches ",view.environment_meshes)
	stage.free()

func fixed_homes(place:String,stage:Node3D,district:Dictionary,manifest:Array) -> void:
	# The first cottage is built in front of the player. Its movable parts
	# use the live shadow pass. Only the sage's finished roof, pots and
	# bank plantings belong in the ground map.
	var props=preload("res://mithila/space/kosala/property.gd").new()
	props.root=stage
	props.w={"area":place,"district":district}
	var placed:={}
	if place=="chitrakuta":
		preload("res://mithila/space/kosala/shelter.gd").grove(props)
	else:
		var tree:=Transform3D(Basis.IDENTITY,Vector3(-37.,.0,-42.))
		for key in ["ShyamaWood","ShyamaCrown"]:
			geometry(key,district.scenery.meshes[key],[tree],manifest)
		var home:Node3D=props.bundle(stage,Vector3(26.,0.,57.))
		for id:String in ["frame","walls","roof","lintel","ties","last_leaves"]:
			var p:=Vector3(.0,2.155,2.) if id in ["lintel","ties"] else Vector3.ZERO
			props.part(id,home,p,.0,false)
	for node:MeshInstance3D in stage.find_children("*","MeshInstance3D",true,false):
		var key:=str(node.name)
		if key not in ["frame","walls","roof","lintel","ties","last_leaves","altar","basket"]:continue
		if not props.PARTS.has_meta(key) or props.PARTS.get_meta(key)!=node.mesh:continue
		if not placed.has(key):placed[key]=[]
		placed[key].append(node.global_transform)
	for key in placed:
		geometry("cottage_"+key,props.PARTS.get_meta(key),placed[key],manifest)

func sal_trees(place:String,scenery,manifest:Array) -> void:
	var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
	var poses:=[]
	if place=="viradha":
		const GLADE=preload("res://mithila/space/dandaka/glade.gd")
		for i in 3:
			var tree:Array=GLADE.GROVES.viradha[[0,1,5][i]]
			var size:=float(tree[2])/2.51
			poses.append(Transform3D(Basis(Vector3.UP,i*1.31).scaled(Vector3.ONE*size),Vector3(tree[0],0.,tree[1])))
		for key in ["ShyamaWood","ShyamaCrown"]:geometry(key,scenery.meshes[key],poses,manifest)
		return
	for sign in book.areas[place].trail:
		# Include fixed wreckage only. The wheel mirrors horizontally
		# depending on the outcome of the earlier sky battle.
		if sign[0] in ["axle","branch","bow","feather"]:
			var label:String={"axle":"ShearedAxle","branch":"SnappedSal","bow":"FracturedBow","feather":"FlightQuills"}[sign[0]]
			var angle:=float(sign[3]) if sign.size()>3 else .0
			var pose:=Transform3D(Basis(Vector3.UP,angle),Vector3(sign[1],.0,sign[2]))
			geometry(label,scenery.meshes[label],[pose],manifest)
		if sign[0]!="sal":continue
		var scale:=.431 if place=="fallenwheel" else 1.
		poses.append(Transform3D(Basis(Vector3.UP,float(sign[3]) if sign.size()>3 else .0).scaled(Vector3.ONE*scale),Vector3(sign[1],0.,sign[2])))
	for key in ["ShyamaWood","ShyamaCrown"]:geometry(key,scenery.meshes[key],poses,manifest)

func clearing(place:String,field,district:Dictionary,manifest:Array) -> void:
	var stage:Node3D=district.root
	var scenery=district.scenery
	var rows:={}
	for child in stage.get_children():
		if not child is MultiMeshInstance3D:continue
		for key in scenery.meshes:
			if key=="DryLeaves" or scenery.meshes[key]!=child.multimesh.mesh:continue
			if not rows.has(key):rows[key]=[]
			for i in child.multimesh.instance_count:
				rows[key].append(child.transform*child.multimesh.get_instance_transform(i))
	for key in rows:geometry(key,scenery.meshes[key],rows[key],manifest)
	if rows.get("SalRidge",[]).size()<8:
		push_error("Incomplete ridge at "+place)
		failed=true
	# The height of the worn ramp is built into the ray origins. Do not
	# count it as a source of shade or bake the animated flames.
	if place=="tataka":
		var n:=stage.get_child_count()
		preload("res://mithila/space/promise/woodland_roots.gd").build({"field":field,"district":district})
		for j in range(n,stage.get_child_count()):
			var part:=stage.get_child(j) as MeshInstance3D
			if part==null:continue
			var key:="StormLog" if part.mesh==scenery.meshes.StormLog else "Bower"
			geometry(key,part.mesh,[part.transform],manifest)
	elif place=="siddhashrama":
		var ceremony=preload("res://mithila/space/promise/watch_court.gd").new()
		stage.add_child(ceremony.root)
		ceremony.w={"district":district,"field":field}
		ceremony.r.seed=2308427
		ceremony.offerings()
		var posts:MeshInstance3D=ceremony.root.get_child(0)
		geometry("CourtOfferings",posts.mesh,[posts.transform],manifest)
		var altar:=BoxMesh.new()
		altar.size=Vector3(1.271,.538,1.271)
		geometry("Hearth",altar,[Transform3D(Basis.IDENTITY,field.ALTAR+Vector3.UP*.263)],manifest)


# Use the same layout as the Nandigrama trip and both return scenes.
# The day-time and final courts share the houses and dais. Leave the moveable
# parasol, petition, milk vessels and the temporary stalls out of the bake.
class Still:
	func cast_mesh(_mesh):pass


func hamlet(scenery,layout:Dictionary,stage:Node3D,manifest:Array) -> void:
	var village:=preload("res://mithila/space/kosala/village.gd").new()
	var regent:=preload("res://mithila/space/kosala/regent.gd").new()
	var props:=preload("res://mithila/space/kosala/property.gd").new()
	props.root=Node3D.new()
	stage.add_child(props.root)
	var journey:={"district":{"scenery":scenery},"layout":layout,"area":"nandigrama",
		"props":props,"leg":3,"view":{"silhouette":Still.new()}}
	props.w=journey
	props.PARTS=Resource.new()
	var resources:Array=[props.SHARED]
	for path in props.craft_for("nandigrama"):resources.append(load(path))
	for library:Resource in resources:
		for key in library.get_meta_list():props.PARTS.set_meta(key,library.get_meta(key))
	village.w=journey
	village.workshops()
	props.sandals=props.part("paduka",props.root)
	regent.build(journey)
	var fixed:={"kovidara":props.PARTS.get_meta("kovidara")}
	for label in ["FiringKiln","PotterWheel","LimeRound","ClayRound","PlasterHouse","PottersHouse","RegentSeat","Kovidara"]:
		fixed[label]=scenery.meshes[label]
	var poses:={}
	for key in fixed:poses[key]=[]
	for node in props.root.find_children("*","GeometryInstance3D",true,false):
		var batch:=node as MultiMeshInstance3D
		var asset:Mesh=batch.multimesh.mesh if batch else node.mesh
		for key in fixed:
			if asset!=fixed[key]:continue
			if batch:
				for i in batch.multimesh.instance_count:
					poses[key].append(batch.global_transform*batch.multimesh.get_instance_transform(i))
			else:
				poses[key].append(node.global_transform)
	for key in poses:geometry("Hamlet"+key,fixed[key],poses[key],manifest)
	var houses:int=poses.LimeRound.size()+poses.ClayRound.size()+poses.PlasterHouse.size()+poses.PottersHouse.size()
	if houses!=19 or poses.FiringKiln.size()!=1 or poses.RegentSeat.size()!=1 or poses.kovidara.size()!=2:
		push_error("Incomplete workshop or court")
		failed=true


func film(place:String) -> void:
	var stage=preload("film_sets.gd")
	var hall:Node3D=stage.create(root,place)
	var manifest:=[]
	var index:=0
	for row in stage.surfaces(hall):
		var part:=ArrayMesh.new()
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,row[1].surface_get_arrays(row[2]))
		var key:="%s%03d%s"%[place,index,"Leaves" if row[4] else "Solid"]
		geometry(key,part,row[3],manifest)
		index+=1
	var output:=FileAccess.open(directory.path_join(place+".json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(manifest,"",true,true))
	output.close()
	print(place," static film surfaces ",manifest.size())
	hall.free()


func scenery_poses(stage:Node3D,kit) -> Dictionary:
	var instances:={}
	for node in stage.find_children("*","GeometryInstance3D",true,false):
		var poses:=[]
		var mesh:Mesh
		if node is MultiMeshInstance3D:
			mesh=node.multimesh.mesh
			for j in node.multimesh.instance_count:
				poses.append(node.global_transform*node.multimesh.get_instance_transform(j))
		elif node is MeshInstance3D:
			mesh=node.mesh
			poses.append(node.global_transform)
		else:continue
		for key:String in kit.meshes:
			if kit.meshes[key]!=mesh:continue
			if not instances.has(key):instances[key]=[]
			instances[key].append_array(poses)
			break
	return instances


func shrine() -> void:
	# Local to the moving stage, with a strip behind the stone gate.
	# Leave out the altar and ritual banyan. They move between the
	# approach and the duel and carry their own earth and firelight.
	var area:="nikumbhila"
	var kit:=SETTING.new()
	for path in SETTING.files_for(area):kit.unpack(load(path))
	var terraces:=TERRACES.new()
	terraces.grove.begin({FILES.SPRAYS:load(FILES.SPRAYS),FILES.BOUGH:load(FILES.BOUGH)},"vatsa",{},.0)
	var props:=preload("res://mithila/space/kosala/property.gd").new()
	props.material.shader=preload("res://mithila/space/kosala/craft.gdshader")
	var stage:=Node3D.new()
	root.add_child(stage)
	var view:={"stage_leaves":null,"stage_branches":null,"pigments":{"sunset":.0}}
	var district:={"terraces":terraces,"scenery":kit,"ground":ShaderMaterial.new()}
	var journey:={"props":props,"view":view,"district":district,"area":area}
	props.w=journey
	preload("res://mithila/space/borrowed/nik_set.gd").wood(journey,stage,Vector3.ZERO,8)
	var instances:=scenery_poses(stage,kit)
	var manifest:=[]
	for label:String in instances:
		var centered:=[]
		for pose:Transform3D in instances[label]:
			pose.origin.z+=9.
			centered.append(pose)
		geometry(label,kit.meshes[label],centered,manifest)
	for key in ["OldLintel","Ghat","DarkCrown","RidgeBark"]:
		if not instances.has(key):
			push_error("Missing "+key+" at shrine")
			failed=true
	var output:=FileAccess.open(directory.path_join("shrine.json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(manifest,"",true,true))
	output.close()
	print(area," static elements ",manifest.size())
	stage.free()


func garden(place:String) -> void:
	# The garden has two permanent layouts. Capture the pivots from the
	# same builder as the orchard and the return to Sita after the battle.
	var cache:={}
	var area:="groveagain" if place=="broken" else "sitasring"
	for key in [FILES.KIT,FILES.STONEWORK,FILES.FORESHADE,FILES.SPRAYS,FILES.BOUGH,FILES.HEAVENS,FILES.ARBOUR]:
		cache[key]=load(key)
	var kit:=SETTING.new()
	for path in SETTING.files_for(area):
		kit.unpack(load(path))
	var terraces:=TERRACES.new()
	terraces.grove.begin(cache,"vatsa",{},.0)
	var props:=preload("res://mithila/space/kosala/property.gd").new()
	props.material.shader=preload("res://mithila/space/kosala/craft.gdshader")
	var stage:=Node3D.new()
	root.add_child(stage)
	var view:={"stage_leaves":null,"stage_branches":null,"pigments":{"sunset":.0}}
	var district:={"terraces":terraces,"scenery":kit,"ground":ShaderMaterial.new()}
	var journey:={"props":props,"view":view,"district":district,"area":area}
	props.w=journey
	var garden_root:=preload("res://mithila/space/borrowed/grove.gd").courtyard(journey,stage,true,place=="broken")
	var instances:=scenery_poses(garden_root,kit)
	var manifest:=[]
	for key:String in instances:
		if key=="PetalDrift":continue
		var centered:=[]
		for pose:Transform3D in instances[key]:
			pose.origin.z+=12.
			centered.append(pose)
		geometry(key,kit.meshes[key],centered,manifest)
	if instances.get("SimsapaWood",[]).size()!=1 or instances.get("SalWood",[]).size()+instances.get("BrokenWood",[]).size()!=10:
		push_error("Missing garden canopy in "+place)
		failed=true
	var output:=FileAccess.open(directory.path_join(place+".json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(manifest,"",true,true))
	output.close()
	print(place," garden groups ",manifest.size())
	stage.free()



# Extract one clean hall and only the movable furniture of each layout.
# The receivers below each piece have their own channel in the same atlas.
class NoActors:
	func receive(_material):pass
	func cast_mesh(_mesh):pass

func chamber(stage:Node3D,kit,area:String,mode:String) -> Node3D:
	var props:=preload("res://mithila/space/kosala/property.gd").new()
	props.root=stage
	props.PARTS=Resource.new()
	var resources:Array=[props.SHARED]
	for path in props.craft_for(area):resources.append(load(path))
	for library:Resource in resources:
		for key in library.get_meta_list():props.PARTS.set_meta(key,library.get_meta(key))
	var district:={"scenery":kit,"season":{"light":{"shafts":ShaderMaterial.new()}}}
	var view:={"actors":{},"hills":null,"silhouette":NoActors.new(),"pigments":{"sunset":.0}}
	var walk:={"props":props,"district":district,"area":area,"view":view}
	props.w=walk
	props.material.shader=preload("res://mithila/space/kosala/craft.gdshader")
	var room:=preload("res://mithila/space/kosala/palace.gd").new()
	room.build(walk)
	room.enter("council")
	if mode=="seat":return room.seat
	if mode=="couch":return room.bed
	if mode=="desk":
		room.enter("king")
		return room.mango.piece
	if mode=="petals":return room.flowers[0]
	for prop in [room.bed,room.seat]+room.flowers+room.lamps+room.pendants:prop.hide()
	return room.hall

func interior(mode:String) -> void:
	var isle:=mode=="assembly"
	var area:="islandcourt" if isle else "ayodhya"
	var stage:=Node3D.new()
	root.add_child(stage)
	var kit:=SETTING.new()
	kit.material.shader=SETTING.FINISH
	var archive:="chamber" if mode=="drums" else ("assembly" if isle else "audience")
	kit.unpack(load(SETTING.DIRECTORY+archive+".glb"))
	var model:Node3D
	if mode=="drums":
		var guard=load("res://mithila/space/borrowed/giant_wake.gd").new()
		guard.w={"district":{"scenery":kit}}
		guard.stage=stage
		guard.room()
		model=stage
	elif isle:
		model=preload("res://mithila/space/borrowed/court_hall.gd").hall(stage,kit)
	else:
		model=chamber(stage,kit,area,mode)
	var frame:Node3D=model if mode in ["audience","drums"] else model.get_parent()
	var world_to_local:=frame.global_transform.affine_inverse()
	var manifest:=[]
	var groups:={}
	for obj in [model]+model.find_children("*","GeometryInstance3D",true,false):
		if obj!=model and not obj.is_visible_in_tree():continue
		var poses:=[]
		var mesh:Mesh
		var here:Transform3D=world_to_local*obj.global_transform
		if obj is MultiMeshInstance3D:
			mesh=obj.multimesh.mesh
			for i in obj.multimesh.instance_count:
				poses.append(here*obj.multimesh.get_instance_transform(i))
		elif obj is MeshInstance3D:
			mesh=obj.mesh
			poses.append(here)
		else:continue
		if mesh is QuadMesh:continue
		# The wick is the light source. The miniature district beyond the
		# arch lies outside the receiver and has no interior occluders.
		if isle and mesh in [kit.meshes.OilTongues,kit.meshes.WindowCity]:continue
		if mode=="drums" and mesh==kit.meshes.SwingLamp:continue
		if not groups.has(mesh):groups[mesh]=[]
		groups[mesh].append_array(poses)
	for mesh in groups:
		geometry(mode+str(manifest.size()),mesh,groups[mesh],manifest)
	if manifest.size()<{"assembly":5,"audience":6,"drums":12}.get(mode,1):
		push_error("Incomplete interior "+mode)
		failed=true
	var output:=FileAccess.open(directory.path_join(mode+".json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(manifest,"",true,true))
	output.close()
	print(mode," groups ",manifest.size())
	stage.free()

func square(area:String) -> void:
	const UPPER=preload("res://mithila/space/borrowed/embassy_set.gd")
	const HOMES=preload("res://mithila/space/borrowed/aftermath_homes.gd")
	const WARD=preload("res://mithila/space/borrowed/ward.gd")
	const COURT=preload("res://mithila/space/borrowed/sundial.gd")
	var stage:=Node3D.new()
	root.add_child(stage)
	var kit:=SETTING.new()
	kit.material.shader=SETTING.FINISH
	kit.material.set_shader_parameter("sunset",.32)
	for path in SETTING.files_for(area):kit.unpack(load(path))
	stage.set_meta("location_scenery",kit)
	var centre:=Vector3.ZERO
	if area=="oldawnings":
		centre.z=-11.
		UPPER.rampart(stage)
		WARD.alley(stage,HOMES.WELL,HOMES.BEAM,HOMES.CLOTH,HOMES.STUDS)
	else:
		var wide:=area=="opentothepeople"
		if wide:centre.z=4.
		COURT.assembly(stage,Vector3.ZERO,wide)
	var models:=scenery_poses(stage,kit)
	var manifest:=[]
	for key:String in models:
		if key.ends_with("Shade") or key=="WardBeam":continue
		var poses:=[]
		for t:Transform3D in models[key]:
			t.origin-=centre
			poses.append(t)
		geometry(key,kit.meshes[key],poses,manifest)
	if area!="oldawnings":
		# The remaining small leaf offerings at the foot of each post
		# use the stage's carved geometry. Omit characters and litter.
		var garland:=stage.get_child(-1) as MeshInstance3D
		if not garland or garland.mesh in kit.meshes.values():
			push_error("Missing leaf offerings")
			failed=true
		else:
			var pose:=garland.transform
			pose.origin-=centre
			geometry("Aisle"+area,garland.mesh,[pose],manifest)
	if not models.has("SquareGate") or not models.has("HarbourTower"):
		push_error("No lower square in "+area)
		failed=true
	var output:=FileAccess.open(directory.path_join(area+".json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(manifest,"",true,true))
	output.close()
	print(area," square groups ",manifest.size())
	stage.free()


func rooftops() -> void:
	# Keep the street in local space. Only the playable version is raised
	# above the forest. Include the bell, silk racks and surrounding city.
	var supply:=SETTING.new()
	for key:String in SETTING.files_for("highlanes"):supply.unpack(load(key))
	supply.material.shader=SETTING.FINISH
	var stage:=Node3D.new()
	root.add_child(stage)
	var street:Node3D=load("res://sets/lanka-street.glb").instantiate()
	stage.add_child(street)
	var course:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/rooftops.json"))
	supply.citadel(stage,false,course.roofs)
	var manifest:=[]
	for band:MeshInstance3D in street.find_children("*","MeshInstance3D",true,false):
		geometry(str(band.name),band.mesh,[band.global_transform],manifest)
	var poses:=scenery_poses(stage,supply)
	for key:String in poses:
		if key!="ClayWicks":geometry(key,supply.meshes[key],poses[key],manifest)
	var output:=FileAccess.open(directory.path_join("roofs.json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(manifest))
	output.close()
	stage.free()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		push_error("Supply an existing output folder")
		quit(1)
		return
	directory=args[0]
	# The dummy renderer returns identity when a MultiMesh transform is
	# read back. Districts pass in the original poses, but the film
	# sets and the orchard extract their groups from the assembled scenes.
	if ("--wedding" in args or "--drums" in args or "--roofs" in args or "--hillside" in args or "--river-banks" in args or "--rain" in args or "--forest" in args or "--square" in args or "--rooms" in args or "--shrine" in args or "--garden" in args or "--films" in args or "--hamlet" in args or "--clearings" in args) and DisplayServer.get_name()=="headless":
		push_error("Instance extraction requires a renderer for instance transforms")
		quit(1)
		return
	if "--wedding" in args:
		film("wedding")
		quit(1 if failed else 0)
		return
	if "--drums" in args:
		interior("drums")
		quit(1 if failed else 0)
		return
	if "--roofs" in args:
		rooftops()
		quit(1 if failed else 0)
		return
	if "--square" in args:
		for place in SETTING.KITS.square:square(place)
		quit(1 if failed else 0)
		return
	if "--rooms" in args:
		for mode in ["audience","seat","desk","couch","petals","assembly"]:
			interior(mode)
		quit(1 if failed else 0)
		return
	if "--shrine" in args:
		shrine()
		quit(1 if failed else 0)
		return
	if "--garden" in args:
		for place in ["orchard","broken"]:
			garden(place)
		quit(1 if failed else 0)
		return
	if "--films" in args:
		for place in ["road","janaka"]:
			film(place)
		quit(1 if failed else 0)
		return
	var cache:={}
	for key in [FILES.KIT,FILES.STONEWORK,FILES.FORESHADE,FILES.SPRAYS,FILES.BOUGH]:
		cache[key]=load(key)
	var districts:=["nandigrama"] if "--hamlet" in args else ["city","court","ayodhya","ford"]
	if "--clearings" in args:districts=SETTING.KITS.forestpass
	if "--hillside" in args:districts=["chitrakuta"]
	if "--river-banks" in args:districts=RIVER_SITES
	if "--forest" in args:districts=["kingofbirds","fallenwheel"]
	if "--rain" in args:districts=["janasthana","trishira","khara","viradha"]
	for place in districts:
		gather(place,cache)
	quit(1 if failed else 0)
