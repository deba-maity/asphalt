extends RefCounted

# The controls keep their full hit areas on touch. A high contrast outline
# separates the letters from daylight without panels covering the actors.
static func controls(b:Button,touch:bool,action:=false) -> void:
	var fill:=Color("06121772" if touch else "07161a3b")
	var line:=Color("e2c68b69" if touch else "e2c68b33")
	if action:
		fill=Color("0b1b1de0")
		line=Color("f0c577db")
	var flat:=StyleBoxFlat.new()
	flat.set_content_margin_all(5.)
	flat.bg_color=fill
	flat.border_color=line
	flat.border_width_bottom=2 if action else 1
	flat.border_width_top=1 if action else 0
	b.add_theme_stylebox_override("normal",flat)
	b.add_theme_constant_override("outline_size",4)
	b.add_theme_color_override("font_outline_color",Color("08100fd9"))
	b.add_theme_color_override("font_color",Color("ffdd98" if action else "f8f1db"))
	for key in ["hover","pressed","focus"]:
		var hover:StyleBoxFlat=flat.duplicate()
		hover.bg_color=Color("142625f7" if key=="pressed" else "132e2adf")
		hover.border_color=Color("ffe3a6")
		hover.border_width_bottom=2
		b.add_theme_stylebox_override(key,hover)
		b.add_theme_color_override("font_"+key+"_color",Color("ffdb94"))

static func wash(g:Control,rect:Rect2,ink:Color,horizontal:bool,reverse:=false) -> void:
	var a:=ink
	var b:=Color(ink,0.)
	if reverse:
		a=b
		b=ink
	var p:=rect.position
	var right:=Vector2(rect.size.x,0.)
	var down:=Vector2(0.,rect.size.y)
	var palette:=PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b])
	g.draw_polygon(PackedVector2Array([p,p+right,rect.end,p+down]),palette)

static func heading(g:Control,words:String,alpha:=1.) -> void:
	if alpha<=0.:return
	var length:=minf(g.size.x*.55,g.SERIF.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+19.)
	g.draw_string_outline(g.SERIF,Vector2(45,62),words,HORIZONTAL_ALIGNMENT_LEFT,length,21,4,Color(Color("070d0b"),.52*alpha))
	g.draw_string(g.SERIF,Vector2(45,62),words,HORIZONTAL_ALIGNMENT_LEFT,length,21,Color(g.CREAM,alpha))
	wash(g,Rect2(45,74,length,1.5),Color(g.GOLD,.96*alpha),true)
	g.draw_colored_polygon(PackedVector2Array([Vector2(40,74.5),Vector2(44,71),Vector2(48,74.5),Vector2(44,78)]),Color(g.GOLD,alpha))

static func line(g:Control,nameplate:String,words:String,width:float,cinema:bool) -> void:
	var mid:=g.size.x*.5
	var face:=ThemeDB.fallback_font
	var pixels:=30 if g.walk.director.profile.large_text else 24 if g.walk.touch else 23
	var span:=width-26.
	var height:=face.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_CENTER,span,pixels).y
	var top:=g.size.y-85.-height
	var origin:=Vector2(mid-span*.5,top+59. if pixels>25 else top+57.)
	# Natural falloff from the lower edge leaves the centre unobstructed.
	wash(g,Rect2(0,top-52.,g.size.x,g.size.y-top+52.),Color("040a0be6"),false,true)
	if cinema:
		wash(g,Rect2(0,0,g.size.x,119),Color("051014ad"),false)
		g.draw_rect(Rect2(0,0,g.size.x,12),Color("090e0df2"))
		g.draw_rect(Rect2(0,g.size.y-12,g.size.x,12),Color("090e0df2"))
	var w:float=g.SERIF.get_string_size(nameplate,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x*.5
	wash(g,Rect2(mid+w+12.,top+18.,52.,1.3),Color(g.GOLD,.8),true)
	wash(g,Rect2(mid-w-64.,top+18.,52.,1.3),Color(g.GOLD,.8),true,true)
	g.text_ink(nameplate,Vector2(mid,top+25.),18,g.GOLD,width-10.,true,true)
	g.draw_multiline_string_outline(face,origin,words,HORIZONTAL_ALIGNMENT_CENTER,span,pixels,5,4,Color("070b0bca"))
	g.draw_multiline_string(face,origin,words,HORIZONTAL_ALIGNMENT_CENTER,span,pixels,5,g.CREAM)
