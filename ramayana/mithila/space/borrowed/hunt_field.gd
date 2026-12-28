extends RefCounted
# All handoffs below take place in world metres, independent of orbit yaw.
const ANIMAL=preload("res://mithila/space/kosala/chital.gd")
const SUN=preload("res://mithila/space/borrowed/hunt_gold.gdshader")
const TRACKS=preload("res://mithila/space/dandaka/tracking.gd")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
var w
var stage:Node3D
var base:=Vector3.ZERO
var mode:=""
var state:=""
var time:=.0
var playing:=false
var selected:=0
var mistakes:=0
var held:=false
var repeat:=.0
var label:=""
var caption:=""
var remaining:=.0
var moving_to:=Vector3.INF
var camera_cut:=true
var sun:=ShaderMaterial.new()
var choices:Array[Vector3]=[]

func begin(journey,which:String) -> void:
	w=journey
	base=w.tasks.base
	stage=w.tasks.stage
	mode=which
	w.tasks.keep_position=true
	w.hero.position=base
	w.hero.rotation.y=PI
	sun.shader=SUN
	setup()
	tick(.0,Vector2.ZERO)

func change(next:String,cut:=false) -> void:
	state=next
	time=.0
	remaining=.0
	repeat=.0
	moving_to=Vector3.INF
	camera_cut=cut

func say(speaker:String,words:String,span:=2.5) -> void:
	label=speaker
	caption=words
	remaining=w.director.audio.event_line(speaker,words,span)

func listen(actor,dt:float,at:Vector3,mood:="look") -> void:
	var delta:Vector3=at-actor.position
	actor.rotation.y=rotate_toward(actor.rotation.y,atan2(delta.x,delta.z),dt*4.72)
	actor.acting(actor.rest_clip,dt,w.clock,w.clock,{},.0,mood,at,true)

func move(actor,v:Vector3,dt:float,bounds:Rect2,at:=Vector3.INF) -> void:
	actor.walk(v,dt,bounds,w.clock,{},.0,at)
	if actor.step_side!="":w.director.audio.effect("leaf-step",-22. if actor==w.hero else -25.)

func walk(axis:Vector2,dt:float,speed:float,bounds:Rect2,look:=Vector3.INF) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.12:moving_to=Vector3.INF
	elif moving_to.is_finite():
		var delta:Vector3=moving_to-w.hero.position
		delta.y=.0
		wish=(delta*2.).limit_length(1.)
		if delta.length()<.1:moving_to=Vector3.INF
	playing=wish.length()>.1
	move(w.hero,wish*speed,dt,bounds,look)

func lens(eye:Vector3,at:Vector3,angle:float,dt:float) -> void:
	w.view.frame(eye,at,angle,dt,camera_cut)
	camera_cut=false

func stag(at:Vector3,angle:float,gold:=true) -> RefCounted:
	var deer:=ANIMAL.new()
	deer.build(w.props,stage,gold,1.086 if gold else .961,"chital",gold)
	deer.deer.position=at
	deer.deer.rotation.y=angle
	if gold:
		for part in [deer.body,deer.neck,deer.head,deer.tail,deer.horns]+deer.ears+deer.legs+deer.shins+deer.soles:
			part.material_override=sun
	return deer

func cursor(at:Vector3) -> Vector2:
	return w.view.camera.unproject_position(at)/Vector2(w.view.viewport.size)

func nearest(p:Vector2) -> int:
	var best:=INF
	var id:=0
	for i in choices.size():
		var d:=p.distance_squared_to(cursor(choices[i])*w.size)
		if d<best:
			best=d
			id=i
	return id

func cycle(axis:Vector2,n:int,dt:float) -> void:
	repeat-=dt
	if absf(axis.x)<.24:held=false
	elif absf(axis.x)>.4 and (not held or repeat<=.0):
		selected=posmod(selected+signi(roundi(axis.x*2.)),n)
		repeat=.49
		held=true

func ring(g,at:Vector3,r:float,tint:Color,active:=true) -> void:
	var p:Vector2=g.projected(at)
	g.draw_arc(p,r,.0,TAU,40,g.INK,5.2 if active else 3.2,true)
	g.draw_arc(p,r,.0,TAU,40,tint,2.64 if active else 1.51,true)

func tick(dt:float,axis:Vector2) -> void:
	time+=dt
	remaining-=dt
	update(dt,axis)

func draw(g) -> void:
	overlay(g)
	if remaining>.0:g.speech(label,caption)

func sample(data:Dictionary) -> void:
	data.state=state
	data.time=time
	data.pick=selected
	data.misses=mistakes
	data.points=[]
	for mark in choices:
		var p:=cursor(mark)
		data.points.append([p.x,p.y])
	report(data)

func event(_e) -> bool:return false
func release() -> void:moving_to=Vector3.INF
func end() -> void:pass
func setup() -> void:pass
func update(_dt:float,_axis:Vector2) -> void:pass
func overlay(_g) -> void:pass
func report(_data:Dictionary) -> void:pass
