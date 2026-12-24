extends RefCounted

# Goals use results already earned in play. None feed back into the
# narrative, and a scene without an explicit skill goal has no grade.
const CLEAN:={
	"court_indrajit":["vii_volley","Evade every volley"],
	"court_bonds":["vii_disguise","Keep the disguise through every turn"],
	"embassy_roof":["viii_roof","Land every strike on the first leap"],
	"embassy_flight":["viii_volleys","Cross the roofs without a missed landing"],
	"embassy_standards":["viii_orders","Post all four captains without a correction"],
	"embassy_wrestle":["viii_grapples","Counter every hold at the gate"],
	"siege_cover":["ix_cover","Reach every rock between volleys"],
	"giant_recover":["ix_flank","Free both fighters without a missed leap"],
	"giant_climb":["ix_climb","Find every handhold on the first try"],
	"giant_tremor":["ix_stumbles","Bring all three back without stumbling"],
	"giant_remnant":["ix_remnants","Rally the company without a missed call"],
	"spear_shadow":["x_darkness","Cross the darkness without a wrong turn"]
}

static func card(goal:String,met:bool,note:String) -> Dictionary:
	return {"goal":goal,"met":met,"note":note}

static func result(task:String,choices:Dictionary) -> Dictionary:
	if task in CLEAN:
		var key:String=CLEAN[task][0]
		if not choices.has(key):return {}
		var n:=int(choices[key])
		return card(CLEAN[task][1],n==0,"%d missed"%n if n else "Clean run")
	match task:
		"hunt_guard":
			if not choices.has("iv_listened"):return {}
			var caught:bool=choices.iv_listened
			return card("Find the echo on your first choice",caught,"First choice" if caught else "Tried another branch")
		"hunt_bank":
			var quiet:bool=choices.get("iv_quiet",false)
			return card("Cross without alerting the deer",quiet,"Quiet crossing" if quiet else "The deer heard a splash")
		"alliance_salas","giant_storm":
			var bow:=task=="alliance_salas"
			var n:=int(choices.get("v_salas" if bow else "ix_final_shots",0))
			return card("Pierce all seven trees with one arrow" if bow else "Stop the charge with five arrows",n==(1 if bow else 5),"One arrow" if n==1 else str(n)+" arrows")
		"search_soundings":
			var calls:=int(choices.get("vi_stone_calls",0))
			return card("Cross the chambers in six calls or fewer",calls<=6,str(calls)+" calls")
		"embassy_safewalk","embassy_witness":
			var path:Array=choices.get("viii_corridor" if task=="embassy_safewalk" else "viii_court_route",[])
			var both:bool="west" in path and "east" in path
			return card("Use both crossings" if task=="embassy_safewalk" else "Ride both kinds of hoist",both,"Both routes" if both else "One route")
		"kings_last":
			var shot:Dictionary=choices.get("x_final_aim",{})
			if not shot.has("corrections"):return {}
			var stops:=int(shot.corrections)
			return card("Wait for a clear line before releasing",stops==0,"A single release" if stops==0 else ("%d early attempts"%stops if stops!=1 else "One early attempt"))
		"bankduel_stand":
			var sequence:Array=choices.get("x_bank_methods",[])
			var used:=0
			for method in ["intercept","shelter","evade"]:
				if method in sequence:used+=1
			return card("Use cover, dodge and intercept",used==3,str(used)+" of 3 defences")
	if task.begins_with("cloudroad_"):
		var drive:Dictionary=choices.get("x_drive_"+task.get_slice("_",1),{})
		if not drive.has("missed"):return {}
		var count:=int(drive.missed)
		return card("Clear every turn on your first approach",count==0,"Every turn cleared" if count==0 else "%d turns repeated"%count)
	var combat:Dictionary=choices.get(task+"_result",{})
	if combat.has("misses") and combat.get("arrows",0)>0:
		var missed:=int(combat.misses)
		return card("Finish without a missed shot or retry",missed==0,"%d arrows   ·   %d mistakes"%[combat.arrows,missed])
	return {}

static func available(d,page:int) -> Array:
	var book:Dictionary=d.BEYOND.BOOKS[page]
	var visits:Dictionary=d.profile.books.get(book.key,{}).get("solved",{}).get("visits",{})
	var entries:=[]
	for id in book.areas:
		var rows:Array=visits.get(id,{}).get("moments",{}).values()
		rows.sort_custom(func(a,b):return int(a.step)<int(b.step))
		for row in rows:
			if row.has("practice"):entries.append([id,row])
	return entries

static func open(d,page:int) -> void:
	var ui=d.hud
	var moments=d.BEYOND.MOMENTS
	var book:Dictionary=d.BEYOND.BOOKS[page]
	d.mode="chapters"
	ui.fresh()
	ui.title_background()
	ui.shade(.84,true)
	var left=ui.stack(62,53,415)
	var right=ui.stack(533,53,677)
	left.add_child(ui.label("CHAPTER "+book.numeral,22,ui.GOLD,true))
	moments.heading(ui,left,"Practice goals",35)
	var info:Label=ui.label("Try a different approach to a fight or a journey. Your choices and your last checkpoint stay as you left them.",21,ui.MUTE)
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	left.add_child(info)
	moments.heading(ui,right,"Choose a challenge",28)
	var frame:=ScrollContainer.new()
	frame.custom_minimum_size=Vector2(667.,512.)
	frame.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	frame.follow_focus=true
	right.add_child(frame)
	var list:=VBoxContainer.new()
	list.add_theme_constant_override("separation",9)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	frame.add_child(list)
	var last:=""
	for pair in available(d,page):
		var id:String=pair[0]
		var entry:Dictionary=pair[1]
		if id!=last:
			last=id
			list.add_child(ui.label(d.BEYOND.NAMES[d.BEYOND.AREAS.find(id)],20,ui.GOLD))
		var goal:String=entry.practice.goal
		var btn:Button=moments.clickable(ui,list,entry.title+"\n"+goal,moments.play.bind(d,page,id,int(entry.step),goal))
		btn.custom_minimum_size.y=maxf(btn.custom_minimum_size.y,74.)
		btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
	moments.clickable(ui,left,"Back to moments",moments.menu.bind(d,page))
	moments.clickable(ui,left,"Back to chapter",d.BEYOND.open.bind(d,page))
	ui.initial_focus.grab_focus()
	d.refresh_budget()
