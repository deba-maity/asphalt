extends RefCounted

# All of these are profile settings. They survive a retry, changing chapters
# or replaying an earlier encounter without changing the campaign position.
const NAMES:=["Forward","Back","Step left","Step right","Interact","Draw / loose","Dodge","Jump / vault","Crouch","Change stance","Focus","Centre view","Lower bow","Skip","Map","Toggle trail","Look left","Look right","Look up","Look down","Sprint"]
const AIM:=[.70,1.,1.45]
const CAMERA:=[.5,.75,1.,1.25,1.5,2.]
const HEIGHT:=[-.18,-.09,.0,.09,.18]
var page:=-1
var capture:=0
var focus:=""
var selected:Button
const LEVELS=preload("res://mithila/space/promise/challenge.gd")

func reset() -> void:
	page=-1
	capture=0
	focus=""
	selected=null

func entry(h,where,words:String,verb:Callable,id:String,primary:=false) -> Button:
	var btn:Button=h.button(words,verb,primary)
	btn.name="Choose_"+id
	btn.custom_minimum_size=Vector2(0.,88. if h.director.force_touch or DisplayServer.is_touchscreen_available() else 68.)
	where.add_child(btn)
	if focus==id:selected=btn
	return btn

func add_to(h) -> void:
	var n=h.stack(671,32,520)
	n.add_child(h.label("Controls and access",36,h.CREAM,true))
	entry(h,n,"Difficulty, speech and game access",open.bind(h,5),"game")
	entry(h,n,"Aiming and movement",open.bind(h,0),"aiming")
	entry(h,n,"Captions and motion",open.bind(h,1),"motion")
	entry(h,n,"Keyboard bindings",open.bind(h,2),"keys")
	n.add_child(h.label(LEVELS.NAMES[h.director.profile.difficulty]+"    ·    "+("Hindi" if h.director.profile.speech_language=="hi" else "English")+" speech",18,h.MUTE))

func back(h) -> void:
	if capture!=0:
		capture=0
		open(h,page)
	elif page==6:
		if h.director.passes.selection!="":h.director.passes.choose(h,"")
		else:open(h,5)
	elif page>=0:
		reset()
		h.settings(h.director.settings_paused)
	else:h.director.close_settings()

func input(h,event:InputEvent) -> bool:
	if capture==0:return false
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE:back(h)
		else:
			var actual:int=event.physical_keycode if event.physical_keycode else event.keycode
			if h.director.profile.can_assign(actual):
				h.director.profile.assign_key(capture,actual)
				h.director.persist_profile()
				capture=0
				open(h,page)
	return true

func listen(h,code:int) -> void:
	capture=code
	focus=str(code)
	open(h,page)

func defaults(h) -> void:
	h.director.profile.bindings.clear()
	h.director.persist_profile()
	open(h,page)

func vary(h,prop:String,allowed:Array) -> void:
	var p=h.director.profile
	var now=p.get(prop)
	p.set(prop,not bool(now) if allowed.is_empty() else allowed[(allowed.find(now)+1)%allowed.size()])
	h.director.persist_profile()
	focus=prop
	open(h,page)

func toggle(h,box,id:String,words:String,on:="",off:="") -> void:
	var state:bool=h.director.profile.get(id)
	var flag:String=(on if state else off) if on!="" else ("On" if state else "Off")
	entry(h,box,words+"     ·     "+flag,vary.bind(h,id,[]),id,state)

func game_choice(h,prop:String,value) -> void:
	var d=h.director
	d.profile.set(prop,value)
	if prop=="speech_language":d.audio.select_language(value)
	d.persist_profile()
	focus=prop+str(value)
	open(h,5)

func game_options(h) -> void:
	var p=h.director.profile
	h.fresh()
	h.fill(h.screen,Color("081515fb"))
	var a=h.stack(74,35,522)
	var b=h.stack(652,35,546)
	a.add_child(h.label("Difficulty",36,h.CREAM,true))
	for i in LEVELS.NAMES.size():
		entry(h,a,LEVELS.NAMES[i],game_choice.bind(h,"difficulty",i),"difficulty"+str(i),p.difficulty==i)
	b.add_child(h.label("Spoken language",36,h.CREAM,true))
	for id in ["en","hi"]:
		entry(h,b,"English" if id=="en" else "Hindi    ·    Draft",game_choice.bind(h,"speech_language",id),"speech_language"+id,p.speech_language==id)
	b.add_child(h.label("From the next line. Menus and subtitles stay in English.",18,h.MUTE))
	entry(h,b,"Campaign access and prices",open.bind(h,6),"store")
	b.add_child(h.label(LEVELS.NAMES[p.difficulty],24,h.GOLD,true))
	var detail:Label=h.label(LEVELS.SUMMARY[p.difficulty],20,h.CREAM)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.add_child(detail)
	var btn:Button=h.button("Back",back.bind(h),true)
	h.pin(btn,h.safe,0,0,0,0,Vector4(74,586,428,675))
	if is_instance_valid(selected):selected.grab_focus()
	else:a.get_child(p.difficulty+1).grab_focus()

func open(h,next:int) -> void:
	if page!=next:focus=""
	page=next
	selected=null
	if page==5:
		game_options(h)
		return
	if page==6:
		h.director.passes.choose(h,"")
		return
	var p=h.director.profile
	h.fresh()
	h.fill(h.screen,Color("081515fb"))
	var a=h.stack(74,104,538)
	var b=h.stack(658,104,540)
	var heading:String=["Aiming and movement","Captions and motion","Keyboard    ·    Travel","Keyboard    ·    Combat","Keyboard    ·    Camera and sprint"][page]
	h.pin(h.label(heading,38,h.CREAM,true),h.safe,0,0,0,0,Vector4(74,26,1180,90))
	if page==0:
		toggle(h,a,"tap_draw","Draw the bow","Tap twice","Hold")
		entry(h,a,"Aim assistance     ·     "+["Precise","Standard","Wide"][maxi(0,AIM.find(p.aim_assist))],vary.bind(h,"aim_assist",AIM),"aim_assist")
		entry(h,a,"Look sensitivity     ·     %d%%"%roundi(100.*p.sensitivity),vary.bind(h,"sensitivity",CAMERA),"sensitivity")
		toggle(h,b,"left_handed","Move stick","Right","Left")
		toggle(h,b,"auto_vault","Automatic low vault")
		entry(h,b,"Touch aim offset     ·     %d%%"%roundi(100.*p.aim_height),vary.bind(h,"aim_height",HEIGHT),"aim_height")
		h.pin(h.label("Tap twice holds the first draw until the second tap. Lower the bow to cancel.",20,h.MUTE),h.safe,0,0,0,0,Vector4(74,443,1212,496))
	elif page==1:
		toggle(h,a,"captions","Subtitles")
		toggle(h,a,"large_text","Larger captions")
		toggle(h,a,"contrast","High contrast warnings")
		toggle(h,b,"reduce_motion","Reduced camera motion")
		toggle(h,b,"steady_light","Reduce flashes")
	else:
		var offset:=(page-2)*8
		for j in range(offset,mini(p.KEYS.size(),offset+8)):
			var code:int=p.KEYS[j]
			var line:String=NAMES[j]+"      ·      "+OS.get_keycode_string(p.key(code))
			entry(h,a if j-offset<4 else b,"Press a key…" if capture==code else line,listen.bind(h,code),str(code),capture==code)
		var hint:="Choose a letter, Tab, Shift or Space. Occupied bindings swap. Esc cancels." if capture else "Select an action, then press a new key. Arrow keys remain available."
		h.pin(h.label(hint,20,h.MUTE),h.safe,0,0,0,0,Vector4(74,507,1206,561))
		var swap:Button=h.button(["Combat keys","Camera keys","Travel keys"][page-2],open.bind(h,2 if page==4 else page+1))
		h.pin(swap,h.safe,0,0,0,0,Vector4(456,586,796,675))
		var restore:Button=h.button("Restore defaults",defaults.bind(h))
		h.pin(restore,h.safe,0,0,0,0,Vector4(824,586,1199,675))
	var exit_btn:Button=h.button("Cancel" if capture else "Back",back.bind(h),true)
	h.pin(exit_btn,h.safe,0,0,0,0,Vector4(74,586,428,675))
	if is_instance_valid(selected):selected.grab_focus()
	else:exit_btn.grab_focus()
