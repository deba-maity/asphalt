extends Control
const SERIF=preload("res://art/Cinzel.ttf")
const DARK:=Color("102321e8")
const INK:=Color("0e1b1b")
const CREAM:=Color("fdf2d9")
const MUTED:=Color("c8d0c1")
const GOLD:=Color("f3ca79")
const MINT:=Color("92dbc7")
var atlas:=preload("res://mithila/space/promise/atlas.gd").new()
var map_sheet:=false
var map_texture:TextureRect
var walk
var hud
var button_map: Button
var button_pause: Button
var button_skip: Button
var button_help: Button
var button_act: Button
var button_roll:Button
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
	button_roll=btn("Roll",walk.roll)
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
	if opened and not is_instance_valid(map_texture):render_map()
	if not opened and is_instance_valid(map_texture):
		map_texture.queue_free()
		map_texture=null
	var station:int=walk.nearby_range()
	var can: bool=free and (station!=0 or (walk.distance<=walk.REACH and walk.options.size()==1)) and not opened
	var h:=71. if walk.touch else 48.
	set_btn(button_pause,size.x-124,24,100,h,true)
	set_btn(button_skip,size.x-275,24,142,h,cinema or walk.phase=="reveal" or (walk.phase=="range" and not walk.archery.sluice),("Leave range" if walk.optional_range else "Skip practice") if walk.phase=="range" else "Skip scene")
	set_btn(button_map,size.x-244,24,110,h,free,"Close" if opened else "Map")
	set_btn(button_help,size.x-376,24,122,h,free and not opened,"Hide trail" if walk.arrows else "Guide")
	set_btn(button_roll,size.x-180,size.y-205,142,72 if walk.touch else 56,free and not opened,"Roll" if walk.touch else "Roll    [R]")
	set_btn(button_look,size.x-247,size.y-109,208,72,free and not opened and not can,"Centre view" if walk.touch else "Centre view   [V]")
	if cinema:
		set_btn(button_act,size.x-135,size.y-97,109,72 if walk.touch else 54,true,"Next")
	else:
		var main_label: String="Draw bow" if walk.target.get("task","")=="practice" else "Interact"
		if station!=0: main_label="Moving target" if station==2 else "Bow practice"
		set_btn(button_act,size.x-260,size.y-116,226,78,can,main_label if walk.touch else main_label+"   [E]")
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

func render_map()->void:
	# Walking is paused here. Rasterise the many paths, labels and tree
	# crowns once per opening and release their buffer when closed.
	var canvas:=SubViewport.new()
	canvas.disable_3d=true
	canvas.size=Vector2i(1280,720)
	canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
	var layer=new()
	layer.size=Vector2(1280,720)
	layer.walk=walk
	layer.map_sheet=true
	canvas.add_child(layer)
	map_texture=TextureRect.new()
	map_texture.add_child(canvas)
	add_child(map_texture)
	move_child(map_texture,0)
	map_texture.texture=canvas.get_texture()
	map_texture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_texture.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)

func _draw() -> void:
	if not walk: return
	if map_sheet:
		atlas.draw(self)
		return
	if not walk.ready_to_play:
		draw_rect(Rect2(Vector2.ZERO,size),INK)
		var p:=size*.5
		diamond(p-Vector2(0,98),22.,GOLD)
		text_ink(walk.chapter_heading(),p-Vector2(0,37),18,GOLD,330.,true)
		text_ink(walk.page_name(),p+Vector2(0,24),38,CREAM,760.,true,true)
		draw_line(p+Vector2(-202,72),p+Vector2(202,72),Color("35524a"),3.)
		draw_line(p+Vector2(-202,72),p+Vector2(-202+404.*fill,72),GOLD,3.)
		if load_problem!="": text_ink(load_problem,p+Vector2(0,136),19,CREAM,800,true)
		return
	if walk.phase=="range":
		walk.archery.draw_hud(self)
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
		draw_rect(Rect2(Vector2.ZERO,size),atlas.OCEAN)
		return
	if walk.arrows: trail()
	if not walk.steer_to.is_empty():
		var ground: Vector3=walk.place(walk.goal)+Vector3.UP*.05
		if walk.view.camera.is_position_in_frustum(ground):
			var dest:=projected(ground)
			draw_arc(dest,13.,0.,TAU,32,MINT,2.,true)
			draw_circle(dest,3.,MINT)
	var width:=minf(size.x*.48,548.)
	var p:=Vector2(28,24)
	strip(Rect2(p,Vector2(width,91)))
	text_ink(walk.page_name().to_upper()+"     /     %02d   OF   %02d"%[walk.leg+1,walk.rows.size()],p+Vector2(20,24),15,GOLD,width-32.)
	var words: String=walk.target.action
	if walk.options.size()>1 and walk.distance>10:
		words=walk.target.get("fork","Cross by bridge or stepping stones")
	text_ink(words,p+Vector2(20,56),22,CREAM,width-29.)
	var portion: float=float(walk.leg)/float(walk.rows.size())
	draw_line(p+Vector2(21,74),p+Vector2(width-21,74),Color("506159"),2.)
	draw_line(p+Vector2(21,74),p+Vector2(21+(width-42)*portion,74),GOLD,2.)
	for target in walk.options: marker(target)
	var now: float=walk.clock
	if walk.distance<=walk.REACH:
		var label: String=walk.target.title
		strip(Rect2(size.x*.5-239,size.y-105,478,59))
		text_ink(label,Vector2(size.x*.5,size.y-68),22,GOLD,462.,true,true)
	elif walk.toast_clock>0.:
		bottom(walk.message)
	elif done!="" and now-done_age<3.:
		bottom(done+"   ·   "+("Checkpoint saved" if walk.director.campaign_save and walk.director.profile.last_error=="" else "Complete"))
	elif walk.leg==0 and walk.guide_time<7. and not walk.touch:
		bottom("WASD   Move     Shift   Sprint     R   Roll     Drag   Look     V   Centre     M   Map")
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
	var w:=minf(774,size.x-518)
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
	describe_marker(item,pos,distance)

func describe_marker(item:Dictionary,pos:Vector2,distance:float) -> void:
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
