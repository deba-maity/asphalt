extends SceneTree

const MODES=preload("res://mithila/space/promise/challenge.gd")
const ACCESS=preload("res://mithila/space/promise/game_access.gd")
const PROFILE=preload("res://scripts/profile.gd")
const SUB=preload("res://mithila/space/promise/screen_ink.gd")
var failures:=0
var d
var complete:=[]
var orders:=[]

func _initialize() -> void:
	call_deferred("run")

func check(condition:bool,message:String) -> void:
	if not condition:
		failures+=1
		push_error(message)

func press(id:String) -> void:
	var button=d.hud.safe.find_child("Choose_"+id,true,false)
	check(is_instance_valid(button),"Missing button "+id)
	if is_instance_valid(button):button.pressed.emit()

func check_access() -> void:
	var passes:=ACCESS.new()
	for host in ["localhost","127.0.0.1","[::1]",""]:
		passes.configure(true,host)
		check(passes.preview and passes.permits("abhisheka"),"Local host was restricted")
	passes.configure(false,"preview.example")
	check(passes.permits("abhisheka"),"Preview host was restricted")
	passes.configure(true,"store.example")
	passes.journey_completed.connect(func(id):complete.append(id))
	check(passes.permits("drumsbelow") and not passes.permits("stonepath") and not passes.permits("abhisheka"),"Late chapter bypass")
	passes.crossed("drumsbelow","stonepath",false)
	check(complete.is_empty(),"Revisit counted as a trial")
	passes.crossed("drumsbelow","stonepath",true)
	passes.crossed("drumsbelow","stonepath",true)
	check(complete==["trial"] and not passes.permits("tataka"),"Trial consumed incorrectly")
	passes.sync_account(true,true,false)
	check(passes.permits("stonepath"),"Run must unlock IX")
	passes.crossed("abhisheka","credits",false)
	check(passes.run_active,"Replay consumed a run")
	passes.crossed("abhisheka","credits",true)
	check(complete==["trial","run"] and not passes.permits("stonepath"),"Run did not end")
	passes.sync_account(true,false,true)
	check(passes.permits("abhisheka"),"Owner locked out")
	check(ACCESS.OFFERS.run.price==25 and ACCESS.OFFERS.own.price==200,"Prices")

func run() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var gameplay_only:bool="--gameplay-only" in OS.get_cmdline_user_args()
	check(PROFILE.regional_voice("en_IN","")=="hi","India locale")
	check(PROFILE.regional_voice("en-US","Asia/Calcutta")=="hi","India zone")
	check(PROFILE.regional_voice("en_US","America/New_York")=="en","US")
	if not gameplay_only:check_access()
	var previous:=0
	for quality in 3:
		var hills:=preload("res://mithila/space/promise/foothills.gd").surface(quality)
		var count:=hills.surface_get_array_len(0)
		check(count>previous and hills.get_aabb().size.y>25.,"Terrain detail "+str(quality))
		previous=count
	var terrain=preload("res://mithila/space/promise/foothills.gd")
	for name in terrain.RELIEF:
		var mesh:ArrayMesh=terrain.surface(0,name)
		var envelope:=mesh.get_aabb()
		check(envelope.size.x>475. and envelope.size.z>512. and envelope.size.y>9.,"Missing outskirts "+name)
	check(terrain.region_for("openwater",{"lightmap":"kosala-ridge"})=="coast","Wrong coastline")
	check(terrain.region_for("himalaya",{"lightmap":"kosala-ridge"})=="peaks","Wrong mountains")
	check(terrain.region_for("wallwatch",{"lightmap":"kosala-vatsa"})=="siege","Missing ramparts")
	check(terrain.region_for("chitrakuta",{"lightmap":"kosala-ridge"})=="ridge","No ridge")
	var phrase:="The river is running faster today. Take the children up the bank and wait until the boats arrive."
	var opening_row:Array=preload("res://scripts/story.gd").SCENES.road[4][0]
	var opening:=SUB.subtitle(opening_row[0],opening_row[1],.06)
	for settings in [[964,25],[1208,26],[964,31],[807,24],[1208,31]]:
		var span:int=settings[0]
		var px:int=settings[1]
		var laid:=SUB.balance(opening,span,px)
		check(laid.replace("\n"," ")==opening,"Rewritten subtitle")
		var lines:=laid.split("\n")
		var widths:=[]
		for sentence in lines:
			var width:=ThemeDB.fallback_font.get_string_size(sentence,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			widths.append(width)
			check(width<=span and sentence.split(" ",false).size()>=3,"Unbalanced first line "+sentence)
		if lines.size()==2:
			check(minf(widths[0],widths[1])>.53*maxf(widths[0],widths[1]),"Subtitle fragment")
			check(lines[0].ends_with("fire."),"Split first sentence at the wrong word")
		print("CAPTION ",span," px ",px," lengths ",widths)
	check(SUB.balance(opening,1900.,25)==opening,"Stale narrow layout after resize")
	check(SUB.balance("First\nSecond",540.,31)=="First\nSecond","Lost intentional line break")
	check(SUB.balance("",1000.,31)=="","Missing subtitle should stay empty")
	var first:=SUB.subtitle("Rama",phrase,.1)
	var last:=SUB.subtitle("Rama",phrase,.91)
	check(first!="Rama" and first!=last and (first+" "+last.trim_prefix("Rama  ·  "))=="Rama  ·  "+phrase,"Subtitle phrase break")
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.profile.path="user://verification-options.cfg"
	d.profile.config=ConfigFile.new()
	if not gameplay_only:d.passes.checkout_requested.connect(func(id):orders.append(id))
	d.profile.difficulty=2
	d.profile.speech_language="en"
	d.audio.language="en"
	# Exercise the title settings before anything has started the mixer.
	d.audio.select_language("en")
	d.audio.select_language("hi")
	d.audio.prepare_audio()
	check(d.audio.take("road-0").get("bank","")=="hi","First playback ignored title language")
	d.audio.select_language("en")
	check(d.audio.take("iv-wildflowers-0").get("bank","")=="en","First load lost packed English lines")
	var walk={"director":d}
	for i in 5:
		d.profile.difficulty=i
		var guard:=MODES.new()
		var hits:=0
		for attempt in 12:
			hits+=1
			if guard.suffer(walk):break
		check(hits==[12,6,3,2,2][i],"Health scaling "+str(i))
		check(guard.strike(walk)==(i<=2),"Guard scaling "+str(i))
		if i>0:
			check(MODES.INCOMING[i-1]<MODES.INCOMING[i] and MODES.OUTGOING[i-1]>MODES.OUTGOING[i],"Damage order")
	for touch in [false,true]:
		d.force_touch=touch
		d.settings(false)
		press("game")
		await process_frame
		await process_frame
		for btn in d.hud.safe.find_children("*","Button",true,false):
			check(btn.get_global_rect().end.y<=721. and btn.get_global_rect().end.x<=1281.,"Overflow "+btn.text)
		press("difficulty4")
		check(d.profile.difficulty==4,"Pro selection")
		press("speech_languagehi")
		check(d.profile.speech_language=="hi","Hindi selection")
		if not gameplay_only:
			press("store")
			for product in ["run","own"]:
				press(product)
				press("cancel")
				press(product)
				press("confirm")
				check(d.passes.sample==product and orders.is_empty(),"Preview sent an order")
			d.access.back(d.hud)
		d.access.back(d.hud)
		d.close_settings()
	var saved:=ConfigFile.new()
	check(saved.load(d.profile.path)==OK and saved.get_value("sound","speech")=="hi" and saved.get_value("game","difficulty")==4,"Choices did not persist")
	d.audio.select_language("en")
	d.audio.speak("road-0")
	check(d.audio.current_line=="road-0","No road speech")
	d.audio.pause_dialogue(true)
	var original=d.audio.speech.stream
	var old:Dictionary=d.audio.take("road-0")
	d.audio.select_language("hi")
	check(d.audio.speech.stream==original and d.audio.take("road-0")==old,"Interrupted the current line")
	d.audio.pause_dialogue(false)
	d.audio.speak("road-1")
	var dubbed:Dictionary=d.audio.take("road-1")
	check(dubbed.get("bank","")=="hi" and d.audio.speech.playing and not dubbed.shapes.is_empty(),"No Hindi speech or mouth cues")
	d.audio.select_language("en")
	d.audio.speak("iv-wildflowers-0")
	check(d.audio.current_line=="iv-wildflowers-0" and d.audio.speech.playing,"No English speech after Chapter III")
	var overlay:=preload("res://mithila/space/promise/guide.gd").new()
	overlay.walk={"director":d,"phase":"activity"}
	d.profile.captions=true
	var spoken:=SUB.caption_text(overlay,"Sita",phrase)
	check(not spoken.is_empty() and spoken!=phrase,"No activity caption")
	d.audio.finish_line()
	check(SUB.caption_text(overlay,"Sita",phrase)==SUB.subtitle("Sita",phrase,1.),"Lost final phrase after audio")
	d.profile.captions=false
	check(SUB.caption_text(overlay,"Sita",phrase).is_empty(),"Caption flashed after audio")
	check(not SUB.caption_text(overlay,"","Move to the river.").is_empty(),"Instruction hidden with speech")
	d.profile.captions=true
	overlay.free()
	if gameplay_only:
		if failures==0:print("PASS desktop, touch, preferences, language switch, voice banks, combat and terrain")
		await d.quit_game(1 if failures else 0)
		return
	d.passes.configure(true,"store.example")
	d.start_at("stonepath",false,0)
	check(d.mode=="settings" and d.access.page==6 and not is_instance_valid(d.walk),"Direct access bypass")
	press("run")
	press("confirm")
	check(orders==["run"] and not d.passes.run_active,"Confirmation granted an unverified run")
	d.passes.sync_account(false,true,false)
	if failures==0:print("PASS settings on desktop and touch, profile, language switch, voice banks, combat, access and checkout")
	await d.quit_game(1 if failures else 0)
