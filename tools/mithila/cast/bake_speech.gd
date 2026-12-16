extends SceneTree
# Conversion only. The browser and Windows players load an ordinary Godot resource.
func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var packed: Dictionary={}
	for signature: String in data:
		var row: Array=data[signature]
		var bytes:=Marshalls.base64_to_raw(row[2])
		if signature.length()!=64 or bytes.size()<14 or bytes.size()%14!=0:
			push_error("Invalid lip track "+str(row[0]))
			quit(1)
			return
		packed[signature]=bytes
	var library:=Resource.new()
	library.set_meta("fitted",packed)
	library.set_meta("rate",60)
	if ResourceSaver.save(library,args[1],ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("SPEECH_TRACKS ",packed.size())
	quit()
