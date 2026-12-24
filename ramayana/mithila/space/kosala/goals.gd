extends RefCounted

# The menu is available before either chapter's models or voices mount.
# A goal reuses the normal encounter, with an independent starting snapshot.
const CITY:={
	"watch":["ayodhya",10,"The shield line","Stop all six arrows at the crossing."],
	"hill":["ayodhya",10,"The high ground","Break six bows with just six arrows."],
	"ride":["ayodhya",10,"The road home","Clear eight turns without hitting a cart."],
	"crossing":["ayodhya",10,"Room on the road","Stop for both workers and clear all eight turns."],
	"rescue":["ayodhya",80,"Kaikeyi’s escape","Avoid all ten volleys and save the king."],
}
const FOREST:={
	"spear":["viradha",20,"Viradha’s spear","Break the spear using only two shots."],
	"fourteen":["lances",20,"At the cottage","Counter both attacks without injury."],
	"axle":["janasthana",30,"The wrecked cart","Let the cart stop an arrow on the first pass."],
	"storm":["janasthana",60,"Under five thousand","Find every gap. Lose no health."],
	"triple":["trishira",20,"Three arrows","Parry three times with the sword."],
	"barrage":["khara",10,"Crossfire","Use both sidesteps and rolls. Take no hits."],
	"wheel":["khara",20,"The last chariot","Bring Khara down without being hit."],
	"mace":["khara",30,"Khara on foot","Finish all three attacks in six shots. Take no hits."],
}

var key:=""
var forest:=false
var target_text:=""
var clean:=true
var concluded:=false

static func choices(d,third:bool) -> Dictionary:
	var save:Dictionary=d.profile.dandaka if third else d.profile.ayodhya
	return save.get("solved",{}).get("visits",{})

static func back_to_places(d,third:bool) -> void:
	if third:d.DANDAKA.VISITS.open(d)
	else:d.KOSALA.VISITS.open(d)

static func open(d,third:bool) -> void:
	d.mode="chapters"
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.fill(ui.screen,Color("081717ec"))
	var cards:=FOREST if third else CITY
	var reached:=choices(d,third)
	var heading=ui.label("CHAPTER III    /    REVISIT" if third else "CHAPTER II    /    REVISIT",17,ui.GOLD)
	ui.pin(heading,ui.safe,0.,0.,0.,0.,Vector4(74,37,874,66))
	ui.pin(ui.label("Optional goals",39,ui.CREAM,true),ui.safe,0.,0.,0.,0.,Vector4(74,64,871,121))
	var note=ui.label("Play one encounter. Your saved journey stays where you left it.",21,ui.MUTE)
	ui.pin(note,ui.safe,0.,0.,0.,0.,Vector4(74,125,977,158))
	var back=ui.button("Back",back_to_places.bind(d,third))
	ui.pin(back,ui.safe,0.,0.,0.,0.,Vector4(1032,47,1197,134))
	var first:Button
	var n:=0
	for id:String in cards:
		var row:Array=cards[id]
		var x:=74.+572.*(n%2)
		var y:=185.+(125. if third else 150.)*floorf(n/2.)
		var box:=Vector4(x,y,x+550.,y+(110. if third else 132.))
		n+=1
		if not reached.has(row[0]):
			ui.fill(ui.safe,Color("1c2c2b"),Vector4.ZERO,box)
			var text=ui.label("Visit this place to unlock",19,ui.MUTE)
			text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			ui.pin(text,ui.safe,0.,0.,0.,0.,box)
			continue
		var button:Button=ui.button("%s\n%s"%[row[2],row[3]],start.bind(d,id))
		button.add_theme_font_size_override("font_size",21)
		ui.pin(button,ui.safe,0.,0.,0.,0.,box)
		if not first:first=button
	if first:first.grab_focus()
	else:back.grab_focus()
	d.refresh_budget()

static func start(d,id:String) -> void:
	var third:=FOREST.has(id)
	var row:Array=(FOREST if third else CITY).get(id,[])
	if row.is_empty():return
	var place:String=row[0]
	var reached:=choices(d,third)
	if not reached.has(place):return
	var memory:Dictionary=reached[place]
	var choices_at_entry:Dictionary=memory.get("choices",{}).duplicate(true)
	if not third:
		choices_at_entry.erase("potters_safe")
		choices_at_entry.erase("watch")
		choices_at_entry.erase("road_help")
		match id:
			"hill":choices_at_entry.watch={"stage":"shoot","wave":6,"broken":[]}
			"ride","crossing":choices_at_entry.watch={"stage":"ride","wave":6,"road":0,"broken":[0,1,2,3,4,5]}
			"rescue":
				choices_at_entry.potters_safe=true
				choices_at_entry.under_fire={"escape":false,"index":0}
	d.route_data={"area":place,"leg":row[1],"choices":choices_at_entry,"goal":id}
	d.played_seconds=.0
	d.directed_seconds=.0
	d.start_at(place,false,0)

func select(w) -> bool:
	if w.director.campaign_save:return false
	key=w.director.route_data.get("goal","")
	if key.is_empty():return false
	forest=FOREST.has(key)
	var row:Array=(FOREST if forest else CITY).get(key,[])
	if row.is_empty() or row[0]!=w.area or row[1]!=w.rows[w.leg].step:return false
	if forest and key!=w.rows[w.leg].task:return false
	return true

func story(w) -> bool:
	if key=="rescue":
		var rescue=w.tasks.rescue
		clean=rescue.misses==0
		target_text="%d / 10 safe"%rescue.salvoes
		return rescue.state=="clear" and rescue.age>.71
	var s=w.tasks.settlement
	match key:
		"watch":
			clean=s.missed==0
			target_text="%d / 6 caught"%s.hits
			return s.state=="signal"
		"hill":
			clean=s.shooter.shots<=6 and s.shooter.blocked==0
			target_text="%d / 6 shots"%s.shooter.shots
			return s.state=="ride"
		"crossing":
			clean=s.missed==0 and s.crossing.answered.size()==2
			target_text="%d / 2 crossings"%s.crossing.answered.size()
			return s.state=="dismount"
		"ride":
			clean=s.missed==0
			target_text="%d / 8 turns"%s.road_index
			return s.state=="dismount"
	return false

# Only the on-foot trial keeps the same health and arrow count between
# attacks. The story keeps its dialogue and individual checkpoints.
func continues(a) -> bool:
	if key!="mace":return false
	var next:String={"mace":"tree","tree":"last"}.get(a.mode,"")
	return next!="" and a.w.leg+1<a.w.rows.size() and a.w.rows[a.w.leg+1].task==next

func combat(a) -> bool:
	match key:
		"barrage":
			var mixed:bool=a.duel.dodge>0 and a.duel.touch>0
			clean=a.attempts==0 and a.hearts==3 and (not concluded or mixed)
			target_text="Both moves" if mixed else "Sidestep" if a.duel.dodge else "Roll" if a.duel.touch else "Evade"
		"mace":
			clean=clean and a.attempts==0 and a.hearts==3 and a.shots<=6 and a.missed_shots==0
			if concluded:clean=clean and a.mode=="last" and a.shots==6
			target_text="%d / 6 shots"%a.shots
		"spear":
			clean=a.attempts==0 and a.shots<=2
			target_text="%d / 2 shots"%a.shots
		"fourteen","wheel","storm":
			clean=a.attempts==0 and a.hearts==3
			target_text="No hits taken"
			# A timely last shot can break the final flight in the air.
			if key=="storm" and concluded:clean=clean and a.salvos.avoided==a.salvos.lanes
		"triple":
			clean=a.attempts==0 and (a.count<3 or a.ward.stops>=3)
			target_text="%d / 3 parries"%a.ward.stops
		"axle":
			var held:bool=a.debris().shelter
			clean=a.attempts==0 and (a.count==0 or held)
			target_text="Cart held" if held else "Use cover"
	return concluded

func observe(w) -> bool:
	var finished:=combat(w.tasks) if forest else story(w)
	if not finished:return false
	var d=w.director
	d.close_walk()
	d.audio.finish_line()
	d.audio.clear_effects()
	d.mode="chapters"
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.shade(.77,true)
	var row:Array=(FOREST if forest else CITY)[key]
	var box=ui.stack(78.,82.,709.)
	box.add_child(ui.label("GOAL MET" if clean else "GOAL MISSED",22,ui.GOLD))
	box.add_child(ui.label(row[2],43,ui.CREAM,true))
	box.add_child(ui.label(row[3],23,ui.CREAM))
	var score_text:String=d.trials.record(d,d.trials.score_id(row[0],key),clean)
	var result=ui.label((target_text if clean else "Goal missed")+score_text,21,ui.MUTE)
	result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	result.name="GoalResult"
	result.set_meta("achieved",clean)
	box.add_child(result)
	var goals:Button=ui.button("All practice goals",d.trials.open.bind(d,d.trials.pending_only)) if d.trials.browsing else ui.button("Optional goals",open.bind(d,forest))
	for button:Button in [ui.button("Try again",start.bind(d,key),true),goals,ui.button("Return to Revisit",back_to_places.bind(d,forest))]:
		button.custom_minimum_size.y=88.
		box.add_child(button)
	d.trials.offer_next(d)
	ui.initial_focus.grab_focus()
	d.refresh_budget()
	return true

func draw(ui) -> void:
	var strip:=Rect2(ui.size.x-456.,118. if ui.timing.visible else 23.,264.,52.)
	ui.strip(strip)
	var message:="Goal   ·   "+target_text if clean else "Goal missed"
	var tint:Color=ui.MINT if clean else ui.GOLD
	ui.text_ink(message,strip.get_center()+Vector2.DOWN*7.,21,tint,248.,true)
