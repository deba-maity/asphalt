extends RefCounted
# Kept independent of the scenery and cast so the title can load first.
const VISITS=preload("res://mithila/space/dandaka/visits.gd")
const JOURNEY:="res://mithila/space/dandaka/journey.gd"
const AREAS:=["atri","viradha","dandaka","torrent","agastya","panchavati","lances","refuge","janasthana","trishira","khara","homefire"]
const NAMES:=["Atri and Anasuya","The invulnerable one","The forest paths","Monsoon crossing","The sage’s gift","Panchavati","Fourteen lances","The cave","Janasthana","Three arrows","The last chariot","The evening fire"]
const WAYS:="res://voices/dandaka-ways.json"
const LINES:="res://voices/dandaka.json"
const ACTING:="res://voices/dandaka-acting.json"
const END:="stillness"
const TITLE:="A home in the forest"

static func caption(d) -> String:
	var area:String=d.profile.dandaka.get("area","")
	if area in AREAS:return "Continue Dandaka"
	return "Replay Dandaka" if area==END else "Chapter III   ·   Dandaka"

static func begin(d,again:=false) -> void:
	var saved:Dictionary=d.profile.dandaka
	var resume:bool=not again and saved.get("area","") in AREAS
	d.route_data=saved.duplicate(true) if resume else {}
	d.played_seconds=float(d.route_data.get("play",0.))
	d.directed_seconds=float(d.route_data.get("film",0.))
	d.start_at(d.route_data.get("area",AREAS[0]),true,0)

static func checkpoint(d) -> void:
	if not d.campaign_save:return
	d.route_data.play=d.played_seconds
	d.route_data.film=d.directed_seconds
	d.profile.dandaka=d.route_data.duplicate(true)
	d.persist_progress(d.route_data.area)

static func finish(d) -> void:
	d.close_walk()
	d.audio.finish_line()
	d.audio.clear_effects()
	d.mode="chapter_end"
	d.route_data.area=END
	checkpoint(d)
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.shade(.72,true)
	var compact:bool=d.force_touch or DisplayServer.is_touchscreen_available()
	var box=ui.stack(78,53 if compact else 102,680)
	box.add_child(ui.label("CHAPTER III    /    "+("COMPLETE" if d.campaign_save else "REVISIT"),20,ui.GOLD))
	box.add_child(ui.label(TITLE,46,ui.CREAM,true))
	box.add_child(ui.label("The three return to Panchavati.",23,ui.CREAM))
	var played:=int(d.played_seconds)
	var film:=int(d.directed_seconds)
	box.add_child(ui.label("Play   %02d:%02d      Scenes   %02d:%02d"%[played/60,played%60,film/60,film%60],20,ui.GOLD))
	if d.campaign_save:box.add_child(ui.button("Continue to Panchavati",ui.play_chapter.bind(3),true))
	box.add_child(ui.button("Return to title",d.show_menu,not d.campaign_save))
	if not d.profile.dandaka.get("solved",{}).get("visits",{}).is_empty():
		box.add_child(ui.button("Revisit Dandaka",VISITS.open.bind(d)))
	if d.campaign_save:box.add_child(ui.button("Replay Dandaka",ui.play_chapter.bind(2)))
	if compact:
		for item in box.get_children():
			if item is Button:item.custom_minimum_size.y=88
	ui.initial_focus.grab_focus()
	d.refresh_budget()
