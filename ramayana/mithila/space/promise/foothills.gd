extends RefCounted

# A continuous strip of valley floor, wooded spurs and eroded ridges.
# Vertices stay in world space when the player crosses the riverbank.
const TERRAIN=preload("res://mithila/space/promise/foothills.gdshader")
const SKYLINE=preload("res://mithila/space/promise/skyline.gd")
const RADII:=[29.,33.,38.,44.,51.,60.,68.,78.,86.,93.,98.,106.,114.,124.,135.,149.,161.,175.,188.,203.,219.,227.,234.,247.]
const HEIGHTS:=[-2.,-.43,.36,2.1,4.6,3.1,1.8,2.5,4.,7.1,10.5,12.4,9.3,6.6,8.7,13.,18.,21.,17.,19.,26.,27.8,30.,19.]
const FAR:=283.
static var terrain:Dictionary={}
static var copses:Dictionary={}

# Distance above the low foothill profile depends on the region. The
# wide playable districts share a 158 by 188 metre ground mesh. The first
# two terrain rings tuck underneath its boundary, beyond the walkable path.
const RELIEF:={"ford":.74,"sarayu":.52,"tamasa":.66,"ganga":.61,"vatsa":.84,"yamuna":.82,"ridge":1.67,"rain":1.14,"saket":.63,"kosala":.58,"mithila":.64,"lanka":1.05,"peaks":2.26,"coast":.74,"siege":1.05}
const MOUNTAINS:=["malaya","northridge","himalaya","medicine","peakroad","highstorm","herbcrest","homebeacons"]
const FORTRESS:=["citygate","highlanes","nightwatch","silentbough","sitasring","unbrokenbough","brahmastra","islandcourt","fireescape","groveagain","swordroad","oldawnings","agroverevisited","opentothepeople","whatsitasaid"]
const OPEN_WATER:=["saltcliff","sampati","mahendra","openwater","mainaka","surasa","simhika","landfall","arishta","northbound","southmarch","fivefigures","threewatches","nalasline","stonecauseway","splitwater","tidemark","bridgehead"]
const INLAND:=["vatsa-inland","tamasa-inland"]
# Irregular divides and lower connecting cols in the Himalayan basin.
# The first and last rise meet without a visible seam at east.
const SUMMITS:=[Vector2(.0,.371),Vector2(.216,.811),Vector2(.369,.264),
	Vector2(.93,.517),Vector2(1.274,.131),Vector2(1.56,.203),
	Vector2(1.753,.754),Vector2(2.115,.157),Vector2(2.716,.863),
	Vector2(2.966,.343),Vector2(3.387,.743),Vector2(3.58,.638),
	Vector2(3.748,.217),Vector2(4.082,.536),Vector2(4.374,.913),
	Vector2(4.639,.376),Vector2(4.813,.321),Vector2(5.07,.918),
	Vector2(5.309,.637),Vector2(5.531,.289),Vector2(5.892,.798),
	Vector2(TAU,.371)]

static func divides(angle:float) -> float:
	for i in range(1,SUMMITS.size()):
		var b:Vector2=SUMMITS[i]
		if angle>b.x:continue
		var a:Vector2=SUMMITS[i-1]
		var t:=inverse_lerp(a.x,b.x,angle)
		return lerpf(a.y,b.y,t)
	return SUMMITS[0].y

static func region_for(area:String,layout:Dictionary) -> String:
	if area=="ford":return "ford"
	if area in preload("res://mithila/space/scenery/setting.gd").KITS.armyline:return "siege"
	if area in FORTRESS:return "lanka"
	if area in MOUNTAINS:return "peaks"
	if area in ["skywar","pushpaka","holyroad"]:return "ridge"
	if area in OPEN_WATER:return "coast"
	var id:=str(layout.get("lightmap","")).trim_prefix("kosala-")
	if area in ["city","court","vigil"] and id.is_empty():return "mithila"
	# Several forest arenas reuse the Ganga tributary maps, without the
	# long end meshes. Keep both ends of those clearings enclosed.
	if id in ["vatsa","tamasa"] and area not in preload("res://mithila/space/scenery/setting.gd").KITS.riparian:
		return id+"-inland"
	return id if id in RELIEF else ""

static func surface(detail:int,region:="") -> ArrayMesh:
	var key:=region+str(detail)
	if terrain.has(key):
		var cached:ArrayMesh=terrain[key]
		terrain.erase(key)
		terrain[key]=cached
		return cached
	var broad:=region!="" and region!="palace"
	var base:=region.trim_suffix("-inland")
	var relief:=float(RELIEF.get(base,1.))
	var channel:Vector2=SKYLINE.CHANNELS.get(region,Vector2.ZERO)
	var size:int=[128,216,320][detail]
	var noise:=FastNoiseLite.new()
	noise.seed=1764+int(RELIEF.keys().find(base)+1)*413
	noise.frequency=.021
	noise.fractal_octaves=4
	noise.fractal_gain=.47
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var points:=PackedVector3Array()
	var indices:=PackedInt32Array()
	# Warp three distinct ridgelines around each valley. A shared azimuth
	# field connects the steepest ribs to their lower spurs across rings.
	var ribs:=PackedFloat32Array()
	var cuts:=PackedFloat32Array()
	var last_radius:=PackedFloat32Array()
	last_radius.resize(size)
	for j in size:
		var azimuth:=TAU*float(j)/size
		var axis:=Vector2(cos(azimuth),sin(azimuth))
		var chain:=noise.get_noise_2d(axis.x*188.+71.,axis.y*188.-173.)
		var fold:=absf(noise.get_noise_2d(axis.x*711.+72.,axis.y*711.+141.))
		ribs.append(smoothstep(-.49,.51,chain)*(1.-.81*fold))
		cuts.append(fold)
	# One dominant shoulder either side of a summit. Use the same angular
	# width for all three mesh densities, including the smallest landscape.
	var span:=maxi(1,roundi(.0087*size))
	var folds:=ribs.duplicate()
	for j in size:
		ribs[j]=.53*folds[j]+.31*folds[(j+span)%size]+.16*folds[(j+size-span)%size]
	for ring in RADII.size():
		var r:float=RADII[ring]
		var crest:=smoothstep(122.,175.,r)*(1.-smoothstep(175.,205.,r))
		var high:=smoothstep(188.,232.,r)*(1.-smoothstep(234.,247.,r))
		for j in size:
			var a:=TAU*float(j)/size
			var ray:=Vector2(cos(a),sin(a))
			var edge:=minf(79./maxf(absf(ray.x),.001),94./maxf(absf(ray.y),.001))
			var radius:=r if not broad else edge+(r-34.)*.86
			var u:=ray*radius
			var contour:=noise.get_noise_2d(u.x*.48,u.y*.48)
			var rock:=absf(noise.get_noise_2d(u.x*1.43,u.y*1.43))
			var drift:=noise.get_noise_2d(u.x*.58+63.,u.y*.58-12.)*r*.116
			var spine:=ribs[j]
			var ridge_height:=crest*(13.*spine-6.*cuts[j])+high*(23.*spine-4.*rock)
			var y:float=HEIGHTS[ring]+smoothstep(34.,90.,r)*r*(.107*contour-.052*rock)
			# Keep the approach to the city and its towers open.
			var city:=smoothstep(.09,.64,ray.dot(Vector2(-.64,-.768)))
			if r<90.:y=lerpf(y,-1.25,city*(1.-smoothstep(69.,90.,r)))
			if broad:
				# Leave a low saddle at the two ends of the waterway.
				var valley:=.43+.57*smoothstep(.03,.71,absf(ray.y))
				if region in ["peaks","ridge","rain"]:valley=.61+.39*valley
				var ridge:float=HEIGHTS[ring]+r*(.13*contour-.067*rock)+ridge_height
				if region=="peaks":
					var ice:=divides(fposmod(a+.127*crest-.053*spine,TAU))
					# Separate the inner moraine from the higher divide.
					# Oblique folds join the front and rear over the col.
					var serration:=.042*r*contour-.026*r*rock
					var shoulder:=high*ice+crest*(1.-ice)*.661
					var cap:=lerpf(.626,1.,ice)
					ridge=HEIGHTS[ring]*cap+serration+11.41*shoulder
					ridge+=ridge_height*(.443+.379*ice)+high*6.739*ice
					ridge-=maxf(.0,1.-absf(r-175.)*.026)*4.66
					drift*=.817
				y=lerpf(HEIGHTS[ring],ridge*relief*valley,smoothstep(34.,76.,r))
				drift*=smoothstep(35.,87.,r)
				if region=="coast":
					# Both openings continue below the lowest sea.
					# The South March bluff looks out over y = -5.27 m.
					y=lerpf(-7.68,y,smoothstep(.59,.89,absf(ray.x)))
				elif region=="siege" and ray.y>.0:
					# Continue the strait behind Suvela. The dark stacks
					# beyond the causeway stand in open water.
					y=lerpf(y,-4.9,smoothstep(.352,.691,ray.y))
			else:
				y+=.57*ridge_height
			# Limit the warp per ray. Per-ring noise alone can let the back of
			# a cliff fold forward through its own front face.
			if ring>0:
				var gap:float=(r-RADII[ring-1])*(.86 if broad else 1.)
				radius=clampf(radius+drift,last_radius[j]+.34*gap,last_radius[j]+1.66*gap)
			else:radius+=drift
			last_radius[j]=radius
			var p:=ray*radius
			if channel!=Vector2.ZERO:
				# The 3D riverbanks narrow past the crossing and meet in a
				# bend. Keep this second hill under the water up to the bend.
				var gap:=maxf(channel.x-p.y,p.y-channel.y)
				var cut:=1.-smoothstep(.17,7.83,gap)
				cut*=1.-smoothstep(135.,153.,absf(p.x))
				y=lerpf(y,-1.47,cut)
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
	mesh.set_meta("ring_width",size)
	# Release only our oldest cache reference. Live districts and their
	# transition shots keep owning the exact meshes installed on them.
	if terrain.size()>=4:terrain.erase(terrain.keys()[0])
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
	mat.set_shader_parameter("stone",preload("res://mithila/space/art/earth.webp"))
	mat.set_shader_parameter("dusk",sunset)
	mat.set_shader_parameter("district",not region.is_empty())
	mat.set_shader_parameter("snow",region=="peaks")
	mat.set_shader_parameter("coast",region=="coast")
	hills.material_override=mat
	parent.add_child(hills)
	if not region.is_empty():
		var group:=SKYLINE.install(hills,region,quality,sunset)
		mat.set_shader_parameter("local_court",region=="palace")
		if group.mesh.has_meta("bluffshade"):
			mat.set_shader_parameter("bluffshade",group.mesh.get_meta("bluffshade"))
	camera.far=maxf(camera.far,FAR if region.is_empty() else 445.)
	return hills

static func set_dusk(hills:MeshInstance3D,dusk:float) -> void:
	if not is_instance_valid(hills):return
	hills.material_override.set_shader_parameter("dusk",dusk)
	for layer in hills.get_children():
		if layer is GeometryInstance3D and layer.material_override is ShaderMaterial:
			var mat:=layer.material_override as ShaderMaterial
			if mat.shader==SKYLINE.MATERIAL:mat.set_shader_parameter("dusk",dusk)

static func detail_for(hills:MeshInstance3D,quality:int,region:String) -> void:
	hills.mesh=surface(quality,region)
	if region.is_empty():
		for kind in 2:
			var stand:=hills.get_node_or_null("RiverWoods"+str(kind)) as MultiMeshInstance3D
			if stand:stand.multimesh=road_woods(quality)[kind]
		return
	var group:=hills.get_node_or_null("DistantScenery") as MeshInstance3D
	if group:
		SKYLINE.detail_for(group,region,quality,hills.mesh)
		if group.mesh.has_meta("bluffshade"):
			hills.material_override.set_shader_parameter("bluffshade",group.mesh.get_meta("bluffshade"))
