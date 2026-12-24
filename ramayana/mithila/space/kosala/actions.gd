extends RefCounted
const RIDES:=["drive","decoy","ford","raft","boat","haul","wagon","barge"]
const FOOD:=["hunt","gather"]
const WITH_BHARATA:=["halt","grass","disarm"]
const ESCORTS:=["guide","procession","quiet","herd"]
const COTTAGE:=["posts","frame","cover","roof"]
const YAMUNA:=["vine","haul","raft"]
const THROUGH=preload("res://mithila/space/kosala/through_crowd.gd")
var office
var street_exit
var joinery
var riverwork
var brother
var w
var ride:=preload("res://mithila/space/kosala/passage.gd").new()
var lookout:=preload("res://mithila/space/kosala/lookout.gd").new()
var escort:=preload("res://mithila/space/kosala/escort.gd").new()
var work:=preload("res://mithila/space/kosala/work.gd").new()
var hunt:=preload("res://mithila/space/kosala/hunt.gd").new()
var figs:=preload("res://mithila/space/kosala/orchard.gd").new()
var meal
var rescue
var settlement
var crow
var choice
var bharata
var approach:Transform3D
var mode:=""
var finger:=-1
var pressed:=Vector2.ZERO
var mouse:=false
var drag_size:=.0
var preparing:=false
var moved:=false
var patient:=false

# Change the wind-up only. Player movement, airborne arrows, recovery and
# contacts keep their original timing so a learner can still practise them.
func warning(dt:float,progress:float) -> float:
	return dt*lerpf(.582,1.,smoothstep(.37,.537,progress)) if patient else dt

func offer_warning() -> bool:
	if mode=="rescue":return rescue.state in ["cross","drive","cover"] and (patient or rescue.misses>0)
	if mode=="settlement":return settlement.state in ["guard","households","advance","shoot","ride"] and (patient or settlement.missed>0)
	return false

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
	if mode in COTTAGE:
		joinery=preload("res://mithila/space/kosala/joinery.gd").new()
		joinery.begin(w,mode)
	elif mode in YAMUNA:
		riverwork=preload("res://mithila/space/kosala/riverwork.gd").new()
		if w.chosen.get("riverwork",{}).get("state","")=="afloat" and mode!="vine":
			riverwork.resume_river(w,mode)
		else:
			preparing=mode!="vine"
			riverwork.begin(w,mode)
	elif mode in FOOD:
		approach=w.hero.transform
		meal=hunt if mode=="hunt" else figs
		meal.start(w)
	elif mode in WITH_BHARATA:
		bharata=preload("res://mithila/space/kosala/bharata.gd").new()
		bharata.start(w,mode)
	elif mode in ["mercy","offer"]:
		brother=preload("res://mithila/space/kosala/brother.gd").new()
		brother.begin(w,mode)
	elif mode=="lower":w.props.ridge.climb.wait_for_bow()
	elif mode in ["downwind","provisions"]:
		choice=preload("res://mithila/space/kosala/choices.gd").new()
		choice.begin(w,mode)
	elif mode in ["witness","shares"]:
		office=preload("res://mithila/space/kosala/first_order.gd").new()
		office.begin(w,mode)
	elif mode=="street_exit":
		street_exit=THROUGH.new()
		street_exit.begin(w)
	elif mode=="crow":
		crow=preload("res://mithila/space/kosala/crow.gd").new()
		crow.begin(w)
	elif mode=="settlement":
		settlement=preload("res://mithila/space/kosala/settlement.gd").new()
		settlement.begin(w)
	elif mode=="rescue":
		rescue=preload("res://mithila/space/kosala/rescue.gd").new()
		rescue.begin(w)
	elif mode=="herd":w.props.herd.start()
	elif mode in ESCORTS:escort.start(mode)
	elif mode=="view":lookout.start(w)
	elif mode in RIDES:ride.start(w,mode)
	else:work.start(mode)

func tick(dt:float) -> void:
	var raw:Vector2=w.manual_move if w.test_move else w.view.movement()
	var done:=false
	if raw.length()>.08:moved=true
	if mode=="street_exit":
		if street_exit.tick(dt,raw):
			release()
			mode=""
			w.start_passage("wheels")
		return
	if mode in ["crow","downwind","provisions","witness","shares"]:
		var current=crow if mode=="crow" else office if mode in ["witness","shares"] else choice
		if current.tick(dt,raw):
			release()
			mode=""
			w.phase="roam"
			w.advance_after()
		return
	if mode=="settlement":
		if settlement.tick(dt,raw):
			release()
			mode=""
			if w.opening_defence:
				# Settlement.tick has already saved the outcome, including
				# potters_safe. Demand the balcony from that exact checkpoint.
				w.ready_to_play=false
				w.director.enter.call_deferred("ayodhya")
			else:w.start_passage("home")
		return
	if mode in ["lower","rescue","mercy","offer"] or mode in WITH_BHARATA:
		if mode in WITH_BHARATA:done=bharata.tick(dt,raw)
		elif mode in ["mercy","offer"]:done=brother.tick(dt,raw)
		else:done=rescue.tick(dt,raw) if mode=="rescue" else w.props.ridge.climb.steady(dt)
		if done:
			release()
			mode=""
			w.finish_insert()
		return
	if mode in YAMUNA and (preparing or mode=="vine"):done=riverwork.step(dt,raw)
	elif mode in COTTAGE:done=joinery.step(dt,raw)
	elif mode in FOOD:done=meal.step(dt,raw)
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
	elif mode in WITH_BHARATA:bharata.act()
	elif mode in ["mercy","offer"]:brother.act()
	elif mode=="lower":w.props.ridge.climb.lower()
	elif mode=="rescue":rescue.act()
	elif mode=="settlement":settlement.act()
	elif mode=="crow":crow.act()
	elif mode=="street_exit":street_exit.act()
	elif mode in COTTAGE:joinery.act()
	elif mode in YAMUNA and (preparing or mode=="vine"):riverwork.act()
	elif mode in ["witness","shares"]:office.act()
	elif mode in ["downwind","provisions"]:choice.act()
	elif mode in RIDES and not preparing:
		ride.restart()
		w.interact_lock=.34
	elif mode in ESCORTS:
		w.view.recenter()
	elif (mode=="rejoin" or preparing or mode in work.BUILD) and work.elapsed>.37:
		work.elapsed=work.length

func press(id:int,p:Vector2) -> void:
	if w.guide.hits_button(p):return
	if mode not in ["view","grass"] and w.director.profile.stick_side(p,w.size):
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
		elif mode=="grass":bharata.select(where,false)
		elif mode in ESCORTS:w.view.look(delta)
		elif mode in RIDES and not preparing:ride.look(delta)

func lift(id:int,pos:Vector2) -> void:
	if id==w.view.move_finger:
		w.view.touch_axes=Vector2.ZERO
		w.view.move_finger=-1
	if id==finger:
		finger=-1
		if drag_size<12. and not w.guide.hits_button(pos):
			if mode=="view" or mode=="lower":act()
			elif mode=="grass":bharata.select(pos,true)
			elif mode in ESCORTS:w.move_to_screen(pos)

func can_crouch() -> bool:
	return mode=="quiet" or mode=="hunt" and hunt.state=="trail"

func change_height() -> void:
	if can_crouch():w.hero.mobility.toggle(w.hero)

func handle(event:InputEvent) -> void:
	if mode=="grass" and event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			bharata.choose(0 if event.button_index==JOY_BUTTON_DPAD_LEFT else 1)
			return
	if can_crouch() and (event is InputEventKey and event.keycode==KEY_C or event is InputEventJoypadButton and event.button_index==JOY_BUTTON_LEFT_SHOULDER):
		if event.pressed and not event.is_echo():change_height()
		return
	if mode=="crow" and crow.handle(event):return
	if mode=="settlement" and settlement.state in ["advance","households"] or mode=="rescue" and rescue and rescue.state=="path" or mode=="raft" and not preparing:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R or event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B:
			w.roll()
			return
	if mode=="settlement" and settlement.state=="shoot":
		settlement.shooter.handle(event)
		return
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
