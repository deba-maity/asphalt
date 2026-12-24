extends RefCounted

# Separate from the portable journey. A practice run must never write the
# campaign, move its checkpoint or replace its recovery copy.
const GOALS=preload("res://mithila/space/kosala/goals.gd")
var file:=""
var key:=""
var scores:={}
var temporary:=false
var browsing:=false
var pending_only:=false
var selected:=""

func read_scores(d) -> void:
	var path:String=d.profile.path+".practice"
	if file==path:return
	file=path
	key=JSON.stringify(d.profile.storage_key()+"/practice")
	temporary=false
	scores={}
	var value=""
	if OS.has_feature("web"):
		value=JavaScriptBridge.eval("try { localStorage.getItem("+key+") } catch (_) { null }",true)
	if not value is String or value.is_empty():
		if not FileAccess.file_exists(file):return
		value=FileAccess.get_file_as_string(file)
	var saved=JSON.parse_string(value)
	if not saved is Dictionary:return
	for id in saved:
		var item=saved[id]
		if not item is Array or item.size()!=3:continue
		if item.any(func(n):return typeof(n) not in [TYPE_FLOAT,TYPE_INT] or n<0 or n>100000000):continue
		if item[1]<=item[0] and item[2]<=item[1]:scores[id]=[int(item[0]),int(item[1]),int(item[2])]

func store() -> bool:
	var value:=JSON.stringify(scores)
	if OS.has_feature("web"):
		var written=JavaScriptBridge.eval("try { localStorage.setItem("+key+","+JSON.stringify(value)+"); 1 } catch (_) { 0 }",true)
		if int(written)==1:return true
	var target:=FileAccess.open(file,FileAccess.WRITE)
	if not target:return false
	target.store_string(value)
	target.flush()
	var ok:=target.get_error()==OK
	target.close()
	return ok and (not OS.has_feature("web") or OS.is_userfs_persistent())

func record(d,id:String,won:bool) -> String:
	if d.campaign_save or id.is_empty():return ""
	read_scores(d)
	var row:Array=scores.get(id,[0,0,0])
	row[0]+=1
	if won:row[1]+=1
	row[2]=row[2]+1 if won else 0
	scores[id]=row
	selected=id
	temporary=not store()
	return "    ·    "+summary(id)+("    ·    This session only" if temporary else "")

func summary(id:String) -> String:
	if not scores.has(id):return "Unplayed"
	var row:Array=scores[id]
	var text:="%d of %d cleared"%[row[1],row[0]]
	if row[2]>1:text+="   ·   %d in a row"%row[2]
	return text

# Both Siddhashrama and Viradha called their trial "spear". Never infer a
# chapter from the old combined counter. Leave it intact in local storage.
func score_id(place:String,id:String) -> String:
	return place+"/"+id if id=="spear" else id

func next_open(d) -> Array:
	var rows:=entries(d)
	var previous:=-1
	for i in rows.size():
		if rows[i][1]==selected:
			previous=i
			break
	for offset in rows.size():
		var row:Array=rows[(previous+1+offset)%rows.size()]
		if row[1]!=selected and scores.get(row[1],[0,0,0])[1]==0:return row
	return []

func offer(d,chapter:String,title:String,description:String,action:String,callback:Callable) -> void:
	var ui=d.hud
	ui.fill(ui.safe,Color("112323ed"),Vector4.ZERO,Vector4(859,110,1210,576))
	var panel=ui.stack(881,135,307)
	panel.add_theme_constant_override("separation",14)
	panel.add_child(ui.label("CHAPTER "+chapter,19,ui.GOLD,true))
	var heading:Label=ui.label(title,27,ui.CREAM,true)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(heading)
	var note:Label=ui.label(description,20,ui.MUTE)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(note)
	var skip:Button=ui.button(action,callback)
	skip.custom_minimum_size.y=90.
	panel.add_child(skip)

func offer_next(d) -> void:
	var row:=next_open(d)
	if not row.is_empty():
		offer(d,row[0],row[2],row[3],"Next uncleared goal",attempt.bind(row[1],row[4]))

func entries(d) -> Array:
	var options:=[]
	for i in d.mithila_goal.CARDS.size():
		var c:Array=d.mithila_goal.CARDS[i]
		if d.visited(c[1]):
			options.append(["I",score_id(c[1],c[0]),c[2],c[3],d.mithila_goal.start.bind(d,i)])
	for third in [false,true]:
		var visits:=GOALS.choices(d,third)
		var cards:=GOALS.FOREST if third else GOALS.CITY
		for id in cards:
			var c:Array=cards[id]
			if visits.has(c[0]):
				options.append(["III" if third else "II",score_id(c[0],id),c[2],c[3],GOALS.start.bind(d,id)])
	var later=d.BEYOND.MOMENTS
	for page in d.BEYOND.BOOKS.size():
		for pair in later.PRACTICE.available(d,page):
			var area:String=pair[0]
			var item:Dictionary=pair[1]
			var step:=int(item.step)
			var goal:String=item.practice.goal
			options.append([d.BEYOND.BOOKS[page].numeral,area+"/"+str(step),item.title,goal,later.play.bind(d,page,area,step,goal)])
	return options

func attempt(id:String,run:Callable) -> void:
	selected=id
	browsing=true
	run.call()

func open(d,unfinished:=false) -> void:
	read_scores(d)
	browsing=false
	pending_only=unfinished
	d.mode="chapters"
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.shade(.87,true)
	var options:=entries(d)
	var left=ui.stack(62,48,345)
	var right=ui.stack(448,48,766)
	var count:=0
	for row in options:
		if scores.get(row[1],[0,0,0])[1]>0:count+=1
	left.add_child(ui.label("PRACTICE",22,ui.GOLD,true))
	left.add_child(ui.label("%d / %d cleared"%[count,options.size()],33,ui.CREAM,true))
	var note:Label=ui.label("Choose a challenge from your journey. Your story stays where you left it.\n\n"+("Results are temporary." if temporary else "Practice results stay on this device."),21,ui.MUTE)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	left.add_child(note)
	var header:String="Still to clear" if unfinished else "All unlocked goals"
	right.add_child(ui.label(header,28,ui.CREAM,true))
	var frame:=ScrollContainer.new()
	frame.custom_minimum_size=Vector2(762.,543.)
	frame.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	frame.follow_focus=true
	right.add_child(frame)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",9)
	frame.add_child(list)
	var first:Button
	var recent:Button
	var chapter:=""
	for row in options:
		var id:String=row[1]
		var met:bool=scores.get(id,[0,0,0])[1]>0
		if unfinished and met:continue
		if chapter!=row[0]:
			chapter=row[0]
			list.add_child(ui.label("CHAPTER "+chapter,19,ui.GOLD,true))
		var text:String=row[2]+"\n"+row[3]
		var b:Button=ui.button(text,attempt.bind(id,row[4]))
		b.custom_minimum_size.y=95.
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text=true
		b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text=text
		b.add_theme_font_size_override("font_size",20)
		if scores.has(id):b.text+="\n"+summary(id)
		if met:b.add_theme_color_override("font_color",ui.GOLD)
		list.add_child(b)
		if first==null:first=b
		if selected==id:recent=b
	if first==null:list.add_child(ui.label("All unlocked goals cleared.",23,ui.GOLD))
	var filter_button:Button=ui.button("Show all" if unfinished else "Still to clear",open.bind(d,not unfinished))
	filter_button.custom_minimum_size.y=88.
	left.add_child(filter_button)
	var back:Button=ui.button("Return to title",d.show_menu)
	back.custom_minimum_size.y=88.
	left.add_child(back)
	var focus:=recent if recent else first if first else filter_button
	focus.grab_focus()
	if first:frame.ensure_control_visible.call_deferred(focus)
	d.refresh_budget()
