extends RefCounted

const PATH := "user://journey.cfg"
const MODES := preload("res://mithila/catalog.gd").PRESETS
const CAPS := [30,60]
var config := ConfigFile.new()
var path := PATH
var quality := 0
var fps := 30
var volume := .74
var difficulty:=2
var speech_language:="en"

static func regional_voice(locale:String,zone:String) -> String:
	var parts:=locale.replace("-","_").to_upper().split("_")
	return "hi" if "IN" in parts or zone in ["Asia/Kolkata","Asia/Calcutta","India Standard Time"] else "en"

static func suggested_voice() -> String:
	var zone:=str(Time.get_time_zone_from_system().get("name",""))
	if OS.has_feature("web"):
		zone=str(JavaScriptBridge.eval("try { Intl.DateTimeFormat().resolvedOptions().timeZone } catch (e) { '' }",true))
	return regional_voice(OS.get_locale(),zone)
var captions := true
var large_text:=false
var contrast:=false
var reduce_motion:=false
var steady_light:=false
var left_handed:=false
var auto_vault:=false
var tap_draw:=false
var aim_assist:=1.
var sensitivity:=1.
var aim_height:=.0
var bindings:Dictionary={}
const ACCESS:={"captions":true,"large_text":false,"contrast":false,"reduce_motion":false,"steady_light":false,"left_handed":false,"auto_vault":false,"tap_draw":false}
const KEYS:=[KEY_W,KEY_S,KEY_A,KEY_D,KEY_E,KEY_SPACE,KEY_R,KEY_Q,KEY_C,KEY_X,KEY_TAB,KEY_V,KEY_Z,KEY_F,KEY_M,KEY_G,KEY_J,KEY_L,KEY_I,KEY_K,KEY_SHIFT]

var adaptive := true
var checkpoint := ""
var recent_area := ""
var hunt_mark := 0
var ayodhya:Dictionary={}
var dandaka:Dictionary={}
var books:Dictionary={}
var pilgrimage: Dictionary={}
var mithila_visits: Dictionary={}
var last_error := ""
signal storage_status(message:String)
var warning:=""
var local_write:=false

static func revision(data:ConfigFile) -> int:
	var value=data.get_value("storage","revision",0)
	return value if value is int and value>=0 else 0

func load_checkpoint() -> ConfigFile:
	# A quota error can leave an older, perfectly readable web copy
	# alongside a newer IndexedDB file. Never mix fields from two saves.
	var disk:=ConfigFile.new()
	for candidate in [path,path+".bak"]:
		if not FileAccess.file_exists(candidate):continue
		if disk.load(candidate)==OK and not disk.get_sections().is_empty():break
		disk=ConfigFile.new()
	if not OS.has_feature("web"):return disk
	var text=JavaScriptBridge.eval("try { localStorage.getItem("+JSON.stringify(storage_key())+") } catch (_) { null }",true)
	if text is String and not text.is_empty():
		var browser:=ConfigFile.new()
		# Legacy saves lack revision numbers. Keep their original priority
		# and prefer the synchronous copy for a tie.
		if browser.parse(text)==OK and not browser.get_sections().is_empty() and revision(browser)>=revision(disk):
			return browser
	return disk

func restore(testing: bool,mithila_preview: bool=false) -> void:
	path="user://mithila.cfg" if mithila_preview else PATH
	if testing:
		var id:="local"
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--label="): id=arg.get_slice("=",1).validate_filename()
		path="user://verification-"+id+".cfg"
	config=load_checkpoint()
	quality=clampi(int(config.get_value("display","quality",0)),0,MODES.size()-1)
	fps=60 if config.get_value("display","fps",30)==60 else 30
	volume=clampf(float(config.get_value("sound","volume",.74)),0.,1.)
	var level=config.get_value("game","difficulty",2)
	difficulty=level if level is int and level>=0 and level<=4 else 2
	var spoken=config.get_value("sound","speech","")
	speech_language=spoken if spoken in ["en","hi"] else suggested_voice()
	for prop:String in ACCESS:set(prop,bool(config.get_value("controls",prop,ACCESS[prop])))
	aim_assist=clampf(float(config.get_value("controls","aim_assist",1.)),.70,1.45)
	sensitivity=clampf(float(config.get_value("controls","sensitivity",1.)),.5,2.)
	aim_height=clampf(float(config.get_value("controls","aim_height",.0)),-.2,.2)
	var overrides=config.get_value("controls","bindings",{})
	bindings={}
	if overrides is Dictionary:
		for k:int in KEYS:
			if not overrides.has(k):continue
			var value=overrides[k]
			if value is int and can_assign(value):assign_key(k,value)

	adaptive=bool(config.get_value("display","adaptive",true))
	checkpoint=str(config.get_value("journey","scene",""))
	recent_area=str(config.get_value("journey","recent",""))
	var exile=config.get_value("journey","ayodhya_v1",{})
	ayodhya=exile.duplicate(true) if exile is Dictionary else {}
	var forest=config.get_value("journey","dandaka_v1",{})
	dandaka=forest.duplicate(true) if forest is Dictionary else {}
	var shelf=config.get_value("journey","books_v1",{})
	books=shelf.duplicate(true) if shelf is Dictionary else {}
	var visits=config.get_value("journey","mithila_visits",{})
	mithila_visits=visits.duplicate(true) if visits is Dictionary else {}
	var record=config.get_value("journey","mithila_v2",{})
	pilgrimage=record.duplicate(true) if record is Dictionary else {}
	hunt_mark=clampi(int(config.get_value("journey","trail",0)),0,4)

func key(action:int) -> int:
	return int(bindings.get(action,action))

func held(action:int) -> bool:
	return Input.is_physical_key_pressed(key(action))

func can_assign(code:int) -> bool:
	return code in KEYS or code>=KEY_A and code<=KEY_Z

func assign_key(action:int,code:int) -> void:
	if action not in KEYS or not can_assign(code) or code==key(action):return
	for other:int in KEYS:
		if key(other)==code:
			bindings[other]=key(action)
			break
	bindings[action]=code
	for k:int in bindings.keys():
		if bindings[k]==k:bindings.erase(k)

func translate(event:InputEvent) -> InputEvent:
	if not event is InputEventKey:return event
	var actual:int=event.physical_keycode if event.physical_keycode else event.keycode
	var mapped:int=bindings.find_key(actual) if bindings.values().has(actual) else KEY_NONE if bindings.has(actual) else actual
	if mapped==event.keycode:return event
	var copy:=event.duplicate() as InputEventKey
	copy.keycode=mapped as Key
	copy.physical_keycode=mapped as Key
	return copy

func stick_side(at:Vector2,extent:Vector2) -> bool:
	return at.y>extent.y*.52 and (at.x>extent.x*.63 if left_handed else at.x<extent.x*.37)

func stick_rest(extent:Vector2) -> Vector2:
	return Vector2(extent.x-132. if left_handed else 132.,extent.y-132.)

func storage_key() -> String:
	return "org.bowandbough.ramayana/"+path.get_file()

func save() -> bool:
	var ok:=write_checkpoint()
	var message:="" if ok else last_error
	if ok and OS.has_feature("web") and not local_write and not OS.is_userfs_persistent():
		message="Storage is temporary."
	if warning!=message:
		warning=message
		storage_status.emit(message)
	return ok

func write_checkpoint() -> bool:
	config.set_value("display","quality",quality)
	config.set_value("display","fps",fps)
	config.set_value("display","adaptive",adaptive)
	config.set_value("sound","volume",volume)
	config.set_value("game","difficulty",difficulty)
	config.set_value("sound","speech",speech_language)
	for prop:String in ACCESS:config.set_value("controls",prop,get(prop))
	config.set_value("controls","aim_assist",aim_assist)
	config.set_value("controls","sensitivity",sensitivity)
	config.set_value("controls","aim_height",aim_height)
	config.set_value("controls","bindings",bindings)
	config.set_value("journey","scene",checkpoint)
	config.set_value("journey","recent",recent_area)
	config.set_value("journey","trail",hunt_mark)
	config.set_value("journey","mithila_v2",pilgrimage)
	config.set_value("journey","mithila_visits",mithila_visits)
	config.set_value("journey","ayodhya_v1",ayodhya)
	config.set_value("journey","dandaka_v1",dandaka)
	config.set_value("journey","books_v1",books)
	# IndexedDB flushes on the browser's schedule. A checkpoint also needs to survive an immediate reload.
	if OS.has_feature("web"):
		config.set_value("storage","revision",revision(config)+1)
		var persisted=JavaScriptBridge.eval("try { localStorage.setItem("+JSON.stringify(storage_key())+","+JSON.stringify(config.encode_to_text())+"); 1 } catch (_) { 0 }",true)
		local_write=bool(persisted)
		if local_write:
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
