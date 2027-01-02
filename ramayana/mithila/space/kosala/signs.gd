extends "res://mithila/space/promise/guide.gd"
const MAP=preload("res://mithila/space/kosala/atlas.gd")
const CAPTIONS:={
	"guard":"The royal archers",
	"home":"Ayodhya   ·   The eve of the coronation","street":"The potters’ street",
	"king":"The royal audience","manthara":"Kaikeyi’s apartments","boons":"The two promises",
	"word":"Before dawn","mother":"Kausalya’s lamp","wife":"Sita’s decision",
	"cast":"On the Sarayu","drove":"The royal pasture","blessing":"The western gate",
	"pursuit":"The king’s command","dust":"The last of the dust",
	"wheels":"The south gate","sleep":"At the Tamasa","water":"The Ganga","watch":"The night watch",
	"confluence":"At Prayaga","shade":"Shyama, the great banyan","house":"Chitrakuta",
	"sage":"Valmiki’s hermitage","threshold":"At the threshold","spoor":"The meadow",
	"atwater":"The Mandakini","hearth":"The first offering",
	"sixth":"Ayodhya   ·   Midnight","downpour":"Many years earlier","unseen":"In the reeds","parents":"The waiting parents",
	"reeds":"The Sarayu","lastwater":"Before dawn","breath":"The sixth night",
	"silent":"Meanwhile in Ayodhya","ashes":"Kaikeyi’s apartments","ingudi":"The Ingudi tree","fleet":"Dawn on the Ganga","meeting":"The brothers","rites":"The Mandakini","prayer":"On the Ganga","yamuna":"On the Yamuna",
	"sal":"The flowering sal","search":"At the northern pass","waymarks":"The search","brothers":"The leaf cottage",
	"outskirts":"Beyond Ayodhya","ground":"Nandigrama","consecrate":"The seat beneath the trees","milk":"The potters’ houses",
	"pasture":"The royal gift","landing":"East landing","wagon":"The field road","report":"The first order","distribute":"The river steps",
	"welcome":"Mothers and children","widows":"The queens at the ford","plea":"A brother’s plea","sandals":"In trust",
	"bearers":"A father’s share","ford":"At the Mandakini","counselors":"The sage’s counsel","parting":"In trust","regent":"Nandigrama"
}
const NEEDS:={
	"guide":"Guide his parents to the river",
	"haul":"Bring the timber to the river","quiet":"Slip past the sleeping camp","drive":"Reach the camp beside the river",
	"decoy":"Leave a false trail to the north","ford":"Keep the wheels in the shallows",
	"procession":"Bring the water bearers to the palace","boat":"Take the deep channel across the Ganga",
	"barge":"Take the milk downstream to the steps","wagon":"Drive the jars to the river steps",
	"raft":"Cross the Yamuna on the raft"
}
const WORDS:={"guide":"Tell them","pitcher":"Draw water","barge":"Take boat","wagon":"Take cart","vessel":"Load chariot","hunt":"Follow tracks","gather":"Gather figs","road":"Choose route","ascent":"Take path","range":"Meet captain","view":"Look out",
	"quiet":"Leave camp","drive":"Board","boat":"Board","raft":"Launch raft","procession":"Lead the way",
	"herd":"Guide herd","equip":"Take bows","decoy":"Set out","fruit":"Gather fruit","frame":"Raise frame","roof":"Fit roof",
	"haul":"Bind timber","posts":"Gather poles","vine":"Cut vines","rest":"Feed horses","cover":"Gather leaves","fodder":"Take grass","ford":"Cross river","rejoin":"Board"}

var regional:=false
var switch_map:Button
var timing:Button
var stance:Button
var memories:Array[Button]=[]
var pins:Array[Button]=[]
var captions:Array[Rect2]=[]

func build(journey) -> void:
	super.build(journey)
	timing=btn("Longer warning",change_timing)
	timing.hide()
	stance=btn("Crouch",change_height)
	stance.hide()
	if journey.area=="ayodhya":
		for i in 2:
			var item:=btn("Look",attend.bind(i+1))
			item.hide()
			memories.append(item)
	switch_map=btn("Travel map",flip_map)
	switch_map.set_meta("fixed_side",true)
	switch_map.hide()
	for index in 2:
		var pin:=btn("Route",select_route.bind(index))
		pin.set_meta("fixed_side",true)
		pin.hide()
		pins.append(pin)

func attend(which:int) -> void:
	if not walk.hearing_court():return
	walk.props.palace.mango.look(which)
	refresh()

func change_height() -> void:
	if not walk.ready_to_play or walk.phase!="activity":return
	walk.tasks.change_height()
	refresh()

func change_timing() -> void:
	if not walk.ready_to_play or walk.phase!="activity":return
	var a=walk.tasks
	a.patient=not a.patient
	refresh()

func select_route(index:int) -> void:
	walk.pin_route(index)

func flip_map() -> void:
	if not walk.show_map:return
	regional=not regional
	if is_instance_valid(map_texture):
		map_texture.hide()
		map_texture.queue_free()
		map_texture=null
	refresh()

func map_controls() -> void:
	var opened:bool=walk.show_map
	if not opened:regional=false
	var left:=(size.x-1280.)*.5
	var top:=(size.y-720.)*.5
	set_btn(switch_map,left+48,top+594,331.,88.,opened,"Local map" if regional else "Travel map")
	for i in pins.size():
		var show_pin:bool=opened and not regional and walk.options.size()==2
		var caption:="" if not show_pin else "%d    %s"%[i+1,walk.options[i].title]
		set_btn(pins[i],left+48,top+398+96*i,331.,88.,show_pin,caption)

func has_caption()->bool:
	return super.has_caption() or walk.exchange.speaking

# A parent HUD may turn off Act or Roll before the encounter reuses it.
# Hiding the control, even for a single refresh, drops a held touch before
# button-up. Apply each pending hide once the most specific layout is done.
var drawing_layout:=false
var pending_hide:Dictionary={}

func set_btn(b:Button,x:float,y:float,width:float,height:float,on:bool,caption:String="") -> void:
	if drawing_layout:
		if not on:
			pending_hide[b]=true
			return
		pending_hide.erase(b)
	super.set_btn(b,x,y,width,height,on,caption)

func refresh() -> void:
	drawing_layout=true
	refresh_layout()
	drawing_layout=false
	for b:Button in pending_hide:b.hide()
	pending_hide.clear()

func refresh_layout() -> void:
	super.refresh()
	if is_instance_valid(switch_map):map_controls()
	for i in memories.size():
		var on:bool=walk.hearing_court()
		var label:="Mango branch" if i==0 else "Father"
		if on and walk.props.palace.mango.choice==i+1:label="Both of us"
		if not walk.touch:label+="   [A]" if i==0 else "   [D]"
		var height:=88. if walk.touch else 57.
		set_btn(memories[i],28.,128.+i*(height+9.),218.,height,on,label)
	if is_instance_valid(stance):
		var low:bool=walk.ready_to_play and walk.phase=="activity" and walk.tasks.can_crouch()
		var action:="Stand" if low and walk.hero.mobility.crouched else "Crouch"
		set_btn(stance,33.,size.y-344. if walk.touch else size.y-118.,195.,88. if walk.touch else 62.,low,action if walk.touch else action+"   [C]")
	if is_instance_valid(timing):
		var offer:bool=walk.ready_to_play and walk.phase=="activity" and walk.tasks.offer_warning()
		set_btn(timing,size.x-431.,22.,249.,88. if walk.touch else 55.,offer,"Standard timing" if walk.tasks.patient else "Longer warning")
	if not walk or not is_instance_valid(button_map) or not walk.ready_to_play:return
	if walk.carrying():button_roll.hide()
	var key: String=walk.target.task
	var h:=88. if walk.touch else 58.
	if walk.phase=="roam" and walk.distance<=walk.REACH and not walk.show_map:
		var word:String="Board" if walk.target.get("board",false) else WORDS.get(key,"Speak" if walk.target.person!="" else "Interact")
		set_btn(button_act,size.x-260,size.y-116,226,88 if walk.touch else 78,true,word if walk.touch else word+"   [E]")
		button_look.hide()
	if walk.phase=="roam" and not walk.show_map and walk.nearby_range()==2:
		var lesson:="Meet captain" if walk.chosen.get("captain_waiting",false) else "Shoot again"
		set_btn(button_act,size.x-260,size.y-116,226,88 if walk.touch else 78,true,lesson if walk.touch else lesson+"   [E]")
	elif walk.can_follow():
		var follow:="Stop walking" if walk.guiding() else "Follow trail"
		set_btn(button_act,size.x-260,size.y-116,226,88. if walk.touch else 78.,true,follow if walk.touch else follow+"   [E]")
		button_look.hide()
	if walk.phase!="activity":return
	var a=walk.tasks
	# Chapter III reuses the name "rescue" for the Viradha encounter
	# and owns that HUD in its own subclass.
	if a.mode=="settlement" and a.settlement.state=="shoot":
		var bow=a.settlement.shooter
		set_btn(button_roll,size.x-226.,size.y-228.,191.,91.,bow.reply.can_duck(bow),"Duck" if walk.touch else "Duck   [C]")
	if a.mode=="settlement" and a.settlement.state=="advance":
		var offer:bool=a.settlement.rush.line<a.settlement.rush.CUTS.size()
		set_btn(button_roll,size.x-226.,size.y-129.,191.,91.,offer,"Roll" if walk.touch else "Roll   [R]")
	if a.mode=="settlement" and a.settlement.state=="households":
		var other:String=a.settlement.homes.second()
		set_btn(button_roll,size.x-297.,size.y-229.,260.,91.,other!="",other if walk.touch else other+"   [R]")
	if a.mode=="rescue" and a.rescue and a.rescue.state=="path":
		set_btn(button_roll,size.x-297.,size.y-229.,260.,91.,true,"Change road" if walk.touch else "Change road   [R]")
	if a.mode in ["settlement","street_exit","crow","provisions","downwind"] or (a.mode=="rescue" and a.rescue!=null):
		var label:String=a.choice.options() if a.mode in ["provisions","downwind"] else a.get(a.mode).verb()
		set_btn(button_act,size.x-297,size.y-126,260,91,label!="",label if walk.touch else label+"   [E]")
	elif a.mode in a.YAMUNA and (a.preparing or a.mode=="vine"):
		var work:String=a.riverwork.verb()
		set_btn(button_act,size.x-312,size.y-126,280,91,work!="",work if walk.touch else work+"   [E]")
	elif a.mode in a.COTTAGE or a.mode in ["witness","shares"]:
		var order:String=a.joinery.verb() if a.mode in a.COTTAGE else a.office.verb()
		set_btn(button_act,size.x-297,size.y-126,260,91,order!="",order if walk.touch else order+"   [E]")
	elif a.mode in a.WITH_BHARATA or a.mode in ["mercy","offer"]:
		var call:String=a.bharata.verb() if a.mode in a.WITH_BHARATA else a.brother.verb()
		set_btn(button_act,size.x-297.,size.y-126.,260.,91.,not call.is_empty(),call if walk.touch else call+"   [E]")
	elif a.mode=="lower":
		set_btn(button_act,size.x-297,size.y-126,260,91,not walk.props.ridge.climb.lowering,"Lower bow" if walk.touch else "Lower bow   [E]")
	elif key in a.FOOD:
		set_btn(button_skip,size.x-329,24,194,h,true,"Other path" if walk.touch else "Other path   [F]")
		if key=="hunt":
			var draw:bool=a.hunt.state=="bow"
			var tip:="Lower bow" if draw else "Raise bow"
			var ready:bool=a.hunt.ready and a.hunt.state=="trail"
			set_btn(button_act,size.x-251,size.y-114,211,h,draw or ready,tip if walk.touch else tip+("   [V]" if draw else "   [E]"))
	elif key in a.RIDES and not a.preparing:
		if a.mode=="raft":
			var brace:String="Brace paddles" if a.ride.cool<=.0 else "Recovering"
			set_btn(button_roll,size.x-288.,size.y-222.,254.,88.,true,brace if walk.touch else brace+"   [R]")
		var allow:bool=a.ride.inactivity>4.3 or a.ride.warnings>0 or a.ride.elapsed>8.
		set_btn(button_act,size.x-243,size.y-114,207,h,allow,"Return to route" if walk.touch else "Return to route  [E]")
	elif key=="rejoin" or a.preparing or key in a.work.BUILD:
		set_btn(button_act,size.x-243,size.y-114,207,h,a.work.elapsed>.37,"Skip" if walk.touch else "Skip   [E]")
	elif key in a.ESCORTS:
		set_btn(button_act,size.x-243,size.y-114,207,h,true,"Centre view" if walk.touch else "Centre view   [V]")

func render_map() -> void:
	# Keep the buttons of the live layer on top of a cached map.
	var canvas:=SubViewport.new()
	canvas.disable_3d=true
	canvas.size=Vector2i(1280,720)
	canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
	var layer=get_script().new()
	layer.size=Vector2(1280,720)
	layer.walk=walk
	layer.map_sheet=true
	layer.regional=regional
	canvas.add_child(layer)
	map_texture=TextureRect.new()
	map_texture.add_child(canvas)
	add_child(map_texture)
	move_child(map_texture,0)
	map_texture.texture=canvas.get_texture()
	map_texture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_texture.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)

func bottom(copy:String) -> void:
	# On short roads the first line can start before the checkpoint
	# notice fades. Keep that notice with the objective from the start.
	if walk.phase=="roam" and walk.exchange.needs_early_start() and walk.toast_clock<=.0 and done!="" and walk.clock-done_age<3.:
		var width:=minf(size.x*.48,548.)-42.
		var label:=Vector2(48,125+28*maxi(0,wrap_goal(walk.target.action,width,22).size()-1))
		draw_string_outline(ThemeDB.fallback_font,label,copy,HORIZONTAL_ALIGNMENT_LEFT,width,17,4,Color("060f0f9e"))
		text_ink(copy,label,17,GOLD,width)
		return
	super.bottom(copy)

func _draw() -> void:
	if not walk:return
	if map_sheet:
		if regional:preload("res://mithila/space/kosala/roads.gd").new().draw(self)
		else:MAP.new().draw(self)
		return
	if walk.phase!="activity":
		captions.clear()
		super._draw()
		if walk.phase=="roam" and walk.exchange.speaking and not walk.show_map and walk.toast_clock<=.0 and walk.distance>walk.REACH:
			caption_line(walk.exchange.rows[walk.exchange.slot],minf(744.,size.x-542.))
		return
	var a=walk.tasks
	if a.mode in a.FOOD:a.meal.hud(self)
	elif a.mode=="view":scope(a.lookout)
	elif a.mode=="rescue":a.rescue.draw(self)
	elif a.mode=="settlement":a.settlement.draw(self)
	elif a.mode=="street_exit":a.street_exit.draw(self)
	elif a.mode in ["witness","shares"]:a.office.draw(self)
	elif a.mode in a.COTTAGE:a.joinery.draw(self)
	elif a.mode in a.YAMUNA and (a.preparing or a.mode=="vine"):a.riverwork.draw(self)
	elif a.mode=="crow":a.crow.draw(self)
	elif a.mode in ["downwind","provisions"]:a.choice.draw(self)
	elif a.mode in a.WITH_BHARATA:a.bharata.draw(self)
	elif a.mode in ["mercy","offer"]:a.brother.draw(self)
	elif a.mode=="lower":
		if not walk.props.ridge.climb.lowering:
			header("Lakshmana   ·   The army is waiting","Bharata has come on foot. Lower the bow.")
	elif a.mode in a.RIDES and not a.preparing:navigation(a.ride)
	elif a.mode=="herd":cattle(walk.props.herd)
	elif a.mode in a.ESCORTS:guide_on_foot(a.escort)
	else:
		draw_rect(Rect2(0,0,size.x,20),Color("07100fee"))
		draw_rect(Rect2(0,size.y-20,size.x,20),Color("07100fee"))
		text_ink(a.work.display,Vector2(39,72),22,CREAM,641.,false,true)
		return
	if walk.replay_goal:walk.replay_goal.draw(self)
	if walk.toast_clock>0.:bottom(walk.message)

func describe_marker(item:Dictionary,pos:Vector2,distance:float) -> void:
	var fork:bool=walk.options.size()>1 and item.has("title")
	if not fork and not walk.touch:
		super.describe_marker(item,pos,distance)
		return
	var caption:="%d m"%ceili(distance)
	var selected:bool=item==walk.target
	if fork:caption="%d    %s   ·   %s"%[walk.options.find(item)+1,item.title,caption]
	var width:=ceilf(ThemeDB.fallback_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+24.
	var x:=clampf(pos.x,width*.5+19.,size.x-width*.5-19.)
	var face:=projected(walk.hero.eye_position())
	var eye:=Rect2(face-Vector2(93.,96.),Vector2(186.,411.))
	var view=walk.view
	var thumb:Vector2=view.touch_origin if view.move_finger>=0 else walk.director.profile.stick_rest(size)
	var limit:=size.y-189. if fork else size.y-145.
	var region:=Rect2(x-width*.5,clampf(pos.y+21.,147.,limit),width,35.)
	var initial:=region.position
	var best:=INF
	for dy in [.0,-68.,52.,-117.,101.,-164.,155.,-211.,207.]:
		for dx in [.0,-134.,134.,-269.,269.,-412.,412.]:
			var start:=initial+Vector2(dx,dy)
			if start.y<128. or start.y>limit or start.x<13. or start.x+width>size.x-13.:continue
			var score:=absf(dy)+absf(dx)*1.03
			if score>=best:continue
			var box:=Rect2(start,region.size)
			if box.intersects(eye):score+=1700.
			elif absf(pos.x-face.x)<92. and pos.y<face.y and start.y>face.y-15.:score+=337.
			if box.intersects(Rect2(size.x-273.,size.y-229.,273.,229.)):score+=1800.
			if walk.touch and box.grow(21.).intersects(Rect2(thumb-Vector2(76.,76.),Vector2(152.,152.))):score+=2100.
			for other in captions:
				if box.intersects(other.grow(9.)):score+=2500.
			if score<best:
				region=box
				best=score
			if best==.0:break
		if best==.0:break
	captions.append(region)
	var center:=region.get_center()
	var tint:=GOLD if fork and selected else CREAM
	if absf(center.y-pos.y)>44. or absf(center.x-pos.x)>width*.52:
		var tip:=Vector2(clampf(pos.x,region.position.x+7.,region.end.x-7.),clampf(pos.y,region.position.y,region.end.y))
		draw_line(pos,tip,Color(tint,.69),1.57,true)
	draw_rect(region,Color("0c1e1ae6"))
	if selected and fork:draw_rect(region,Color(GOLD,.79),false,1.4)
	text_ink(caption,center+Vector2(.0,6.5),18,tint,width-6.,true)

func film() -> void:
	# Both chapters use the same dialogue layout.
	caption_line(walk.lines[walk.line],minf(958.,size.x-301.))
	location_label()

func caption_line(row:Array,width:float) -> void:
	var text:=str(row[1])
	var speaker:=str(row[0])
	if speaker=="Prince":speaker="Dasharatha   ·   Prince of Ayodhya"
	if speaker=="Warden":speaker="Captain of the archers"
	INKWORK.line(self,speaker,text,width,walk.phase=="scene")

func location_label() -> void:
	var last:bool=walk.passage=="empty"
	var age:float=walk.line_clock if last else walk.acting_clock
	if age<2.76:
		var location:String="Ayodhya" if last else CAPTIONS.get(walk.passage,walk.target.title)
		var alpha:=1.-smoothstep(2.,2.76,age)
		INKWORK.heading(self,location,alpha)

func piloting() -> void:
	var v=walk.view
	var centre:Vector2=v.touch_origin if v.move_finger>=0 else walk.director.profile.stick_rest(size)
	draw_circle(centre,76.,Color("0b231f7d"))
	draw_arc(centre,76.,.0,TAU,54,Color("ffe8b59c"),2.,true)
	draw_circle(centre+v.touch_axes*58.,20.,Color("efd9aeda"))

func header(first:String,second:String) -> void:
	var big:bool=walk.director.profile.large_text
	var span:=minf(737.,size.x*.67) if big else minf(580.,size.x*.58)
	var primary:=26 if big else 22
	var secondary:=22 if big else 18
	var title:=wrap_goal(first,span-38.,primary)
	var help:=wrap_goal(second,span-38.,secondary)
	var extra:=(title.size()-1)*(primary+6)+maxi(0,help.size()-1)*(secondary+6)
	strip(Rect2(28,24,span,88+extra))
	var high:bool=walk.director.profile.contrast
	var y:=59.
	for row in title:
		text_ink(row,Vector2(46,y),primary,Color.WHITE if high else CREAM,span-33.)
		y+=primary+6
	y+=33.-(primary+6)
	for row in help:
		text_ink(row,Vector2(46,y),secondary,Color("ffe971") if high else GOLD,span-33.)
		y+=secondary+6

func arrow(axis:Vector2,r:float,origin:Vector2,tone:Color) -> void:
	var n:=axis.normalized()
	if n.length()<.8:return
	var p:=origin+n*r
	var side:=n.orthogonal()*9.
	draw_colored_polygon(PackedVector2Array([p+n*12.,p+side-n*9.,p-n*4.1,p-side-n*9.]),tone)

func scope(look) -> void:
	var mid:=size*.5
	var line:String=look.CLUES[look.key][look.index]
	var tip:="Drag to look. Hold the landmark in the ring." if walk.touch else "%s or drag to look. Keep the landmark centred."%walk.move_keys()
	if look.key=="echo":tip="Turn towards the sound. Watch for the ripples."
	header(line,tip)
	var waiting:bool=look.confirmation>.0
	var mark:=MINT if waiting or look.centred else GOLD
	draw_arc(mid,74.,.0,TAU,64,Color("081e1aaf"),6.,true)
	draw_arc(mid,75.,.0,TAU,64,mark,2.,true)
	for p in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		draw_line(mid+p*67.,mid+p*84.,mark,2.,true)
	if waiting:
		strip(Rect2(mid.x-242,size.y-131,484,63))
		text_ink(look.found,Vector2(mid.x,size.y-90),23,CREAM,460.,true,true)
	else:
		var v:Vector2=look.error
		if not look.centred:arrow(v,103.,mid,GOLD)
		else:draw_arc(mid,69.,-PI*.5,-PI*.5+TAU*minf(1.,look.held/.47),72,MINT,4.,true)
		var camera:Camera3D=walk.view.camera
		if not camera.is_position_behind(look.subject):
			var at:=projected(look.subject)
			if at.distance_to(mid)>74.:diamond(at,15.,GOLD,false)
	for n in 2:
		diamond(Vector2(mid.x-13.+26.*n,41),9.,MINT if n<look.located.size() else GOLD,n<look.located.size())

func navigation(r) -> void:
	var n:int=r.index
	var dist:float=r.pilot.distance_to(r.path[n])
	var label: String=NEEDS[r.mode]
	var controls:="W / S   Move     A / D   Steer     Drag   Look"
	if walk.touch:
		controls="Right to steer and move. Drag left to look." if walk.director.profile.left_handed else "Left to steer and move. Drag right to look."
	elif not walk.director.profile.bindings.is_empty():
		controls="%s / %s   Move     %s   Steer     Drag   Look"%[walk.key_label(KEY_W),walk.key_label(KEY_S),walk.steer_keys()]
	if r.elapsed>5. and r.speed>.01:
		if r.mode=="haul":controls="Bring the raft down to the bank" if n==r.path.size()-1 else "Follow the cleared trail"
		elif r.mode=="ford":controls="Keep between the outcrops"
		elif r.mode=="decoy":controls="Head north alone" if n<4 else "Circle back on the stony road" if n<7 else "Return to Rama"
		elif n==r.path.size()-1 and r.mode in ["wagon","barge"]:controls="River steps"
		elif n==r.path.size()-1:controls="Landing" if r.wet else "Camp"
		else:controls="Follow the river markers" if r.wet else "Follow the road"
		controls+="     ·     %d m"%ceili(dist)
	header(label,controls)
	var mid:=size*.5
	var pt:=walk.place(r.path[n])+Vector3.UP*1.1 as Vector3
	var off:bool=walk.view.camera.is_position_behind(pt)
	if not off:
		var screen:=projected(pt)
		off=not Rect2(36,134,size.x-72,size.y-240).has_point(screen)
		if not off:diamond(screen,17.,GOLD)
	var angle:=angle_difference(r.heading,r.course())
	if off or absf(angle)>.52:
		arrow(Vector2(-sin(angle),-cos(angle)),139.,mid,GOLD)
	var route_centre:=Vector2(size.x-142,223)
	var radius:=92.
	draw_circle(route_centre,radius,Color("0a211fde"),true,-1,true)
	draw_arc(route_centre,radius,.0,TAU,64,Color(GOLD,.74),1.8,true)
	var last:=route_centre
	for i in range(n,r.path.size()):
		var offset:Vector2=(r.path[i]-r.pilot).rotated(r.heading+PI)*2.9
		var p:=route_centre+offset.limit_length(radius-7.)
		draw_line(last,p,GOLD if i==n else Color(GOLD,.58),2.,true)
		if offset.length()>radius:break
		if i==n:diamond(p,9.,GOLD)
		last=p
	if r.wet:
		for bank in walk.layout.shoals:
			var rel:Vector2=(Vector2(bank[0],bank[1])-r.pilot).rotated(r.heading+PI)*2.9
			if rel.length()<radius-10.:draw_circle(route_centre+rel,bank[2]*2.9,Color("bb8268"),true,-1,true)
		var drift:Vector2=r.current.rotated(r.heading+PI)
		if drift.length()>.18:
			draw_line(route_centre,route_centre+drift*34.,MINT,2.3,true)
			arrow(drift,drift.length()*34.,route_centre,MINT)
	draw_circle(route_centre,8.,INK)
	arrow(Vector2.UP,2.,route_centre,CREAM)
	if walk.touch:piloting()
	if r.mode=="raft" and r.held>.0:bottom("Both blades in the water. Turn now.")
	elif r.fade>.0:bottom(r.notice)
	elif r.wet and absf(r.current.x)>.51:bottom("The green arrow shows the current. Steer into it.")

func cattle(h) -> void:
	header("Guide the cattle to the western gate",h.instruction)
	var bar:=Rect2(32,117,292,5)
	draw_rect(bar,DARK)
	bar.size.x*=h.distance/h.total
	draw_rect(bar,GOLD)
	var p:Vector2=h.stand
	if p.distance_to(walk.at())>3.5:marker({"x":p.x,"z":p.y})
	else:
		var lead:Vector2=h.at_distance(h.distance+7.)
		var pos:Vector3=walk.place(lead)+Vector3.UP*2.42
		if not walk.view.camera.is_position_behind(pos):
			var dot_at:=projected(pos)
			if dot_at.y>134.:diamond(dot_at,9.,GOLD,false)
	if walk.touch:piloting()

func guide_on_foot(e) -> void:
	var dest:Vector2=e.path[-1] if e.mode=="quiet" else e.path[e.index]
	var subtitle: String="Stay near the water bearers."
	if e.mode=="guide":subtitle="Walk together. Follow the path between the trees."
	elif e.wait_for_others:subtitle="Wait for the bearers to catch up."
	elif e.mode=="quiet":
		subtitle="Stay low. Meet Sumantra on the far side." if walk.hero.mobility.crouched else "Crouch near the sleepers or go around the camp."
		draw_rect(Rect2(32,117,292,5),DARK)
		draw_rect(Rect2(32,117,292*e.exposed,5),GOLD if not e.hurried else Color("ed865c"))
		if e.arriving:subtitle="Sumantra is bringing the chariot around."
	header(NEEDS[e.mode],subtitle)
	marker({"x":dest.x,"z":dest.y})
	if walk.touch:piloting()
