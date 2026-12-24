extends Control

# A story map, not a map of modern borders. The existing walking maps
# still use world coordinates. Opening this sheet changes no saved data.
const ROAD:=Color("e3b26c")
const DIM:=Color("688174")
const WATER:=Color("224f50")
const RIVER:=Color("559694")
const LAND:=Color("203931")
const INK:=Color("0c2020")
const LEAF:=Color("80cbb0")
const NUM:=["I","II","III","IV","V","VI","VII","VIII","IX","X"]
const PLACES:=["Mithila","Ayodhya","Dandaka","Panchavati","Kishkindha","Southern sea","Lanka","The bridge","The siege","Return"]
const NODES:=[Vector2(551,102),Vector2(211,110),Vector2(165,274),Vector2(506,234),Vector2(212,396),Vector2(438,363),Vector2(230,591),Vector2(641,394),Vector2(466,526),Vector2(653,618)]
const STARTS:=["The promise at Mithila","The empty throne","A home in the forest"]
const GUIDE:=[
	"Rama and Lakshmana defend a forest rite. In Mithila, Sita has an answer of her own.",
	"Open the city for a coronation, then follow the family through exile, across the Ganga and into the hills.",
	"Walk with Sita, Rama and Lakshmana through the forest. Build a home, then hold the line at Janasthana.",
	"A flash of gold leads away from the cottage. Read the tracks and listen for the voice that comes back.",
	"Follow the road to Pampa. Meet Hanuman, hear two brothers’ accounts and stand with Sugriva.",
	"Guide the southern search, find a way through the cavern and take Hanuman across the sea.",
	"Search the rooftops and gardens. Listen to Sita and carry her message home.",
	"Give shelter at the seashore. Help Nala keep a way across the water and send word to Lanka.",
	"Protect separated allies. Cross the mountains, read the evidence and follow Lakshmana into the wood.",
	"Find a way back for the wounded. Face Ravana, hear Sita’s testimony and take the road to Ayodhya."]
const MEETS:=["Tataka’s forest","Siddhashrama","Ahalya’s hermitage","The road to Mithila","The river crossing","The city","The palace gardens","Janaka’s hall","Shiva’s bow","The sound of the bow","The wedding road","The wedding","The road home","Mithila"]
var ui
var d
var paused:=false
var selected:=0
var current:=-1
var markers:Array[Button]=[]
var primary:Button
var secondary:Button
var top:Label
var heading:Label
var story:Label
var page_size:=10
var step_height:=51.
var picked:=""
var rows:Array[Button]=[]
var route_button:Button
var map_title:Label
var earlier:Button
var later:Button
var route_page:=-1
var status:Label
var footer:Button

static func record(owner_director,i:int) -> Dictionary:
	match i:
		0:return owner_director.profile.pilgrimage
		1:return owner_director.profile.ayodhya
		2:return owner_director.profile.dandaka
	return owner_director.profile.books.get(owner_director.BEYOND.BOOKS[i-3].key,{})

static func saved_area(game,i:int) -> String:
	return game.profile.checkpoint if i==0 else str(record(game,i).get("area",""))

static func route(game,i:int) -> Array:
	match i:
		0:return game.MITHILA_ORDER.slice(0,-1)
		1:return game.KOSALA.AREAS
		2:return game.DANDAKA.AREAS
	return game.BEYOND.BOOKS[i-3].areas

static func has_checkpoint(game,area:String) -> bool:
	for i in NUM.size():
		if saved_area(game,i)==area and area in route(game,i):return true
	return false

# Older saves have no activity order. Prefer a playable checkpoint to
# any completed chapter, then the furthest active one in story order.
static func resume_index(game) -> int:
	var fallback:=-1
	for i in range(NUM.size()-1,-1,-1):
		var area:=saved_area(game,i)
		if area not in route(game,i):continue
		if area==game.profile.recent_area:return i
		if fallback<0:fallback=i
	return fallback

func data(i:int) -> Dictionary:
	return record(d,i)

func location(i:int) -> String:
	return saved_area(d,i)

func path(i:int) -> Array:
	return route(d,i)

func title(i:int) -> String:
	return STARTS[i] if i<3 else d.BEYOND.BOOKS[i-3].title

func end_of(i:int) -> String:
	return ["end","regency","stillness"][i] if i<3 else d.BEYOND.BOOKS[i-3].end

func visited(i:int) -> int:
	var passed:=0
	var seen:Dictionary=d.profile.mithila_visits if i==0 else data(i).get("solved",{}).get("visits",{})
	for mark:String in path(i):
		if mark in seen or (i==0 and d.visited(mark)):passed+=1
	return passed

func place_name(i:int,spot:String) -> String:
	var found:=path(i).find(spot)
	if found<0:return "At the beginning"
	match i:
		0:return MEETS[found]
		1:return str(preload("res://mithila/space/kosala/atlas.gd").KEY.get(spot,["","Ayodhya"])[1])
		2:return d.DANDAKA.NAMES[found]
	return d.BEYOND.NAMES[d.BEYOND.AREAS.find(spot)]

func position_name(i:int) -> String:
	if i==current:return place_name(i,d.scene_id)
	if location(i)==end_of(i):return "Chapter complete"
	return place_name(i,location(i))

func most_recent() -> int:
	var active:=resume_index(d)
	if active>=0:return active
	for n in range(9,-1,-1):
		if location(n)!="":return n
	return 0

func add_text(rect:Rect2,words:String,px:int,colour:Color,roman:=false) -> Label:
	var l:Label=ui.label(words,px,colour,roman)
	add_child(l)
	l.position=rect.position
	l.size=rect.size
	l.clip_text=true
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func command(rect:Rect2,words:String,callback:Callable,hot:=false) -> Button:
	var b:Button=ui.button(words,callback,hot)
	add_child(b)
	b.position=rect.position
	b.size=rect.size
	b.custom_minimum_size=rect.size
	return b

func open(hud,from_pause:bool) -> void:
	ui=hud
	d=ui.director
	paused=from_pause
	if not paused and (d.force_touch or DisplayServer.is_touchscreen_available()):
		page_size=6
		step_height=88.
	d.mode="atlas"
	ui.fresh()
	ui.fill(ui.screen,INK)
	ui.pin(self,ui.safe,.5,.5,.5,.5,Vector4(-628,-351,628,351))
	clip_contents=true
	if paused:
		for i in 10:
			if d.scene_id in path(i):current=i
	selected=current if current>=0 else most_recent()
	for i in 10:
		var point:Vector2=NODES[i]
		var select:Button=command(Rect2(point-Vector2(89.,44.),Vector2(178.,88.)),NUM[i]+"   "+PLACES[i],focus_book.bind(i))
		select.add_theme_font_size_override("font_size",19)
		select.tooltip_text=title(i)
		for style in ["normal","hover","pressed","focus"]:select.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:select.add_theme_color_override(state,ui.CREAM)
		select.focus_entered.connect(queue_redraw)
		select.focus_exited.connect(queue_redraw)
		select.mouse_entered.connect(queue_redraw)
		select.mouse_exited.connect(queue_redraw)
		markers.append(select)
	if not paused:
		# The pause map remains a guide. Starting a visit from there
		# would discard the encounter the player just paused.
		var clear:=StyleBoxEmpty.new()
		clear.content_margin_left=80
		clear.content_margin_right=182
		for j in page_size:
			var row:=command(Rect2(24,63+j*step_height,712,step_height),"",choose_stop.bind(j))
			for state in ["normal","pressed","hover"]:row.add_theme_stylebox_override(state,clear)
			for state in ["font_pressed_color","font_hover_color"]:row.add_theme_color_override(state,ROAD)
			row.alignment=HORIZONTAL_ALIGNMENT_LEFT
			row.add_theme_font_size_override("font_size",22)
			row.clip_text=true
			row.mouse_entered.connect(queue_redraw)
			row.mouse_exited.connect(queue_redraw)
			row.hide()
			rows.append(row)
	map_title=add_text(Rect2(42,11,693,44),"THE JOURNEY     /     TEN CHAPTERS",19,ui.GOLD,true)
	top=add_text(Rect2(801,32,416,41),"",18,ui.GOLD)
	heading=add_text(Rect2(801,74,419,96),"",31,ui.CREAM,true)
	story=add_text(Rect2(801,174,413,114),"",20,ui.MUTE)
	route_button=command(Rect2(799,291,419,87),"View route",toggle_route)
	route_button.add_theme_font_size_override("font_size",18)
	status=add_text(Rect2(801,386,421,62),"",17,ui.MUTE)
	primary=command(Rect2(799,448,419,87),"Begin chapter",enter,true)
	secondary=command(Rect2(799,548,419,87),"Revisit a place",places)
	footer=command(Rect2(26,595,110,88),"Back",close)
	earlier=command(Rect2(166,595,218,88),"Earlier places",turn_page.bind(-1))
	later=command(Rect2(522,595,218,88),"Later places",turn_page.bind(1))
	earlier.hide()
	later.hide()
	for i in 10:
		markers[i].focus_next=markers[i].get_path_to(markers[i+1] if i<9 else primary)
		markers[i].focus_previous=markers[i].get_path_to(markers[i-1] if i>0 else footer)
	focus_book(selected)
	markers[selected].grab_focus()
	d.refresh_budget()

func focus_book(index:int) -> void:
	selected=index
	var saved:=location(index)
	var visited_count:=visited(index)
	top.text="CHAPTER  "+NUM[index]+("     /     YOU ARE HERE" if current==index else "")
	heading.text=title(index)
	story.text=GUIDE[index]
	var count:="%d of %d visited"%[visited_count,path(index).size()]
	route_button.text=position_name(index)+"\n"+("Show map" if route_page>=0 else "View route")+"   ·   "+count
	var s:=int(data(index).get("play",0))
	var f:=int(data(index).get("film",0))
	if current==index and d.campaign_save:
		s=int(d.played_seconds)
		f=int(d.directed_seconds)
	status.text="Play   %d min %02d s      Scenes   %d min %02d s"%[s/60,s%60,f/60,f%60] if s+f>0 else "Each chapter has a separate checkpoint."
	if paused:
		primary.text="Resume "+NUM[current] if current>=0 else "Resume game"
		secondary.text="Back to pause menu"
	else:
		primary.text="Continue" if saved in path(index) else "Replay chapter" if saved==end_of(index) else "Begin chapter"
		secondary.text="Chapter and places" if index>=3 else "Revisit a place"
		secondary.disabled=index<3 and visited_count==0
		if primary.text=="Replay chapter":status.text="Replay replaces this chapter’s checkpoint. Revisit keeps the current save."
		if route_page>=0 and visited_count>0:
			story.text="Select a visited place to return there without changing your journey."
	queue_redraw()

func known(spot:String) -> bool:
	if selected==0:return d.visited(spot)
	return data(selected).get("solved",{}).get("visits",{}).has(spot)

func moment_count() -> int:
	if selected<3 or picked.is_empty():return 0
	return data(selected).get("solved",{}).get("visits",{}).get(picked,{}).get("moments",{}).size()

func choose_stop(row:int) -> void:
	if paused or route_page<0:return
	var stops:=path(selected)
	var i:=route_page*page_size+row
	if i>=stops.size() or not known(stops[i]):return
	picked=stops[i]
	heading.text=place_name(selected,picked)
	story.text="Return to the start of this place with the choices you made on the way here."
	status.text="Your story checkpoint stays where you left it."
	primary.text="Revisit this place"
	var count:=moment_count()
	secondary.text="Choose a moment   ·   %d"%count if count>0 else "Back to chapter"
	primary.grab_focus()
	queue_redraw()

func toggle_route() -> void:
	var showing:=route_page<0
	picked=""
	for marker in markers:marker.visible=not showing
	earlier.visible=showing
	later.visible=showing
	footer.text="Map" if showing else "Back"
	if showing:
		var stops:=path(selected)
		var at:String=d.scene_id if current==selected else location(selected)
		var first:=stops.size()-1 if at==end_of(selected) else maxi(0,stops.find(at))
		map_title.text="CHAPTER "+NUM[selected]+"     /     "+PLACES[selected].to_upper()
		route_page=first/page_size
		turn_page(0)
	else:
		for row in rows:row.hide()
		map_title.text="THE JOURNEY     /     TEN CHAPTERS"
		route_page=-1
		markers[selected].grab_focus()
		focus_book(selected)

func turn_page(delta:int) -> void:
	if route_page<0:return
	picked=""
	var stops:=path(selected)
	var last:=(stops.size()-1)/page_size
	route_page=clampi(route_page+delta,0,last)
	for j in rows.size():
		var i:=route_page*page_size+j
		rows[j].visible=i<stops.size() and known(stops[i])
		if rows[j].visible:rows[j].text=place_name(selected,stops[i])
	focus_book(selected)
	earlier.disabled=route_page==0
	later.disabled=route_page==last
	if not later.disabled:later.grab_focus()
	elif not earlier.disabled:earlier.grab_focus()
	else:footer.grab_focus()
	queue_redraw()

func enter() -> void:
	if paused:
		d.unpause()
		return
	if picked!="":
		match selected:
			0:d.replay(picked)
			1:d.KOSALA.VISITS.start(d,picked)
			2:d.DANDAKA.VISITS.start(d,picked)
			_:d.BEYOND.visit(d,picked)
		return
	ui.play_chapter(selected)

func places() -> void:
	if paused:
		close()
		return
	if picked!="":
		if moment_count()>0:d.BEYOND.MOMENTS.menu(d,selected-3,picked)
		else:turn_page(0)
		return
	match selected:
		0:ui.revisit_mithila()
		1:d.KOSALA.VISITS.open(d)
		2:d.DANDAKA.VISITS.open(d)
		_:d.BEYOND.open(d,selected-3)

func close() -> void:
	if route_page>=0:
		toggle_route()
		return
	if paused:
		d.mode="pause"
		ui.pause_page()
		d.refresh_budget()
	else:d.show_menu()

func curve(p:Array) -> PackedVector2Array:
	var arc:=Curve2D.new()
	for i in p.size():
		var point:Vector2=p[i]
		var v:Vector2=(p[mini(i+1,p.size()-1)]-p[maxi(0,i-1)])*.172
		arc.add_point(point,-v,v)
	return arc.get_baked_points()

func river(p:Array,wide:float) -> void:
	var stream:=curve(p)
	draw_polyline(stream,WATER.darkened(.34),wide+6.,true)
	draw_polyline(stream,RIVER,wide,true)
	draw_polyline(stream,Color("9fcec1"),1.41,true)

func ink(words:String,p:Vector2,colour:Color) -> void:
	draw_string(ThemeDB.fallback_font,p,words,HORIZONTAL_ALIGNMENT_LEFT,250.,16,colour)

func draw_route() -> void:
	var stops:=path(selected)
	var checkpoint:=location(selected)
	var start:=route_page*page_size
	draw_rect(Rect2(4,4,760,694),LAND)
	draw_rect(Rect2(4,4,760,694),DIM,false,2.)
	for i in range(start,mini(stops.size(),start+page_size)):
		var spot:String=stops[i]
		var here:bool=selected==current and spot==d.scene_id
		var saved:=spot==checkpoint
		var passed:=known(spot)
		var hint:="Here now" if here else "Checkpoint" if saved else "Visited" if passed else ""
		if not paused and passed:hint+="   ›"
		var tone:Color=ROAD if here or saved else LEAF if passed else ui.MUTE
		var y0:=63.+(i-start)*step_height
		var y:=y0+step_height*.5+6.
		var band:=Rect2(24.,y0,712.,step_height-2.)
		if picked==spot:draw_rect(band,Color("294641"))
		elif not paused and passed and rows[i-start].is_hovered():draw_rect(band,Color("263834"))
		elif here or saved:draw_rect(band,Color("463b27"))
		draw_line(Vector2(35,y0+step_height-2.),Vector2(723,y0+step_height-2.),Color(DIM,.47))
		draw_string(ThemeDB.fallback_font,Vector2(44,y),"%02d"%(i+1),HORIZONTAL_ALIGNMENT_LEFT,53,19,tone)
		if paused or not passed:
			draw_string(ThemeDB.fallback_font,Vector2(104,y),place_name(selected,spot),HORIZONTAL_ALIGNMENT_LEFT,450,22,ui.CREAM)
		draw_string(ThemeDB.fallback_font,Vector2(563,y),hint,HORIZONTAL_ALIGNMENT_RIGHT,142,18,tone)
	ink("%d  /  %d"%[route_page+1,1+(stops.size()-1)/page_size],Vector2(425,644),ui.CREAM)

func _draw() -> void:
	if not d or markers.size()<10:return
	if route_page>=0:
		draw_route()
		return
	draw_rect(Rect2(4.,4.,760.,694.),WATER)
	var coast:=curve([Vector2(4.,353.),Vector2(62.,434.),Vector2(171.,455.),Vector2(305.,418.),Vector2(431.,457.),Vector2(517.,443.),Vector2(599.,465.),Vector2(764.,449.)])
	coast.append_array(PackedVector2Array([Vector2(764.,4.),Vector2(4.,4.)]))
	draw_colored_polygon(coast,LAND)
	var island:=curve([Vector2(118.,561.),Vector2(214.,517.),Vector2(325.,534.),Vector2(383.,496.),Vector2(511.,485.),Vector2(584.,493.),Vector2(733.,554.),Vector2(751.,694.),Vector2(158.,694.)])
	draw_colored_polygon(island,LAND)
	var rng:=RandomNumberGenerator.new()
	rng.seed=54175
	for j in 738:
		var p:=Vector2(rng.randf_range(14.,752.),rng.randf_range(12.,684.))
		if p.y>454. and p.y<504.:
			draw_line(p,p+Vector2(8.,.0),Color("71b2aa4a"),1.)
			continue
		var a:=rng.randf_range(1.3,5.4)
		draw_circle(p,a,Color("c1cf9b10"))
		if j%7==0:
			draw_polyline(PackedVector2Array([p+Vector2(-8,0),p+Vector2(-1,-10),p+Vector2(7.,.0)]),Color("e0d8a52f"),1.46,true)
	river([Vector2(4.,115.),Vector2(186.,155.),Vector2(376.,152.),Vector2(610.,192.),Vector2(764.,184.)],4.)
	river([Vector2(4.,225.),Vector2(101.,196.),Vector2(263.,166.),Vector2(376.,152.)],2.)
	river([Vector2(4.,310.),Vector2(231.,332.),Vector2(388.,297.),Vector2(580.,306.),Vector2(764.,326.)],3.)
	ink("Ganga",Vector2(675,170),LEAF)
	ink("Chitrakuta",Vector2(246,219),ui.MUTE)
	ink("Godavari",Vector2(612,291),LEAF)
	ink("Sea",Vector2(70,503),LEAF)
	for i in 9:
		var s:Vector2=NODES[i]
		var t:Vector2=NODES[i+1]
		var bend:=s.lerp(t,.49)+Vector2(.0,13.*(-1 if i%2 else 1))
		if i==1:bend=Vector2(225.,197.)
		if i==6:bend=Vector2(380.,465.)
		var road:=curve([s,bend,t])
		var col:Color=ROAD if i==selected or i+1==selected else DIM
		draw_polyline(road,INK,5.2,true)
		draw_polyline(road,col,2.,true)
		for k in range(5,road.size()-4,4):draw_circle(road[k],2.6,col)
	for i in 10:
		var spot:Vector2=NODES[i]
		var pressed:bool=i==selected
		var focus:bool=markers[i].has_focus() or markers[i].is_hovered()
		var color:Color=ROAD if pressed else LEAF if location(i)!="" else DIM
		var rect:=Rect2(spot-Vector2(88.,32.),Vector2(176.,64.))
		draw_rect(rect,INK if not pressed else Color("553a23"))
		draw_rect(rect,color,false,3. if pressed else 1.6)
		if focus:draw_rect(rect.grow(4.),ui.CREAM,false,1.6)
		if i==current:draw_circle(spot+Vector2(.0,-38.),7.,ROAD)
		if location(i)==end_of(i):
			var head:=spot+Vector2(73.,-32.)
			draw_circle(head,10.,LEAF)
			draw_polyline(PackedVector2Array([head+Vector2(-4.,0.),head+Vector2(-1.,4.),head+Vector2(5.,-4.)]),INK,2.,true)
	draw_rect(Rect2(4.,4.,760.,694.),DIM,false,2.)
	draw_line(Vector2(800.,383.),Vector2(1216.,383.),DIM,1.)
