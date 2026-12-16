extends Control
const GAME=preload("res://mithila/space/promise/craft.gd")
const ROMAN=preload("res://art/Cinzel.ttf")
const CREAM:=Color("fff0d3")
const GOLD:=Color("eabd6d")
const TEAL:=Color("63ddc1")
const FAINT:=Color("adbdaf")
const LINE:=Color("51746c")
const BACK:=Color("102725")
const DARK:=Color("0b1c1d")
const ROSE:=Color("f48e7f")
const COLORS:=[Color("edbc5a"),Color("8fcf81"),Color("ee878e"),Color("66cce5")]
const NOTES:=["Sa","Re","Ga","Pa"]
const SIGNS:=["Sun","Leaf","Lotus","River"]
var model
var journey
var undo_button: Button
var hint_button: Button
var mark_button: Button
var back_button: Button
var reset_button: Button
var origin:=Vector2.ZERO
var anchors: Array[Vector2]=[]
var cursor_from_key:=false
var use_cross:=false
var spacing:=72.
var quiet:=0.
var code: String
var show_guide:=false
var last_click:=-10.
var chip:=Vector2.ZERO
var elapsed:=0.

func make(player,task: String) -> void:
	journey=player
	code=task
	model=GAME.new()
	model.start(task)
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hud=journey.director.hud
	undo_button=control(hud,"Listen again" if model.kind=="echo" else "Undo",undo)
	hint_button=control(hud,"Hint",hint)
	reset_button=control(hud,"Restart",restart)
	back_button=control(hud,"Step away",cancel)
	mark_button=control(hud,"Mark empty",mark)
	mark_button.visible=model.kind=="weave"
	resized.connect(arrange)
	arrange()

func control(hud,caption: String,callback: Callable) -> Button:
	var button: Button=hud.button(caption,callback)
	button.add_theme_font_size_override("font_size",19)
	button.focus_mode=Control.FOCUS_NONE
	add_child(button)
	return button

func arrange() -> void:
	if not model: return
	origin=(size-Vector2(1070,606))*.5
	var offset:=origin+Vector2(41,418)
	for index in 4:
		var btn: Button=[undo_button,hint_button,reset_button,back_button][index]
		btn.position=offset+Vector2((index%2)*202,(index/2)*67)
		btn.size=Vector2(185,56)
	mark_button.position=offset+Vector2(0,-62)
	mark_button.size=Vector2(185,52)
	anchors.clear()
	var centre:=origin+Vector2(760.,304.)
	if model.kind=="weave": centre+=Vector2(31,27)
	spacing=minf(123.,(458. if model.kind=="weave" else 501.)/float(model.n))
	for i in model.count():
		if model.kind=="rope":
			anchors.append(centre+Vector2.UP.rotated(i*TAU/model.n)*208.)
		elif model.kind in ["echo","flags"]:
			anchors.append(centre+Vector2(((i%2)-.5)*224.,((i/2)-.5)*202.))
		else:
			var point: Vector2=Vector2(model.position(i))-Vector2.ONE*((model.n-1)*.5)
			anchors.append(centre+point*spacing)
	queue_redraw()

func tick(dt: float) -> void:
	model.tick(dt)
	elapsed+=dt
	if model.sound>=0:
		journey.tone(model.sound)
		model.sound=-1
	if model.solved:
		quiet+=dt
		if quiet>.86:
			journey.finished_puzzle()
			return
	if model.kind=="echo" or model.timer<.48 or model.solved: queue_redraw()

func press(index: int,crossed:=false) -> void:
	if model.solved or model.showing: return
	model.press(index,crossed or use_cross)
	if model.kind not in ["echo","flags"]:
		journey.tone(2 if model.solved else (index%4),-19.)
	if model.solved:
		journey.director.audio.effect("promise-arrival",-12.)
	queue_redraw()

func undo() -> void:
	model.undo()
	queue_redraw()

func restart() -> void:
	if model.solved: return
	model=GAME.new()
	model.start(code)
	arrange()

func cancel() -> void:
	if not model.solved: journey.leave_puzzle()

func hint() -> void:
	model.hint()
	queue_redraw()

func mark() -> void:
	use_cross=not use_cross
	mark_button.text="Fill petals" if use_cross else "Mark empty"

func select(x: int,y: int) -> void:
	var n: int=model.n
	cursor_from_key=true
	if model.kind=="rope": model.cursor=posmod(model.cursor+x+y,n)
	else:
		if model.kind in ["flags","echo"]: n=2
		model.cursor=posmod(model.cursor%n+x,n)+n*posmod(model.cursor/n+y,n)
	queue_redraw()

func input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_W,KEY_UP: select(0,-1)
			KEY_A,KEY_LEFT: select(-1,0)
			KEY_D,KEY_RIGHT: select(1,0)
			KEY_S,KEY_DOWN: select(0,1)
			KEY_E,KEY_SPACE,KEY_ENTER: press(model.cursor)
			KEY_1,KEY_2,KEY_3,KEY_4:
				if model.kind in ["flags","echo"]: press(event.keycode-KEY_1)
			KEY_X:
				if model.kind=="weave": press(model.cursor,true)
			KEY_H: hint()
			KEY_Z: undo()
			KEY_R: restart()
			KEY_BACKSPACE: cancel()
			_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: select(0,-1)
			JOY_BUTTON_DPAD_DOWN: select(0,1)
			JOY_BUTTON_DPAD_LEFT: select(-1,0)
			JOY_BUTTON_DPAD_RIGHT: select(1,0)
			JOY_BUTTON_A: press(model.cursor)
			JOY_BUTTON_B: cancel()
			JOY_BUTTON_X: undo()
			JOY_BUTTON_Y: hint()
			_: return
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return
		var radius:=95. if model.kind in ["echo","flags"] else (43. if model.kind=="rope" else spacing*.5)
		for i in anchors.size():
			var delta: Vector2=event.position-anchors[i]
			if maxf(absf(delta.x),absf(delta.y))<=radius:
				cursor_from_key=false
				press(i,event.button_index==MOUSE_BUTTON_RIGHT)
				accept_event()
				return

func word(text: String,at: Vector2,px:=21,color:=CREAM,display:=false,center:=false,width:=385.) -> void:
	var font: Font=ROMAN if display else ThemeDB.fallback_font
	draw_string(font,at-Vector2(width*.5 if center else 0.,0.),text,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,px,color)

func disk(at: Vector2,r: float,color: Color,stroke: float=2.) -> void:
	draw_arc(at,r,0.,TAU,56,color,stroke,true)

func lozenge(at: Vector2,r: float,color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2.UP*r,at+Vector2.RIGHT*r,at+Vector2.DOWN*r,at+Vector2.LEFT*r]),color)

func petal(at: Vector2,rad: float,ink: Color,number:=8) -> void:
	for j in number:
		var axis:=Vector2.UP.rotated(j*TAU/number)
		var side:=axis.orthogonal()
		var a:=at+axis*.18*rad
		var b:=at+axis*.56*rad
		draw_colored_polygon(PackedVector2Array([a,b+side*rad*.18,at+axis*rad,b-side*rad*.18]),ink)
	draw_circle(at,rad*.16,GOLD,true,-1.,true)

func _draw() -> void:
	if not model or anchors.is_empty(): return
	var left:=origin+Vector2(42,0)
	draw_rect(Rect2(Vector2.ZERO,size),Color("061013a8"))
	draw_rect(Rect2(origin+Vector2(5,8),Vector2(1070,606)),Color("030c0f61"))
	draw_rect(Rect2(origin,Vector2(1070,606)),Color("102926fa"))
	draw_rect(Rect2(origin,Vector2(1070,606)),Color("b89a65"),false,1.6)
	draw_rect(Rect2(origin+Vector2(7,7),Vector2(1056,592)),Color("5b5d46"),false,1.)
	draw_line(origin+Vector2(458,48),origin+Vector2(458,558),LINE,1.2)
	for p in [Vector2(8,8),Vector2(1062,8),Vector2(8,598),Vector2(1062,598)]: lozenge(origin+p,5.6,GOLD)
	word("M I T H I L A    /    "+journey.page_name().to_upper(),left+Vector2(0,62),14,GOLD)
	word(model.title(),left+Vector2(0,125),31,CREAM,true)
	draw_line(left+Vector2(0,152),left+Vector2(375,152),LINE)
	lozenge(left+Vector2(185,152),4.5,GOLD)
	draw_multiline_string(ThemeDB.fallback_font,left+Vector2(0,195),model.instructions(),HORIZONTAL_ALIGNMENT_LEFT,369,21,5,FAINT)
	word(model.message,left+Vector2(0,333),19,TEAL if model.solved else GOLD)
	if model.kind in ["flags","echo"]:
		var n: int=model.notes[mini(model.round_index,model.notes.size()-1)].size()
		for i in n:
			var p:=left+Vector2(i*43.+14,372)
			disk(p,11.,LINE)
			if i<model.observed.size(): draw_circle(p,8.,COLORS[model.observed[i]])
	if not journey.touch:
		word("Arrows to move   ·   E to choose   ·   H for a hint",left+Vector2(0,574),16,FAINT)
	if model.kind=="rope": cords()
	if model.kind=="weave": clues()
	for i in anchors.size():
		var p:=anchors[i]
		var bright: bool=model.highlighted==i or (cursor_from_key and model.cursor==i)
		match model.kind:
			"echo","flags": pad(i,p,bright)
			"rope":
				var chosen: bool=model.first==i
				draw_circle(p,29,DARK)
				disk(p,28,GOLD if chosen or bright else LINE,3.)
				if bright: disk(p,35.,TEAL)
				lozenge(p,17.,GOLD if chosen else TEAL)
				lozenge(p,8.,DARK)
			_: tile(i,p,bright)
	if model.solved:
		var panel:=Rect2(origin+Vector2(494,264),Vector2(538,80))
		draw_rect(panel,Color("143c33f3"))
		draw_rect(panel,GOLD,false,1.3)
		word("Complete",panel.get_center()+Vector2(0,10),29,CREAM,true,true)

func cords() -> void:
	var p:=origin+Vector2(760.,304.)
	for r in [75.,102.,157.,211.,248.]: disk(p,r,Color("2b4137"),1.)
	petal(p,68.,Color("294338"),14)
	for i in model.n:
		var a:=anchors[model.cells.find(i)]
		var b:=anchors[model.cells.find((i+1)%model.n)]
		draw_line(a,b,DARK,12.,true)
		draw_line(a,b,GOLD,6.,true)
		draw_line(a,b,Color("f6dba0"),1.8,true)

func clues() -> void:
	for index in model.n:
		for vertical in [true,false]:
			var cell:=anchors[index if vertical else index*model.n]
			var runs: Array=model.runs(index,vertical,model.answer)
			var done: bool=runs==model.runs(index,vertical,model.cells)
			for j in runs.size():
				var d: float=(runs.size()-1-j)*21+spacing*.5+15.
				var p:=cell+Vector2(0,-d) if vertical else cell+Vector2(-d,0)
				word(str(runs[j]),p+Vector2(0,6),19,TEAL if done else GOLD,false,true,26.)

func tile(i: int,at: Vector2,bright: bool) -> void:
	var radius:=spacing*.46
	var box:=Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2.)
	var lit: bool=model.cells[i]==1
	var color:=Color("28433d")
	if model.kind=="lamps" and lit: color=Color("744d2f")
	if model.kind=="weave" and lit: color=Color("884142")
	if model.timer<.28 and i in model.changed: color=color.lightened(.21*(1.-model.timer/.28))
	draw_rect(box,color)
	draw_rect(box,TEAL if bright else LINE,false,3. if bright else 1.)
	if model.kind=="lamps":
		var glow:=GOLD if lit else LINE
		disk(at,radius*.76,glow)
		lozenge(at,radius*.49,glow)
		if lit:
			lozenge(at,radius*.28,CREAM)
			disk(at,radius*.57,Color("fcd074"),1.)
		else: lozenge(at,radius*.32,DARK)
	elif model.kind=="weave":
		if lit: petal(at,radius*.85,Color("ffe0ae") if i in model.flowers else Color("ffa198"))
		elif model.cells[i]<0:
			draw_line(at-Vector2(7,7),at+Vector2(7,7),FAINT,2.1,true)
			draw_line(at-Vector2(-7,7),at+Vector2(-7,7),FAINT,2.1,true)
		else: draw_circle(at,2,LINE)
	else:
		var ink:=TEAL if model.water.has(i) else Color("948566")
		for k in 4:
			if not model.cells[i]&(1<<k): continue
			var end: Vector2=at+Vector2(model.DIRECTIONS[k])*spacing*.50
			draw_line(at,end,DARK,spacing*.22,true)
			draw_line(at,end,ink,spacing*.12,true)
		draw_circle(at,spacing*.083,ink,true,-1.,true)
		draw_circle(at,spacing*.031,CREAM)
		if i==0 or i==model.outlet():
			var side:=1 if i!=0 else -1
			var arrow:=at+Vector2(side*(spacing*.5+14),0)
			draw_colored_polygon(PackedVector2Array([arrow+Vector2(9,0),arrow+Vector2(-7,-9),arrow+Vector2(-7,9)]),GOLD)

func pad(i: int,p: Vector2,bright: bool) -> void:
	var active: bool=model.flash==i
	var dye: Color=COLORS[i]
	var r: float=85.+(4.*model.flash_time/.39 if active else 0.)
	draw_circle(p,r,DARK,true,-1.,true)
	draw_circle(p,r-6,dye if active else DARK.lerp(dye,.19))
	disk(p,r,GOLD if bright else dye,4. if active or bright else 1.7)
	disk(p,r-9,dye,1.3)
	if bright: disk(p,r+6,TEAL,2.)
	var ink:=DARK if active else dye
	petal(p+Vector2(0,-21.),33.,ink,[12,4,6,7][i])
	word(SIGNS[i] if model.kind=="flags" else NOTES[i],p+Vector2(0,44),24,ink,true,true,160.)
	if not journey.touch: word(str(i+1),p+Vector2(0,68),15,ink,false,true,58.)
