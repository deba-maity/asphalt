extends RefCounted

# Rama already carries a sword in the paired escape. After Agastya's
# gifts he may draw it again for the officers or Trishira's three arrows.
# Toggling weapons never depends on distance from an enemy.
const HAND=preload("res://mithila/space/dandaka/combatant.gd")
const DUELS:=["commanders","triple"]
const CLOSE:=["steel","club"]
const GUARD:=.392
const HIT:=.207
const REACH:=1.791
var hand
var blade:=false
var edge:=-1.
var attack:=-1.
var ready_at:=.0
var hold:=false
var finger:=-1
var stops:=0
var answers:=0

func reset(a) -> void:
	clear()
	blade=false
	ready_at=.0
	if hand and is_instance_valid(hand.weapon):hand.weapon.hide()
	if not a.mode in DUELS:
		hand=null
		return
	if hand and is_instance_valid(hand.weapon) and hand.weapon.get_parent()==a.enemy.stage:return
	hand=HAND.new()
	hand.build(a.w,a.w.hero,"blade",a.enemy.stage)
	hand.weapon.hide()

func clear() -> void:
	edge=-1.
	attack=-1.
	finger=-1

func toggle(a) -> void:
	if not a.ready() or a.age<ready_at:return
	if a.mode in CLOSE:
		if a.duel.phase=="windup":a.act()
		return
	if a.mode not in DUELS or not hand:return
	a.drawing.clear(a)
	clear()
	blade=not blade
	hand.weapon.visible=blade
	a.w.archery.bow.visible=not blade
	a.w.props.armoury.carried[0].visible=false
	a.release_at=-1.
	a.move_time=.0
	a.recent=.317
	a.show_for=.0
	ready_at=a.age+.144
	a.w.impact("swing",-17.,1.34 if blade else .91)

func defend(a) -> void:
	if not a.ready() or edge>.0 or attack>=.0 or a.age<ready_at:return
	if a.mode in CLOSE:
		if a.duel.phase=="windup":a.act()
		return
	edge=GUARD
	ready_at=a.age+.589
	a.recent=GUARD
	a.w.impact("swing",-18.,.97)

func facing(a) -> bool:
	if not blade or edge<=.0 or a.w.hero.rolling or a.duel.phase!="windup":return false
	return a.mode in DUELS

func block(a) -> void:
	edge=-1.
	stops+=1
	ready_at=a.age+.074
	a.w.impact("iron",-11.,1.181)
	if a.mode=="commanders":
		a.duel.sparks(a,a.w.hero.eye_position()+a.w.hero.basis.z*.551)
		a.duel.stagger(a,true)
	elif a.mode=="triple":a.duel.hit(a)

func close(a) -> bool:
	return a.mode=="commanders" and a.duel.phase=="open" and a.w.hero.position.distance_to(a.duel.actors[a.duel.index].position)<=REACH

func respond(a) -> void:
	if not a.ready() or not blade or edge>.0 or attack>=.0:return
	if a.duel.phase=="windup":
		defend(a)
		return
	if not close(a):
		a.note("Step closer or draw the bow." if a.mode=="commanders" else "Draw the bow to answer him.",.91)
		return
	attack=.0
	a.recent=.53
	a.cooldown=.409
	a.w.impact("swing",-12.,1.23)

func tick(a,dt:float) -> void:
	if not blade:return
	if a.retrying>.0 or a.end_in>=.0 or a.w.hero.rolling:
		clear()
		return
	edge-=dt
	if attack<.0:return
	attack+=dt
	if attack>=HIT and attack-dt<HIT and close(a):
		a.duel.fired="open"
		a.duel.hit(a)
		answers+=1
	if attack>.427:attack=-1.

func pose(a,dt:float) -> void:
	var w=a.w
	var hero=w.hero
	hand.weapon.visible=not hero.rolling
	w.archery.bow.hide()
	w.props.armoury.carried[0].hide()
	if hero.rolling:return
	var foe=a.duel.actors[a.duel.index] if a.mode=="commanders" else a.duel.rival
	var toward:Vector3=foe.position-hero.position
	hero.rotation.y=atan2(toward.x,toward.z)
	if a.input.length()<.108:
		var clip:="promise/Protect" if hero.player.has_animation("promise/Protect") else str(hero.rest_clip)
		var phase:float=fposmod(a.age,hero.player.get_animation(clip).length)
		hero.acting(clip,dt,phase,w.clock,{},.0,"resolve",foe.eye_position(),true)
	var forward:Vector3=hero.global_basis.z.normalized()
	var side:Vector3=hero.global_basis.x.normalized()
	var lifted:=smoothstep(.0,.089,edge)
	var cut:=sin(PI*clampf(attack/.427,.0,1.))
	var start:Vector3=hero.position-side*(.428-.233*lifted)+Vector3.UP*(1.111+.297*lifted)+forward*(.376+.266*cut)
	var angle:=.438+1.171*cut-.361*lifted
	var shaft:Vector3=(Vector3.UP*cos(angle)+forward*sin(angle)+side*(.231+.813*lifted)).normalized()
	var normal:Vector3=forward.cross(shaft).normalized()
	var spot:Vector3=start+w.props.hands.slot(hero,false).correction(start,normal,shaft)
	hand.grip(hand.weapon,false,spot,forward,shaft)
	hero.bends.sample()
	w.view.sync_shadow("rama")

func hint(a) -> String:
	if edge>.0:return "Hold the line."
	if attack>=.0:return "Strike inside his reach."
	if a.duel.phase=="windup":return "Meet his weapon as it lands."
	if a.duel.phase=="open":
		if a.mode=="triple":return "Switch to the bow for your answer."
		return "Strike before he recovers." if close(a) else "Move in or switch to the bow."
	return "Watch his weapon."

func key_box(a) -> Rect2:
	return Rect2(34. if a.w.director.profile.left_handed else a.w.size.x-252.,a.w.size.y-315.,218.,88.)

func overlay(ui,a) -> void:
	if a.mode not in DUELS+CLOSE:return
	if a.w.touch:
		var box:=key_box(a)
		ui.strip(box)
		var label:="Short guard" if a.mode in CLOSE else "Draw bow" if blade else "Draw sword"
		ui.text_ink(label,box.get_center()+Vector2.DOWN*8.,22,ui.CREAM,box.size.x-12.,true)
	elif a.age<5.1 or blade:
		var hint:String=a.w.key_label(KEY_X)+"    "+("Guard" if a.mode in CLOSE else "Draw bow" if blade else "Draw sword")
		ui.text_ink(hint,Vector2(ui.size.x-148.,ui.size.y-234.),19,ui.CREAM,241.,true)

func handle(a,event:InputEvent) -> bool:
	if a.mode not in DUELS+CLOSE:return false
	if event is InputEventKey and event.keycode==KEY_X:
		if event.pressed and not event.echo:toggle(a)
		return true
	if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_X,JOY_BUTTON_DPAD_LEFT]:
		if event.pressed:toggle(a)
		return true
	if event is InputEventScreenTouch:
		if event.pressed and key_box(a).has_point(event.position):
			toggle(a)
			finger=event.index
			return true
		if not event.pressed and event.index==finger:
			finger=-1
			return true
	if not blade and a.mode not in CLOSE:
		if event is InputEventJoypadMotion and event.axis==JOY_AXIS_TRIGGER_LEFT:
			if event.axis_value>.54:hold=true
			elif event.axis_value<.24:hold=false
		return false
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:return false
		if event.pressed and not a.w.guide.hits_button(event.position):
			if event.button_index==MOUSE_BUTTON_RIGHT:defend(a)
			else:a.act()
		return true
	if event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_TRIGGER_LEFT:
			if event.axis_value>.54 and not hold:
				hold=true
				defend(a)
			elif event.axis_value<.24:hold=false
			return true
		if event.axis==JOY_AXIS_TRIGGER_RIGHT:
			if event.axis_value>.54 and not a.drawing.trigger_high:
				a.drawing.trigger_high=true
				a.act()
			elif event.axis_value<.235:
				a.drawing.trigger_high=false
				a.drawing.blocked=false
			return true
	return false
