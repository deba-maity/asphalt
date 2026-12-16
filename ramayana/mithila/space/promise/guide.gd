extends Control
const SERIF=preload("res://art/Cinzel.ttf")
const DARK:=Color("102321e8")
const INK:=Color("0e1b1b")
const CREAM:=Color("fdf2d9")
const MUTED:=Color("c8d0c1")
const GOLD:=Color("f3ca79")
const MINT:=Color("92dbc7")
var walk
var hud
var button_map: Button
var button_pause: Button
var button_skip: Button
var button_help: Button
var button_act: Button
var button_look: Button
var controls: Array[Button]=[]
var fill:=.0
var fade:=0.
var load_problem:=""
var scroll:=0.
var done:=""
var done_age:=0.
var mask:=Color("07121187")
var last_active:=""
var band:=.0
var padlock:=.0

func build(journey) -> void:
	walk=journey
	hud=walk.director.hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=1
	button_pause=btn("Pause",walk.director.pause_game)
	button_map=btn("Map",walk.toggle_map)
	button_skip=btn("Skip scene",walk.end_scene)
	button_act=btn("E   ·   Interact",walk.action,true)
	button_help=btn("Guide",walk.toggle_path)
	button_look=btn("Centre",walk.view.recenter)
	refresh()
	resized.connect(refresh)

func btn(caption: String,callback: Callable,main:=false) -> Button:
	var b: Button=hud.button(caption,callback,main)
	b.add_theme_font_size_override("font_size",20 if main else 18)
	b.focus_mode=Control.FOCUS_NONE
	add_child(b)
	controls.append(b)
	return b

func set_btn(b: Button,x: float,y: float,w: float,h: float,on: bool,caption: String="") -> void:
	b.visible=on
	if not on: return
	if not caption.is_empty() and caption!=b.text: b.text=caption
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)

func hits_button(at: Vector2) -> bool:
	for button in controls:
		if button.visible and button.get_global_rect().has_point(at): return true
	return false

func progress(fraction: float) -> void:
	fill=fraction
	queue_redraw()

func failure(words: String) -> void:
	load_problem=words
	queue_redraw()

func reveal() -> void:
	fade=walk.clock
	refresh()

func stamp(previous: String) -> void:
	done=previous
	done_age=walk.clock

func refresh() -> void:
	if not walk or not is_instance_valid(button_map): return
	var free: bool=walk.phase=="roam"
	var cinema: bool=walk.phase=="scene"
	var opened: bool=walk.show_map
	var can: bool=free and (walk.distance<=walk.REACH or walk.rounds.mode in ["offer","valve","mirror","dance"]) and not opened
	var h:=71. if walk.touch else 48.
	set_btn(button_pause,size.x-124,24,100,h,walk.phase!="puzzle")
	set_btn(button_skip,size.x-275,24,142,h,cinema or walk.phase=="reveal")
	set_btn(button_map,size.x-244,24,110,h,free,"Close" if opened else "Map")
	set_btn(button_help,size.x-376,24,122,h,free,"Hide trail" if walk.arrows else "Guide")
	set_btn(button_look,size.x-247,size.y-109,208,72,walk.touch and free and not opened and not can,"Centre view")
	if cinema:
		set_btn(button_act,size.x-135,size.y-97,109,72 if walk.touch else 54,true,"Next")
	else:
		var main_label: String=walk.rounds.label() if walk.rounds.active() else "Interact"
		set_btn(button_act,size.x-260,size.y-116,226,78,can,main_label if walk.touch else main_label+"   [E]")
	if walk.phase=="puzzle": hide()
	else: show()
	queue_redraw()

func text_ink(words: String,p: Vector2,px: int,color: Color,width: float,center:=false,roman:=false) -> void:
	var font: Font=SERIF if roman else ThemeDB.fallback_font
	var align:=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	var a:=p-Vector2(width*.5 if center else 0.,0.)
	draw_string(font,a+Vector2(1,2),words,align,width,px,Color("081210bd"))
	draw_string(font,a,words,align,width,px,color)

func diamond(p: Vector2,r: float,ink: Color,inner:=true) -> void:
	var pts:=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.8,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.8,p+Vector2.UP*r])
	draw_colored_polygon(pts.slice(0,4),DARK)
	draw_polyline(pts,ink,2.,true)
	if inner: draw_circle(p,r*.25,ink,true,-1.,true)

func strip(box: Rect2) -> void:
	draw_rect(box,DARK)
	draw_line(box.position,box.position+Vector2(0,box.size.y),GOLD,3.)
	draw_line(box.end-Vector2(box.size.x,0),box.end,Color("b2996263"),1.)

func _draw() -> void:
	if not walk: return
	if not walk.ready_to_play:
		draw_rect(Rect2(Vector2.ZERO,size),INK)
		var p:=size*.5
		diamond(p-Vector2(0,98),22.,GOLD)
		text_ink("M I T H I L A",p-Vector2(0,37),18,GOLD,330.,true)
		text_ink(walk.page_name(),p+Vector2(0,24),38,CREAM,760.,true,true)
		draw_line(p+Vector2(-202,72),p+Vector2(202,72),Color("35524a"),3.)
		draw_line(p+Vector2(-202,72),p+Vector2(-202+404.*fill,72),GOLD,3.)
		if load_problem!="": text_ink(load_problem,p+Vector2(0,136),19,CREAM,800,true)
		return
	if walk.phase=="reveal":
		draw_rect(Rect2(0,0,size.x,22),Color("07100fee"))
		draw_rect(Rect2(0,size.y-22,size.x,22),Color("07100fee"))
		var wide:=minf(size.x-140.,721.)
		draw_rect(Rect2((size.x-wide)*.5,size.y-97,wide,54),Color("071311bf"))
		text_ink(walk.reveal.subtitle,Vector2(size.x*.5,size.y-62.),22,CREAM,wide-28.,true)
		return
	if walk.phase=="scene":
		film()
		return
	if walk.phase!="roam": return
	if walk.show_map:
		map()
		return
	if walk.arrows and not walk.rounds.rooted() and not walk.rounds.dancing(): trail()
	var width:=minf(size.x*.48,548.)
	var p:=Vector2(28,24)
	strip(Rect2(p,Vector2(width,91)))
	text_ink(walk.page_name().to_upper()+"     /     %02d   OF   %02d"%[walk.leg+1,walk.rows.size()],p+Vector2(20,24),15,GOLD,width-32.)
	var words: String=walk.target.action
	if walk.rounds.active() and walk.rounds.mode=="search":words+="   ·   %d/%d"%[walk.rounds.stop+1,walk.rounds.plan.size()]
	if walk.options.size()>1 and walk.distance>10:
		words="Choose the ferry or the stepping stones" if walk.area=="ford" else "Choose the potters’ lane or the weavers’ street"
	text_ink(words,p+Vector2(20,56),22,CREAM,width-29.)
	var portion: float=float(walk.leg)/float(walk.rows.size())
	draw_line(p+Vector2(21,74),p+Vector2(width-21,74),Color("506159"),2.)
	draw_line(p+Vector2(21,74),p+Vector2(21+(width-42)*portion,74),GOLD,2.)
	if not walk.rounds.active() or (walk.rounds.mode=="search" and not walk.rounds.need_compass()):
		for target in walk.options: marker(target)
	if walk.rounds.active(): walk.rounds.overlay(self)
	var now: float=walk.clock
	if walk.rounds.mode=="offer":pass
	elif walk.rounds.rooted():
		if walk.toast_clock>0.:bottom(walk.message)
		else:bottom("Press when the diamond is in the gold arc." if walk.rounds.mode=="valve" else "Mark the banner when the circle turns green.")
	elif walk.rounds.dancing():pass
	elif walk.distance<=walk.REACH:
		var label: String=walk.target.title
		strip(Rect2(size.x*.5-239,size.y-105,478,59))
		text_ink(label,Vector2(size.x*.5,size.y-68),22,GOLD,462.,true,true)
	elif walk.toast_clock>0.:
		bottom(walk.message)
	elif done!="" and now-done_age<3.:
		bottom(done+"   ·   "+("Checkpoint saved" if walk.director.campaign_save and walk.director.profile.last_error=="" else "Complete"))
	elif walk.leg==0 and walk.guide_time<7. and not walk.touch:
		bottom("WASD   Walk      Shift   Run      Right drag   Look      V   Centre      M   Map")
	elif walk.leg==0 and walk.touch and walk.guide_time<9.:
		bottom("Drag left to walk or run. Drag right to look.")
	if walk.touch:
		var v=walk.view
		var centre: Vector2=v.touch_origin if v.move_finger>=0 else Vector2(122,size.y-138)
		draw_circle(centre,74.,Color("0e231f56"))
		draw_arc(centre,74.,0,TAU,54,Color("faf6da98"),2.,true)
		draw_circle(centre+v.touch_axes*57.,20.,Color("efdaacc8"))
	if walk.director.profile.last_error!="":
		text_ink("Save failed. Keep this tab open.",Vector2(34,145),17,Color("ffa793"),480.)

func bottom(copy: String) -> void:
	var w:=minf(774,size.x-531)
	draw_rect(Rect2((size.x-w)*.5,size.y-78,w,49.),Color("0f201ed9"))
	text_ink(copy,Vector2(size.x*.5,size.y-46),18,CREAM,w-16.,true)

func projected(pos: Vector3) -> Vector2:
	var view=walk.view
	var p: Vector2=view.camera.unproject_position(pos)
	return p*size/Vector2(view.viewport.size)

func marker(item: Dictionary) -> void:
	var view=walk.view
	var spot:=Vector3(item.x,2.42+.085*sin(walk.clock*2.2),item.z)
	var distance: float=walk.at().distance_to(Vector2(item.x,item.z))
	if distance<walk.REACH: return
	var delta: Vector3=view.camera.to_local(spot)
	var behind: bool=view.camera.is_position_behind(spot)
	var pos:=projected(spot) if not behind else size*.5
	var edge:=pos.x<68 or pos.x>size.x-68 or pos.y<158 or pos.y>size.y-161 or behind
	if edge:
		var a:=atan2(delta.x,-delta.z)
		pos=size*.5+Vector2((size.x*.5-78)*sin(a),-(size.y*.5-164.)*cos(a))
		var axis:=Vector2(sin(a),-cos(a))
		var tip:=pos+axis*26.
		draw_colored_polygon(PackedVector2Array([tip+axis*9.,tip+axis.orthogonal()*6.,tip-axis.orthogonal()*6.]),GOLD)
	diamond(pos,14.,GOLD)
	var caption: String="%d m"%ceili(distance)
	if walk.options.size()>1: caption=item.title+"   ·   "+caption
	var w:=242. if walk.options.size()>1 else 80.
	var x:=clampf(pos.x,14+w*.5,size.x-14-w*.5)
	var y:=pos.y+19.
	# When returning control after dialogue, keep the direction marker
	# precise but move its text clear of the player's head and shoulders.
	var face:=projected(walk.hero.eye_position())
	if absf(x-face.x)<w*.5+94. and absf(y-face.y)<141.:
		var side:=1. if x>=face.x else -1.
		x=clampf(face.x+side*(w*.5+112.),w*.5+17.,size.x-w*.5-17.)
		draw_line(pos+Vector2(side*12.,0.),Vector2(x-side*w*.5,y+14.),Color(GOLD,.68),1.6,true)
	draw_rect(Rect2(x-w*.5,y,w,28.),Color("0c1e1ac9"))
	text_ink(caption,Vector2(x,y+20),16,CREAM,w,true)

func trail() -> void:
	var last: Vector2=walk.at()
	var total:=0.
	var skip:=1.33
	for p: Vector2 in walk.route:
		var delta:=p-last
		var length:=delta.length()
		while skip<=length:
			var pt:=last+delta.normalized()*skip
			var world:=Vector3(pt.x,.057,pt.y)
			if not walk.view.camera.is_position_behind(world):
				var q:=projected(world)
				if q.y>144 and q.y<size.y-89:
					diamond(q,maxf(3.4,9.-total*.12),GOLD,false)
			skip+=1.64
			if total+skip>27.: return
		skip-=length
		last=p
		total+=length

func film() -> void:
	var mid:=size.x*.5
	var row: Array=walk.lines[walk.line]
	draw_rect(Rect2(0,0,size.x,22),Color("07100fee"))
	draw_rect(Rect2(0,size.y-22,size.x,22),Color("07100fee"))
	var w:=minf(941.,size.x-316.)
	var p:=Vector2(mid-w*.5,size.y-136)
	draw_rect(Rect2(p,Vector2(w,108)),Color("071311ba"))
	text_ink(row[0],Vector2(mid,p.y+27),18,GOLD,w-16,true,true)
	draw_multiline_string(ThemeDB.fallback_font,p+Vector2(14,60),row[1],HORIZONTAL_ALIGNMENT_CENTER,w-28.,22,3,CREAM)
	if walk.acting_clock<2.3:
		text_ink(walk.target.title,Vector2(37,72),24,CREAM,641.,false,true)

func map() -> void:
	var centre:=size*.5
	var frame:=Rect2(centre-Vector2(552,305),Vector2(1104,610))
	draw_rect(Rect2(Vector2.ZERO,size),Color("071514b9"))
	draw_rect(frame,Color("102725fc"))
	draw_rect(frame,GOLD,false,1.8)
	var origin:=centre+Vector2(251,0)
	var scale_:=3.26
	var left:=frame.position+Vector2(51,0)
	text_ink("M I T H I L A   /   C H A P T E R   I",left+Vector2(0,82),16,GOLD,504)
	text_ink(walk.page_name(),left+Vector2(0,143),36,CREAM,515,false,true)
	text_ink("OBJECTIVE   %02d  /  %02d"%[walk.leg+1,walk.rows.size()],left+Vector2(0,213),15,MINT,423)
	var top:=257.
	for item in walk.options:
		diamond(left+Vector2(9,top-8),9.,GOLD)
		text_ink(item.action,left+Vector2(32,top),22,CREAM,463)
		top+=42.
	text_ink("NORTH",origin+Vector2(0,-279),13,GOLD,105,true)
	var grid:=Rect2(origin-Vector2(53,83)*scale_,Vector2(106,166)*scale_)
	draw_rect(grid,Color("233e37"))
	for water in walk.district.layout.water:
		draw_rect(Rect2(grid.position.x,origin.y+water[0]*scale_,grid.size.x,(water[1]-water[0])*scale_),Color("31757c"))
	for rect: Rect2 in walk.paths.scenery:
		draw_rect(Rect2(origin+rect.position*scale_,rect.size*scale_),Color("716347") if rect.size.x>3 else Color("90845c"))
	for i in range(1,walk.route.size()):
		draw_line(origin+walk.route[i-1]*scale_,origin+walk.route[i]*scale_,GOLD,2.4,true)
	for item in walk.options:
		diamond(origin+Vector2(item.x,item.z)*scale_,12.,GOLD)
	var here: Vector2=origin+walk.at()*scale_
	var dir:=Vector2(sin(walk.hero.rotation.y),cos(walk.hero.rotation.y))
	draw_circle(here,10.,INK)
	draw_colored_polygon(PackedVector2Array([here+dir*12.,here-dir*6.+dir.orthogonal()*6.,here-dir*6.-dir.orthogonal()*6.]),MINT)
	text_ink("Rama",left+Vector2(27,397),20,MINT,201)
	diamond(left+Vector2(9,390),8.,MINT)
	text_ink("Destination",left+Vector2(27,433),20,GOLD,220)
	diamond(left+Vector2(9,426),8.,GOLD)
	text_ink("Guide reveals the route on the ground.",left+Vector2(0,505),20,MUTED,515)
	text_ink("Your journey saves after each objective.",left+Vector2(0,542),18,MUTED,520)
