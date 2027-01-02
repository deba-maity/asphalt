extends "res://mithila/space/kosala/actions.gd"

# All later campaign objectives use the same input, checkpoint and release
# contract. A performer may leave a new position on the path when needed.
const FIELD_LIGHT=preload("res://mithila/space/borrowed/armyline.gd")
var age:=.0
var stage:Node3D
var base:=Vector3.ZERO
var driver
var done:=false
var previous:Dictionary={}
var prior_clearing:=Vector4.ZERO
var masked:=false
var exterior: Array[GeometryInstance3D] = []
var opening_choices:={}
var opening_history:=[]
var keep_position:=false
var recent:=.0
var freeze:=false
var bar:=false
# Keep references to the packed scenes only for the current location.
# The council and the family scenes use the same models in new poses.
var returning_cast:Array[PackedScene]=[]
const RETURNING:={
	"tara":["Tara","Angada","Vali","Sugriva"]
}

func setup(journey) -> void:
	w=journey
	returning_cast.clear()
	if not OS.has_feature("web") and not w.one_moment:
		for key:String in RETURNING.get(w.area,[]):
			var file:String=preload("res://mithila/space/company/library.gd").MODELS+key+".scn"
			if ResourceLoader.exists(file):
				var packed:=load(file) as PackedScene
				if packed:returning_cast.append(packed)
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
	opening_choices=w.chosen.duplicate(true)
	opening_history=w.solved_here.get("history",[]).duplicate(true)
	freeze=bool(w.target.get("film",false))
	base=w.place(w.target_point)
	stage=Node3D.new()
	stage.name="Encounter_"+which
	# Raised ocean stages use the same low cloud bank as the location.
	if w.district.cloud_depth:stage.set_meta("cloud_depth",w.district.cloud_depth)
	# Keep the set's already staged mesh library with this encounter.
	# Shared architecture builders receive only the stage.
	if not w.district.scenery.meshes.is_empty():
		stage.set_meta("location_scenery",w.district.scenery)
		if w.district.scenery.meshes.has("PlainSprays"):
			stage.set_meta("field_canopy",w.district.terraces.grove.canopy)
	var sward=w.district.sward
	if sward.active:
		var patch:=Vector4.ZERO
		if which in ["aftermath_names","aftermath_signs","aftermath_second","aftermath_doors","aftermath_crown","homecoming_avenue","homecoming_lamp","homecoming_choice","testimony_gate","assembly_procession","testimony_words","testimony_reply","testimony_gods","testimony_agni","testimony_oath"] or which.begins_with("cloudroad_") or which.begins_with("wheelhunt_"):
			patch=Vector4(0.,0.,70.,98.)
		elif w.area=="sampati":
			patch=Vector4(-25.48,37.14,9.34,7.16)
		elif which in ["matanga_altars","matanga_release","kings_sun","night_heal","night_hill",
				"mirage_news","mirage_support","mirage_doubt","mirage_uncle","nik_embrace"]:
			patch=Vector4(base.x,base.z,3.45,3.17)
		elif which in ["spear_pulse","spear_lift","spear_carry"]:
			patch=Vector4(0.,-15.771,3.32,5.881)
		if patch.z>0.:
			masked=true
			var prior=sward.material.get_shader_parameter("clearing")
			prior_clearing=prior if prior is Vector4 else Vector4.ZERO
			sward.material.set_shader_parameter("clearing",patch)
	if which in ["giant_wake","giant_weight","giant_grief","embassy_parley","embassy_grasp",
			"court_audience","court_message","court_intercede","court_sentence","refuge_brothers",
			"nik_lanka","night_above","testimony_agni","testimony_gods","testimony_oath","kings_agastya"]:
		# These halls have their own floors. Keep the outdoor grass and
		# trees out of the performers' silhouettes until the return cut.
		for item in w.district.root.get_children():
			var surf:bool=which=="refuge_brothers" and item is MeshInstance3D and item.material_override==w.district.water
			if (item is MultiMeshInstance3D or surf) and item.visible:
				exterior.append(item)
				item.hide()
	w.district.root.add_child(stage)
	previous.clear()
	for id in w.view.actors:
		var actor=w.view.actors[id]
		previous[id]=[actor.transform,actor.visible,actor.walk_clearance]
		actor.stop()
	var source:String=w.target.get("script",which.get_slice("_",0))
	driver=load("res://mithila/space/borrowed/"+source+".gd").new()
	driver.begin(w,which)
	if is_instance_valid(stage):FIELD_LIGHT.light(stage)

func complete() -> void:
	done=true

func finish() -> void:
	# A replay or a final encounter cuts straight to black. Keep its cast
	# and lens for the fade instead of revealing the travelling party at
	# the checkpoint. A following passage still needs the party restored.
	if (w.one_moment or w.leg+1>=w.rows.size()) and w.target.get("after",[]).is_empty():
		w.director.audio.finish_line()
		release()
		w.complete_objective()
		return
	clear_encounter(true)
	w.resolve()

func can_restart_here() -> bool:
	# Walk-up objectives, exchanges and films still start from the
	# route checkpoint. Direct activities own the whole interval.
	return w.phase=="activity" and driver!=null and not done and not w.show_map and w.target.get("direct",false) and not w.target.get("film",false) and mode==w.target.task

func restart_here() -> void:
	var which:=mode
	release()
	w.director.audio.finish_line()
	w.director.audio.clear_effects()
	clear_encounter(false)
	w.chosen=opening_choices.duplicate(true)
	w.solved_here.history=opening_history.duplicate(true)
	w.manual_move=Vector2.ZERO
	w.press_at=Vector2.INF
	w.interact_lock=.24
	w.view.touch_axes=Vector2.ZERO
	w.view.move_finger=-1
	w.view.hold()
	start(which)
	w.guide.refresh()

# Some performances hold their own scene controller, which points
# back to the performance. End them also when a player leaves mid-scene.
# A performer can play a different part in each encounter. Bind voice by
# role while the costume is on, including on a retry or a direct replay.
var original_roles:={}

func speak_as(person,role:String) -> void:
	if not is_instance_valid(person) or not "speaking_as" in person:return
	var name:=role.to_lower()
	if name.is_empty() or name=="narrator" or person.speaking_as==name:return
	if not original_roles.has(person):original_roles[person]=person.speaking_as
	person.speaking_as=name

func retire_driver() -> void:
	if driver==null:return
	w.director.audio.finish_line()
	var activity=driver
	driver=null
	activity.end()
	for person in original_roles:
		if is_instance_valid(person):person.speaking_as=original_roles[person]
	original_roles.clear()

func clear_encounter(completed:bool) -> void:
	retire_driver()
	for item in exterior:
		if is_instance_valid(item):item.show()
	exterior.clear()
	if masked:
		w.district.sward.material.set_shader_parameter("clearing",prior_clearing)
		masked=false
	var pos:Vector3=w.hero.position
	for id in previous:
		var actor=w.view.actors[id]
		actor.stop()
		actor.transform=previous[id][0]
		actor.visible=previous[id][1] and not (completed and w.target.get("hide_end",false))
		actor.walk_clearance=previous[id][2]
	if completed and keep_position and w.paths.clear_floor(Vector2(pos.x,pos.z)):w.hero.position=pos
	if is_instance_valid(stage):
		FIELD_LIGHT.retire(stage)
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
		# The visible secondary prompt is B. Keep the original X shortcut.
		if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_X]:
			w.roll()
			w.get_viewport().set_input_as_handled()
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
			# An explicit order takes priority over the movement stick on
			# either side. Only the drawn targets claim the finger.
			if w.interact_lock<=.0 and driver.has_method("command_at"):
				var button:Rect2=driver.command_at(event.position)
				if button.has_area():
					recent=.52
					driver.point(button.get_center())
					w.get_viewport().set_input_as_handled()
					return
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
