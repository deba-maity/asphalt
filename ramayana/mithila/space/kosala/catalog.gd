extends RefCounted

const VISITS=preload("res://mithila/space/kosala/visits.gd")
const JOURNEY:="res://mithila/space/kosala/journey.gd"
const AREAS:=["ayodhya","farewell","sarayu","departure","tamasa","ganga","vatsa","prayaga","hermitage","monsoon","bereft","ingudi","chitrakuta","brothers","paduka","nandigrama"]
const WAYS:="res://voices/kosala-ways.json"
const LINES:="res://voices/kosala.json"

static func caption(director) -> String:
	var area:String=director.profile.ayodhya.get("area","")
	if area in AREAS:return "Continue Ayodhya"
	return "Replay Ayodhya" if area=="regency" else "Chapter II   ·   Ayodhya"

static func begin(director,again:=false) -> void:
	var saved:Dictionary=director.profile.ayodhya
	var area:String=saved.get("area","")
	if again or area not in AREAS:
		director.route_data={}
		area="ayodhya"
	else:
		director.route_data=saved.duplicate(true)
	director.played_seconds=float(director.route_data.get("play",0.))
	director.directed_seconds=float(director.route_data.get("film",0.))
	director.start_at(area,true,0)

static func checkpoint(director) -> void:
	if not director.campaign_save:return
	director.route_data.play=director.played_seconds
	director.route_data.film=director.directed_seconds
	director.profile.ayodhya=director.route_data.duplicate(true)
	director.persist_progress(director.route_data.area)

static func finish(director) -> void:
	director.close_walk()
	director.audio.finish_line()
	director.audio.clear_effects()
	director.mode="chapter_end"
	director.route_data.area="regency"
	checkpoint(director)
	var ui=director.hud
	ui.fresh()
	ui.title_background()
	ui.shade(.72,true)
	var compact:bool=director.force_touch or DisplayServer.is_touchscreen_available()
	var box=ui.stack(78,53 if compact else 102,625)
	box.add_child(ui.label("CHAPTER II    /    COMPLETE" if director.campaign_save else "CHAPTER II    /    REVISIT",20,ui.GOLD))
	box.add_child(ui.label("The empty throne",47,ui.CREAM,true))
	box.add_child(ui.label("Bharata keeps faith at Nandigrama.",23,ui.CREAM))
	var played:=int(director.played_seconds)
	var film:=int(director.directed_seconds)
	box.add_child(ui.label("Play   %02d:%02d      Scenes   %02d:%02d"%[played/60,played%60,film/60,film%60],20,ui.GOLD))
	if director.campaign_save:
		box.add_child(ui.button("Continue to Dandaka",ui.play_chapter.bind(2),true))
	box.add_child(ui.button("Return to title",director.show_menu,not director.campaign_save))
	if not director.profile.ayodhya.get("solved",{}).get("visits",{}).is_empty():
		box.add_child(ui.button("Revisit a place",VISITS.open.bind(director)))
	if director.campaign_save:
		box.add_child(ui.button("Replay Ayodhya",ui.play_chapter.bind(1)))
	if compact:
		for item in box.get_children():
			if item is Button:item.custom_minimum_size.y=88
	ui.initial_focus.grab_focus()
	director.refresh_budget()
