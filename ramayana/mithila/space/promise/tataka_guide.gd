extends "res://mithila/space/promise/guide.gd"

const COPPER:=Color("f39667")
const SHADE:=Color("081712c7")
var confirm_until:=-1.
var lanes:Array[Button]=[]
var duck_btn:Button
var leap_btn:Button
var focus_btn:Button
var cancel_btn:Button
var aid:Button
var support_btn:Button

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
	duck_btn=btn("Crouch",walk.duck)
	leap_btn=btn("Jump",walk.leap)
	cancel_btn=btn("Lower",walk.aim_cancel)
	focus_btn=btn("Focus",walk.toggle_focus)
	aid=btn("Longer warning",change_assist)
	support_btn=btn("Call for cover",walk.call_partner)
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
	if walk.phase=="barrage":return "Intercept"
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
		"return":return "To the rite"
	return "Shoot"

func change_assist() -> void:
	if not aid.visible:return
	walk.battle.patient=not walk.battle.patient
	walk.checkpoint()
	walk.toast("More time to read her next throw" if walk.battle.patient else "Standard timing",1.65)
	refresh()

func aid_label(patient:bool) -> String:
	var caption:="Standard timing" if patient else "Longer warning"
	if walk.touch:return caption
	return caption+"   [G]"

func refresh() -> void:
	if not walk or not is_instance_valid(button_act):return
	var ready:bool=walk.ready_to_play
	var h:=87. if walk.touch else 48.
	var live:bool=ready and (walk.touch or not opening()) and walk.phase not in ["fall","counter","down","answer_end"]
	var blind:bool=walk.phase=="exposed" and walk.leg==3
	var offer:bool=ready and walk.leg in [1,2,3,4] and walk.phase in ["guard","escort","recover","down","flank"]
	set_btn(aid,25.,130.,250.,h,offer,aid_label(walk.battle.patient))
	var support_label:="Hold fire" if walk.shower.support else "Call for cover"
	if not walk.touch:support_label+="   [X]"
	set_btn(support_btn,25.,130.,245.,h,ready and walk.phase=="barrage" and walk.shower.token>0 and walk.shower.helper_flight<.0,support_label)
	var show_action:bool=ready and walk.phase in ["string","flight","guard","charge","exposed","down","return","grant","invoke","outbound"] and not blind
	if walk.phase=="barrage":show_action=ready and walk.shower.relay==walk.shower.AIR
	var e:="" if walk.touch else "   [E]"
	set_btn(button_pause,size.x-122,22.,98.,h,true)
	set_btn(button_skip,size.x-309,22.,153.,h,true,"Confirm skip" if confirm_until>walk.clock else ("Leave goal" if walk.director.mithila_goal.active!="" else "Skip to road"))
	set_btn(button_act,size.x-240,size.y-108.,216.,87. if walk.touch else 72.,show_action,prompt()+e)
	set_btn(button_roll,size.x-185,size.y-206.,161.,h,live and walk.leg<5,"Dodge" if walk.touch else "Dodge   [R]")
	set_btn(button_look,size.x-194,size.y-108.,170.,h,live and not show_action,"Face ahead" if walk.touch else "Face ahead  [V]")
	var stance:bool=ready and walk.is_walking() and not blind
	var prompt_jump:bool=ready and not opening() and walk.leg==0 and walk.phase=="approach" and not walk.hero.mobility.airborne and walk.hero.position.z>70.89
	var low:bool=ready and walk.hero.mobility.crouched
	set_btn(focus_btn,28.,size.y-408.,158.,h,walk.touch and live and not blind and walk.can_draw() and walk.visible_threat() and walk.leg!=3,"Free look" if walk.focus_locked else "Focus")
	set_btn(duck_btn,28.,size.y-312.,158.,h,stance and (walk.touch or low or prompt_jump),("Stand" if low else "Crouch")+("" if walk.touch else "  [C]"))
	var vault:bool=ready and walk.field.log_crossing(walk.at(),Vector2.UP)>.0
	set_btn(leap_btn,size.x-185.,size.y-303.,161.,h,stance and (walk.touch or prompt_jump) and not low and not walk.drawing,("Vault" if vault else "Jump")+("" if walk.touch else "  [Q]"))
	set_btn(cancel_btn,size.x-185.,size.y-303.,161.,h,live and walk.drawing and not blind,"Lower" if walk.touch else "Lower  [Z]")
	for i in 3:
		var words:String=["Left","Centre","Right"][i]
		if not walk.touch:words=(["←","↓","→"][i] if pad_hints else str(i+1))+"    "+words
		if walk.phase=="flank":
			words=["Left bank","Either","Right bank"][i]
			if not walk.touch:words+="  ["+str(i+1)+"]"
		set_btn(lanes[i],size.x*.5-232+i*158,size.y-108.,147.,87. if walk.touch else 64.,blind or walk.phase=="flank",words)
	queue_redraw()

func instruction() -> String:
	if walk.phase in ["flank","barrage"]:return walk.shower.hint()
	var pad:bool=pad_hints and not walk.touch
	var touch:bool=walk.touch
	if walk.director.profile.tap_draw and walk.can_draw() and walk.phase in ["string","invoke","exposed"] and walk.leg!=3:
		return "Press again to release. Lower to cancel." if walk.drawing else "Tap to draw. Press again to release."
	match walk.phase:
		"approach":
			var foot:Vector2=walk.at()
			var profile=walk.director.profile
			if not walk.hero.mobility.airborne:
				if walk.field.BOUGH.grow(.98).has_point(foot) and not walk.hero.mobility.crouched:
					var command:String="Crouch" if touch else "LB" if pad else OS.get_keycode_string(profile.key(KEY_C))
					return "Tap Crouch to pass beneath the roots." if touch else "Press %s to crouch under the roots."%command
				if walk.field.log_crossing(foot,Vector2.UP)>.0 and not walk.hero.mobility.crouched:
					if profile.auto_vault:return "Keep moving toward the log to vault."
					var command:String="Vault" if touch else "RB" if pad else OS.get_keycode_string(profile.key(KEY_Q))
					return "Tap Vault to clear the trunk." if touch else "Press %s to vault the trunk."%command
			if not pad and not touch and not walk.director.profile.bindings.is_empty():
				var p=walk.director.profile
				return "Move with %s %s %s %s    ·    Crouch %s    ·    Vault %s"%[OS.get_keycode_string(p.key(KEY_W)),OS.get_keycode_string(p.key(KEY_A)),OS.get_keycode_string(p.key(KEY_S)),OS.get_keycode_string(p.key(KEY_D)),OS.get_keycode_string(p.key(KEY_C)),OS.get_keycode_string(p.key(KEY_Q))]
			if touch:return "Crouch left, vault right or walk around the fig."
			if pad:return "LB to crouch at the roots. RB to vault the log."
			return "WASD to move    ·    C under roots    ·    Q over the log"
		"string":
			if touch:return "Tap the clearing or hold and release to sound the bow."
			if pad:return "Hold A to draw. Release to sound the bow."
			return "Hold and release %s or the mouse to sound your bow."%keyboard(KEY_SPACE)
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
			return "Tap the stone or dodge now!" if touch else "%s to intercept    ·    %s to dodge    ·    Click the stone to aim"%[keyboard(KEY_E),keyboard(KEY_R)]
		"exposed":
			if walk.leg==3:
				if pad:return "Choose left, down or right on the D-pad. Release A."
				if touch:return "Strike where the ground moved."
				return "Choose 1, 2 or 3 and fire with %s, or click the echo."%keyboard(KEY_E)
			if walk.field.blocked_by_tree(walk.hero.position,walk.focus_at()):return "Step clear of the trunk. Strike her throwing arm."
			if not walk.battle.perfect and walk.battle.hit_distance()>16.2:
				if touch:return "Hold the bronze ring until the bow bends. Release."
				return "Hold A to draw fully, then release." if pad else "Hold %s, then release to pierce her guard."%keyboard(KEY_SPACE)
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
		"return":return "Join the watch at Siddhashrama."
	return ""

# The action hint and the exchange above it share the centre gutter.
# Size the captions first so accessibility text gains a row instead of
# silently shrinking back to the standard size.
var measured:Dictionary={}
var dialogue_rect:=Rect2()
var hint_rect:=Rect2()

func lines_high(words:String,width:float,px:int) -> float:
	var k:=[words,width,px]
	if not measured.has(k):
		if measured.size()>48:measured.clear()
		measured[k]=ceilf(ThemeDB.fallback_font.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_CENTER,width,px).y)
	return measured[k]

func centred(text:String,rect:Rect2,pixels:int) -> void:
	var font:=ThemeDB.fallback_font
	var start:=rect.position+Vector2(.0,font.get_ascent(pixels))
	draw_multiline_string_outline(font,start,text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,pixels,-1,3,Color("060d0bb0"))
	draw_multiline_string(font,start,text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,pixels,-1,CREAM)

func exchange(hint:String,baseline:float,width:float) -> void:
	var large:bool=walk.director.profile.large_text
	var dark:Color=Color("050d0bf2") if walk.director.profile.contrast else SHADE
	var bottom:=baseline+16.
	var gap:=minf(width,size.x-480.)
	hint_rect=Rect2()
	dialogue_rect=Rect2()
	if not hint.is_empty():
		var px:=25 if large else 22 if walk.touch else 20
		var rows:=lines_high(hint,gap-24.,px)
		var height:=maxf(rows+16.,47.)
		hint_rect=Rect2((size.x-gap)*.5,bottom-height,gap,height)
		draw_rect(hint_rect,dark)
		centred(hint,Rect2(hint_rect.position+Vector2(12.,(height-rows)*.5),Vector2(gap-24.,rows)),px)
		bottom=hint_rect.position.y-14.
	if walk.text_time<=.0:return
	if not walk.director.profile.captions and walk.director.audio.field_lines.has(walk.caption):return
	var pixels:=30 if large else 26 if walk.touch else 24
	var spoken:=INKWORK.subtitle(walk.speaker,walk.caption)
	var line_width:=minf(835.,size.x-448.)
	spoken=INKWORK.balance(spoken,line_width-28.,pixels)
	var tot:=lines_high(spoken,line_width-28.,pixels)
	var top:=bottom-tot-16.
	dialogue_rect=Rect2((size.x-line_width)*.5,top,line_width,bottom-top)
	INKWORK.wash(self,dialogue_rect.grow(8.),Color("06090cb8"),false,true)
	centred(spoken,Rect2(dialogue_rect.position+Vector2(14.,8.),Vector2(line_width-28.,tot)),pixels)

func caption_line(words:String,y:float,width:float,font_size:int,ink:Color) -> void:
	if walk.director.profile.large_text:font_size=ceili(font_size*1.23)
	if walk.director.profile.contrast and ink==GOLD:ink=Color("ffed45")
	var needed:=ThemeDB.fallback_font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var px:=mini(font_size,floori(font_size*width/maxf(needed,1.)))
	text_ink(words,Vector2(size.x*.5,y),maxi(14,px),ink,width,true)

func opening() -> bool:
	return "first_string" in walk and walk.first_string.active

func goal_panel() -> void:
	var attempt=walk.director.mithila_goal
	if attempt.active.is_empty() or walk.shower.active:return
	var text:String=attempt.tally(walk)
	var span:=minf(size.x-799.,344.)
	if span<274.:return
	var rect:=Rect2((size.x-span)*.5,22.,span,47.)
	draw_rect(rect,SHADE)
	text_ink(text,rect.position+Vector2(span*.5,31.),19,CREAM,span-8.,true)

func panel() -> void:
	if opening():
		var text:="Move or look around at any time"
		if walk.touch:text="Drag to walk or look around"
		elif not pad_hints:text="Move [%s] or right-drag to look"%OS.get_keycode_string(walk.director.profile.key(KEY_W))
		var span:=minf(445.,size.x-472.)
		var top:=24.
		var x:=32.
		draw_rect(Rect2(x,top,span,47.),SHADE)
		text_ink(text,Vector2(x+span*.5,top+30.),19,CREAM,span-16.,true)
		return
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
	var y:=size.y-(140. if walk.phase=="flank" or walk.phase=="exposed" and walk.leg==3 else 56.)
	exchange(text,y,785.)

func reticle(point:Vector3,radius:float,ink:Color,fraction:float=1.) -> void:
	var strong:bool=walk.director.profile.contrast
	if strong:
		ink=Color("ffeb21") if ink!=MINT else Color("3affef")
		radius+=3.
	if not walk.facing(point):
		var direction:Vector3=walk.view.camera.to_local(point)
		var sign_x:float=-1. if direction.x<.0 else 1.
		var pos:=Vector2(57. if sign_x<0 else size.x-57.,size.y*.41)
		draw_polyline(PackedVector2Array([pos+Vector2(0,-12),pos+Vector2(14*sign_x,0),pos+Vector2(0,12)]),GOLD,5.,true)
		return
	var p:Vector2=walk.project(point)
	draw_arc(p,radius,-PI*.5,PI*1.5,48,INK,9. if strong else 5.,true)
	if fraction>0.:draw_arc(p,radius,-PI*.5,-PI*.5+TAU*fraction,48,ink,5.5 if strong else 2.7,true)
	for i in 4:
		var axis:=Vector2.RIGHT.rotated(PI*.5*i)
		draw_line(p+axis*(radius-4.),p+axis*(radius+5.),INK,4.,true)
		draw_line(p+axis*(radius-4.),p+axis*(radius+5.),CREAM,1.7,true)

func unobstructed(point:Vector3) -> bool:
	if not walk.facing(point):return false
	var centre:Vector2=projected(walk.hero.position+Vector3.UP)
	var margin:=Vector2(size.y*.168,size.y*.419)
	return not Rect2(centre-margin,margin*2.).has_point(projected(point))

func cues() -> void:
	if walk.phase in ["flank","barrage"]:
		walk.shower.cues(walk,self)
		return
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
		if unobstructed(point):diamond(projected(point),11.,GOLD)
	elif walk.phase=="approach":
		for side in [-1,1]:
			var point:=Vector3(-4.22 if side<0 else 2.91,.64,69.8)
			if unobstructed(point) and walk.hero.position.z>73.45:diamond(projected(point),10.,GOLD)
	if walk.leg==0 and walk.phase in ["answer","flight"]:
		# A ring at the tree teaches the landing cue with the sound muted.
		if walk.phase=="answer" and b.age<b.HEAVE:
			reticle(b.RIDGE+Vector3.UP*1.52,36.,GOLD,b.age/b.HEAVE)
		else:
			var t:=smoothstep(b.HEAVE,b.windup(),b.age) if walk.phase=="answer" else 1.
			reticle(walk.place(walk.paths.SAPLING)+Vector3.UP*1.07,38.-t*15.,COPPER,t)
	elif walk.phase=="windup":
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
		caption_line(walk.battle.cause,size.y*.49,size.x-122.,30,CREAM)
		caption_line("Retrying this exchange",size.y*.56,size.x-80.,21,GOLD)
		return
	if not opening():cues()
	panel()
	goal_panel()
	if walk.touch and walk.is_walking():
		var v=walk.view
		var p:Vector2=v.touch_origin if v.move_finger>=0 else walk.director.profile.stick_rest(size)
		draw_circle(p,69.,Color(INK,.39))
		draw_arc(p,69.,.0,TAU,48,Color(GOLD,.66),2.,true)
		draw_circle(p+v.touch_axes*50.,22.,Color(CREAM,.64))
