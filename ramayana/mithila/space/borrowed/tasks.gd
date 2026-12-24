extends "res://mithila/space/kosala/actions.gd"

# All later campaign objectives use the same input, checkpoint and release
# contract. A performer may leave a new position on the path when needed.
var age:=.0
var stage:Node3D
var base:=Vector3.ZERO
var driver
var done:=false
var previous:Dictionary={}
var keep_position:=false
var recent:=.0
var freeze:=false
var bar:=false

func setup(journey) -> void:
	w=journey
	if w.area=="falsepath" or w.segment.get("bow",false):
		var rig=w.archery
		rig.w=w
		rig.hero=w.hero
		if not w.hero.player.has_animation_library("range"):
			w.hero.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
		rig.bow=preload("res://scripts/bow.gd").new()
		w.hero.rig.add_child(rig.bow)
		rig.bow.hide()
		w.props.dress_bow(rig.bow)
		rig.shaft_ink=w.props.shafts

func start(which:String) -> void:
	release()
	w.view.hold()
	w.view.resume_render()
	w.view.manual_camera=false
	w.toast_clock=.0
	w.steer_to.clear()
	age=.0
	done=false
	keep_position=false
	recent=.0
	mode=which
	freeze=bool(w.target.get("film",false))
	base=w.place(w.target_point)
	stage=Node3D.new()
	stage.name="Encounter_"+which
	w.district.root.add_child(stage)
	previous.clear()
	for id in w.view.actors:
		var actor=w.view.actors[id]
		previous[id]=[actor.transform,actor.visible,actor.walk_clearance]
		actor.stop()
	var source:String=w.target.get("script",which.get_slice("_",0))
	driver=load("res://mithila/space/borrowed/"+source+".gd").new()
	driver.begin(w,which)

func complete() -> void:
	done=true

func finish() -> void:
	var activity=driver
	driver=null
	activity.end()
	var pos:Vector3=w.hero.position
	for id in previous:
		var actor=w.view.actors[id]
		actor.stop()
		actor.transform=previous[id][0]
		actor.visible=previous[id][1] and not w.target.get("hide_end",false)
		actor.walk_clearance=previous[id][2]
	if keep_position and w.paths.clear_floor(Vector2(pos.x,pos.z)):w.hero.position=pos
	if is_instance_valid(stage):
		stage.hide()
		stage.queue_free()
	stage=null
	previous.clear()
	if w.archery.bow:w.archery.bow.hide()
	release()
	mode=""
	w.view.manual_camera=false
	w.view.has_shown=false
	w.view.recenter()
	w.view.frame_orbit(w.hero.position,.0,true)
	w.resolve()

func tick(dt:float) -> void:
	if not driver:return
	if done:
		finish()
		return
	var raw:Vector2=w.manual_move if w.test_move else w.view.movement()
	age+=dt
	recent=maxf(.0,recent-dt)
	if freeze:w.director.directed_seconds+=dt
	elif raw.length()>.08 or recent>.0 or driver.has_method("in_play") and driver.in_play():
		w.director.played_seconds+=dt
	driver.tick(dt,raw)
	if done:finish()

func act() -> void:
	if not driver or done or w.interact_lock>.0:return
	recent=.52
	driver.act()

func handle(event:InputEvent) -> void:
	if not driver or done:return
	w.guide.input_device(event)
	if driver.has_method("event") and driver.event(event):return
	if driver.has_method("alternate"):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R:
			w.roll()
			w.get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X:
			w.roll()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER,KEY_E,KEY_SPACE] or (freeze and event.keycode==KEY_F):
			act()
			w.get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_A:act()
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if not w.guide.hits_button(event.position) and w.interact_lock<=.0:
			recent=.52
			driver.point(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if w.guide.hits_button(event.position):return
			if not freeze and w.director.profile.stick_side(event.position,w.size) and w.view.move_finger<0:
				w.view.move_finger=event.index
				w.view.touch_origin=event.position
			elif w.interact_lock<=.0:
				recent=.52
				driver.point(event.position)
		elif w.view.move_finger==event.index:release()
	elif event is InputEventScreenDrag and w.view.move_finger==event.index:
		w.view.touch_axes=((event.position-w.view.touch_origin)/83.).limit_length(1.)

func release() -> void:
	super.release()
	if driver and driver.has_method("release"):driver.release()

func sample(data:Dictionary) -> void:
	var packet:={"mode":mode,"age":age,"complete":done}
	if driver:driver.sample(packet)
	data.activity=packet

func can_crouch() -> bool:return false
func offer_warning() -> bool:return false
