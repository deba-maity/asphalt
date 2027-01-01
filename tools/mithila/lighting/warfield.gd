extends SceneTree

# Extract static field layouts on a dummy renderer. Read each instance
# from the original array, because the headless MultiMesh getter returns
# identities. Compose world transforms after positioning the entire set,
# including the shifted command camp under Suvela.
const SCENERY=preload("res://mithila/space/scenery/setting.gd")
const FIELD=preload("res://mithila/space/borrowed/armyline.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const RIDGE=preload("res://mithila/space/borrowed/suvela.gd")
const WATER=preload("res://mithila/space/borrowed/dawnwater.gd")
const SKIP:=["ArmyInlet","DawnBank","DawnWater","DawnWhite","DawnRose","DawnPads","LaunchJet","LaunchLotus"]
const CASES:=["war-wall","war-tents","war-camp","war-dawn","war-suvela","war-front","war-watch"]
var folder:String
var seen:={}
var failed:=false

class FieldKit extends SCENERY:
	var entries:={}
	func prop(parent:Node3D,key:String,at:Vector3,yaw:=.0,size:=1.) -> MeshInstance3D:
		var obj:=super.prop(parent,key,at,yaw,size)
		entries[obj]=[key,[Transform3D.IDENTITY]]
		return obj

	func group(parent:Node3D,key:String,poses:Array) -> MultiMeshInstance3D:
		var obj:=super.group(parent,key,poses)
		entries[obj]=[key,poses]
		return obj

func _initialize() -> void:
	run.call_deferred()

func fail(message:String) -> void:
	failed=true
	push_error(message)

func export_mesh(key:String,mesh:Mesh,elevation:float) -> void:
	# These kits use one indexed surface per model. Flat and animated
	# contacts are painted separately and do not occlude the ground.
	if seen.has(key):return
	var arrays:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	if elevation!=.0:
		for j in vertices.size():vertices[j].y+=elevation
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if mesh.get_surface_count()!=1 or indices.is_empty() or indices.size()%3!=0:
		fail("Invalid surface "+key)
		return
	var f:=FileAccess.open(folder.path_join(key+".tri"),FileAccess.WRITE)
	if not f:
		fail("Cannot write "+key)
		return
	f.store_32(vertices.size())
	f.store_32(indices.size())
	f.store_buffer(vertices.to_byte_array())
	f.store_buffer(indices.to_byte_array())
	f.close()
	seen[key]=true

func collect(kit:FieldKit,kind:String) -> void:
	var stage:=Node3D.new()
	root.add_child(stage)
	stage.set_meta("location_scenery",kit)
	if kind in ["war-front","war-watch"]:YARD.first_line(stage)
	elif kind!="war-tents":YARD.rampart(stage)
	if kind in ["war-tents","war-camp","war-watch"]:YARD.camp(stage)
	if kind=="war-tents":FIELD.outer_camp(stage)
	if kind=="war-suvela":RIDGE.grow(stage)
	if kind=="war-dawn":WATER.shore(stage,Vector3(.0,.0,-12.),ShaderMaterial.new())
	if FIELD.layout(stage)!=kind:fail("Mismatched layout "+kind)
	save_stage(kit,stage,kind)

func landing(kit:FieldKit) -> void:
	const COURT=preload("res://mithila/space/borrowed/launchcourt.gd")
	var stage:=Node3D.new()
	root.add_child(stage)
	COURT.court(kit,stage,ShaderMaterial.new())
	COURT.FLY.ship(kit,stage,COURT.SHIP)
	save_stage(kit,stage,"launchcourt")

func orchard(kit:FieldKit) -> void:
	const WALK=preload("res://mithila/space/borrowed/homegrove.gd")
	var library:Resource=load("res://mithila/space/art/kosala-craft.res")
	var stage:=Node3D.new()
	root.add_child(stage)
	WALK.shared(kit,stage)
	WALK.plant(kit,stage,ShaderMaterial.new())
	for key:String in ["ForestPlinth","WovenGables","LeafToran"]:
		kit.prop(stage,key,WALK.COTTAGE)
	for part:String in WALK.CRAFT:
		var key:="cottage_"+part
		kit.meshes[key]=library.get_meta(part)
		kit.prop(stage,key,WALK.COTTAGE+WALK.mark(part))
	save_stage(kit,stage,"homegrove")

func mooring(kit:FieldKit) -> void:
	var stage:=Node3D.new()
	root.add_child(stage)
	preload("res://mithila/space/borrowed/oldport.gd").build(kit,stage)
	save_stage(kit,stage,"old-mooring")

func glider(kit:FieldKit) -> void:
	const AIR=preload("res://mithila/space/borrowed/highbanks.gd")
	const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
	var district:={"scenery":kit,"terraces":{"grove":{"canopy":ShaderMaterial.new()}}}
	for key:String in AIR.FLATS:
		var stage:=Node3D.new()
		root.add_child(stage)
		var sky:=SEA.new()
		var surface:=sky.build(stage,.28,false,AIR.WATER)
		# Work in the local reference frame of the raised ocean. Only the
		# fixed architecture casts into this map; the moving court and the
		# messenger continue to cast their own silhouettes in the shader.
		surface.position=Vector3.ZERO
		AIR.new().setup(sky,district,key)
		save_stage(kit,stage,AIR.FLATS[key])

func save_stage(kit:FieldKit,stage:Node3D,kind:String) -> void:
	var poses:={}
	for node:Node3D in kit.entries:
		var key:String=kit.entries[node][0]
		if key in SKIP or key.ends_with("Shade"):continue
		# Pushpaka is modelled around the deck. Rebase the hull and
		# stairs before the tracer rejects triangles under local zero.
		var rise:=node.global_position.y if key.begins_with("Pushpaka") else .0
		export_mesh(key,kit.meshes[key],rise)
		if not poses.has(key):poses[key]=[]
		for local:Transform3D in kit.entries[node][1]:
			var t:=node.global_transform*local
			t.origin.y-=rise
			var values:=[]
			for v:Vector3 in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
				values.append_array([v.x,v.y,v.z])
			if values in poses[key]:fail("Coincident "+key+" in "+kind)
			poses[key].append(values)
	var labels:=poses.keys()
	labels.sort()
	var data:=[]
	var count:=0
	for key:String in labels:
		count+=poses[key].size()
		data.append([key,poses[key]])
	var manifest:=FileAccess.open(folder.path_join(kind+".json"),FileAccess.WRITE)
	if not manifest or count<28:
		fail("Invalid placements for "+kind)
	else:
		manifest.store_string(JSON.stringify(data,"",true,true))
		manifest.close()
	print(kind," ",poses.size()," models, ",count," placements")
	kit.entries.clear()
	stage.free()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		fail("Supply an existing output folder")
		quit(1)
		return
	folder=args[0]
	var kit:=FieldKit.new()
	var location:=args[1] if args.size()>1 else ""
	var kits:=["armyline","rampart","bivouac","dawnwater","suvela"]
	match location:
		"launchcourt":kits=["launchcourt","vessel","orchard","citadel"]
		"homegrove":kits=["homegrove","gurukula","orchard","ashram"]
		"old-mooring":kits=["oldport","flotilla"]
		"glider":kits=["village","estuary","citadel","vista","orchard","homecoast","kishkindha","ridgetown","remembrance","ashram","homedelta","riverbank"]
	for key in kits:
		kit.unpack(load(SCENERY.DIRECTORY+key+".glb"))
	kit.material.shader=SCENERY.FINISH
	kit.material.set_shader_parameter("sunset",.0)
	kit.street_floor=ShaderMaterial.new()
	match location:
		"launchcourt":landing(kit)
		"homegrove":orchard(kit)
		"old-mooring":mooring(kit)
		"glider":glider(kit)
		_:
			for label:String in CASES:collect(kit,label)
	quit(1 if failed else 0)
