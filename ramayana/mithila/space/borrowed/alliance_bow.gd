extends RefCounted
# Shared by the seven salas and the second challenge. The line is fixed at
# release. A moving archer plants a foot before changing aim.
const ARROW=preload("res://scripts/arrow.gd")
var w
var stage:Node3D
var rig
var drawn:=false
var trigger:=false
var pull:=.0
var elapsed:=.0
var duration:=.0
var aim:=Vector3.ZERO
var flight
var start:=Vector3.ZERO
var tip:=Vector3.ZERO
var equipped:=false

func equip(journey,root:Node3D) -> void:
	w=journey
	rig=w.archery
	stage=root
	rig.cancel()
	rig.bow.show()
	rig.yaw=PI
	rig.release_time=-1.
	w.props.armoury.carried[0].hide()
	w.hero.travel_kit.draw_from_bag(true)
	equipped=true

func stow() -> void:
	if not equipped:return
	w.props.armoury.carried[0].show()
	w.hero.travel_kit.draw_from_bag(false)
	rig.bow.hide()
	rig.cancel()
	equipped=false

func draw() -> void:
	if drawn or flight:return
	drawn=true
	pull=.0
	w.director.audio.effect("bow-creak",-16.)

func cancel() -> void:
	if not equipped or flight:return
	drawn=false
	pull=.0
	rig.footing.clear()

func input(e,scene) -> bool:
	if not equipped or flight:return false
	if e is InputEventKey and e.pressed and e.keycode in [KEY_BACKSPACE,KEY_Z] or e is InputEventJoypadButton and e.button_index==JOY_BUTTON_Y and e.pressed:
		cancel()
		return true
	if e is InputEventJoypadMotion and e.axis==JOY_AXIS_TRIGGER_RIGHT:
		if e.axis_value>.56 and not trigger:
			trigger=true
			if w.director.profile.tap_draw:scene.act()
			else:draw()
		if e.axis_value<.24 and trigger:
			trigger=false
			if not w.director.profile.tap_draw and drawn:scene.act()
		return true
	return false

func pose(dt:float,point:Vector3,axis:float,bounds:Rect2) -> void:
	if not flight:
		aim=point
		if drawn:pull=minf(1.,pull+dt/.516)
		rig.footing.advance(w.hero,Vector3.RIGHT*axis*(1.372 if drawn else 2.18),dt,bounds,w.paths)
	rig.marks.assign([aim])
	rig.aim=rig.projected(0)
	rig.shoulder=w.view.camera.position
	rig.pull=pull
	rig.release_time=elapsed if flight else -1.
	rig.pose(dt)

func launch() -> void:
	start=rig.bow.to_global(rig.bow.nock)
	rig.origin=start
	duration=rig.solve(aim)
	flight=ARROW.new()
	stage.add_child(flight)
	flight.get_child(0).material_override=w.props.shafts
	flight.align_from(start,rig.velocity)
	tip=start+rig.velocity.normalized()*ARROW.LENGTH
	elapsed=.0
	rig.footing.clear()
	w.director.audio.effect("loose",-8.)

func advance(dt:float) -> bool:
	elapsed+=dt
	var t:=minf(elapsed,duration)
	var tangent:Vector3=(rig.velocity+rig.GRAVITY*t).normalized()
	tip=rig.position_at(t)
	flight.align_from(tip-tangent*ARROW.LENGTH,tangent)
	return elapsed>=duration

func reticle(g,open:bool) -> void:
	var p:Vector2=g.projected(aim)
	var r:float=g.size.y*lerpf(.064,.037,pull)
	var c:Color=g.GOLD if open and pull>=1. else g.CREAM
	g.draw_arc(p,r,.0,TAU,44,g.INK,5.4,true)
	g.draw_arc(p,r,.0,TAU,44,c,2.3,true)
	if open and pull>=1.:g.diamond(p,8.,g.GOLD)
