extends SceneTree
# Encounter scripts load on demand. Check those entry points before
# starting a long campaign run, including the inherited forest scenes.
var encounters:=0
var count:=0
var errors:=0
func _initialize() -> void:
	inspect("res://mithila/space")
	inspect("res://scripts")
	check_routes()
	print("PASS" if errors==0 and count>0 else "FAIL"," ",count," gameplay scripts, ",encounters," encounter references, ",errors," failures")
	quit(0 if errors==0 and count>0 else 1)
func inspect(path:String) -> void:
	for file in DirAccess.get_files_at(path):
		if file.ends_with(".gd"):
			var sc=load(path+"/"+file)
			if not sc or not sc.can_instantiate():
				errors+=1
				print("FAIL ",path,"/",file)
			count+=1
	for dir in DirAccess.get_directories_at(path):inspect(path+"/"+dir)

# A valid scenery script can replace a driver without producing any parse
# errors. Match the dispatch in tasks.start and all its mandatory calls.
func check_routes() -> void:
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
	if not data is Dictionary or not data.has("areas"):
		errors+=1
		print("FAIL missing campaign routes")
		return
	var methods:={}
	for area in data.areas:
		var legs:Array=data.areas[area].legs
		for i in legs.size():
			var leg:Dictionary=legs[i]
			for option in leg.get("options",[leg]):
				var task:String=option.get("task","")
				if task.is_empty():continue
				encounters+=1
				var source:String=option.get("script",task.get_slice("_",0))
				if not methods.has(source):
					var driver=load("res://mithila/space/borrowed/"+source+".gd")
					methods[source]=[]
					if driver and driver.can_instantiate():
						for method in driver.get_script_method_list():
							methods[source].append(method.name)
				for key in ["begin","tick","act","point","advice","prompt","sample","end"]:
					if key in methods[source]:continue
					print("FAIL ",area,"/",i," ",task," needs ",source,".",key)
					errors+=1
					break
	if encounters==0:
		print("FAIL empty encounter list")
		errors+=1
