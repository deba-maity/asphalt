extends Control

const TRANSFER=preload("res://scripts/portable_journey.gd")
const ATLAS=preload("res://scripts/chapter_atlas.gd")
const FILE_NAME:="My journey.ramayana.json"
var transfer:=TRANSFER.new()
var ui
var d
var state:Dictionary={}
var title:Label
var current:Label
var info:Label
var save_button:Button
var take_back:Button
var install:Button
var picker:FileDialog
var file_body:=""
var web_pick:=false

func words(value:String,rect:Rect2,size:int,color:Color,roman:=false) -> Label:
	var label:Label=ui.label(value,size,color,roman)
	add_child(label)
	label.position=rect.position
	label.size=rect.size
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return label

func choice(y:int,caption:String,callback:Callable,main:=false) -> Button:
	var b:Button=ui.button(caption,callback,main)
	add_child(b)
	b.position=Vector2(48.,y)
	b.size=Vector2(325.,88.)
	return b

func open(hud) -> void:
	ui=hud
	d=ui.director
	d.mode="transfers"
	ui.fresh()
	ui.fill(ui.screen,Color("102424"))
	ui.pin(self,ui.safe,.5,.5,.5,.5,Vector4(-609,-347,609,347))
	words("Save transfers",Rect2(48.,3.,886.,83.),41,ui.CREAM,true)
	save_button=choice(108,"Export this journey",save_file,true)
	choice(211,"Import a file",load_file)
	take_back=choice(314,"Restore previous journey",restore)
	install=choice(442,"Replace current journey",confirm,true)
	choice(559,"Back to title",close)
	words("SAVED HERE",Rect2(422.,56.,644.,45.),18,ui.GOLD)
	current=words("",Rect2(422.,103.,754.,147.),21,ui.CREAM)
	title=words("",Rect2(422.,270.,760.,52.),21,ui.GOLD)
	info=words("",Rect2(422.,334.,741.,212.),22,ui.CREAM)
	words("Transfers include all ten story slots and visits. Your controls, sound and display settings stay on this device.",Rect2(422.,558.,733.,105.),18,ui.MUTE)
	refresh()
	notice("KEEP A COPY","Export before clearing this browser or changing devices. To continue elsewhere, open Save transfers there and import the file. You can check the incoming chapters before replacing anything.")
	save_button.grab_focus()
	d.refresh_budget()
	set_process(false)

func notes(record:Dictionary) -> String:
	var names:=PackedStringArray()
	if record.checkpoint!="":names.append("I · Mithila")
	if not record.ayodhya.is_empty():names.append("II · Ayodhya")
	if not record.dandaka.is_empty():names.append("III · Dandaka")
	for i in d.BEYOND.BOOKS.size():
		var entry:Dictionary=d.BEYOND.BOOKS[i]
		if entry.key in record.books:names.append(entry.numeral+" · "+ATLAS.PLACES[i+3])
	return "No chapters started" if names.is_empty() else "     /     ".join(names)

func refresh() -> void:
	current.text=notes(transfer.capture(d.profile))
	take_back.disabled=transfer.previous(d.profile).is_empty()

func notice(subject:String,body:String) -> void:
	state={}
	install.hide()
	title.text=subject
	info.text=body

func stage(text:String,rollback:=false) -> void:
	state=transfer.decode(text,d)
	if state.is_empty():
		notice("COULD NOT READ THE JOURNEY",transfer.failure)
		return
	title.text="PREVIOUS JOURNEY" if rollback else "JOURNEY IN THE FILE"
	info.text=notes(state)+"\n\nThis replaces every story slot, including any absent chapters. We will keep one copy of the journey shown above."
	install.text="Restore these chapters" if rollback else "Replace current journey"
	install.show()

func confirm() -> void:
	if state.is_empty():return
	if transfer.install(d,state):
		notice("JOURNEY SAVED","Return to the title and use Journey map to continue. Restore previous journey can undo this transfer.")
	else:notice("COULD NOT REPLACE THE JOURNEY",transfer.failure)
	refresh()
	save_button.grab_focus()

func restore() -> void:
	stage(transfer.previous(d.profile),true)

func save_file() -> void:
	file_body=transfer.encode(transfer.capture(d.profile))
	if file_body=="" or transfer.decode(file_body,d).is_empty():
		notice("COULD NOT EXPORT",transfer.failure)
		return
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(file_body.to_utf8_buffer(),FILE_NAME,"application/json")
		notice("DOWNLOAD REQUESTED","Check your browser downloads for "+FILE_NAME+". Keep that file to continue on another device.")
	else:choose(false)

func load_file() -> void:
	if not OS.has_feature("web"):
		choose(true)
		return
	notice("OPEN A JOURNEY","Choose the JSON file you exported. Your progress will stay as it is until you confirm a replacement.")
	# The browser owns the file selection. Only the selected text crosses
	# into Godot. Never interpolate file contents into executable script.
	JavaScriptBridge.eval("""
		(function(){
			const pick = document.createElement('input');
			pick.type = 'file';
			pick.accept = 'application/json,.json';
			const request = window.ramayanaSavePick = {text:null};
			pick.oncancel = () => request.text = 'cancel';
			pick.onchange = () => {
				const file = pick.files[0];
				if (!file || file.size>2097152) { request.text=''; return; }
				file.text().then(data => request.text=data, () => request.text='');
			};
			pick.click();
		})()
		""",true)
	web_pick=true
	set_process(true)

func _process(_delta:float) -> void:
	if not web_pick or not OS.has_feature("web"):return
	var result=JavaScriptBridge.eval("window.ramayanaSavePick && window.ramayanaSavePick.text",true)
	if result is String:
		stop_waiting()
		if result!="cancel":stage(result)

func stop_waiting() -> void:
	if web_pick:JavaScriptBridge.eval("delete window.ramayanaSavePick",true)
	web_pick=false
	set_process(false)

func choose(importing:bool) -> void:
	if is_instance_valid(picker):picker.queue_free()
	picker=FileDialog.new()
	picker.use_native_dialog=false
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE if importing else FileDialog.FILE_MODE_SAVE_FILE
	picker.title="Open a journey" if importing else "Export your journey"
	picker.add_filter("*.json","Journey files")
	picker.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if not importing:picker.current_file=FILE_NAME
	picker.file_selected.connect(open_from_disk if importing else save_to_disk)
	add_child(picker)
	picker.popup_centered_ratio(.78)

func open_from_disk(path:String) -> void:
	stage(transfer.read_file(path))

func save_to_disk(path:String) -> void:
	if path.get_extension().to_lower()!="json":
		notice("CHECK THE FILE NAME","Choose a name ending in .json.")
		return
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f:
		f.store_string(file_body)
		f.close()
		if file_body!="" and transfer.read_file(path)==file_body:
			notice("EXPORTED","Your journey is saved in\n"+path)
			return
	notice("COULD NOT EXPORT","Try another folder with space for this journey.")

func close() -> void:
	if is_instance_valid(picker) and picker.visible:
		picker.hide()
		return
	stop_waiting()
	d.show_menu()
