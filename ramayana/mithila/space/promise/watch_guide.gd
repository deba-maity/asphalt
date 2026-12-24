extends "res://mithila/space/promise/tataka_guide.gd"

var lower:Button
var focus:Button
var window:=-1

func build(journey) -> void:
	walk=journey
	hud=walk.director.hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=1
	button_pause=btn("Pause",walk.director.pause_game)
	button_skip=btn("Skip to road",ask_to_skip)
	button_act=btn("Stand ready",walk.action,true)
	button_roll=btn("Dodge",walk.roll)
	focus=btn("Focus",walk.toggle_focus)
	lower=btn("Lower",walk.aim_cancel)
	aid=btn("Longer warning",change_assist)
	for side in [-1,1]:lanes.append(btn("Left" if side==-1 else "Right",walk.choose_lane.bind(side)))
	refresh()
	resized.connect(refresh)

func change_assist() -> void:
	walk.patient=not walk.patient
	walk.checkpoint()
	walk.toast("More time for each shot" if walk.patient else "Standard timing",1.32)
	refresh()

func prompt() -> String:
	if walk.phase=="perimeter":return walk.perimeter.verb()
	if walk.phase=="ward":return walk.line_watch.prompt()
	match walk.phase:
		"approach":return "Take watch" if walk.distance<=2.12 else ("To terrace" if walk.target_point.x<.0 else "To the court")
		"stand":return "Stand ready"
		"signal","attack":
			if walk.drawing:return "Loose"
			if walk.leg==1 and walk.wave!=1 and walk.phase=="attack":return "Intercept"
			return "Draw"
		"down":return "Try again"
		"return":return "Hermitage"
	return ""

func refresh() -> void:
	if not walk or not is_instance_valid(aid):return
	var ready:bool=walk.ready_to_play
	var live:bool=ready and walk.phase in ["signal","attack","perimeter"]
	var h:=86. if walk.touch else 53.
	var e:="" if walk.touch else "   [E]"
	set_btn(button_pause,size.x-134.,18.,112.,h,true)
	set_btn(button_skip,size.x-337.,18.,175.,h,true,"Confirm skip" if confirm_until>walk.clock else ("Leave goal" if walk.director.mithila_goal.active!="" else "Skip to road"))
	set_btn(button_act,size.x-246.,size.y-h-22.,224.,h,ready and not prompt().is_empty(),prompt()+e)
	set_btn(button_roll,size.x-177.,size.y-h*2.-34.,155.,h,live and not walk.drawing,"Dodge" if walk.touch else "Dodge   [R]")
	set_btn(lower,size.x-177.,size.y-h*2.-34.,155.,h,live and walk.drawing,"Lower" if walk.touch else "Lower   [Z]")
	set_btn(focus,size.x-164.,size.y-h*3.-46.,142.,h,live and walk.touch and walk.leg!=3,"Free look" if walk.focus_locked else "Focus")
	set_btn(aid,26.,121.,250.,h,ready and (walk.phase in ["stand","down","ward"] or (walk.phase=="perimeter" and not walk.perimeter.live)),aid_label(walk.patient))
	for i in 2:
		var chosen:bool=walk.lane==i*2-1
		var verb:="Left" if i==0 else "Right"
		if not walk.touch:
			var tag:="1" if i==0 else "3"
			if pad_hints:tag="←" if i==0 else "→"
			verb=tag+"   "+verb
		set_btn(lanes[i],size.x*.5-188.+i*194.,size.y-h-22.,182.,h,(live and walk.leg>=3) or walk.phase in ["ward","perimeter"],"•  "+verb if chosen else verb)
	queue_redraw()

func release_hint() -> String:
	if walk.shot.elapsed>=.0:return ""
	if window>0:return "The opening has closed."
	if not walk.drawing:return "Hold to draw." if not walk.director.profile.tap_draw else "Tap to draw."
	if walk.clock-walk.draw_start<.38:return "Finish the draw."
	if walk.leg==2:return "Release Manava!" if window==0 else "Hold for his dive."
	if window<0:return "Hold for the opening."
	if walk.leg==3:return "Choose the side he’s flying towards. Loose Agneya."
	return "Select the downwind flank. Send the wind through them."

func instruction() -> String:
	if walk.phase=="perimeter":return walk.perimeter.hint()
	if walk.phase=="ward":return walk.line_watch.instruction()
	if walk.lance.flying(walk):
		if walk.phase=="signal":return "Spear aimed at you. Step aside or hold a full draw."
		return "Move clear or break the spear!" if not walk.drawing else "Wait for a full draw. Break the spear."
	match walk.phase:
		"approach":
			if walk.distance<=2.12:return "Begin here, or move to the other position."
			return "Climb left for a clear view or take the open court on the right."
		"stand":
			if walk.attempts>0 and not walk.patient:return "Choose Longer warning for more time to react."
			match walk.leg:
				1:return "Break the stones from both sides before they reach the fire."
				2:return "Hold your draw. Manava will carry him away alive."
				3:return "Lead Subahu across the smoke. See farther from the terrace."
				4:return "Look at the smoke above the fire. Shoot with the wind."
		"signal":
			if walk.leg==1:return "Incoming from the left." if walk.shot.side<0 else "Incoming from the right."
			return "Draw and hold. Watch the ring close."
		"attack":
			if walk.leg==1:return "Break the stone in flight."
			return release_hint()
		"between":return "A spearman has broken ranks." if walk.wave==1 else "Now watch the other side."
		"cast_out":return "Manava carries Maricha far out to sea."
		"burned":return "Subahu falls to Agneya."
		"scattered":return "The wind scatters the host."
		"return":return "The fire still burns. Visit Ahalya’s hermitage."
	return ""

func panel() -> void:
	var title:="SIDDHASHRAMA"
	if walk.phase not in walk.DIRECTED:title+="    /    "+walk.lead().to_upper()
	strip(Rect2(22.,18.,366.,84.))
	text_ink(title,Vector2(41.,48.),16,GOLD,339.)
	text_ink(walk.CHAPTER[walk.leg],Vector2(41.,83.),25,CREAM,338.)
	if walk.phase=="ward":walk.line_watch.hud(self)
	elif walk.leg==1:
		for i in 2:diamond(Vector2(321.+i*27.,73.),8.,MINT if 2*i<walk.wave else MUTED,2*i<walk.wave)
	var text:=instruction()
	if walk.toast_clock>.0:text=walk.message
	var choosing:bool=walk.phase in ["ward","perimeter"] or walk.leg>=3 and walk.phase in ["signal","attack"]
	var y:=size.y-66. if not choosing else size.y-(155. if walk.touch else 122.)
	exchange(text,y,765.)

func cues() -> void:
	if walk.phase=="perimeter":
		walk.perimeter.hud(self)
		return
	if walk.phase=="approach":
		for point:Vector2 in [walk.FIELD.LOW,walk.FIELD.HIGH]:
			var spot:Vector3=walk.field.on_floor(point)+Vector3.UP*.52
			if not walk.facing(spot) or walk.at().distance_to(point)<1.49:continue
			var p:=projected(spot)
			diamond(p,10.,GOLD)
			text_ink("Terrace" if point.x<.0 else "Court",p-Vector2(0.,23.),19,CREAM,120.,true)
		return
	if walk.phase not in ["signal","attack"]:return
	var archer=walk.shot
	var warning:bool=walk.phase=="signal"
	var t:float=walk.age/walk.warning_time() if warning else archer.time/archer.span
	window=-1
	if not warning:
		var bow=walk.archery.bow
		window=archer.timing(bow.to_global(bow.nock))
	var loaded:bool=walk.drawing and walk.clock-walk.draw_start>=.38
	var quick:bool=walk.leg==1 and walk.wave!=1
	var active:bool=window==0 and walk.can_draw() and (quick or loaded)
	var color:Color=MINT if active else COPPER
	if walk.lance.flying(walk):
		var safe:bool=walk.lance.clear_of(walk)
		var check:Vector2=projected(walk.lance.aim)
		if walk.facing(walk.lance.aim):
			draw_arc(check,33.,.0,TAU,42,INK,5.,true)
			draw_arc(check,33.,.0,TAU,42,MINT if safe else COPPER,2.,true)
	if walk.leg==4:
		for side in [-1,1]:
			var spot:Vector3=archer.gate(side)
			reticle(spot,29. if walk.lane==side else 22.,color if walk.lane==side else GOLD)
	elif archer.visible_at(archer.time):
		reticle(archer.seen,39.-minf(1.,t)*14. if warning else 24.,color,t if warning else 1.-t)
		if walk.leg==3 and not warning and t<.76:
			var p:Vector3=archer.prediction(walk.hero.position+Vector3.UP*1.45)
			if walk.facing(p):
				var there:=projected(p)
				draw_arc(there,12.,.0,TAU,24,INK,4.,true)
				draw_arc(there,12.,.0,TAU,24,GOLD,2.,true)
	if walk.drawing:
		var p:Vector2=walk.aim if walk.aim.is_finite() else Vector2(size.x-271.,size.y-(64. if walk.touch else 49.))
		var full:=clampf((walk.clock-walk.draw_start)/.38,.0,1.)
		draw_arc(p,15.,-PI*.5,PI*1.5,34,INK,6.,true)
		draw_arc(p,15.,-PI*.5,TAU*full-PI*.5,34,MINT if full>=1. else GOLD,3.5,true)

func _draw() -> void:
	if walk and walk.ready_to_play and walk.phase=="down":
		draw_rect(Rect2(Vector2.ZERO,size),Color("091318ad"))
		caption_line(walk.cause,size.y*.49,size.x-80.,34,CREAM)
		caption_line("Regroup at the fire",size.y*.56,size.x-80.,21,GOLD)
		return
	super._draw()
