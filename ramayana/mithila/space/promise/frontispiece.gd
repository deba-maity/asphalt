extends Control
# Small drawn details on the frontispiece. The painted art is still the
# original full-resolution backdrop. All geometry is in title-safe units.
var buttons:VBoxContainer
var extras:VBoxContainer
var elapsed:=0.
var painted_at:=0.
var gleam:=Color("ecc686")
const PAPER:=Color("ffeac6")

static func arrange(ui,choices:VBoxContainer,revisits:VBoxContainer,touch:bool) -> void:
	var page:=new()
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.buttons=choices
	page.extras=revisits
	var count:=choices.get_child_count()
	var interval:=minf(86.,414./float(count)) if touch else 55.
	for group in [choices,revisits]:
		group.add_theme_constant_override("separation",7)
		for choice:Button in group.get_children():
			choice.custom_minimum_size.y=interval-7.
			choice.alignment=HORIZONTAL_ALIGNMENT_LEFT
			choice.add_theme_font_size_override("font_size",23 if touch else 21)
			choice.add_theme_constant_override("outline_size",4)
			choice.add_theme_color_override("font_outline_color",Color(0.,.04,.05,.59))
			choice.add_theme_color_override("font_color",Color("ecdfc9"))
			for key in ["font_focus_color","font_hover_color","font_pressed_color"]:
				choice.add_theme_color_override(key,PAPER)
			for key in ["normal","hover","focus","pressed"]:
				var frame:=StyleBoxFlat.new()
				frame.content_margin_left=48
				frame.content_margin_right=16
				frame.bg_color=Color(0,0,0,0)
				if group==revisits and key=="normal":frame.bg_color=Color("071510ac")
				if key=="pressed":frame.bg_color=Color("ae692d75")
				choice.add_theme_stylebox_override(key,frame)
	ui.pin(page,ui.safe,0,0,1,1)
	page.show_behind_parent=true

func _process(delta:float) -> void:
	elapsed+=delta
	if elapsed-painted_at>.035:
		painted_at=elapsed
		queue_redraw()

func rule(at:Vector2,width:float,col:Color) -> void:
	draw_polygon(PackedVector2Array([at,at+Vector2(width,0),at+Vector2(width,1),at+Vector2(0,1)]),
			PackedColorArray([col,Color(col,0.),Color(col,0.),col]))

func arrow(x:float,y:float,lit:bool) -> void:
	var c:=gleam if lit else Color(gleam,.61)
	var p:=Vector2(x,y)
	if lit:
		draw_line(p-Vector2(22,0),p+Vector2(12,0),c,1.45,true)
		for i in 3:
			var stem:=p+Vector2(-11.-3.*i,0.)
			for sign_y:float in [-1.,1.]:
				draw_line(stem,stem+Vector2(-5.,4.*sign_y),c,1.3,true)
		draw_colored_polygon(PackedVector2Array([p+Vector2(6,-5),p+Vector2(20,0),p+Vector2(6,5),p+Vector2(10,0)]),c)
	else:
		draw_polyline(PackedVector2Array([p+Vector2(0,-4),p+Vector2(4,0),p+Vector2(0,4),p+Vector2(-4,0),p+Vector2(0,-4)]),c,1.3,true)

func _draw() -> void:
	if not is_instance_valid(buttons):return
	var focus:Control=get_viewport().gui_get_focus_owner()
	for group in [buttons,extras]:
		for choice:Button in group.get_children():
			if choice.is_hovered():focus=choice
	for group in [buttons,extras]:
		for choice:Button in group.get_children():
			var a:=choice.get_global_rect()
			var p:=a.position-global_position
			var lit:=choice==focus
			if lit:
				rule(p,a.size.x,Color(gleam,.78))
				rule(p+Vector2(0,a.size.y-1.),a.size.x,Color(gleam,.78))
				var v:=p+Vector2(a.size.x,0)
				var h:=Vector2(0.,a.size.y)
				var tint:=Color(.79,.51,.18,.23)
				draw_polygon(PackedVector2Array([p,v,v+h,p+h]),PackedColorArray([tint,Color(tint,0.),Color(tint,0.),tint]))
			arrow(p.x+22.+(sin(elapsed*2.2)*2. if lit else 0.),p.y+a.size.y*.5,lit)
	# Distant windblown pollen catching the light through the branches.
	for i in 54:
		var f:=float(i)
		var t:=fmod(.393*f+elapsed*(.013+.009*sin(23.*f)),1.)
		var p:=Vector2(size.x*(.08+.90*fmod(.618034*f,1.))+sin(elapsed*.46+f)*27.,size.y*(.78-.76*t)+cos(f*31.+elapsed*.28)*23.)
		var radius:=.59+.29*(1.+sin(3.67*f))
		var alpha:=sin(t*PI)*(.33+.28*sin(elapsed*1.15+f))
		draw_circle(p,radius*3.,Color(gleam,.16*alpha))
		draw_circle(p,radius,Color(PAPER,alpha))
