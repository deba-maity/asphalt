extends RefCounted

# Keep carved windows, garlands and fine branches near the viewer.
# Distant roofs and trunks follow the same silhouette with fewer surfaces.
const FINISH=preload("res://mithila/space/promise/facade.gdshader")
const TEXTURES={
	"sandstone":"sandstone","plaster":"palace-relief","lotus":"lotus-frieze",
	"timber":"mango-bark","saffron":"saffron-silk","teal":"jade-brocade",
	"vermilion":"pomegranate","marble":"paving","river":"river-stone","jali":"lotus-screen"
}
const DETAILED=["Lamp","Nymphaea","Rock","Spur","Scarp","Crag","House","Manor","Mango","Fig","Silks","Pots","Sweets","Flowers","Spice","Copper","Dyer","Loggia","Loom","Coping","LotusFinial","Hamsa"]
const LANDMARKS=["House","Manor","Fig","Mango","Tower","Dome","Arch","Chhatri","Torana","SunGate","LotusGate","WatchBalcony","Loggia","Loom"]
const BANKS=["RiverShale","RiverSilt","Driftwood","Kans"]
const UNDERGROWTH=["Buttress","Bamboo","ForestLedge"]
const FOREST_SOIL=["LoamFold","SalRoots","SchistTor"]
const POLES=["Leaf","River","Lotus","Sun"]
const SMALL=["Bed","Urn","Lamp","Rock","Rails","Step","Grass","Shoal","Pad","Rushes","Verge","Thicket"]
var grove:=preload("res://mithila/space/promise/grove.gd").new()
var brass:=preload("res://mithila/space/promise/bronze.gd").new()
var paint:=ShaderMaterial.new()
var studied:ShaderMaterial
var architecture:Resource
var rows: Array=[]
var pool_data:=PackedColorArray()
var previous:=Vector3.INF
var direction:=Vector3.ZERO
var last_level:=-1
var width:=-1.
var lod_radius:=31.

func surfaces(files,sunset: float) -> void:
	brass.ink.set_shader_parameter("dusk",sunset)
	paint.shader=FINISH
	paint.set_shader_parameter("sunset",sunset)
	for k in TEXTURES:
		var path: String=files.BASE+TEXTURES[k]+".webp"
		paint.set_shader_parameter(k,load(path))

func interiors(cache:Dictionary,files)->void:
	architecture=cache[files.STONEWORK]
	studied=paint.duplicate() as ShaderMaterial
	studied.set_shader_parameter("under_eaves",true)
	studied.set_shader_parameter("sky_visibility",cache[files.FORESHADE])

func mesh_for(root: Node3D,src: MeshInstance3D,count: int,kind:String,botanical:bool) -> MultiMesh:
	var mesh:ArrayMesh
	# Duplicating an ArrayMesh in WebGL reads the buffers back from the
	# graphics driver. Bind a batch's sole material on its instance and
	# leave the original geometry and its materials untouched.
	var finish:Material
	if kind in ["Lamp","LampFar"]:
		mesh=brass.model(kind)
	elif architecture and architecture.has_meta(kind):
		var base:ArrayMesh=architecture.get_meta(kind)
		if base.get_surface_count()==1 and studied:
			mesh=base
			finish=studied
		else:
			mesh=base.duplicate() as ArrayMesh
			mesh.surface_set_material(0,studied)
	elif botanical:
		finish=grove.single_finish(kind,src)
		mesh=grove.meshes.get_meta(kind) if finish else grove.model(kind,src)
	elif src.mesh.get_surface_count()==1 and src.get_active_material(0):
		mesh=src.mesh
		finish=src.get_active_material(0)
	else:
		mesh=src.mesh.duplicate() as ArrayMesh
		for k in mesh.get_surface_count():mesh.surface_set_material(k,src.get_active_material(k))
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=botanical or (kind=="Basin" and not pool_data.is_empty())
	batch.use_colors=batch.use_custom_data
	batch.mesh=mesh
	batch.instance_count=count
	# Explicit white preserves each surface’s vertex colours in WebGL
	# when the instance carries a species or a pool reflection.
	if batch.use_colors:
		for k in count:batch.set_instance_color(k,Color.WHITE)
	batch.visible_instance_count=0
	var group:=MultiMeshInstance3D.new()
	group.multimesh=batch
	if finish:group.material_override=finish
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.lod_bias=.67
	if kind.trim_suffix("Far") in ["Fig","Mango","Arch","House","Manor","Basin","Ferry","Rock","Spur","Crag","Scarp","Shoal","Tower","Step","Hedge","Weir","Torana","Chhatri","WatchBalcony"]:
		group.layers|=4
	root.add_child(group)
	return batch

class Row:
	var source: Array
	var growth:=PackedColorArray()
	var body: MultiMesh
	var far: MultiMesh
	var radius:=.0
	var cut:=.0
	var detail_limit:=1.
	var tree:=false
	var post:=false
	var room_for_crown:=false
	var has_far: bool
	var near_indices:=PackedInt32Array()
	var far_indices:=PackedInt32Array()

	func rebuild(eye: Vector3,front: Vector3,half_view: float,lod: float,level: int,subject: Vector3) -> void:
		var full_count:=0
		var far_count:=0
		lod*=detail_limit
		var reach:=cut*(1. if level==0 else (1.13 if level==1 else 1.29))
		for i in source.size():
			var pose: Transform3D=source[i]
			var delta: Vector3=pose.origin-eye
			var xz_squared:=delta.x*delta.x+delta.z*delta.z
			if xz_squared>reach*reach: continue
			if post and xz_squared<51.:
				var delta2:=Vector2(delta.x,delta.z)
				var axis:=Vector2(subject.x-eye.x,subject.z-eye.z)
				var along2:=delta2.dot(axis)/maxf(.01,axis.length_squared())
				if along2<.99 and (delta2-axis*clampf(along2,.0,1.)).length_squared()<.377:continue
			if tree and xz_squared<(266. if room_for_crown else 54.):
				var offset:=Vector2(delta.x,delta.z)
				var line:=Vector2(subject.x-eye.x,subject.z-eye.z)
				var u:=offset.dot(line)/maxf(.01,line.length_squared())
				var span:=1.54
				if room_for_crown:
					# The outer chase camera and river lookout pass under the crown,
					# even when the trunk itself is well clear of the sightline.
					var along_ray:=clampf(u,.0,1.)
					var height:=lerpf(eye.y,subject.y,along_ray)
					var size:=pose.basis.y.length()
					var leaves:=smoothstep(1.83,3.27,height/size)
					var clearance:=lerpf(1.26,3.247*size+.78,leaves)
					span=clearance*clearance
				if u<.99 and (offset-line*clampf(u,0.,1.)).length_squared()<span: continue
			# Include an angular margin for quick turns between refreshes.
			var along:=delta.dot(front)
			if half_view>0.:
				if along< -radius:continue
				if along<0. or along*along<half_view*half_view*xz_squared:
					if along+radius<half_view*sqrt(xz_squared):continue
			if has_far and xz_squared>lod*lod:
				if far_indices[far_count]!=i:
					far.set_instance_transform(far_count,pose)
					if not growth.is_empty():far.set_instance_custom_data(far_count,growth[i])
					far_indices[far_count]=i
				far_count+=1
			else:
				if near_indices[full_count]!=i:
					body.set_instance_transform(full_count,pose)
					if not growth.is_empty():body.set_instance_custom_data(full_count,growth[i])
					near_indices[full_count]=i
				full_count+=1
		if body.visible_instance_count!=full_count:body.visible_instance_count=full_count
		if has_far and far.visible_instance_count!=far_count:far.visible_instance_count=far_count

func add(view,root: Node3D,pieces: Dictionary,kind: String,poses: Array) -> void:
	var row:=Row.new()
	row.source=poses
	row.tree=kind in ["Fig","Mango"] or kind in UNDERGROWTH
	row.post=view.clear_party and kind in POLES
	row.growth=grove.colours(kind,poses)
	row.body=mesh_for(root,pieces.get(kind),poses.size(),kind,not row.growth.is_empty())
	if kind=="Basin" and pool_data.size()==poses.size():row.growth=pool_data
	row.near_indices.resize(poses.size())
	row.near_indices.fill(-1)
	row.has_far=kind in DETAILED or kind in BANKS or kind in UNDERGROWTH or kind in FOREST_SOIL
	if row.has_far:
		row.far=mesh_for(root,pieces.get(kind+"Far"),poses.size(),kind+"Far",not row.growth.is_empty())
		row.far_indices.resize(poses.size())
		row.far_indices.fill(-1)
		view.environment_meshes+=1
	var extent: Vector3=row.body.mesh.get_aabb().size
	row.radius=4.6+extent.length()*.72
	row.cut=83. if kind in LANDMARKS else (38. if kind in SMALL else 58.)
	if kind in ["Spur","Scarp","Crag"]:row.cut=64.
	if kind=="Lamp":row.detail_limit=.52
	if kind in BANKS:
		row.cut=74.
		row.detail_limit=.84
	if kind in UNDERGROWTH:
		row.cut=47. if kind=="Bamboo" else 33.
		row.detail_limit=.54
	if kind in FOREST_SOIL:
		# Ground stays in place when an intervening tree is cut away.
		row.cut=49. if kind=="SchistTor" else 36.
		row.detail_limit=.47 if kind=="SalRoots" else .635
	if kind=="Nymphaea":
		row.cut=21.
		row.detail_limit=.294
	if kind in ["Spur","Scarp","Crag","Rock"]:row.detail_limit=.673
	if kind in ["Cascade","Relief"]:row.cut=43.
	if kind=="Verge":row.cut=22.
	if kind=="Thicket":row.cut=35.
	if kind=="Hedge":row.cut=73.
	if kind in ["ArchVine","Climber"]:row.cut=32.
	if kind in ["Step","Weir","Flag","Ring","Basin","Coping","LotusFinial","Hamsa","Fountain","Flowers"]:row.cut=67.
	rows.append(row)
	view.environment_meshes+=1

func frame(view) -> void:
	if not view.has_shown:return
	var camera: Camera3D=view.camera
	var eye:=camera.position
	var front: Vector3=-camera.global_basis.z
	var steep:=absf(front.y)>.79
	front.y=0.
	front=front.normalized()
	var aspect:=float(view.target_pixels.x)/float(maxi(view.target_pixels.y,1))
	var arc:=atan(tan(deg_to_rad(camera.fov)*.5)*aspect)
	var cone:=cos(minf(PI*.49,arc+.224)) if not steep else -1.
	var stable:bool=previous.distance_squared_to(eye)<.88 and direction.dot(front)>.993 and last_level==view.quality and absf(cone-width)<.04
	if stable:
		for row: Row in rows:
			if row.tree or row.post:row.rebuild(eye,front,cone,lod_radius,last_level,view.focus_point)
		return
	previous=eye
	direction=front
	width=cone
	last_level=view.quality
	lod_radius=[24.,33.,45.][last_level]
	for row: Row in rows:
		row.rebuild(eye,front,cone,lod_radius,last_level,view.focus_point)
