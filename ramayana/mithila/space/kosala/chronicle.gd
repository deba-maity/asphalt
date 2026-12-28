extends Control
# Pause the world and its speaker as usual. This panel owns a separate
# voice that disappears with the menu, including on a chapter switch.
const CREAM:=Color("fff0ce")
const GOLD:=Color("e6bf7d")
const SEA:=Color("a8c6b9")
var pages:Array=[]
var cursor:=-1
var voice:AudioStreamPlayer
var soundtrack
var playing:=-1
var back:Button
var forward:Button
var hear:Button
var latest:Button
var enlarged:=false
var contrast:=false
var earlier:Button

func add_scene(w,key:String,count:int,title:String) -> void:
	var group:Array=w.book.get(key,[])
	count=mini(count,group.size())
	if count<=0:return
	# Keep the two halves of a four-line exchange together.
	var stride:=2 if count==4 or enlarged else 3
	if enlarged and key=="fabric":stride=1
	for i in range(0,count,stride):
		pages.append({"title":title,"scene":key,"lines":group.slice(i,mini(i+stride,count))})

func open(ui,w) -> void:
	soundtrack=w.director.audio
	enlarged=w.director.profile.large_text
	contrast=w.director.profile.contrast
	for row in w.solved_here.history:
		add_scene(w,row[0],int(row[1]),row[2])
	if w.phase=="scene":
		add_scene(w,w.passage,w.line+1,w.guide.CAPTIONS.get(w.passage,w.target.title))
	elif w.exchange.speaking:
		add_scene(w,w.exchange.key,w.exchange.slot+1,"On the road   ·   "+w.page_name())
	name="Chronicle"
	ui.pin(self,ui.safe,0.,0.,0.,0.,Vector4(521,69,1207,648))
	if pages.is_empty():
		queue_free()
		return
	voice=AudioStreamPlayer.new()
	add_child(voice)
	voice.volume_db=-1.
	voice.finished.connect(continue_reading)
	back=ui.button("Earlier",move_by.bind(-1))
	hear=ui.button("Listen",read_aloud,true)
	forward=ui.button("Later",move_by.bind(1))
	earlier=ui.button("First",move_by.bind(-pages.size()))
	latest=ui.button("Latest",move_by.bind(pages.size()))
	var x:=23.
	for item:Button in [earlier,back,hear,forward,latest]:
		var span:=158. if item==hear else 118. if item!=earlier else 108.
		ui.pin(item,self,.0,.0,.0,.0,Vector4(x,472.,x+span,560.))
		x+=span+6.
	move_by(pages.size())

func speaker_y(index:int) -> float:return 131.+float(index)*(161. if enlarged else 118.)

func body_y(index:int) -> float:return speaker_y(index)+(34. if enlarged else 28.)

func body_size() -> int:return 26 if enlarged else 21

func _draw() -> void:
	if cursor<0:return
	var font:=ThemeDB.fallback_font
	var page:Dictionary=pages[cursor]
	draw_rect(Rect2(Vector2.ZERO,size),Color("152a2a"))
	draw_rect(Rect2(Vector2.ZERO,size),Color("73755a"),false,1.)
	draw_line(Vector2(27.,97.),Vector2(657.,97.),Color("596953"),1.)
	draw_string(font,Vector2(30.,37.),"THE STORY SO FAR",HORIZONTAL_ALIGNMENT_LEFT,400.,16,GOLD)
	draw_string(font,Vector2(30.,37.),"%d    /    %d"%[cursor+1,pages.size()],HORIZONTAL_ALIGNMENT_RIGHT,620.,16,SEA)
	var heading:=27 if enlarged else 24
	while heading>17 and font.get_string_size(page.title,HORIZONTAL_ALIGNMENT_LEFT,-1,heading).x>621.:heading-=1
	draw_string(font,Vector2(30.,77.),page.title,HORIZONTAL_ALIGNMENT_LEFT,621.,heading,Color.WHITE if contrast else CREAM)
	for i in page.lines.size():
		var line:Array=page.lines[i]
		var who:String=line[0]
		if who=="Prince":who="Dasharatha   ·   Prince of Ayodhya"
		if who=="Warden":who="Captain of the archers"
		var y:=speaker_y(i)
		if i==playing:draw_line(Vector2(18.,y-16.),Vector2(18.,y+11.),GOLD,3.)
		draw_string(font,Vector2(30.,y),who,HORIZONTAL_ALIGNMENT_LEFT,621.,21 if enlarged else 18,Color("ffe971") if contrast else GOLD)
		draw_multiline_string(font,Vector2(30.,body_y(i)),line[1],HORIZONTAL_ALIGNMENT_LEFT,621.,body_size(),3,Color.WHITE if contrast else CREAM)

func move_by(delta:int) -> void:
	stop_reading()
	cursor=clampi(cursor+delta,0,pages.size()-1)
	back.disabled=cursor==0
	earlier.disabled=back.disabled
	forward.disabled=cursor==pages.size()-1
	latest.disabled=forward.disabled
	for item in [back,forward,earlier,latest]:
		if item.disabled and item.has_focus():hear.grab_focus()
	queue_redraw()

func stop_reading() -> void:
	playing=-1
	hear.text="Listen"
	voice.stop()
	voice.stream=null
	queue_redraw()

func read_aloud() -> void:
	if playing>=0:stop_reading()
	else:continue_reading()

func continue_reading() -> void:
	playing+=1
	var lines:Array=pages[cursor].lines
	if playing>=lines.size():
		stop_reading()
		return
	hear.text="Stop"
	voice.stream=soundtrack.stream_for(str(lines[playing][2]))
	if not voice.stream:
		stop_reading()
		return
	voice.play()
	queue_redraw()

func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_EXIT_TREE] and playing>=0:
		stop_reading()
