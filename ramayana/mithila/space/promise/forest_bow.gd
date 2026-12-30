extends "res://mithila/space/promise/walk.gd"

const FINISH=preload("res://mithila/space/promise/fieldwork.gd")
const BOW=preload("res://scripts/bow.gd")
var flight:=preload("res://mithila/space/promise/tataka_flight.gd").new()
var brother
var sage
var brother_bow
var speaker:=""
var caption:=""
var text_time:=.0
var hurt_at:=-2.
var loading:=""
var drawing:=false
var draw_start:=.0
var draw_finger:=-1
var aim:=Vector2.INF
var buffered:=false
var skipped:=false
var last_moved:=-2.
var trigger_down:=false
var focus_locked:=false
var aiming:=false

func weapon(person):
	var bow=BOW.new()
	person.rig.add_child(bow)
	FINISH.dress_bow(bow,archery.shaft_ink)
	return bow

func carry(person,bow,dt:float) -> void:
	var palm:Vector3=person.rig.to_local(person.palm(true))
	var tilt:=Basis(Vector3.RIGHT,-.81)*Basis(Vector3.UP,.14)
	bow.carried_step(palm,dt)
	bow.pose(palm,palm,tilt,.0,.0,palm,-1.,Vector3.BACK)

func say(who:String,words:String,seconds:float) -> void:
	speaker=who
	caption=words
	text_time=director.audio.field_line(words,seconds)

func toast(words:String,seconds:float) -> void:
	message_for(words,seconds)

func fx(id:String,db:float=-9.,pitch:float=1.) -> void:
	director.audio.effect(id,db,pitch)

func hurt() -> bool:return clock-hurt_at<.52

func direction() -> Vector2:
	return manual_move if test_move else view.movement()

func project(point:Vector3) -> Vector2:
	return view.camera.unproject_position(point)*size/Vector2(view.viewport.size)

func facing(point:Vector3) -> bool:
	if view.camera.is_position_behind(point):return false
	return Rect2(Vector2(23.,46.),size-Vector2(46.,81.)).has_point(project(point))

func step_at_draw(wish:Vector3,dt:float,bounds:Rect2) -> bool:
	if not drawing or hero.rolling or hero.mobility.airborne or not facing(focus_at()):return false
	if not archery.footing.active and wish.length()<.039:return false
	var pace:=1.34 if hero.actor=="lakshmana" else .91
	if hero.mobility.crouched:pace*=.64
	hero.mobility.lower(hero,dt)
	step_sum+=archery.footing.advance(hero,wish.limit_length(pace),dt,bounds,paths).length()
	return true

func bow_pose(dt:float) -> void:
	var p:=focus_at()
	if not facing(p) or p.z>=view.camera.position.z-.05:
		# A target can pass behind the camera while the archer is still
		# stationary. Finish lowering both hands as the bow is carried.
		hero.acting(hero.rest_clip,dt,clock,clock,{},.0,"resolve",Vector3.INF)
		carry(hero,archery.bow,dt)
		return
	archery.marks.assign([p])
	archery.shoulder=view.camera.position
	archery.aim=(aim if drawing and aim.is_finite() else project(p))/size
	var time:float=clock-flight.nocked_at
	archery.release_time=time if time<.39 else -1.
	archery.pull=smoothstep(.0,.42,clock-draw_start) if drawing else .41
	archery.yaw=hero.rotation.y
	archery.pose(dt)
	if phase in ["string","answer","answer_end","outbound","inbound"]:archery.bow.arrow.hide()

func start_draw(point:=Vector2.INF) -> void:
	if not can_draw() or drawing:return
	drawing=true
	draw_start=clock
	aim=point
	steer_to.clear()
	fx("bow-creak",-17.)

func cancel_draw() -> void:
	if archery.footing.active and is_instance_valid(hero):hero.velocity=Vector3.ZERO
	archery.footing.clear()
	drawing=false
	buffered=false
	aim=Vector2.INF
	draw_finger=-1

func stop_draw() -> void:
	if drawing and not buffered:shoot(aim)

func pose_release(mark:Vector3) -> void:
	hero.stop()
	hero.rotation.y=atan2(mark.x-hero.position.x,mark.z-hero.position.z)
	last_moved=-2.
	archery.yaw=hero.rotation.y
	archery.shoulder=view.camera.position
	archery.aim=project(mark)/size
	archery.marks.assign([mark])
	archery.release_time=.0
	archery.pull=1.
	archery.pose(.0)

func focus_at() -> Vector3:return Vector3.ZERO
func face_threat() -> void:view.recenter()
func choose_lane(_which:int) -> void:pass
func can_draw() -> bool:return false
func shoot(_point:Vector2) -> void:pass
func can_point_walk() -> bool:return phase in ["approach","escort","lesson"]
func press_anywhere() -> bool:return phase in ["guard","grant","outbound"]

func aim_cancel() -> void:
	if drawing:
		cancel_draw()
		toast("Bow lowered",.62)

func toggle_focus() -> void:
	if not focus_locked and not visible_threat():return
	focus_locked=not focus_locked
	if focus_locked:face_threat()
	toast("Focus" if focus_locked else "Free look",.77)

func visible_threat() -> bool:return true

func focus_step(dt:float) -> void:
	var raising:bool=(can_draw() or clock-flight.nocked_at<.43) and not hero.rolling and clock-last_moved>.15
	var amount:=1. if raising and (aiming or drawing or area=="siddhashrama") else .0
	view.shoulder_weight=lerpf(view.shoulder_weight,amount,1.-exp(-8.67*dt))
	view.aim_lens=lerpf(view.aim_lens,1. if aiming and raising else .0,1.-exp(-7.5*dt))
	if not focus_locked:return
	if can_point_walk() or not visible_threat() or phase in ["down","return","listen","counter","fall","lesson","grant","inbound","outbound"] or leg==3 and area=="tataka":
		focus_locked=false
		return
	var axis:Vector3=focus_at()-hero.position
	if axis.length_squared()>.04:
		view.yaw=lerp_angle(view.yaw,atan2(-axis.x,-axis.z),1.-exp(-7.2*dt))

func suspend() -> void:
	cancel_draw()
	aiming=false
	trigger_down=false
	super.suspend()

func bow_point(p:Vector2,finger:int) -> Vector2:
	return p+Vector2(.0,director.profile.aim_height*size.y) if finger>=0 else p

func press_draw(p:=Vector2.INF) -> void:
	if director.profile.tap_draw and drawing:
		if p.is_finite():aim=p
		stop_draw()
	else:start_draw(p)

func release_draw() -> void:
	if not director.profile.tap_draw:stop_draw()

func pointer_down(at_screen:Vector2,finger:int) -> void:
	if guide.hits_button(at_screen):return
	if can_point_walk():
		press_at=at_screen
		return
	if press_anywhere():
		action()
		return
	if can_draw() and (not drawing or director.profile.tap_draw and draw_finger<0):
		press_draw(bow_point(at_screen,finger))
		if drawing:draw_finger=finger

func pointer_up(at_screen:Vector2,finger:int) -> void:
	if draw_finger==finger and drawing and guide.hits_button(at_screen):
		aim_cancel()
	elif draw_finger==finger and drawing:
		aim=bow_point(at_screen,finger)
		draw_finger=-1
		release_draw()
	elif press_at.distance_to(at_screen)<9. and can_point_walk():
		move_to_screen(at_screen)
	press_at=Vector2.INF

func duck() -> void:pass
func leap() -> void:pass

func handle(event:InputEvent) -> void:
	if not ready_to_play:return
	guide.input_device(event)
	var input_view:=get_viewport()
	if event is InputEventKey:
		if event.echo:return
		if event.keycode==KEY_SPACE:
			if event.pressed:
				if can_draw():press_draw()
				else:action()
			else:release_draw()
		elif not event.pressed:return
		else:
			match event.keycode:
				KEY_E,KEY_ENTER:action()
				KEY_R:roll()
				KEY_C:duck()
				KEY_Q:leap()
				KEY_BACKSPACE,KEY_Z:aim_cancel()
				KEY_TAB:toggle_focus()
				KEY_V:face_threat()
				KEY_F:guide.ask_to_skip()
				KEY_G:
					if area in ["tataka","siddhashrama"] and guide.aid.visible:guide.change_assist()
					else:return
				KEY_1,KEY_LEFT:choose_lane(-1)
				KEY_2,KEY_DOWN:choose_lane(0)
				KEY_3,KEY_RIGHT:choose_lane(1)
				_:return
		input_view.set_input_as_handled()
	elif event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_TRIGGER_LEFT:aiming=event.axis_value>.35
		elif event.axis==JOY_AXIS_TRIGGER_RIGHT:
			if event.axis_value>.58 and not trigger_down:
				trigger_down=true
				press_draw()
			elif event.axis_value<.24 and trigger_down:
				trigger_down=false
				release_draw()
	elif event is InputEventJoypadButton:
		if event.button_index==JOY_BUTTON_A:
			if event.pressed:
				if can_draw():press_draw()
				else:action()
			else:release_draw()
		elif event.pressed:
			match event.button_index:
				JOY_BUTTON_B:roll()
				JOY_BUTTON_LEFT_SHOULDER:duck()
				JOY_BUTTON_RIGHT_SHOULDER:leap()
				JOY_BUTTON_DPAD_UP:toggle_focus()
				JOY_BUTTON_Y:aim_cancel()
				JOY_BUTTON_X:
					if area in ["tataka","siddhashrama"] and guide.aid.visible:guide.change_assist()
					else:return
				JOY_BUTTON_DPAD_LEFT:choose_lane(-1)
				JOY_BUTTON_DPAD_DOWN:choose_lane(0)
				JOY_BUTTON_DPAD_RIGHT:choose_lane(1)
				JOY_BUTTON_RIGHT_STICK:face_threat()
				JOY_BUTTON_BACK:guide.ask_to_skip()
				_:return
		input_view.set_input_as_handled()
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:pointer_down(event.position,-2)
			else:pointer_up(event.position,-2)
		elif event.button_index==MOUSE_BUTTON_MIDDLE and event.pressed:toggle_focus()
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed and drawing:aim_cancel()
			aiming=event.pressed and not can_point_walk()
			view.hand_drag=event.pressed and not guide.hits_button(event.position)
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if drawing and draw_finger==-2:aim=event.position
		elif view.hand_drag:
			focus_locked=false
			view.look(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if guide.hits_button(event.position):return
			if director.profile.stick_side(event.position,size) and view.move_finger<0:
				view.move_finger=event.index
				view.touch_origin=event.position
			elif event.position.y<112. or can_point_walk():
				view.orbit_finger=event.index
				press_at=event.position
			else:pointer_down(event.position,event.index)
		else:
			if view.move_finger==event.index:
				view.move_finger=-1
				view.touch_axes=Vector2.ZERO
			else:
				if view.orbit_finger==event.index:view.orbit_finger=-1
				pointer_up(event.position,event.index)
	elif event is InputEventScreenDrag:
		if view.move_finger==event.index:view.touch_axes=((event.position-view.touch_origin)/81.).limit_length(1.)
		elif view.orbit_finger==event.index:
			if press_at.distance_to(event.position)>10.:press_at=Vector2.INF
			view.look(event.relative)
		elif drawing and draw_finger==event.index:aim=bow_point(event.position,event.index)
