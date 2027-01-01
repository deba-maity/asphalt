extends SceneTree

# Query the same resource lists and imported material dependencies used by
# the game. The exported head scenes differ from native blend shape files.
const FILES:=preload("res://mithila/space/assets.gd")
const COMPANY:=preload("res://mithila/space/kosala/company.gd")
const TERRACES:=preload("res://mithila/space/promise/terraces.gd")
var requirements:={}
var imports:={}

func add_role(list:Array,id:String,costume:="")->void:
	var files:=FILES.files(id,FILES.costume(id) if costume=="" else costume)
	files.append(FILES.silhouette_path(files[0]))
	if id=="vishvamitra":files.append(FILES.STAFF)
	for file in files:
		if file not in list:list.append(file)

func included(name:String,dependencies:Dictionary)->void:
	if name==FILES.RAMA_HEAD:name=FILES.RAMA_WEB
	if name.ends_with("-portrait.glb"):name=name.trim_suffix("-portrait.glb")+"-expressions.scn"
	if dependencies.has(name):return
	dependencies[name]=true
	if not imports.has(name):
		var files:=[]
		for dependency in ResourceLoader.get_dependencies(name):
			var asset:String=dependency.split("::")[-1]
			if asset.begins_with("res://"):files.append(asset)
		imports[name]=files
	for file in imports[name]:included(file,dependencies)

func register(area:String,paths:Array)->void:
	var required:={}
	for path in paths:included(path,required)
	# District binds the entire facade shader palette, even in wooded
	# areas. These runtime loads are invisible to get_dependencies().
	if FILES.KIT in paths:
		# Journey asks for its scenery by checkpoint, including the
		# smaller "potters" opening before the city becomes visible.
		for model in FILES.SCENERY.files_for(area):included(model,required)
		for texture in TERRACES.TEXTURES.values():
			included(FILES.BASE+texture+".webp",required)
	var keys:=required.keys()
	keys.sort()
	requirements[area]=keys

func _initialize()->void:
	register("figtree",FILES.walk_assets("ford",false,true))
	for area in FILES.CAST:register(area,FILES.needs(area))
	for area in FILES.QUARTERS:register(area,FILES.walk_assets(area))
	for area in ["tataka","siddhashrama","ahalya","homeward"]:
		var list:=FILES.walk_assets("ford",false)
		if area in ["tataka","ahalya"]:add_role(list,"malini")
		if area=="homeward":
			add_role(list,"dasharatha")
			add_role(list,"sita","wedding")
		if area=="tataka":list.append("res://mithila/space/promise/promise-tataka-guard.glb")
		if area=="siddhashrama":list.append("res://mithila/space/dandaka/dandaka-host.glb")
		register(area,list)
	var kosala:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	var forest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/dandaka-ways.json"))
	var later:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
	for book:Dictionary in [kosala,forest,later]:
		for area in book.areas:
			var record:Dictionary=book.areas[area]
			var map:Dictionary=kosala.maps[record.map]
			var list:Array[String]=[FILES.KIT,FILES.STONEWORK,FILES.FORESHADE,FILES.SPRAYS,
				FILES.BOUGH,FILES.ARBOUR,FILES.HEAVENS,FILES.CLOUD_DEPTH,FILES.BASE+"promise-kosala-"+record.map+".webp",
				FILES.DIALOGUE,FILES.MOTION,FILES.ROAD_QUESTION,FILES.ROAD_STRIDE]
			if not map.water.is_empty():list.append(FILES.SOIL)
			if area=="ayodhya":
				var defence:=list.duplicate()
				for actor in ["rama","lakshmana","potter","dipika","warden"]:
					add_role(defence,COMPANY.BODIES.get(actor,actor))
				register("potters",defence)
			if book==kosala and (not map.crowd.is_empty() or area=="tamasa"):FILES.visitors(list)
			if book==later:
				for extra in ["actors/hanuman.glb","actors/vanara_motion.res","actors/panchavati-chariot.glb","sets/lanka-street.glb"]:
					list.append("res://"+extra)
			for actor in record.cast:add_role(list,COMPANY.BODIES.get(actor,actor))
			register(area,list)
	# A costume can be carried by a different actor in the story. Include
	# the resources requested by Lead.fit in addition to the driver list.
	for role:String in ["rama","lakshmana","sita","ravana"]:
		register("@"+role,FILES.lead_materials(role))
	var file:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	file.store_string(JSON.stringify(requirements,"  "))
	file.close()
	print("Checked resources for ",requirements.size()-4," scene entries and four lead fittings")
	quit()
