extends SceneTree
# Encounter scripts load on demand. Check those entry points before
# starting a long campaign run, including the inherited forest scenes.
var count:=0
var errors:=0
func _initialize() -> void:
	inspect("res://mithila/space")
	inspect("res://scripts")
	print("PASS" if errors==0 and count>0 else "FAIL"," ",count," gameplay scripts, ",errors," failures")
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
