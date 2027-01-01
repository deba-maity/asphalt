extends SceneTree

# Run in a prepared Godot project with --headless --script orchard.gd
# -- <folder> [site]. Collect permanent scenery for the recorded stage.
# Swaying shoots, obstacles, company markers, offerings, falling combs
# and water never cast permanent shade.
const SCENERY="res://mithila/space/scenery/"
const SOFT:=["BloomSpray","MahuaCrown","OrchardArmCrown","ShyamaCrown","CassiaFlowers"]
const SETS:={
	"honey-run":["honeygrove"],
	"column-road":["southrange","ridgetown","banyan"],
	"pampa-shore":["pampaedge","banyan"],
	"watcher-road":["watchers","southsage","banyan","ashram"],
	"sage-path":["forestwatch","watchford","ashram"],
	"rain-track":["rainroad","ashram","woodland"],
	"thorn-road":["thornway","banyan"],
	"silk-road":["anasuya","ashram","mandakini","kadali"],
	"five-figs":["figbank"],
	"vigil-path":["shabari","banyan","ashram"]}

# Keep the original transforms when building a MultiMesh. The headless
# rendering server drops them if they are read back after construction.
class Register:
	var sites:={}
	var material:=ShaderMaterial.new()
	var site_maps:={}
	func leaves_in_view() -> ShaderMaterial:return material
	func on_ground(_stage,key,places) -> void:
		var poses:=[]
		for v:Vector4 in places:
			poses.append(Transform3D(Basis(Vector3.UP,v.z).scaled(Vector3.ONE*v.w),Vector3(v.x,.0,v.y)))
		remember(key,poses)
	func remember(key:String,poses:Array) -> void:
		if not sites.has(key):sites[key]=[]
		sites[key].append_array(poses)
	func group(stage,key,poses) -> MultiMeshInstance3D:
		remember(key,poses)
		var holder:=MultiMeshInstance3D.new()
		stage.add_child(holder)
		return holder
	func prop(stage,key,p,yaw:=.0,size:=1.) -> MeshInstance3D:
		remember(key,[Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),p)])
		var holder:=MeshInstance3D.new()
		stage.add_child(holder)
		return holder

func march(folder:String,register:Register,stage:Node3D,w:Dictionary) -> void:
	load("res://mithila/space/borrowed/south_pass.gd").build(w,stage)
	# The five existing trail trees are placed separately by traces.gd.
	# Their timber already casts a mesh shadow. Add just the leaf canopy.
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
	for item:Array in source.areas.southmarch.trail:
		if item[0]!="sal":continue
		var yaw:float=item[3] if item.size()>3 else .0
		register.prop(stage,"ShyamaCrown",Vector3(item[1],.0,item[2]),yaw)
	var track=load("res://mithila/space/borrowed/column_track.gd")
	var points:={"rocks":track.BLOCK,"pinches":track.NARROWS}
	for mode in ["vanguard","detour","rear"]:
		var line:Curve3D=track.route(mode)
		var length:=line.get_baked_length()
		var count:=ceili(length/1.116)
		var route:=[]
		for i in count+1:
			var s:=length*i/count
			var p:Vector3=track.station(line,s)
			var n:Vector3=track.station(line,s,1.)-p
			route.append([s,p.x,p.z,n.x,n.z])
		points[mode]=route
	var file:=FileAccess.open(folder.path_join("column-road-travel.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(points,"",true,true))
	file.close()

func vigil(register:Register,stage:Node3D,w:Dictionary) -> void:
	var location=load("res://mithila/space/borrowed/vigil.gd")
	location.build(w,stage)
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
	# Timber, roof and wall panels already cast a mesh shadow. Collect the
	# crown, raised earthen footing and woven trim from the GLB kits.
	for item:Array in source.areas.matanga.trail:
		if item[0]!="sal":continue
		var p:Vector3=location.boundary(Vector3(item[1],.0,item[2]))
		register.prop(stage,"ShyamaCrown",p,.0,.431)
	for hut:Array in source.areas.matanga.houses:
		for key in ["ForestPlinth","WovenGables","LeafToran"]:
			register.prop(stage,key,Vector3(hut[0],.0,hut[1]))

func lake(register:Register,stage:Node3D,w:Dictionary) -> void:
	var edge=load("res://mithila/space/borrowed/pampa_edge.gd")
	edge.land(w,stage)
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
	for item:Array in source.areas.pampalake.trail:
		if item[0]!="sal":continue
		var p:Vector3=edge.sal(Vector3(item[1],.0,item[2]))
		register.prop(stage,"ShyamaCrown",p)

func hermitage(register:Register,stage:Node3D,w:Dictionary) -> void:
	load("res://mithila/space/dandaka/giftporch.gd").build(w,stage)
	# Exclude Jatayu's moving supports and the islands beyond the atlas.
	load("res://mithila/space/dandaka/roost.gd").trees(w,stage)
	load("res://mithila/space/dandaka/riverwatch.gd").landmarks(w,stage)
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/dandaka-ways.json"))
	for hut:Array in source.areas.agastya.houses:
		for key in ["ForestPlinth","WovenGables","LeafToran"]:
			register.prop(stage,key,Vector3(hut[0],.0,hut[1]))

func silk(register:Register,stage:Node3D,w:Dictionary) -> void:
	load("res://mithila/space/dandaka/anasuya.gd").build(w,stage)
	load("res://mithila/space/kosala/mandakini_bank.gd").build(register,{"root":stage},"atri")
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/dandaka-ways.json"))
	for hut:Array in source.areas.atri.houses:
		for key in ["ForestPlinth","WovenGables","LeafToran"]:
			register.prop(stage,key,Vector3(hut[0],.0,hut[1]))

func forest(register:Register,stage:Node3D,w:Dictionary) -> void:
	# No transient crops, gates or flickering guidance lamps in this map.
	load("res://mithila/space/dandaka/forestwatch.gd").build(w,stage)
	register.prop(stage,"WatchShore",Vector3(-31.,.0,-16.))
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/dandaka-ways.json"))
	for hut:Array in source.areas.dandaka.houses:
		for key in ["ForestPlinth","WovenGables","LeafToran"]:
			register.prop(stage,key,Vector3(hut[0],.0,hut[1]))

func refuge(register:Register,stage:Node3D,w:Dictionary) -> void:
	# The flooded crossings have independent shadows. Keep the pivoted
	# perch and the short seated conversation out of the walking map.
	load("res://mithila/space/dandaka/rainroad.gd").build(w,stage)
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/dandaka-ways.json"))
	for hut:Array in source.areas.torrent.houses:
		for key in ["ForestPlinth","WovenGables"]:
			register.prop(stage,key,Vector3(hut[0],.0,hut[1]))

func ravine(register:Register,stage:Node3D,w:Dictionary) -> void:
	# The moving branches and release fire are temporary. Trace the
	# cliff, foliage, ford, both broken limbs and the paired sal crowns.
	var bank=load("res://mithila/space/borrowed/thornway.gd")
	bank.build(w,stage)
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
	for item:Array in source.areas.longarms.trail:
		if item[0]=="sal":
			register.prop(stage,"ShyamaCrown",Vector3(item[1],.0,item[2]),.0,.431)
		elif item[0]=="branch":
			var p:Vector3=bank.fall_site(item[1])
			for key in ["FallenSprig","FallenSprigLeaves"]:register.prop(stage,key,p,item[3])

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		push_error("Supply a geometry output folder")
		quit(1)
		return
	var root_path:=args[0]
	var site:=args[1] if args.size()>1 else "honey-run"
	if not SETS.has(site):
		push_error("Unknown ground map "+site)
		quit(1)
		return
	var register:=Register.new()
	var models:=Node3D.new()
	var pieces:={}
	for kit:String in SETS[site]:
		var part:Node3D=load(SCENERY+kit+".glb").instantiate()
		models.add_child(part)
		for body:MeshInstance3D in part.find_children("*","MeshInstance3D",true,false):
			pieces[str(body.name)]=body.mesh
	var stage:=Node3D.new()
	var w:={"district":{"scenery":register,"ground":register.material},
		"view":{"stage_branches":null,"pigments":{"sunset":.0}},"props":register}
	match site:
		"column-road":march(root_path,register,stage,w)
		"vigil-path":vigil(register,stage,w)
		"pampa-shore":lake(register,stage,w)
		"watcher-road":hermitage(register,stage,w)
		"sage-path":forest(register,stage,w)
		"rain-track":refuge(register,stage,w)
		"thorn-road":ravine(register,stage,w)
		"silk-road":silk(register,stage,w)
		# The cottage is built during the scene and not every scene
		# includes the five central trees. Light only the permanent bank.
		"five-figs":load("res://mithila/space/dandaka/figbank.gd").land(w,stage)
		"honey-run":load("res://mithila/space/borrowed/honey_garden.gd").populate(w,stage)
	var manifest:=[]
	var count:=0
	for key:String in register.sites:
		if key.ends_with("Shade") or key in ["HoneyLane","FordFall","WildSpring","SeaTooth","VigilMandala"]:continue
		if key in ["OxbowWater","MilletLand","FaultBrook","FaultSpray","RillWater"]:continue
		var mesh:Mesh=pieces[key]
		var data:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		if mesh.get_surface_count()!=1 or indices.is_empty() or indices.size()%3!=0:
			push_error("Invalid "+site+" mesh "+key)
			quit(1)
			return
		# facets.py attenuates a ray through a porous leaf cluster.
		var label:=key+"Leaves" if key in SOFT else key
		var out:=FileAccess.open(root_path.path_join(label+".tri"),FileAccess.WRITE)
		out.store_32(points.size())
		out.store_32(indices.size())
		out.store_buffer(points.to_byte_array())
		out.store_buffer(indices.to_byte_array())
		out.close()
		var entries:=[]
		for pose:Transform3D in register.sites[key]:
			var values:=[]
			for point:Vector3 in [pose.basis.x,pose.basis.y,pose.basis.z,pose.origin]:
				values.append_array([point.x,point.y,point.z])
			entries.append(values)
		count+=entries.size()
		manifest.append([label,entries])
	var file:=FileAccess.open(root_path.path_join(site+".json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"",true,true))
	file.close()
	models.free()
	stage.free()
	print(site," models ",manifest.size(),", instances ",count)
	var complete:=false
	match site:
		"column-road":complete=count>100 and manifest.size()==15
		"vigil-path":complete=count==20 and manifest.size()==10
		"pampa-shore":complete=count==15 and manifest.size()==6
		"watcher-road":complete=count==30 and manifest.size()==18
		"sage-path":complete=count==133 and manifest.size()==27
		"rain-track":complete=count==39 and manifest.size()==12
		"thorn-road":complete=count==45 and manifest.size()==14
		"silk-road":complete=count==89 and manifest.size()==20
		"five-figs":complete=count==28 and manifest.size()==5
		"honey-run":complete=count>24 and manifest.size()==7
	quit(0 if complete else 1)
