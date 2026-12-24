extends RefCounted
# One release per deliberate pull. The familiar Act button and a simple
# click remain valid. These controls let the player hold aim independently.
const PULL:=.476
var aim_source:=""
var source:=""
var finger:=-1
var holding:=.0
var right_stick:=Vector2.ZERO
var pin:=Vector2.ZERO
var manual:=false
var trigger_high:=false
var blocked:=false
var began_charge:=false
var latched:=false
var focused:=false
var locking:=.0
var owned:=false
var lock_touch:=-1
var released:=0
var cancelled:=0

func active() -> bool:return not source.is_empty() or not aim_source.is_empty()

func can_use(a) -> bool:
	if a.ward.blade or not a.bow_ready or a.end_in>=.0 or a.retrying>.0:return false
	if a.mode=="fourteen" and a.count==0 and a.sweep.marked<7:return false
	if a.bearing_down() or a.mode in a.CLOSE or a.mode=="barrage":return false
	if a.mode=="last" and a.duel.phase!="open":return false
	if a.mode=="vines" and a.w.props.snag.perched():return false
	return true

func disarm(a) -> void:
	if began_charge and not a.arrow:
		if a.mode=="last" and a.duel:a.duel.bow.disarm()
		elif a.astra:a.astra.disarm()
	began_charge=false

func clear(a) -> void:
	a.w.archery.footing.clear()
	focused=false
	locking=.0
	lock_touch=-1
	if not source.is_empty():
		cancelled+=1
		if source=="pad":blocked=true
	disarm(a)
	source=""
	latched=false
	aim_source=""
	finger=-1
	holding=.0
	manual=false
	a.pinned_aim=false

func begin(a,kind:String) -> void:
	if latched and source==kind:
		loose(a,kind)
		return
	if not source.is_empty() or not a.ready() or not can_use(a):return
	source=kind
	holding=.0
	began_charge=false
	if a.charged_shot():
		var weapon=a.duel.bow if a.mode=="last" else a.astra
		if not weapon.active():
			owned=true
			a.act()
			owned=false
			began_charge=weapon.active()
			if not began_charge:clear(a)
		else:began_charge=true
	else:a.w.director.audio.effect("bow-creak",-17.)

func release(a,kind:String) -> void:
	if source!=kind:return
	if a.w.director.profile.tap_draw:
		latched=true
		if kind=="touch":finger=-1
		return
	loose(a,kind)

func loose(a,kind:String) -> void:
	if source!=kind:return
	var allowed:bool=a.ready() and can_use(a)
	if began_charge:
		if a.mode=="last":allowed=allowed and a.duel.bow.drawn()
		else:allowed=allowed and a.astra.drawn()
	if not allowed:
		# A tap on a special weapon starts a draw. A second tap releases
		# once it is charged. Holding the finger is optional on touch.
		if kind=="touch" and began_charge and holding<.262 and can_use(a):
			began_charge=false
		clear(a)
		return
	source=""
	latched=false
	finger=-1
	if manual:a.aim_at(pin*a.w.size)
	var prior:int=a.shots
	a.act()
	if a.shots>prior:
		released+=1
		began_charge=false
	else:disarm(a)
	a.w.archery.footing.clear()
	holding=.0
	a.pinned_aim=false

func aim_at(a,pos:Vector2) -> void:
	if source=="touch" or finger>=0 or a.w.touch and aim_source=="":pos.y+=a.w.director.profile.aim_height*a.w.size.y
	manual=true
	pin=(pos/a.w.size).clamp(Vector2(.03,.051),Vector2(.97,.93))
	a.aim_at(pin*a.w.size)

func lock_box(a) -> Rect2:
	var left:bool=a.w.director.profile.left_handed
	return Rect2(34. if left else a.w.size.x-252.,a.w.size.y-315.,218.,88.)

func available(a) -> bool:
	return can_use(a) and not a.duel and a.mode not in ["vines","fourteen"] and a.focus.is_finite() and not (a.debris() and a.debris().hidden)

func toggle(a) -> void:
	if not available(a):return
	focused=not focused
	if focused:
		pin=a.cursor()
		manual=false
		a.pinned_aim=false
		a.note("Following the target.",.671)

func tick(a,dt:float) -> void:
	if focused:
		if not available(a) or not Rect2(.01,.035,.98,.926).has_point(a.cursor()) or a.w.view.camera.is_position_behind(a.focus):
			focused=false
		else:
			if not manual or aim_source=="pad" and right_stick.length()<.16:
				pin=a.cursor()
				manual=false
				a.pinned_aim=false
	var target:=1. if focused or aim_source=="pad" and available(a) else .0
	locking=move_toward(locking,target,dt*2.994)
	if not active():return
	if a.w.hero.rolling or not can_use(a):
		clear(a)
		return
	if source!="":holding+=dt
	if aim_source=="pad" and right_stick.length()>.16:
		if not manual:pin=a.cursor()
		var move:Vector2=right_stick.limit_length(1.)*dt*Vector2(.551,.916)*a.w.director.profile.sensitivity
		aim_at(a,(pin+move)*a.w.size)
	if manual and not a.arrow:a.aim_at(pin*a.w.size)
	if source!="" or right_stick.length()>.16:a.recent=.13

func handle(a,event:InputEvent) -> bool:
	if event is InputEventKey and event.keycode==KEY_TAB:
		if event.pressed and not event.echo:toggle(a)
		return true
	if event is InputEventKey and event.pressed and event.keycode in [KEY_BACKSPACE,KEY_Z]:
		clear(a)
		return true
	if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_DPAD_UP or event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_MIDDLE:
		if event.pressed:toggle(a)
		return true
	if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_Y and event.pressed:
		clear(a)
		return true
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_RIGHT_X:right_stick.x=event.axis_value
			JOY_AXIS_RIGHT_Y:right_stick.y=event.axis_value
			JOY_AXIS_TRIGGER_LEFT:
				if event.axis_value>.54 and can_use(a):
					aim_source="pad"
				elif event.axis_value<.24 and aim_source=="pad":clear(a)
				return true
			JOY_AXIS_TRIGGER_RIGHT:
				if event.axis_value<.235:
					trigger_high=false
					blocked=false
					release(a,"pad")
				elif event.axis_value>.56 and not trigger_high:
					trigger_high=true
					if not blocked:begin(a,"pad")
				return true
		return false
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed and can_use(a):
				aim_source="mouse"
				aim_at(a,event.position)
			elif aim_source=="mouse":clear(a)
			return true
		if event.button_index==MOUSE_BUTTON_LEFT and aim_source=="mouse":
			if a.w.guide.hits_button(event.position):
				clear(a)
				return true
			aim_at(a,event.position)
			if event.pressed:begin(a,"mouse")
			else:release(a,"mouse")
			return true
	elif event is InputEventMouseMotion and aim_source=="mouse":
		aim_at(a,event.position)
		return true
	elif event is InputEventScreenTouch:
		if event.pressed and available(a) and lock_box(a).has_point(event.position):
			toggle(a)
			lock_touch=event.index
			return true
		if not event.pressed and lock_touch==event.index:
			lock_touch=-1
			return true
		if event.pressed and source=="touch" and latched:
			if cancel_zone(a).has_point(event.position) or a.w.guide.hits_button(event.position):
				clear(a)
			elif a.w.director.profile.stick_side(event.position,a.w.size):return false
			else:
				aim_at(a,event.position)
				loose(a,"touch")
				manual=false
			return true
		if event.pressed and source=="" and can_use(a):
			if a.w.guide.hits_button(event.position):return false
			var at:Vector2=a.cursor()*a.w.size
			if a.w.director.profile.stick_side(event.position,a.w.size) and event.position.distance_to(at)>95.:return false
			begin(a,"touch")
			if source=="touch":
				finger=event.index
				aim_at(a,event.position)
			return true
		if not event.pressed and event.index==finger and source=="touch":
			if cancel_zone(a).has_point(event.position) or a.w.guide.hits_button(event.position):clear(a)
			else:
				aim_at(a,event.position)
				release(a,"touch")
				if not latched:manual=false
			return true
	elif event is InputEventScreenDrag and event.index==finger and source=="touch":
		aim_at(a,event.position)
		return true
	return false

func cancel_zone(a) -> Rect2:
	return Rect2(a.w.size.x*.5-104.,a.w.size.y-112.,208.,86.)

func overlay(ui,a) -> void:
	if a.w.touch and available(a):
		var box:=lock_box(a)
		ui.strip(box)
		ui.text_ink("Free aim" if focused else "Focus",box.get_center()+Vector2.DOWN*8.,21,ui.CREAM,box.size.x-12.,true)
	if focused:
		var spot:Vector2=a.cursor()*ui.size
		for side in [-1.,1.]:
			ui.draw_line(spot+Vector2.RIGHT*side*25.,spot+Vector2.RIGHT*side*38.,ui.MINT,4.,true)
	if not active():return
	var p:Vector2=(pin if manual else a.cursor())*ui.size
	if not p.is_finite():return
	var fraction:=clampf(holding/PULL,.0,1.)
	if began_charge:fraction=a.duel.bow.amount() if a.mode=="last" else a.astra.amount()
	ui.draw_arc(p,23.,.0,TAU,37,ui.INK,5.,true)
	ui.draw_arc(p,23.,-PI*.5,-PI*.5+maxf(.001,TAU*fraction),37,ui.MINT,3.,true)
	ui.draw_circle(p,3.,ui.CREAM)
	if latched:ui.text_ink("Tap to release",p+Vector2.DOWN*56.,19,ui.CREAM,188.,true)
	if source=="touch":
		var zone:=cancel_zone(a)
		ui.strip(zone)
		ui.text_ink("Cancel",zone.get_center()+Vector2.DOWN*8.,21,ui.CREAM,211.,true)
