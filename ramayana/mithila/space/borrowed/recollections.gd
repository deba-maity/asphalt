extends RefCounted
const PRACTICE=preload("res://mithila/space/borrowed/practice.gd")

# An encounter is replayed from its own entrance, never from the player's
# latest choices. Only store differences from the first visit to the place.
# The journal itself stays in the chapter once, indexed by its row count.
static func entrance(w) -> Dictionary:
	if not w.director.campaign_save or w.leg>=w.rows.size():return {}
	var visit:Dictionary=w.solved_here.visits.get(w.area,{})
	if visit.is_empty():return {}
	var before:Dictionary=visit.get("choices",{})
	var delta:={}
	var removed:=[]
	for key in w.chosen:
		# A choice can change type, e.g. a pending count becomes a flag.
		# GDScript rejects comparisons between an int and a bool.
		var current:Variant=w.chosen[key]
		if not before.has(key) or typeof(before[key])!=typeof(current) or before[key]!=current:
			delta[key]=current
	for key in before:
		if not w.chosen.has(key):removed.append(key)
	var row:Dictionary=w.rows[w.leg]
	var entry:={"step":int(row.step),"index":w.solved_here.history.size(),
		"title":row.get("title",row.get("action","Encounter")),
		"scene":row.get("film",false) or row.get("task","")=="",
		"point":w.checkpoint_pos,"heading":w.return_heading}
	if not delta.is_empty():entry["delta"]=delta.duplicate(true)
	if not removed.is_empty():entry["removed"]=removed
	return entry

static func record(w,entry:Dictionary) -> void:
	if entry.is_empty() or not w.director.campaign_save:return
	var visit:Dictionary=w.solved_here.visits.get(w.area,{})
	if visit.is_empty():return
	var score:=PRACTICE.result(w.target.task,w.chosen)
	if not score.is_empty():entry.practice=score
	if not visit.has("moments"):visit.moments={}
	visit.moments[str(entry.step)]=entry

static func areas(d,page:int) -> Array:
	var book:Dictionary=d.BEYOND.BOOKS[page]
	var visits:Dictionary=d.profile.books.get(book.key,{}).get("solved",{}).get("visits",{})
	var places:=[]
	for id in book.areas:
		if not visits.has(id):continue
		var rows=visits[id].get("moments",{})
		if rows is Dictionary and not rows.is_empty():places.append(id)
	return places

static func snapshot(d,page:int,id:String,step:int) -> Dictionary:
	var book:Dictionary=d.BEYOND.BOOKS[page]
	if id not in book.areas:return {}
	var progress:Dictionary=d.profile.books.get(book.key,{}).get("solved",{})
	var visit:Dictionary=progress.get("visits",{}).get(id,{})
	var entry:Dictionary=visit.get("moments",{}).get(str(step),{})
	if entry.is_empty() or int(entry.step)!=step:return {}
	var history:Array=progress.get("history",[])
	var choices:Dictionary=visit.choices.duplicate(true)
	for key in entry.get("removed",[]):choices.erase(key)
	choices.merge(entry.get("delta",{}).duplicate(true),true)
	var point:Vector2=entry.point
	return {"area":id,"leg":step,"choices":choices,"x":point.x,"z":point.y,
		"heading":entry.heading,"moment":entry.title,"solved":{"history":history.slice(0,int(entry.index)).duplicate(true)}}

static func play(d,page:int,id:String,step:int,goal:="") -> void:
	var entry:=snapshot(d,page,id,step)
	if entry.is_empty():return
	if not goal.is_empty():entry.practice=goal
	d.route_data=entry
	d.played_seconds=.0
	d.directed_seconds=.0
	d.start_at(id,false,0)

static func clickable(ui,parent:Control,title:String,callback:Callable,main:=false) -> Button:
	var b:Button=ui.button(title,callback,main)
	b.clip_text=true
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size.y=88. if ui.director.force_touch or DisplayServer.is_touchscreen_available() else 54.
	b.tooltip_text=title
	parent.add_child(b)
	return b

static func heading(ui,parent:Control,value:String,sz:int) -> void:
	var label:Label=ui.label(value,sz,ui.CREAM,true)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

static func menu(d,page:int,id:="") -> void:
	var book:Dictionary=d.BEYOND.BOOKS[page]
	var visits:Dictionary=d.profile.books.get(book.key,{}).get("solved",{}).get("visits",{})
	var places:=areas(d,page)
	if places.is_empty():
		d.BEYOND.open(d,page)
		return
	if id not in places:id=""
	d.mode="chapters"
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.shade(.84,true)
	var left=ui.stack(65,54,453)
	var right=ui.stack(585,54,621)
	left.add_child(ui.label("CHAPTER "+book.numeral,22,ui.GOLD,true))
	heading(ui,left,book.title,35)
	heading(ui,left,"Replay a moment",27)
	var description:Label=ui.label("Choose a completed encounter or scene. Replay keeps your main checkpoint and your original choices.",20,ui.MUTE)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	left.add_child(description)
	var title:String="Choose a place" if id.is_empty() else d.BEYOND.NAMES[d.BEYOND.AREAS.find(id)]
	heading(ui,right,title,27)
	var frame:=ScrollContainer.new()
	frame.custom_minimum_size=Vector2(606.,514.)
	frame.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	frame.follow_focus=true
	right.add_child(frame)
	var column:=VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",8)
	frame.add_child(column)
	if id.is_empty():
		if not PRACTICE.available(d,page).is_empty():
			clickable(ui,left,"Practice goals",PRACTICE.open.bind(d,page))
		for place in places:
			var label:String=d.BEYOND.NAMES[d.BEYOND.AREAS.find(place)]
			clickable(ui,column,label+"   ·   "+str(visits[place].moments.size()),menu.bind(d,page,place))
	else:
		var entries:Array=visits[id].moments.values()
		entries.sort_custom(func(a,b):return int(a.step)<int(b.step))
		for entry in entries:
			var prefix:="Scene" if entry.scene else "Play"
			clickable(ui,column,prefix+"    ·    "+entry.title,play.bind(d,page,id,int(entry.step)))
		clickable(ui,left,"Choose another place",menu.bind(d,page))
	clickable(ui,left,"Back to chapter",d.BEYOND.open.bind(d,page))
	clickable(ui,left,"Return to title",d.show_menu)
	ui.initial_focus.grab_focus()
	d.refresh_budget()

# Only offer moments that have an actual saved entrance. In particular,
# older saves can have gaps between places visited before and after replay
# support was added. Never invent choices to fill a gap.
static func offer_following(d,page:int,id:String,step:int) -> void:
	var book:Dictionary=d.BEYOND.BOOKS[page]
	var visits:Dictionary=d.profile.books.get(book.key,{}).get("solved",{}).get("visits",{})
	var found:=false
	for place in areas(d,page):
		if place==id:found=true
		if not found:continue
		var rows:Array=visits[place].moments.values()
		rows.sort_custom(func(a,b):return int(a.step)<int(b.step))
		for row in rows:
			var next:=int(row.step)
			if place==id and next<=step:continue
			var where:String=d.BEYOND.NAMES[d.BEYOND.AREAS.find(place)]
			d.trials.offer(d,book.numeral,row.title,where,"Next moment",play.bind(d,page,place,next))
			return

static func finish(d) -> void:
	var id:String=d.scene_id
	var page:int=d.BEYOND.book_index(id)
	var step:=int(d.route_data.leg)
	var title:String=d.route_data.moment
	var goal:String=d.route_data.get("practice","")
	var result:Dictionary={}
	if not goal.is_empty():result=PRACTICE.result(d.walk.target.task,d.walk.chosen)
	d.close_walk()
	d.audio.finish_line()
	d.audio.clear_effects()
	d.mode="chapter_end"
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.shade(.82,true)
	var box=ui.stack(74,68,741)
	box.add_child(ui.label("REPLAY COMPLETE",22,ui.GOLD,true))
	heading(ui,box,title,38)
	if result.is_empty():
		box.add_child(ui.label("Your journey is saved where you left it.",21,ui.MUTE))
	else:
		box.add_child(ui.label(goal,21,ui.CREAM))
		var scores:String=d.trials.record(d,id+"/"+str(step),result.met)
		var detail:Label=ui.label(("Goal reached" if result.met else "Try again")+"   ·   "+result.note+scores,20,ui.GOLD)
		detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(detail)
	clickable(ui,box,"Play again",play.bind(d,page,id,step,goal),true)
	if goal.is_empty():clickable(ui,box,"More moments here",menu.bind(d,page,id))
	elif d.trials.browsing:clickable(ui,box,"All practice goals",d.trials.open.bind(d,d.trials.pending_only))
	else:clickable(ui,box,"Practice goals",PRACTICE.open.bind(d,page))
	clickable(ui,box,"Back to chapter",d.BEYOND.open.bind(d,page))
	clickable(ui,box,"Return to title",d.show_menu)
	if goal.is_empty():offer_following(d,page,id,step)
	else:d.trials.offer_next(d)
	ui.initial_focus.grab_focus()
	d.refresh_budget()
