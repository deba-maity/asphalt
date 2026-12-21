extends "res://mithila/space/promise/guide.gd"

const COPPER:=Color("f39667")
const SHADE:=Color("081712c7")
var confirm_until:=-1.
var lanes:Array[Button]=[]

func build(journey) -> void:
	walk=journey
	hud=walk.director.hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=1
	button_pause=btn("Pause",walk.director.pause_game)
	button_skip=btn("Skip to road",ask_to_skip)
	button_act=btn("Shoot",walk.action,true)
	button_roll=btn("Dodge",walk.roll)
	button_look=btn("Face threat",walk.face_threat)
	for side in [-1,0,1]:
		lanes.append(btn(["Left","Centre","Right"][side+1],blind_shot.bind(side)))
	refresh()
	resized.connect(refresh)

func ask_to_skip() -> void:
	if confirm_until>walk.clock:
		walk.finish()
		return
	confirm_until=walk.clock+3.2
	refresh()

func blind_shot(side:int) -> void:
	walk.choose_lane(side)
	walk.action()

func prompt() -> String:
	match walk.phase:
		"string":return "Ring the string"
		"guard":return "Stand ready"
		"flight":return "Intercept"
		"exposed":
			if walk.leg==3:return "Follow the sound"
			if not walk.battle.perfect and walk.battle.hit_distance()>16.2:
				return "Loose" if walk.drawing else "Draw"
			return "Hit the arm"
		"charge":return "Loose"
		"down":return "Try again"
		"grant":return "Receive"
		"invoke":return "Invoke"
		"outbound":return "Recall"
		"return":return "To Mithila"
	return "Shoot"

func refresh() -> void:
	if not walk or not is_instance_valid(button_act):return
	var ready:bool=walk.ready_to_play
	var h:=68. if walk.touch else 48.
	var live:bool=ready and walk.phase not in ["fall","counter","down","answer_end"]
	var blind:bool=walk.phase=="exposed" and walk.leg==3
	var show_action:bool=ready and walk.phase in ["string","flight","guard","charge","exposed","down","return","grant","invoke","outbound"] and not blind
	var e:="" if walk.touch else "   [E]"
	if not Input.get_connected_joypads().is_empty():e="   [A]"
	set_btn(button_pause,size.x-122,22.,98.,h,true)
	set_btn(button_skip,size.x-286,22.,153.,h,true,"Confirm skip" if confirm_until>walk.clock else "Skip to road")
	set_btn(button_act,size.x-240,size.y-108.,216.,72.,show_action,prompt()+e)
	set_btn(button_roll,size.x-185,size.y-192.,161.,h,live and walk.leg<5,"Dodge" if walk.touch else "Dodge   [R]")
	set_btn(button_look,size.x-194,size.y-108.,170.,h,live and not show_action,"Face ahead" if walk.touch else "Face ahead  [V]")
	for i in 3:
		var words:String=["Left","Centre","Right"][i]
		if not walk.touch:words=str(i+1)+"    "+words
		set_btn(lanes[i],size.x*.5-232+i*158,size.y-95.,147.,64.,blind,words)
	queue_redraw()

func instruction() -> String:
	var pad:=not Input.get_connected_joypads().is_empty()
	var touch:bool=walk.touch
	match walk.phase:
		"approach":
			if touch:return "Drag lower left to walk around the fig. Drag right to look."
			if pad:return "Left stick to walk around the fig. Right stick to look."
			return "WASD around the fig    ·    Shift to sprint    ·    Right-drag to look"
		"string":
			if touch:return "Tap the clearing or hold and release to sound the bow."
			if pad:return "Hold A to draw. Release to sound the bow."
			return "Hold and release Space or the mouse to sound your bow."
		"answer","answer_end":return "Watch where the first stone lands."
		"guard":
			if walk.leg==4:return "Wait for her crest to dip. A steady shot ends the charge."
			if walk.leg==3:return "Match her footstep to the moving dust."
			if walk.leg==2:return "The first is yours. Intercept the next for Lakshmana."
			return "Shoot a flying stone, dodge, or shelter behind the split tree."
		"escort":return "Advance with Lakshmana. Pass either side of the split tree."
		"shift","rearm":
			if walk.leg==3:return "A second stone follows. Turn with the sound."
			return "Lakshmana is exposed! Shoot her next stone." if walk.battle.protect else "She’s crossing the riverbank."
		"windup":
			if walk.battle.protect:return "Protect Lakshmana. Break her stone in flight."
			return "She tracks your feet until she lets go."
		"flight":
			if walk.battle.protect:return "Intercept for Lakshmana!"
			if pad:return "A to intercept    ·    B to dodge"
			return "Tap the stone or dodge now!" if touch else "E to intercept    ·    R to dodge    ·    Click the stone to aim"
		"exposed":
			if walk.leg==3:
				if pad:return "Choose left, down or right on the D-pad. Release A."
				if touch:return "Strike where the ground moved."
				return "Choose 1, 2 or 3 and fire with E, or click the echo."
			if walk.field.blocked_by_tree(walk.hero.position,walk.focus_at()):return "Step clear of the trunk. Strike her throwing arm."
			if not walk.battle.perfect and walk.battle.hit_distance()>16.2:
				if touch:return "Hold the bronze ring until the bow bends. Release."
				return "Hold A to draw fully, then release." if pad else "Hold Space, then release to pierce her guard."
			return "Now! Hit the bronze ring on her arm."
		"counter":return "Lakshmana closes the gap. Tataka vanishes."
		"listen":return "Stand ready. Listen for her next step."
		"rush_cue":return "Wait for her crest to dip."
		"charge":return "Loose now!" if walk.battle.charge_open() else "Hold your shot."
		"recover":return "Watch for the next throw." if walk.leg!=4 else "Brace for her return."
		"lesson":return "Return to Vishvamitra by the river."
		"grant":return "At dawn, Vishvamitra offers you his teaching."
		"invoke":return "Send one arrow across the river."
		"outbound":return "Recall it now!" if walk.recall.progress()>.12 else "Let the arrow leave the string."
		"inbound":return "Your arrow returns."
		"return":return "Continue to the road with Lakshmana and Vishvamitra."
	return ""

func caption_line(words:String,y:float,width:float,font_size:int,ink:Color) -> void:
	var needed:=ThemeDB.fallback_font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var px:=mini(font_size,floori(font_size*width/maxf(needed,1.)))
	text_ink(words,Vector2(size.x*.5,y),maxi(14,px),ink,width,true)

func panel() -> void:
	var fight:bool=walk.leg in [1,2,3,4]
	var width:=minf(328.,size.x-342.)
	strip(Rect2(23.,22.,width,76.))
	text_ink("TATAKA’S FOREST",Vector2(40.,48.),15,GOLD,width-24.)
	text_ink(walk.CHAPTER[walk.leg],Vector2(40.,82.),22,CREAM,width-24.)
	if fight:
		for i in 3:diamond(Vector2(width-58.+i*25.,43.),8.,MINT if i<walk.battle.hp else MUTED,i<walk.battle.hp)
	if walk.leg==3:
		var p:=Vector2(26.,109.)
		for i in 2:
			draw_line(p+Vector2(37*i,0),p+Vector2(37*i+32,0),MINT if i<walk.battle.successful else INK,4.)
	var text:=instruction()
	if walk.toast_clock>.0 and not walk.battle.danger():text=walk.message
	if walk.text_time>.0:
		var width2:=minf(833.,size.x-340.)
		var where:=size.y-166.
		draw_rect(Rect2((size.x-width2)*.5,where-47.,width2,71.),SHADE)
		caption_line(walk.speaker.to_upper(),where-23.,width2-20.,15,GOLD)
		caption_line(walk.caption,where+8.,width2-20.,21,CREAM)
	var y:=size.y-(127. if walk.phase=="exposed" and walk.leg==3 else 56.)
	var width3:=minf(797.,size.x-502.)
	if not text.is_empty():
		draw_rect(Rect2((size.x-width3)*.5,y-31.,width3,48.),SHADE)
		caption_line(text,y,width3-18.,20,CREAM)

func reticle(point:Vector3,radius:float,ink:Color,fraction:float=1.) -> void:
	if not walk.facing(point):
		var direction:Vector3=walk.view.camera.to_local(point)
		var sign_x:float=-1. if direction.x<.0 else 1.
		var pos:=Vector2(57. if sign_x<0 else size.x-57.,size.y*.41)
		draw_polyline(PackedVector2Array([pos+Vector2(0,-12),pos+Vector2(14*sign_x,0),pos+Vector2(0,12)]),GOLD,5.,true)
		return
	var p:Vector2=walk.project(point)
	draw_arc(p,radius,-PI*.5,PI*1.5,48,INK,5.,true)
	if fraction>0.:draw_arc(p,radius,-PI*.5,-PI*.5+TAU*fraction,48,ink,2.7,true)
	for i in 4:
		var axis:=Vector2.RIGHT.rotated(PI*.5*i)
		draw_line(p+axis*(radius-4.),p+axis*(radius+5.),INK,4.,true)
		draw_line(p+axis*(radius-4.),p+axis*(radius+5.),CREAM,1.7,true)

func cues() -> void:
	var b=walk.battle
	if walk.leg==3 and walk.phase in ["windup","flight","exposed"]:
		var where:Vector3=b.echo(b.lane)-Vector3.UP*1.94
		if walk.facing(where):
			for i in 3:
				var phase:=fposmod(walk.clock*1.37+i*.33,1.)
				var pts:=PackedVector2Array()
				for n in 41:
					var a:=TAU*n/40.
					pts.append(projected(where+Vector3(sin(a),0.,cos(a))*(.19+1.52*phase)))
				draw_polyline(pts,Color(GOLD,1.-phase),2.,true)
		if walk.phase=="exposed":
			for side in [-1,0,1]:
				var point:Vector3=b.echo(side)
				reticle(point,26. if b.selected==side else 20.,CREAM if side==b.selected else GOLD)
				if walk.facing(point):
					text_ink(str(side+2),projected(point)+Vector2(.0,7.),19,CREAM,42.,true)
			return
	elif walk.phase=="lesson":
		var point:Vector3=walk.sage.position+Vector3.UP*2.21
		if walk.facing(point):diamond(projected(point),12.,GOLD)
		else:reticle(point,21.,GOLD)
	elif walk.phase=="escort":
		var point:Vector3=walk.brother.position+Vector3.UP*2.03
		if walk.facing(point):diamond(projected(point),11.,GOLD)
	elif walk.phase=="approach":
		for side in [-1,1]:
			var point:=Vector3(2.05*side,.52,69.8)
			if walk.facing(point):diamond(projected(point),10.,GOLD)
	if walk.phase=="windup":
		var t:float=clampf(b.age/b.windup(),.0,1.)
		reticle(walk.focus_at(),39.-t*15.,COPPER,t)
	elif walk.phase=="flight" and walk.leg!=0:
		reticle(walk.flight.previous,30.,MINT)
	elif walk.phase=="exposed":
		reticle(walk.focus_at(),24.,MINT,clampf(1.-b.age/b.window(),.0,1.))
	elif walk.phase=="outbound":
		reticle(walk.flight.arrow.position,23.,MINT,1.-walk.recall.progress())
	elif walk.phase=="invoke":reticle(walk.recall.BANK,24.,GOLD)
	elif walk.phase=="charge":
		reticle(walk.focus_at(),23. if b.charge_open() else 41.,MINT if b.charge_open() else COPPER)
	if walk.drawing:
		var q:Vector2=walk.aim if walk.aim.is_finite() else walk.project(walk.focus_at())
		var amount:=smoothstep(.0,.42,walk.clock-walk.draw_start)
		draw_arc(q,21.-amount*8.,.0,TAU,36,CREAM,2.,true)
		draw_circle(q,2.6,GOLD)

func _draw() -> void:
	if not walk or not walk.ready_to_play:
		super._draw()
		return
	if walk.hurt():
		draw_rect(Rect2(Vector2.ZERO,size),Color(.54,.123,.04,.23*(1.-smoothstep(.0,.52,walk.clock-walk.hurt_at))))
	if walk.phase=="down":
		draw_rect(Rect2(Vector2.ZERO,size),Color("061315b7"))
		caption_line("Regroup with Lakshmana",size.y*.49,size.x-80.,34,CREAM)
		caption_line("Retrying this exchange",size.y*.56,size.x-80.,21,GOLD)
		return
	cues()
	panel()
	if walk.touch and walk.is_walking():
		var v=walk.view
		var p:Vector2=v.touch_origin if v.move_finger>=0 else Vector2(132.,size.y-132.)
		draw_circle(p,69.,Color(INK,.39))
		draw_arc(p,69.,.0,TAU,48,Color(GOLD,.66),2.,true)
		draw_circle(p+v.touch_axes*50.,22.,Color(CREAM,.64))
