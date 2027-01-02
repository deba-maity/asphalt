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

# Break a long English caption at a phrase boundary. The two cards follow
# the take actually playing, so a longer Hindi reading retains its last line.
static func subtitle(who:String,words:String,progress:float=-1.) -> String:
	if words.is_empty():return ""
	var text:=words
	if progress>=.0 and words.length()>82:
		var midpoint:=words.length()*.5
		var split:=0
		var score:=INF
		for i in range(16,words.length()-16):
			if words[i]!=" ":continue
			var rank:=absf(i-midpoint)
			if words[i-1] in [".","?","!"]:rank-=38.
			elif words[i-1]==",":rank-=11.
			elif words.left(i).get_slice(" ",words.left(i).get_slice_count(" ")-1).to_lower() in ["the","a","an","of","to","and","or","my","your","his","her"]:rank+=32.
			# Avoid fitting a whole remaining paragraph on the second card.
			if maxi(i,words.length()-i)>maxi(80,ceili(midpoint+18.)):rank+=42.
			if rank<score:
				score=rank
				split=i
		if split>0:
			if progress<float(split)/words.length():text=words.left(split)
			else:text=words.substr(split+1)
	if who.is_empty() or who=="Narrator" or text.begins_with("["):return text
	return who+"  ·  "+text

static func caption_text(g:Control,nameplate:String,words:String) -> String:
	if words.is_empty():return ""
	var clock=g.walk.director.audio
	var ratio:=-1.
	var key:=nameplate+"\n"+words
	var voiced:bool=clock.event_lines.has(key) or clock.field_lines.has(words)
	if not clock.current_line.is_empty():
		var take:Dictionary=clock.take(clock.current_line)
		if take.get("speaker","")==nameplate and take.get("caption",words)==words:
			g.heard_caption=key
			voiced=true
			ratio=clock.dialogue_seconds(.0)/maxf(.1,float(take.get("seconds",.0)))
	elif g.heard_caption==key:
		# Keep the final phrase through the breath after an activity line.
		# The mixer clears current_line before the actors have finished.
		voiced=true
		ratio=1.
	if g.walk.phase=="scene" and g.walk.line<g.walk.lines.size():
		var row:Array=g.walk.lines[g.walk.line]
		if row[1]==words and clock.performances.has(row[2]):
			voiced=true
			if ratio<.0:ratio=g.walk.line_clock/maxf(.1,g.walk.line_time)
	if voiced and not g.walk.director.profile.captions:return ""
	return subtitle(nameplate,words,ratio)

# Keep the speaker with the first phrase. On a wide phone, automatic
# wrapping can leave a single word alone below an otherwise full line.
# Measure only when the text, available width or type size changes.
static var last_text:=""
static var last_span:=-1
static var last_size:=-1
static var last_layout:=""

static func balance(text:String,width:float,pixels:int) -> String:
	var span:=floori(width)
	if text==last_text and span==last_span and pixels==last_size:return last_layout
	last_text=text
	last_span=span
	last_size=pixels
	last_layout=text
	if text.is_empty() or "\n" in text or span<=0:return text
	var face:=ThemeDB.fallback_font
	var whole:=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	if whole<=span or whole>2.*span+pixels:return text
	var marker:=text.find("  ·  ")
	var start:=marker+5 if marker>=0 else 0
	var best:=INF
	var cut:=-1
	for i in range(start+1,text.length()-1):
		if text[i]!=" " or text[i-1]==" " or text[i+1]==" ":continue
		var left:=face.get_string_size(text.left(i),HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
		if left>span:break
		var right:=face.get_string_size(text.substr(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
		if right>span:continue
		var rank:=absf(left-right)
		if text[i-1] in [".","?","!"]:rank-=pixels*7.
		elif text[i-1] in [",",":",";"]:rank-=pixels*3.
		if rank<best:
			cut=i
			best=rank
	if cut>=0:last_layout=text.left(cut)+"\n"+text.substr(cut+1)
	return last_layout

static func line(g:Control,nameplate:String,words:String,width:float,cinema:bool) -> void:
	var shown:=caption_text(g,nameplate,words)
	if shown.is_empty():return
	var face:=ThemeDB.fallback_font
	var pixels:=31 if g.walk.director.profile.large_text else 26 if g.walk.touch else 25
	var span:=maxf(160.,width-16.)
	shown=balance(shown,span,pixels)
	var height:=face.get_multiline_string_size(shown,HORIZONTAL_ALIGNMENT_CENTER,span,pixels).y
	var top:=g.size.y-(53. if cinema else 40.)-height
	var origin:=Vector2((g.size.x-span)*.5,top+face.get_ascent(pixels))
	var alpha:=.92 if g.walk.director.profile.contrast else .54
	wash(g,Rect2(0,top-41.,g.size.x,g.size.y-top+41.),Color(.012,.02,.024,alpha),false,true)
	g.draw_multiline_string_outline(face,origin,shown,HORIZONTAL_ALIGNMENT_CENTER,span,pixels,5,5,Color("040709e3"))
	g.draw_multiline_string(face,origin,shown,HORIZONTAL_ALIGNMENT_CENTER,span,pixels,5,Color("fffaf2"))
