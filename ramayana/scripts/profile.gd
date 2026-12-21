extends RefCounted

const PATH := "user://journey.cfg"
const MODES := preload("res://mithila/catalog.gd").PRESETS
const CAPS := [30,60]
var config := ConfigFile.new()
var path := PATH
var quality := 0
var fps := 30
var volume := .74
var captions := true
var adaptive := true
var checkpoint := ""
var hunt_mark := 0
var ayodhya:Dictionary={}
var dandaka:Dictionary={}
var pilgrimage: Dictionary={}
var last_error := ""

func restore(testing: bool,mithila_preview: bool=false) -> void:
	path="user://mithila.cfg" if mithila_preview else PATH
	if testing:
		var id:="local"
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--label="): id=arg.get_slice("=",1).validate_filename()
		path="user://verification-"+id+".cfg"
	var web_copy=JavaScriptBridge.eval("try { localStorage.getItem("+JSON.stringify(storage_key())+") } catch (_) { null }",true) if OS.has_feature("web") else null
	var restored: bool=web_copy is String and not web_copy.is_empty() and config.parse(web_copy)==OK
	if not restored and config.load(path)!=OK:
		config = ConfigFile.new()
		config.load(path+".bak")
	quality=clampi(int(config.get_value("display","quality",0)),0,MODES.size()-1)
	fps=60 if config.get_value("display","fps",30)==60 else 30
	volume=clampf(float(config.get_value("sound","volume",.74)),0.,1.)
	adaptive=bool(config.get_value("display","adaptive",true))
	checkpoint=str(config.get_value("journey","scene",""))
	var exile=config.get_value("journey","ayodhya_v1",{})
	ayodhya=exile.duplicate(true) if exile is Dictionary else {}
	var forest=config.get_value("journey","dandaka_v1",{})
	dandaka=forest.duplicate(true) if forest is Dictionary else {}
	var record=config.get_value("journey","mithila_v2",{})
	pilgrimage=record.duplicate(true) if record is Dictionary else {}
	hunt_mark=clampi(int(config.get_value("journey","trail",0)),0,4)

func storage_key() -> String:
	return "org.bowandbough.ramayana/"+path.get_file()

func save() -> bool:
	config.set_value("display","quality",quality)
	config.set_value("display","fps",fps)
	config.set_value("display","adaptive",adaptive)
	config.set_value("sound","volume",volume)
	config.set_value("journey","scene",checkpoint)
	config.set_value("journey","trail",hunt_mark)
	config.set_value("journey","mithila_v2",pilgrimage)
	config.set_value("journey","ayodhya_v1",ayodhya)
	config.set_value("journey","dandaka_v1",dandaka)
	# IndexedDB flushes on the browser's schedule. A checkpoint also needs to survive an immediate reload.
	if OS.has_feature("web"):
		var persisted=JavaScriptBridge.eval("try { localStorage.setItem("+JSON.stringify(storage_key())+","+JSON.stringify(config.encode_to_text())+"); true } catch (_) { false }",true)
		if persisted==true:
			last_error=""
			return true
	if config.save(path+".new")!=OK:
		last_error="Checkpoint could not be written."
		return false
	if FileAccess.file_exists(path):
		var dir := DirAccess.open("user://")
		if dir==null or dir.copy(path,path+".bak")!=OK:
			last_error="Could not back up the previous checkpoint."
			return false
	if DirAccess.rename_absolute(path+".new",path)!=OK:
		last_error="Checkpoint could not be installed."
		return false
	last_error=""
	return true
