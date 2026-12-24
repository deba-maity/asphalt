extends SceneTree

# Preserve the exact authored styles. No remeshing, UV changes or shader
# substitutions. The standard project keeps its original imported GLB.
const SOURCE:="res://mithila/space/kosala/kosala-locks.glb"

func verify(base:ArrayMesh,part:ArrayMesh)->void:
	assert(base.get_surface_count()==part.get_surface_count())
	assert(base.get_aabb()==part.get_aabb())
	for i in base.get_surface_count():
		assert(base.surface_get_format(i)==part.surface_get_format(i))
		assert(base.surface_get_name(i)==part.surface_get_name(i))
		assert(base.surface_get_arrays(i)==part.surface_get_arrays(i))

func _initialize()->void:
	var output:=OS.get_cmdline_user_args()[0]
	var release:=OS.get_cmdline_user_args()[1]
	assert("kosala-lock-" in FileAccess.get_file_as_string("res://mithila/space/kosala/atelier.gd"))
	var imports:=ConfigFile.new()
	var status:=imports.load(SOURCE+".import")
	assert(status==OK)
	var imported:String=imports.get_value("remap","path","")
	assert(imported.ends_with(".scn"))
	var config:String=get_script().resource_path.get_base_dir().path_join("locks.json")
	var groups:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(config))
	var stamp:=FileAccess.get_sha256(config)
	var builder:String=Engine.get_version_info().string+"-"+FileAccess.get_sha256(get_script().resource_path)
	var signature:=FileAccess.get_sha256(imported)
	var index:=output.path_join("locks.json")
	DirAccess.make_dir_recursive_absolute(output)
	var saved:={}
	if FileAccess.file_exists(index):
		var prior=JSON.parse_string(FileAccess.get_file_as_string(index))
		if prior is Dictionary and prior.get("config")==stamp and prior.get("builder")==builder and prior.get("source")==signature:
			saved=prior.get("files",{})
	var source:PackedScene=load(SOURCE)
	var model:=source.instantiate()
	var meshes:={}
	for piece:MeshInstance3D in model.find_children("*","MeshInstance3D"):
		assert(piece.mesh and not meshes.has(String(piece.name)))
		meshes[String(piece.name)]=piece.mesh
	var checked:={}
	var hashes:={}
	for section:String in groups:
		var amount:=0
		for key:String in groups[section].items:
			assert(meshes.has(key) and not checked.has(key))
			var file:="kosala-lock-"+key.to_lower()+".res"
			var path:=output.path_join(file)
			if not FileAccess.file_exists(path) or saved.get(file,"")!=FileAccess.get_sha256(path):
				status=ResourceSaver.save(meshes[key],path,ResourceSaver.FLAG_COMPRESS)
				assert(status==OK)
			for need:String in ResourceLoader.get_dependencies(path):
				assert(not "kosala-locks" in need)
			var loaded:=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
			verify(meshes[key],loaded)
			amount+=FileAccess.get_file_as_bytes(path).size()
			hashes[file]=FileAccess.get_sha256(path)
			checked[key]=true
		print(section," ",amount)
	assert(checked.size()==meshes.size())
	model.free()
	var manifest:=FileAccess.open(index,FileAccess.WRITE)
	manifest.store_string(JSON.stringify({"config":stamp,"builder":builder,"source":signature,
		"imported":imported.trim_prefix("res://"),"release":FileAccess.get_sha256(release),"files":hashes},"  "))
	manifest.close()
	print("Verified ",checked.size()," styles across ",groups.size()," cast groups")
	quit()
