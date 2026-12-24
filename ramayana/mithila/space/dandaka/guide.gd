extends "res://mithila/space/kosala/signs.gd"

func refresh_layout() -> void:
	super.refresh_layout()
	if not walk or not walk.ready_to_play or not is_instance_valid(button_act):return
	if walk.phase=="roam" and walk.distance<=walk.REACH and not walk.show_map and walk.target.has("verb"):
		var verb:String=walk.target.verb
		set_btn(button_act,size.x-260,size.y-116,226,88 if walk.touch else 78,true,verb if walk.touch else verb+"   [E]")
	if walk.phase=="activity":
		var a=walk.tasks
		if a.mode=="rearm" and a.duel.phase=="grasp":
			button_act.hide()
			button_roll.hide()
			return
		var label:String=a.prompt()
		var evade:bool=a.duel!=null and a.mode not in ["grip","intercept","barrage"] or not a.service and a.mode not in a.PASSAGE+a.CLOSE+["barrage","vines"]
		set_btn(button_act,size.x-253,size.y-117,221,88 if walk.touch else 81,a.end_in<.0 and a.retrying<=.0,label if walk.touch else label+"   [E]")
		set_btn(button_roll,size.x-193,size.y-216,161,88 if walk.touch else 72,evade and a.end_in<.0 and a.retrying<=.0,"Roll" if walk.touch else "Roll   [R]")

func _draw() -> void:
	if not walk:return
	if map_sheet and regional:
		journey_map()
		return
	if not walk.ready_to_play or walk.phase!="activity":
		super._draw()
		return
	var a=walk.tasks
	var subtitle:String=a.advice()
	var title:String=a.heading()
	if a.mode=="triple":title+="     ·     %d / 3"%[a.count if a.count<3 else a.count-3]
	elif a.total()>1:title+="     ·     %d / %d"%[a.count,a.total()]
	# Leave the centre of the shot open for tall or advancing opponents.
	var font:=ThemeDB.fallback_font
	var big:bool=walk.director.profile.large_text
	var high:bool=walk.director.profile.contrast
	var space:=minf(566.,size.x*.459-27.) if big else minf(461.,size.x*.385-33.)
	var title_size:=25 if big else 21
	while title_size>16 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>space:
		title_size-=1
	var header:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x
	var body_px:=21 if big else 17
	var body:=font.get_string_size(subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,body_px).x
	var panel:=minf(space,maxf(header,body)+3.)
	var lower:=66. if subtitle.is_empty() else (98. if big else 91.) if body<=space else (129. if big else 113.)
	strip(Rect2(23,18,panel+32.,lower-18.))
	text_ink(title,Vector2(39,48),title_size,Color.WHITE if high else CREAM,panel)
	draw_multiline_string(font,Vector2(39,79 if big else 75),subtitle,HORIZONTAL_ALIGNMENT_LEFT,panel,body_px,2,Color("ffe971") if high else GOLD)
	if not a.service and a.mode not in ["build","vines"]:
		for j in 3:diamond(Vector2(41+j*27,lower+23.),9.,GOLD if j<a.hearts else INK,j<a.hearts)
	if walk.replay_goal:walk.replay_goal.draw(self)
	if a.retrying>.0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.25,.024,.011,.26))
	if a.end_in>=.0 or a.sweep.elapsed>=.0:return
	a.drawing.overlay(self,a)
	a.ward.overlay(self,a)
	if a.service:
		a.service.overlay(self,a)
		return
	if a.salvos:
		a.salvos.overlay(self,a)
		return
	if a.duel:
		a.duel.overlay(self,a)
		return
	if a.sweep.active:a.sweep.draw(self,walk,a.enemy.army)
	if a.mode in a.PASSAGE:
		if walk.props.flood.state in ["back","lift"]:
			walk.props.flood.draw(self)
			return
		var foot:Vector3=walk.hero.position
		var ahead:float=walk.props.crossing_offset(a.mode=="fordrope",foot.z-2.727)
		var dot:=projected(Vector3(a.base.x+ahead,.17,foot.z-2.727))
		diamond(dot,17.,MINT if absf(foot.x-a.base.x-a.rail)<.66 else GOLD)
		var start:=Vector2(size.x*.5-172.,size.y-85.)
		draw_line(start,start+Vector2.RIGHT*344.,INK,9.)
		draw_line(start,start+Vector2.RIGHT*344.*clampf((a.base.z-foot.z)/18.73,.0,1.),GOLD,5.)
		text_ink("Dry ground",start+Vector2(172.,37.),19,CREAM,286.,true)
		if walk.touch:piloting()
		return
	if a.mode=="build":
		a.cottage.hud(self)
		if walk.touch:piloting()
		return
	var pos:Vector2=a.cursor()*size
	pos=pos.clamp(Vector2(53.,162.),size-Vector2(60.,109.))
	var opening:bool=a.window() and a.aligned() and a.ready()
	var colour:=MINT if opening else GOLD
	if high:colour=Color("38ffe7") if opening else Color("ffd765")
	var arc:=35. if a.mode not in a.DEFLECT+a.CLOSE else 41.+69.*maxf(.0,a.ring_start()-a.cycle)
	draw_arc(pos,arc,.0,TAU,48,Color.BLACK if high else INK,8.7 if high else 6.4,true)
	draw_arc(pos,arc,.0,TAU,48,colour,4.3 if high else 2.7,true)
	diamond(pos,9.,colour,opening)
	if a.charged_shot() and a.astra.active():
		draw_arc(pos,27.,-PI*.5,-PI*.5+TAU*a.astra.amount(),56,MINT,4.3,true)
	if a.period()>.0:
		draw_arc(pos,arc+6.,-PI*.5,-PI*.5+TAU*a.cycle,60,Color("f79265"),4.1,true)
		if a.cycle>.42 and a.mode not in ["grip","intercept","club"]:
			var zone:Vector3=Vector3(a.aim_x,.12,a.base.z)
			var warning:=projected(zone)
			var span:=absf(projected(zone+Vector3.RIGHT*1.31).x-warning.x)
			if high:draw_line(warning-Vector2.RIGHT*span,warning+Vector2.RIGHT*span,Color.BLACK,11.,true)
			draw_line(warning-Vector2.RIGHT*span,warning+Vector2.RIGHT*span,Color("ffca46") if high else Color("ff9169"),6.4 if high else 5.,true)
	if a.debris():a.debris().overlay(self,a)
	if a.mode in a.TACTICS.FLOW:
		if a.mode=="captains" and not a.enemy.army.committed:
			var other:Vector2=a.TACTICS.mark(a.mode,a.order(1))
			var free:Vector2=projected(a.base+Vector3(other.x,.113,other.y))
			diamond(free.clamp(Vector2(69.,171.),size-Vector2(92.,76.)),17.,MINT,false)
		var next:Vector2=a.footing()
		var point:Vector3=walk.place(next)+Vector3.UP*.075
		var feet:Vector2=projected(point)
		var limit:=Rect2(69.,171.,size.x-161.,size.y-247.)
		feet=feet.clamp(limit.position,limit.end)
		if not a.aligned():
			diamond(feet,19.,GOLD,false)
			var seek:Vector2=next-walk.at()
			arrow(seek,38.,Vector2(85.,207.),GOLD)
			var movement:String="Move" if walk.touch else "%s   ·   Move"%walk.move_keys()
			text_ink(movement,Vector2(146.,213.),18,CREAM,210.)
	if walk.touch and a.mode!="grip":piloting()

func journey_map() -> void:
	var b=walk.volume
	var current:int=b.AREAS.find(walk.area)
	draw_rect(Rect2(Vector2.ZERO,size),Color("102622"))
	text_ink(walk.map_heading(),Vector2(48,85),18,GOLD,594.)
	text_ink(walk.map_labels()[0],Vector2(48,167),37,CREAM,400.,false,true)
	text_ink(walk.page_name(),Vector2(49,213),23,MINT,408.)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(49,285),walk.target.action,HORIZONTAL_ALIGNMENT_LEFT,332.,22,3,CREAM)
	text_ink("The journey   ·   %d / %d"%[current+1,b.AREAS.size()],Vector2(49,391),20,GOLD,340.)
	var start:=Vector2(512.,93.)
	var prev:=start
	for i in b.AREAS.size():
		var p:=start+Vector2(sin(i*1.15)*54.,47.*i)
		var col:=GOLD if i<=current else Color("79938b")
		draw_line(prev,p,col,2.1,true)
		diamond(p,13. if i==current else 7.,col,i<=current)
		if i==current:draw_arc(p,21.,0.,TAU,41,MINT,1.7,true)
		text_ink("%02d   %s"%[i+1,b.NAMES[i]],Vector2(632,p.y+8.),23,CREAM if i==current else col,503.)
		prev=p
