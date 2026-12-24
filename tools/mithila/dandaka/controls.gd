extends RefCounted

# Input at the journey boundary. The route driver supplies the on-screen
# target and a release window, never a hit flag or a scripted strike.
var method:=""
var loose:={}
var tested:=false
var lock_test:=false
var disarmed:=false

func motion(w,axis:JoyAxis,value:float) -> void:
	var event:=InputEventJoypadMotion.new()
	event.axis=axis
	event.axis_value=value
	w.handle(event)

func button(w,which:MouseButton,at:Vector2,down:bool) -> void:
	var event:=InputEventMouseButton.new()
	event.button_index=which
	event.position=at
	event.pressed=down
	w.handle(event)

func press(w,target:Vector2) -> void:
	if method=="pad":
		motion(w,JOY_AXIS_TRIGGER_LEFT,.893)
		motion(w,JOY_AXIS_TRIGGER_RIGHT,.923)
		motion(w,JOY_AXIS_TRIGGER_RIGHT,.765)
	else:
		button(w,MOUSE_BUTTON_RIGHT,target,true)
		button(w,MOUSE_BUTTON_LEFT,target,true)

func release(w,target:Vector2) -> void:
	if w.tasks.drawing.latched:
		if method=="pad":motion(w,JOY_AXIS_TRIGGER_RIGHT,.9)
		else:button(w,MOUSE_BUTTON_LEFT,target,true)
	if method=="pad":
		motion(w,JOY_AXIS_TRIGGER_RIGHT,.0)
		motion(w,JOY_AXIS_TRIGGER_LEFT,.0)
	else:
		var move:=InputEventMouseMotion.new()
		move.position=target
		w.handle(move)
		button(w,MOUSE_BUTTON_LEFT,target,false)
		button(w,MOUSE_BUTTON_RIGHT,target,false)

func verify(host,w,event:Dictionary,a) -> void:
	var target:Vector2=Vector2(event.goal[0],event.goal[1])*w.size
	var count:int=a.shots
	if not lock_test and a.drawing.available(a):
		var lock:=InputEventJoypadButton.new()
		lock.button_index=JOY_BUTTON_DPAD_UP
		lock.pressed=true
		w.handle(lock)
		host.check(a.drawing.focused,"No focus on mark")
		a.drawing.tick(a,.043)
		host.check(a.drawing.locking>.0,"No focus transition")
		w.handle(lock)
		host.check(not a.drawing.focused,"Target did not unlock")
		lock_test=true
	if not disarmed and not a.charged_shot():
		var press_event:=InputEventScreenTouch.new()
		press_event.index=3
		press_event.position=target
		press_event.pressed=true
		w.handle(press_event)
		host.check(a.drawing.source=="touch","No touch draw to cancel")
		var drag:=InputEventScreenDrag.new()
		drag.index=3
		drag.position=a.drawing.cancel_zone(a).get_center()
		w.handle(drag)
		press_event.position=drag.position
		press_event.pressed=false
		w.handle(press_event)
		host.check(not a.drawing.active() and count==a.shots,"Cancel failed")
		disarmed=true
	if not tested and not a.charged_shot():
		press(w,target)
		host.check(a.drawing.source==method,"No first draw "+method)
		if method=="pad":
			motion(w,JOY_AXIS_RIGHT_X,.391)
			a.drawing.tick(a,.05)
			host.check(a.drawing.manual and a.drawing.pin.x>event.goal[0],"Right stick did not shift the aim")
			motion(w,JOY_AXIS_RIGHT_X,.0)
		host.pause_test(w,event)
		host.check(not a.drawing.active(),"Pause retained the draw")
		release(w,target)
		host.check(count==a.shots,"Late shot after pause")
		tested=true
	if a.drawing.source=="":
		press(w,target)
		host.check(a.drawing.source==method,"Cannot draw "+event.mode)
		host.check(count==a.shots,"Shot before release "+event.mode)
		if w.director.profile.tap_draw:
			if method=="pad":motion(w,JOY_AXIS_TRIGGER_RIGHT,.0)
			else:button(w,MOUSE_BUTTON_LEFT,target,false)
			host.check(a.drawing.latched and count==a.shots,"Tap lost charge "+event.mode)
	if event.get("need_draw",false):
		host.check(a.astra.active(),"Special shot lost charge "+event.mode)
		return
	release(w,target)
	host.check(count+1==a.shots,"Wrong shot count "+event.mode+" "+str(count)+" / "+str(a.shots))
	host.check(not a.drawing.active(),"Drawing after release "+event.mode)
	loose[event.mode]=loose.get(event.mode,0)+1

# One real dodge from the fresh spear arena. Exercise the input-dispatch
# boundary on the frame of the tap, before a movement tick can run.
var chosen_axis:=Vector2.ZERO
var sidestep:=false
var signalled:=false
var from:=Vector3.ZERO
var target:=Vector3.ZERO
var warm:=0
var post:=0

func trial(host,w) -> bool:
	if chosen_axis==Vector2.ZERO or post>=3:return false
	var hero=w.hero
	var a=w.tasks
	if not signalled:
		warm+=1
		if warm<4:return true
		from=hero.position
		signalled=true
		if w.touch:
			host.check(w.guide.button_roll.visible,"No touch roll in spear duel")
			w.test_move=false
			var touch:=InputEventScreenTouch.new()
			touch.index=8
			touch.pressed=true
			touch.position=host.d.profile.stick_rest(w.size)
			w.handle(touch)
			var drag:=InputEventScreenDrag.new()
			drag.index=touch.index
			drag.position=touch.position+chosen_axis*86.
			w.handle(drag)
			w.guide.button_roll.pressed.emit()
			touch.pressed=false
			w.handle(touch)
			w.test_move=true
		else:
			w.manual_move=chosen_axis
			if method=="pad":
				var roll:=InputEventJoypadButton.new()
				roll.pressed=true
				roll.button_index=JOY_BUTTON_B
				w.handle(roll)
			else:host.press(w,KEY_R)
			w.manual_move=Vector2.ZERO
		host.check(hero.rolling and a.dodges==1,"Dodge did not begin")
		if host.done:return true
		target=from+hero.roll_vector
		sidestep=hero.short_step
		var expected:=Vector3(chosen_axis.x,.0,chosen_axis.y)
		host.check(hero.roll_vector.normalized().dot(expected)>.9999,"Dodge changed direction")
		host.check(sidestep==(chosen_axis.y>.4),"Incorrect short evade")
		host.check(a.ground_limits(target.x-a.base.x).has_point(Vector2(target.x,target.z)),"Dodge escaped the arena")
	elif hero.rolling:
		var toward:=from.direction_to(target)
		host.check((hero.position-from).cross(toward).length()<.003,"Roll deviated sideways")
	else:
		post+=1
		host.check(hero.position.distance_to(target)<.024,"Position snapped after dodge")
		if post==3:print("DODGE ",chosen_axis," step=",sidestep," moved=",target-from)
	return true
