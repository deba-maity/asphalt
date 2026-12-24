extends RefCounted

# A separate slot per book. Entering one of these chapters should never
# roll back a checkpoint in the forest, the city or the wedding.
const MOMENTS=preload("res://mithila/space/borrowed/recollections.gd")
const INDEX=preload("res://mithila/space/borrowed/contents.gd")
const JOURNEY:="res://mithila/space/borrowed/journey.gd"
const AREAS=INDEX.AREAS
const NAMES=INDEX.NAMES
const BOOKS=INDEX.BOOKS
const WAYS:="res://voices/borrowed-ways.json"
const LINES:="res://voices/borrowed.json"
const ACTING:="res://voices/borrowed-acting.json"

static func book_index(area:String) -> int:
	for i in BOOKS.size():
		if area in BOOKS[i].areas:return i
	return 0

static func last_open(d) -> int:
	for i in range(BOOKS.size()-1,-1,-1):
		var b:Dictionary=BOOKS[i]
		var area:String=d.profile.books.get(b.key,{}).get("area","")
		if area in b.areas:return i
		if area==b.end:return mini(i+1,BOOKS.size()-1)
	return 0

static func caption(d,index:int) -> String:
	var b:Dictionary=BOOKS[index]
	if d.profile.books.get(b.key,{}).get("area","") in b.areas:return "Continue   ·   "+b.place
	return "IV   ·   Panchavati" if BOOKS.size()==1 else "Chapters IV–"+BOOKS[-1].numeral+"   ›"

static func checkpoint(d) -> void:
	if not d.campaign_save:return
	var volume:Dictionary=BOOKS[book_index(d.scene_id)]
	d.route_data.play=d.played_seconds
	d.route_data.film=d.directed_seconds
	d.profile.books[volume.key]=d.route_data.duplicate(true)
	d.persist_progress(d.route_data.area)

# Seed a new book only once. Revisit and Resume subsequently read their
# own first-visit snapshot, even if an earlier chapter has been replayed.
const CARRY:={
	"kishkindha":["wing_path","way_home","hospitality","iv_blossom","iv_ribbon","iv_plea"],
	"south":["v_ring","v_first","v_shore"],
	"lanka":["vi_jatayu","vi_view","search_front","son_of_wind","vi_scout_first","vi_shore","vi_air"],
	"crossing":["vii_watch","vii_private","vii_message","vii_intercession","vii_return","vii_landing","vii_residents"],
	"night":["viii_clear","viii_support","viii_gates","viii_line","viii_report","viii_voice","viii_refuge","vii_private","vii_message","vii_watch"],
	"dawn":["viii_support","ix_traces","ix_broken","ix_message","ix_assist","ix_memory","ix_ascent","ix_first_herb","ix_rescue_first","ix_summit_return","ix_herbs","ix_among","vii_private","viii_gates","viii_voice","ix_path","ix_rescued"]
}

static func received(d,index:int) -> Dictionary:
	var history:Dictionary={}
	if index==0:
		var forest:Dictionary=d.profile.dandaka.get("choices",{})
		for k in ["first_cup","dry_side","field_sign","clean_seed","sky_path","sages_watch","heard_string"]:
			if k in forest:history[k]=forest[k]
	else:
		var parent:Dictionary=d.profile.books.get(BOOKS[index-1].key,{})
		var before:Dictionary=parent.get("choices",{})
		for k in CARRY.get(BOOKS[index].key,[]):
			if k in before:history[k]=before[k]
	if BOOKS[index].key=="lanka":
		var home:Dictionary=d.profile.ayodhya.get("choices",{})
		for key in ["sheltered_crow","bow_lowered","thread_seen"]:
			if key in home:history[key]=home[key]
		var forest_home:Dictionary=d.profile.dandaka.get("choices",{})
		if "thread" in forest_home:history.thread=forest_home.thread
		var cottage:Dictionary=d.profile.books.get("borrowed",{}).get("choices",{})
		for k in ["iv_blossom","iv_ribbon"]:
			if k in cottage:history[k]=cottage[k]
	if BOOKS[index].key=="dawn":
		# Remember the old road exactly as it was on the first visit to X.
		# A later replay of Ayodhya must not change the homecoming mid-route.
		var roads:Dictionary=d.profile.ayodhya.get("choices",{})
		for key in ["petition","households","road_help","kiln_lamp","potters_safe","road","bow_lowered","sheltered_crow","supply","thread_seen","unarmed"]:
			if key in roads:history[key]=roads[key]
		var grove:Dictionary=d.profile.dandaka.get("choices",{})
		if "thread" in grove:history.thread=grove.thread
	return history.duplicate(true)

static func begin(d,index:int=0,restart:=false) -> void:
	var book:Dictionary=BOOKS[index]
	var saved:Dictionary=d.profile.books.get(book.key,{})
	var resume:bool=not restart and saved.get("area","") in book.areas
	d.route_data=saved.duplicate(true) if resume else {"choices":received(d,index)}
	d.played_seconds=float(d.route_data.get("play",.0))
	d.directed_seconds=float(d.route_data.get("film",.0))
	d.start_at(d.route_data.get("area",book.areas[0]),true,0)

static func visit(d,id:String) -> void:
	var book:Dictionary=BOOKS[book_index(id)]
	var saved:Dictionary=d.profile.books.get(book.key,{})
	var past:Dictionary=saved.get("solved",{})
	var memory:Dictionary=past.get("visits",{}).get(id,{})
	if memory.is_empty():return
	var history:Array=past.get("history",[])
	d.route_data={"choices":memory.choices.duplicate(true),"solved":{"history":history.slice(0,int(memory.count))}}
	d.played_seconds=.0
	d.directed_seconds=.0
	d.start_at(id,false,0)

static func add_entry(ui,box,label:String,callback:Callable,primary:=false) -> void:
	var entry:Button=ui.button(label,callback,primary)
	if ui.director.force_touch or DisplayServer.is_touchscreen_available():entry.custom_minimum_size.y=88
	box.add_child(entry)

static func open(d,page:=0) -> void:
	d.mode="chapters"
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.shade(.81,true)
	var box=ui.stack(64,50,540)
	var side=ui.stack(661,50,535)
	var volume:Dictionary=BOOKS[page]
	var saved:Dictionary=d.profile.books.get(volume.key,{})
	var area:String=saved.get("area","")
	var memories:Dictionary=saved.get("solved",{}).get("visits",{})
	box.add_child(ui.label("CHAPTER "+volume.numeral,22,ui.GOLD,true))
	box.add_child(ui.label(volume.title,34,ui.CREAM,true))
	if area in volume.areas:
		box.add_child(ui.label("Continue from "+NAMES[AREAS.find(area)],20,ui.MUTE))
		add_entry(ui,box,"Continue",ui.play_chapter.bind(page+3),true)
	else:
		add_entry(ui,box,"Replay chapter" if area==volume.end else "Begin chapter",ui.play_chapter.bind(page+3),true)
	if not MOMENTS.areas(d,page).is_empty():
		add_entry(ui,box,"Replay a moment",MOMENTS.menu.bind(d,page))
	if page>0:add_entry(ui,box,"‹  "+BOOKS[page-1].title,open.bind(d,page-1))
	if page+1<BOOKS.size():add_entry(ui,box,BOOKS[page+1].title+"  ›",open.bind(d,page+1))
	add_entry(ui,box,"Return to title",d.show_menu)
	side.add_child(ui.label("REVISIT A PLACE",22,ui.GOLD,true))
	if memories.is_empty():
		side.add_child(ui.label("Places will appear here as you reach them.",20,ui.CREAM))
	else:
		var list:=ScrollContainer.new()
		list.custom_minimum_size=Vector2(498.,496.)
		side.add_child(list)
		var column:=VBoxContainer.new()
		column.custom_minimum_size.x=475.
		list.add_child(column)
		for id:String in volume.areas:
			if id in memories:add_entry(ui,column,NAMES[AREAS.find(id)],visit.bind(d,id))
		list.follow_focus=true
		side.add_child(ui.label("Revisits leave your checkpoint intact.",20,ui.MUTE))
	ui.initial_focus.grab_focus()
	d.refresh_budget()

static func finish(d) -> void:
	var index:=book_index(d.scene_id)
	var volume:Dictionary=BOOKS[index]
	d.close_walk()
	d.audio.finish_line()
	d.audio.clear_effects()
	d.mode="chapter_end"
	d.route_data.area=volume.end
	checkpoint(d)
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.shade(.8,true)
	var box=ui.stack(74,63,869)
	box.add_child(ui.label("CHAPTER "+volume.numeral+"    /    "+("COMPLETE" if d.campaign_save else "REVISIT"),21,ui.GOLD))
	box.add_child(ui.label(volume.title,40,ui.CREAM,true))
	box.add_child(ui.label(volume.closing,22,ui.CREAM))
	var played:=int(d.played_seconds)
	var film:=int(d.directed_seconds)
	box.add_child(ui.label("Play   %02d:%02d      Scenes   %02d:%02d"%[played/60,played%60,film/60,film%60],20,ui.GOLD))
	var onward:bool=d.campaign_save and index+1<BOOKS.size()
	if onward:add_entry(ui,box,"Continue to "+BOOKS[index+1].place,ui.play_chapter.bind(index+4),true)
	add_entry(ui,box,"Return to title",d.show_menu,not onward)
	add_entry(ui,box,"Choose a place",open.bind(d,index))
	if d.campaign_save:add_entry(ui,box,"Replay chapter",ui.play_chapter.bind(index+3))
	ui.initial_focus.grab_focus()
	d.refresh_budget()
