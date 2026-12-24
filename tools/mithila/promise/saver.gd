extends SceneTree

# Build optional compact resources in a staging directory. The editor assets,
# standard Web export and native exports retain the full meshes. Heads and
# expression tables are separate assets and never pass through this script.
const ART:="res://mithila/space/art/"
const MODELS:=[
	"promise-rama-v2", "promise-lakshmana", "promise-malini", "promise-vishvamitra",
	"promise-dasharatha", "promise-janaka", "promise-ketu", "promise-videha-v2",
	"promise-bride-v2", "promise-kit"
]
const GROOMS:=["vishvamitra","dasharatha","janaka","ketu"]
const WARDROBE:={
	"SweptHair":1, "Hair":0, "BraidedBindings":0, "MalaThread":0, "KnotBinding":1,
	"Rudraksha":0, "RoadSaffron":0, "RoadIndigo":0, "RoadJourneyBrocade":0,
	"Leather":0, "Fletching":0, "Jewellery":0, "Drape":0, "WovenBorder":0,
	"WeddingVeil":0, "VeilGold":0, "WeddingGold":0, "Lac":0, "Choli":0,
	"HouseholdMantle":0
}
var output:String
var report:={}
var previous:={}
var generator:String
var high:=0
var low:=0

# A generated LOD shares its source vertex buffer. Compact only vertices the
# LOD still references, preserving all channels and the authored joint data.
func compact(rows:Array,triangles:PackedInt32Array)->Array:
	var count:int=rows[Mesh.ARRAY_VERTEX].size()
	var remap:=PackedInt32Array()
	remap.resize(count)
	remap.fill(-1)
	for vertex in triangles:
		assert(vertex>=0 and vertex<count)
		remap[vertex]=0
	var new_size:=0
	for i in count:
		if remap[i]==0:
			remap[i]=new_size
			new_size+=1
	for slot in Mesh.ARRAY_INDEX:
		if rows[slot]==null:continue
		var src=rows[slot]
		assert(src.size()%count==0)
		var width:int=int(src.size()/count)
		var dst=src.slice(0,new_size*width)
		for i in count:
			if remap[i]<0:continue
			for n in width:
				dst[remap[i]*width+n]=src[i*width+n]
		rows[slot]=dst
	for i in triangles.size():triangles[i]=remap[triangles[i]]
	rows[Mesh.ARRAY_INDEX]=triangles
	return rows

func adapt(mesh:ArrayMesh,skin:Skin,mode:String)->ArrayMesh:
	assert(mesh and mesh.get_blend_shape_count()==0)
	var importer:=ImporterMesh.new()
	for i in mesh.get_surface_count():
		importer.add_surface(mesh.surface_get_primitive_type(i),mesh.surface_get_arrays(i),[],{},
			mesh.surface_get_material(i),mesh.surface_get_name(i),mesh.surface_get_format(i))
	var transforms:=[]
	if skin:
		for i in skin.get_bind_count():transforms.append(Transform3D.IDENTITY)
	# District props do not cast engine shadows. Keep the full visible
	# kit and omit the importer-generated copy of its shadow geometry.
	if mode!="kit":importer.generate_lods(60.,25.,transforms)
	var result:=ArrayMesh.new()
	result.resource_name=mesh.resource_name
	result.custom_aabb=mesh.custom_aabb
	for id in mesh.get_meta_list():result.set_meta(id,mesh.get_meta(id))
	for i in mesh.get_surface_count():
		var arrays:Array=mesh.surface_get_arrays(i)
		var key:=mesh.surface_get_name(i)
		var count:=importer.get_surface_lod_count(i)
		var target:int=WARDROBE.get(key,-1) if mode=="wardrobe" else 0
		if count>0 and target>=0 and mesh.surface_get_array_len(i)>1200:
			var lod:=mini(count-1,target)
			var indices:=importer.get_surface_lod_indices(i,lod)
			if indices.size()>=1200:
				arrays=compact(importer.get_surface_arrays(i),indices)
		var flags:=mesh.surface_get_format(i)
		if mode in ["kit","architecture","planting"] and (arrays[Mesh.ARRAY_NORMAL]==null or arrays[Mesh.ARRAY_TANGENT]!=null):
			flags|=Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		result.add_surface_from_arrays(mesh.surface_get_primitive_type(i),arrays,[],{},flags)
		result.surface_set_name(i,key)
		result.surface_set_material(i,mesh.surface_get_material(i))
		assert(result.surface_get_format(i)==flags)
		high+=mesh.surface_get_array_len(i)
		low+=result.surface_get_array_len(i)
	return result

func retained(path:String)->bool:
	# Godot may assign different subresource IDs on a second save. Keep
	# verified outputs stable when neither the input nor the builder changed.
	var key:=path.trim_prefix("res://")
	var entry:Dictionary=previous.get(key,{})
	if entry.get("generator","")!=generator:return false
	if entry.get("source","")!=FileAccess.get_sha256(path):return false
	var local:=output.path_join(path.get_file())
	if not FileAccess.file_exists(local) or entry.get("sha256","")!=FileAccess.get_sha256(local):return false
	for field in ["original_bytes","bytes","original_vertices","vertices"]:
		entry[field]=int(entry[field])
	report[key]=entry
	return true

func save_alternative(path:String,resource:Resource)->Resource:
	var name:=path.get_file()
	var saved_path:=output.path_join(name)
	var code:=ResourceSaver.save(resource,saved_path,ResourceSaver.FLAG_COMPRESS)
	assert(code==OK)
	var original_size:=FileAccess.get_file_as_bytes(path).size()
	var new_size:=FileAccess.get_file_as_bytes(saved_path).size()
	print(name," vertices ",high," -> ",low," bytes ",original_size," -> ",new_size)
	if new_size+16384<original_size:
		report[path.trim_prefix("res://")]={
			"generator":generator,
			"source":FileAccess.get_sha256(path),"sha256":FileAccess.get_sha256(saved_path),
			"original_bytes":original_size,"bytes":new_size,"original_vertices":high,"vertices":low
		}
	high=0
	low=0
	return ResourceLoader.load(saved_path,"",ResourceLoader.CACHE_MODE_IGNORE)

func stage_model(id:String)->void:
	var file:=ART+id+".glb"
	var info:=ConfigFile.new()
	var code:=info.load(file+".import")
	assert(code==OK)
	var source:String=info.get_value("remap","path","")
	assert(not source.is_empty())
	if retained(source):return
	var scene:PackedScene=load(file)
	var before:=scene.instantiate()
	var after:=scene.instantiate()
	var mode:="kit" if id=="promise-kit" else "wardrobe"
	for node:MeshInstance3D in after.find_children("*","MeshInstance3D",true,false):
		if node.mesh:node.mesh=adapt(node.mesh,node.skin,mode)
	var revised:=PackedScene.new()
	code=revised.pack(after)
	assert(code==OK)
	var check:=save_alternative(source,revised) as PackedScene
	assert(check)
	var saved:=check.instantiate()
	var original:=before.find_children("*","MeshInstance3D",true,false)
	var nodes:=saved.find_children("*","MeshInstance3D",true,false)
	assert(nodes.size()==original.size())
	for i in nodes.size():
		var base:=original[i] as MeshInstance3D
		var node:=nodes[i] as MeshInstance3D
		assert(node.name==base.name and node.skeleton==base.skeleton)
		if not base.mesh:
			assert(not node.mesh)
			continue
		assert(node.mesh.get_surface_count()==base.mesh.get_surface_count())
		for j in node.mesh.get_surface_count():
			assert(node.mesh.surface_get_name(j)==base.mesh.surface_get_name(j))
			if node.mesh.surface_get_name(j)=="Skin":
				var old_skin:=base.mesh.surface_get_arrays(j)
				var new_skin:=node.mesh.surface_get_arrays(j)
				for slot in [Mesh.ARRAY_INDEX,Mesh.ARRAY_VERTEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
					assert(old_skin[slot]==new_skin[slot])
	before.free()
	after.free()
	saved.free()

func stage_mesh(name:String,mode:String)->void:
	var file:=ART+name+".res"
	if retained(file):return
	var mesh:ArrayMesh=load(file)
	var result:=save_alternative(file,adapt(mesh,null,mode)) as ArrayMesh
	assert(result and result.get_surface_count()==mesh.get_surface_count())

func stage_scenery(name:String,mode:String)->void:
	var file:=ART+name+".res"
	if retained(file):return
	var source:=load(file)
	var result:=Resource.new()
	for key in source.get_meta_list():
		var mesh:ArrayMesh=source.get_meta(key)
		result.set_meta(key,adapt(mesh,null,mode))
	var check:=save_alternative(file,result)
	assert(check.get_meta_list()==source.get_meta_list())

func _initialize()->void:
	output=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	generator=Engine.get_version_info().string+"-"+FileAccess.get_sha256(get_script().resource_path)
	var index:=output.path_join("resources.json")
	if FileAccess.file_exists(index):
		var data=JSON.parse_string(FileAccess.get_file_as_string(index))
		if data is Dictionary:previous=data
	for model in MODELS:stage_model(model)
	for role in GROOMS:stage_mesh(role+"-groom","groom")
	for i in 7:stage_mesh("promise-guest-"+str(i),"guest")
	stage_scenery("groves","planting")
	stage_scenery("promise-stonework","architecture")
	var out:=FileAccess.open(index,FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"  "))
	out.close()
	quit()
