extends SceneTree

# Prepare an optional, lossless split of the 187 meshes in the book II/III
# property library. All changes stay outside the source and imported project.
const SOURCE:="res://mithila/space/art/kosala-craft.res"
const PREFIX:="kosala-craft"

func verify(base:ArrayMesh,part:ArrayMesh)->void:
	assert(base.get_surface_count()==part.get_surface_count())
	assert(base.get_aabb()==part.get_aabb())
	for surface in base.get_surface_count():
		assert(base.surface_get_format(surface)==part.surface_get_format(surface))
		assert(base.surface_get_name(surface)==part.surface_get_name(surface))
		assert(base.surface_get_arrays(surface)==part.surface_get_arrays(surface))

func _initialize()->void:
	var output:=OS.get_cmdline_user_args()[0]
	var release:=OS.get_cmdline_user_args()[1]
	assert("craft_routes" in FileAccess.get_file_as_string("res://mithila/space/kosala/property.gd"))
	var config:String=get_script().resource_path.get_base_dir().path_join("craft.json")
	var groups:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(config))
	var stamp:=FileAccess.get_sha256(config)
	var builder:String=Engine.get_version_info().string+"-"+FileAccess.get_sha256(get_script().resource_path)
	var signature:=FileAccess.get_sha256(SOURCE)
	var index:=output.path_join("craft.json")
	DirAccess.make_dir_recursive_absolute(output)
	var saved:Dictionary={}
	if FileAccess.file_exists(index):
		var prior=JSON.parse_string(FileAccess.get_file_as_string(index))
		if prior is Dictionary and prior.get("config")==stamp and prior.get("builder")==builder and prior.get("source")==signature:
			saved=prior.get("files",{})
	var source:Resource=load(SOURCE)
	var shared:=Resource.new()
	var routes:={}
	var parts:={PREFIX:shared}
	var owner:={}
	for section:String in groups:
		var name:=PREFIX+"-"+section
		var file:=name+".res"
		var piece:=Resource.new()
		parts[name]=piece
		for id:String in groups[section].items:
			assert(source.has_meta(id) and not owner.has(id))
			piece.set_meta(id,source.get_meta(id))
			owner[id]=name
		for area:String in groups[section].areas:
			if not routes.has(area):routes[area]=[]
			routes[area].append(SOURCE.get_base_dir().path_join(file))
	for id in source.get_meta_list():
		if not owner.has(str(id)):shared.set_meta(id,source.get_meta(id))
	shared.set_meta("craft_routes",routes)
	var hashes:={}
	var total:=0
	for name:String in parts:
		var file:=name+".res"
		var path:=output.path_join(file)
		var item:Resource=parts[name]
		if not FileAccess.file_exists(path) or saved.get(file,"")!=FileAccess.get_sha256(path):
			var status:=ResourceSaver.save(item,path,ResourceSaver.FLAG_COMPRESS)
			assert(status==OK)
		var check:Resource=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
		assert(check.get_meta_list()==item.get_meta_list())
		for id in check.get_meta_list():
			if id==&"craft_routes":
				assert(check.get_meta(id)==routes)
				continue
			verify(source.get_meta(id),check.get_meta(id))
			total+=1
		hashes[file]=FileAccess.get_sha256(path)
	assert(total==source.get_meta_list().size())
	var file:=FileAccess.open(index,FileAccess.WRITE)
	file.store_string(JSON.stringify({"config":stamp,"builder":builder,"source":signature,
		"release":FileAccess.get_sha256(release),"files":hashes},"  "))
	file.close()
	print("Verified ",total," craft meshes across ",parts.size()," groups")
	quit()
