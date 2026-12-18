extends RefCounted
const RIDES:=["drive","decoy","ford","raft","boat","haul","wagon","barge"]
const FOOD:=["hunt","gather"]
const ESCORTS:=["guide","procession","quiet","herd"]
var w
var ride:=preload("res://mithila/space/kosala/passage.gd").new()
var lookout:=preload("res://mithila/space/kosala/lookout.gd").new()
var escort:=preload("res://mithila/space/kosala/escort.gd").new()
var work:=preload("res://mithila/space/kosala/work.gd").new()
var hunt:=preload("res://mithila/space/kosala/hunt.gd").new()
var figs:=preload("res://mithila/space/kosala/orchard.gd").new()
var meal
var approach:Transform3D
var mode:=""
var finger:=-1
var pressed:=Vector2.ZERO
var mouse:=false
var drag_size:=.0
var preparing:=false
var moved:=false

func setup(owner_walk) -> void:
	w=owner_walk
	escort.setup(w)
	work.setup(w)

func release() -> void:
	finger=-1
	mouse=false
	drag_size=.0
	w.view.touch_axes=Vector2.ZERO
	w.view.move_finger=-1

func start(which:String) -> void:
	w.view.hold()
	w.view.resume_render()
	w.toast_clock=.0
	release()
	mode=which
	moved=false
	preparing=false
	if mode in FOOD:
		approach=w.hero.transform
		meal=hunt if mode=="hunt" else figs
		meal.start(w)
	elif mode=="herd":w.props.herd.start()
	elif mode in ESCORTS:escort.start(mode)
	elif mode=="view":lookout.start(w)
	elif mode in ["raft","haul"]:
		preparing=true
		work.start(mode)
	elif mode in RIDES:ride.start(w,mode)
	else:work.start(mode)

func tick(dt:float) -> void:
	var raw:Vector2=w.manual_move if w.test_move else w.view.movement()
	var done:=false
	if raw.length()>.08:moved=true
	if mode in FOOD:done=meal.step(dt,raw)
	elif mode=="view":done=lookout.tick(dt,raw)
	elif mode=="herd":done=w.props.herd.tick(dt,raw)
	elif mode in ESCORTS:done=escort.tick(dt,raw)
	elif mode in RIDES and not preparing:done=ride.tick(dt,raw)
	else:
		done=work.tick(dt)
		w.director.directed_seconds+=dt
	if not done:return
	if preparing:
		preparing=false
		release()
		ride.start(w,mode)
		return
	if mode in FOOD:finish_meal(false)
	elif mode in RIDES:ride.end()
	elif mode=="herd":w.props.herd.end()
	elif mode in ESCORTS:escort.end()
	elif mode!="view":w.chosen[mode]=true
	release()
	w.steer_to.clear()
	w.hero.stop()
	w.view.has_shown=false
	mode=""
	w.resolve()

func finish_meal(aborted:bool) -> void:
	if mode not in FOOD:return
	if aborted and mode=="hunt" and hunt.state=="return":return
	meal.finish(aborted)
	release()
	w.hero.transform=approach
	w.hero.stop()
	w.view.yaw=wrapf(w.hero.rotation.y+PI,-PI,PI)
	w.view.has_shown=false
	w.acting.change_cast(true)
	if not aborted:return
	w.phase="roam"
	mode=""
	w.interact_lock=.41
	w.props.update_leg()
	w.view.frame_orbit(w.hero.position,.0,true)
	w.guide.refresh()
	w.message_for("Try the other path, or come back when you are ready.")

func act() -> void:
	if w.interact_lock>.0:return
	if mode=="hunt":
		if hunt.state=="trail":hunt.ready_bow()
		elif hunt.state=="bow":hunt.lower_bow()
	elif mode=="gather":figs.pick(figs.aim)
	elif mode=="view":lookout.centre()
	elif mode in RIDES and not preparing:
		ride.restart()
		w.interact_lock=.34
	elif mode in ESCORTS:
		w.view.recenter()
	elif (mode=="rejoin" or preparing or mode in work.BUILD) and work.elapsed>.37:
		work.elapsed=work.length

func press(id:int,p:Vector2) -> void:
	if w.guide.hits_button(p):return
	if mode!="view" and p.x<w.size.x*.48:
		if w.view.move_finger<0:
			w.view.move_finger=id
			w.view.touch_origin=p
	elif finger<0:
		finger=id
		pressed=p
		drag_size=.0

func drag(id:int,where:Vector2,delta:Vector2) -> void:
	if id==w.view.move_finger:w.view.touch_axes=((where-w.view.touch_origin)/84.).limit_length(1.)
	elif id==finger:
		drag_size+=delta.length()
		if mode=="view":lookout.drag(delta)
		elif mode in ESCORTS:w.view.look(delta)
		elif mode in RIDES and not preparing:ride.look(delta)

func lift(id:int,pos:Vector2) -> void:
	if id==w.view.move_finger:
		w.view.touch_axes=Vector2.ZERO
		w.view.move_finger=-1
	if id==finger:
		finger=-1
		if drag_size<12. and not w.guide.hits_button(pos):
			if mode=="view":act()
			elif mode in ESCORTS:w.move_to_screen(pos)

func handle(event:InputEvent) -> void:
	# Centre view is independent from recovery. A look command must
	# never send a chariot or ferry back to its last waypoint.
	var centre_key:bool=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V
	var centre_stick:bool=event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_RIGHT_STICK
	if (centre_key or centre_stick) and mode in RIDES:
		ride.centre_camera()
		w.get_viewport().set_input_as_handled()
		return
	if centre_stick and mode in ESCORTS:
		w.view.recenter()
		w.get_viewport().set_input_as_handled()
		return
	if mode in FOOD:
		if (event is InputEventKey and event.pressed and event.keycode==KEY_F) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X):
			finish_meal(true)
			w.get_viewport().set_input_as_handled()
			return
		if mode=="gather":
			figs.handle(event)
			return
		if hunt.state=="return":return
		if hunt.state=="bow":
			if event is InputEventKey and event.pressed and event.keycode==KEY_V:hunt.lower_bow()
			else:hunt.handle(event)
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E,KEY_ENTER,KEY_SPACE,KEY_V]:
			act()
			w.get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_A:act()
	elif event is InputEventScreenTouch:
		if event.pressed:press(event.index,event.position)
		else:lift(event.index,event.position)
	elif event is InputEventScreenDrag:drag(event.index,event.position,event.relative)
	elif event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			mouse=event.pressed
			if mouse:
				if (mode in ESCORTS or mode in RIDES) and not w.guide.hits_button(event.position):
					finger=92
					pressed=event.position
					drag_size=.0
				else:press(92,event.position)
			else:
				if event.button_index==MOUSE_BUTTON_RIGHT:drag_size=INF
				lift(92,event.position)
		elif event is InputEventMouseMotion and mouse:drag(92,event.position,event.relative)
