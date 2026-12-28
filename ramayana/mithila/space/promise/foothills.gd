extends RefCounted

# A continuous strip of valley floor, wooded spurs and eroded ridges.
# Vertices stay in world space when the player crosses the riverbank.
const TERRAIN=preload("res://mithila/space/promise/foothills.gdshader")
const SKYLINE=preload("res://mithila/space/promise/skyline.gd")
const RADII:=[29.,33.,38.,44.,51.,60.,68.,78.,86.,93.,98.,106.,114.,124.,135.,149.,161.,175.,188.,203.,219.,234.,247.]
const HEIGHTS:=[-2.,-.43,.36,2.1,4.6,3.1,1.8,2.5,4.,7.1,10.5,12.4,9.3,6.6,8.7,13.,18.,21.,17.,19.,26.,30.,19.]
const FAR:=283.
static var terrain:Dictionary={}
static var copses:Dictionary={}

# Distance above the low foothill profile depends on the region. The
# wide playable districts share a 158 by 188 metre ground mesh. The first
# two terrain rings tuck underneath its boundary, beyond the walkable path.
const RELIEF:={"ford":.74,"sarayu":.52,"tamasa":.66,"ganga":.61,"vatsa":.84,"yamuna":.82,"ridge":1.67,"rain":1.14,"saket":.63,"kosala":.58,"mithila":.64,"lanka":1.05,"peaks":2.26,"coast":.74}
const MOUNTAINS:=["malaya","northridge","himalaya","medicine","peakroad","highstorm","herbcrest","homebeacons"]
const FORTRESS:=["citygate","highlanes","nightwatch","silentbough","sitasring","unbrokenbough","brahmastra","islandcourt","fireescape","groveagain","wallwatch","suvela","valisson","lastterms","fourfronts","arrowcoils","wingsatnight","brothergate","drumsbelow","stonepath","liftedking","thunderbolt","lastsons","wreckwatch","firstlight","westsally","swordroad","ashenflank","eightbells","lanternroad","secondcall","returningbreath","fortheson","indrascar","wingsanswered","theturn","braceletofwar","standardsoflanka","nootherarmy","thricearound","weaponofbrahma","lastbrother","southbier","oldawnings","wateroflanka","agroverevisited","opentothepeople","whatsitasaid","thefallenrise"]
const OPEN_WATER:=["skywar","saltcliff","sampati","mahendra","openwater","mainaka","surasa","simhika","landfall","arishta","northbound","southmarch","fivefigures","threewatches","nalasline","stonecauseway","splitwater","tidemark","bridgehead","malaya","northridge","himalaya","medicine","peakroad","highstorm","herbcrest","homebeacons","returningtide","pushpaka","holyroad"]

static func region_for(area:String,layout:Dictionary) -> String:
	if area=="ford":return "ford"
	if area in FORTRESS:return "lanka"
	if area in MOUNTAINS:return "peaks"
	if area in ["skywar","pushpaka","holyroad"]:return "ridge"
	if area in OPEN_WATER:return "coast"
	var id:=str(layout.get("lightmap","")).trim_prefix("kosala-")
	if area in ["city","court","vigil"] and id.is_empty():return "mithila"
	return id if id in RELIEF else ""

static func surface(detail:int,region:="") -> ArrayMesh:
	var key:=region+str(detail)
	if terrain.has(key):return terrain[key]
	var broad:=region!="" and region!="palace"
	var relief:=float(RELIEF.get(region,1.))
	var size:int=[128,216,320][detail]
	var noise:=FastNoiseLite.new()
	noise.seed=1764+int(RELIEF.keys().find(region)+1)*413
	noise.frequency=.021
	noise.fractal_octaves=4
	noise.fractal_gain=.47
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var points:=PackedVector3Array()
	var indices:=PackedInt32Array()
	for ring in RADII.size():
		var r:float=RADII[ring]
		for j in size:
			var a:=TAU*float(j)/size
			var ray:=Vector2(cos(a),sin(a))
			var edge:=minf(79./maxf(absf(ray.x),.001),94./maxf(absf(ray.y),.001))
			var radius:=r if not broad else edge+(r-34.)*.86
			var u:=ray*radius
			var contour:=noise.get_noise_2d(u.x*.48,u.y*.48)
			var rock:=absf(noise.get_noise_2d(u.x*1.43,u.y*1.43))
			var drift:=noise.get_noise_2d(u.x*.58+63.,u.y*.58-12.)*r*.116
			var y:float=HEIGHTS[ring]+smoothstep(34.,90.,r)*r*(.107*contour-.052*rock)
			# Keep the approach to the city and its towers open.
			var city:=smoothstep(.09,.64,ray.dot(Vector2(-.64,-.768)))
			if r<90.:y=lerpf(y,-1.25,city*(1.-smoothstep(69.,90.,r)))
			if broad:
				# Leave a low saddle at the two ends of the waterway.
				var valley:=.43+.57*smoothstep(.03,.71,absf(ray.y))
				var ridge:float=HEIGHTS[ring]+r*(.13*contour-.067*rock)
				y=lerpf(HEIGHTS[ring],ridge*relief*valley,smoothstep(34.,76.,r))
				drift*=smoothstep(35.,87.,r)
				if region=="coast":
					# A strait instead of a bowl. Leave both ends below
					# sea level so the bridge and flight paths stay clear.
					y=lerpf(-4.5,y,smoothstep(.59,.89,absf(ray.x)))
			var p:=ray*(radius+drift)
			points.append(Vector3(p.x,y,p.y))
			if ring==0:continue
			var l:=(ring-1)*size+j
			var n:=(ring-1)*size+(j+1)%size
			indices.append_array(PackedInt32Array([l,l+size,n,n,l+size,n+size]))
	# Tangents across neighbouring samples smooth the ridges at phone
	# quality. Keep a continuous normal where the circle closes.
	var normals:=PackedVector3Array()
	normals.resize(points.size())
	for ring in RADII.size():
		var row:=ring*size
		var near_row:=maxi(0,ring-1)*size
		var far_row:=mini(RADII.size()-1,ring+1)*size
		for j in size:
			var side:=points[row+(j+1)%size]-points[row+(j+size-1)%size]
			var outward:=points[far_row+j]-points[near_row+j]
			var n:=side.cross(outward)
			normals[row+j]=(n if n.y>=.0 else -n).normalized() if n.length_squared()>.00001 else Vector3.UP
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	terrain[key]=mesh
	return mesh

# Root the trees on the same slopes seen from the riverbank. The other
# side of the valley stays open for the palace, towers and river.
static func bank_poses(detail:int,kind:int) -> Array[Transform3D]:
	var poses:Array[Transform3D]=[]
	var ground:PackedVector3Array=surface(detail).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var size:=int(ground.size()/float(RADII.size()))
	var rng:=RandomNumberGenerator.new()
	rng.seed=568149+kind*601
	var total:int=[66,96,128][detail] if kind==0 else [124,168,214][detail]
	for i in total:
		var ring:int=[3,4,4,5,6,7,9][rng.randi_range(0,6)] if kind==0 else [2,3,4,5][rng.randi_range(0,3)]
		var az:=rng.randf_range(-1.20,2.944)
		var index:=posmod(roundi(az*size/TAU),size)
		var foot:=ground[ring*size+index]
		var patch:=.5+.5*sin(az*8.12+.93*ring)
		var tall:=rng.randf_range(.53,1.02)*(.78+.4*patch)
		var width:=tall*rng.randf_range(.93,1.41)
		if kind==1:
			tall=1.39+rng.randf_range(.0,1.26)
			width=tall*rng.randf_range(1.05,1.54)
		var pose:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,tall,width))
		foot+=Vector3(rng.randf_range(-.84,.84),-.58,rng.randf_range(-.91,.91))
		poses.append(Transform3D(pose,foot))
	return poses

static func road_woods(detail:int) -> Array[MultiMesh]:
	if copses.has(detail):return copses[detail]
	var models:=preload("res://mithila/space/promise/woodline.gd").new().forms()
	var layers:Array[MultiMesh]=[]
	for kind in 2:
		var mass:=MultiMesh.new()
		mass.transform_format=MultiMesh.TRANSFORM_3D
		mass.use_custom_data=true
		mass.use_colors=true
		mass.mesh=models[kind]
		var poses:=bank_poses(detail,kind)
		mass.instance_count=poses.size()
		for i in poses.size():
			var at:=poses[i].origin
			var patch:=.5+.5*sin(at.x*.77+at.z*.31)
			mass.set_instance_transform(i,poses[i])
			mass.set_instance_color(i,Color.WHITE)
			mass.set_instance_custom_data(i,Color(.0,.5+.49*cos(i*1.27),.18+.581*patch,float(i%2)))
		layers.append(mass)
	copses[detail]=layers
	return layers

static func plant_bank(hills:MeshInstance3D,quality:int,canopy:ShaderMaterial) -> void:
	var woods:=road_woods(quality)
	for kind in woods.size():
		var stand:=MultiMeshInstance3D.new()
		stand.name="RiverWoods"+str(kind)
		stand.multimesh=woods[kind]
		stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stand.material_override=canopy
		hills.add_child(stand)

static func install(parent:Node3D,camera:Camera3D,quality:int,region:="",sunset:=.0) -> MeshInstance3D:
	var hills:=MeshInstance3D.new()
	hills.name="VidehaFoothills"
	hills.mesh=surface(quality,region)
	hills.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=TERRAIN
	mat.set_shader_parameter("dusk",sunset)
	mat.set_shader_parameter("district",not region.is_empty())
	mat.set_shader_parameter("snow",region=="peaks")
	mat.set_shader_parameter("coast",region=="coast")
	hills.material_override=mat
	parent.add_child(hills)
	if not region.is_empty():SKYLINE.install(hills,region,quality,sunset)
	camera.far=maxf(camera.far,FAR if region.is_empty() else 445.)
	return hills

static func detail_for(hills:MeshInstance3D,quality:int,region:String) -> void:
	hills.mesh=surface(quality,region)
	if region.is_empty():
		for kind in 2:
			var stand:=hills.get_node_or_null("RiverWoods"+str(kind)) as MultiMeshInstance3D
			if stand:stand.multimesh=road_woods(quality)[kind]
		return
	var group:=hills.get_node_or_null("DistantScenery") as MeshInstance3D
	if group:group.mesh=SKYLINE.mesh_for(region,quality)
