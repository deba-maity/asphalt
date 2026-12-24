extends "res://mithila/space/kosala/signs.gd"

func refresh_layout() -> void:
	super.refresh_layout()
	if not walk or not walk.ready_to_play or not is_instance_valid(button_act):return
	if walk.phase=="roam" and walk.distance<=walk.REACH and not walk.show_map and walk.target.has("verb"):
		var label:String=walk.target.verb
		set_btn(button_act,size.x-260,size.y-116,226,88 if walk.touch else 78,true,label if walk.touch else label+"   [E]")
	if walk.phase=="activity":
		var a=walk.tasks
		var verb:String=a.driver.prompt() if a.driver and not a.done else ""
		var on:bool=not a.done and not verb.is_empty()
		set_btn(button_act,size.x-258.,size.y-116.,232.,88. if walk.touch else 80.,on,verb if walk.touch else verb+"   [E]")
		var extra:String=a.driver.secondary() if a.driver and not a.done and a.driver.has_method("secondary") else ""
		set_btn(button_roll,size.x-258.,size.y-218.,232.,88. if walk.touch else 72.,not extra.is_empty(),extra if walk.touch else extra+"   [R]")
		button_look.hide()

func speech(speaker:String,words:String) -> void:
	INKWORK.line(self,speaker,words,minf(824.,size.x-536.),true)

func caption_line(row:Array,width:float) -> void:
	INKWORK.line(self,str(row[0]),str(row[1]),width,walk.phase=="scene")

func _draw() -> void:
	if not walk:return
	if map_sheet and regional:
		route_map()
	elif walk.phase!="activity" or not walk.ready_to_play:
		super._draw()
	else:
		var a=walk.tasks
		if not a.driver or a.done:return
		var hint:String=a.driver.advice()
		if not hint.is_empty():header(walk.target.title,hint)
		if a.driver.has_method("draw"):a.driver.draw(self)
		if walk.touch and not a.freeze:piloting()

func route_map() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b1716ee"))
	text_ink(walk.chapter_heading(),Vector2(size.x*.5,84),26,GOLD,size.x-344,true)
	var stops:Array=walk.chapter.areas
	var split:=stops.size()>10
	var rows:=(stops.size()+1)/2 if split else stops.size()
	var x:=size.x*.5-(542. if split else 274.)
	var dy:=minf(54.,434./maxi(1,rows-1))
	var font_size:=20 if dy<31. else 23
	for i in stops.size():
		var p:=Vector2(x+575.*(i/rows),141.+dy*(i%rows))
		if i%rows!=0:draw_line(p-Vector2(0.,dy),p,Color("867752"),2.)
		var active:bool=walk.area==stops[i]
		var ink:=GOLD if active else CREAM
		draw_circle(p,10. if active else 5.,ink)
		var name:String=walk.volume.NAMES[walk.volume.AREAS.find(stops[i])]
		text_ink("%02d   %s"%[i+1,name],p+Vector2(28.,7.),font_size,ink,510.)
