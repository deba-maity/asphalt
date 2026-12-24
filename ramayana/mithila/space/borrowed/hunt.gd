extends RefCounted
# A single checkpoint per discovery. A rushed approach, a wrong turn or an
# early shot changes this encounter, never earlier discoveries in the grove.
const GROVE=preload("res://mithila/space/borrowed/hunt_grove.gd")
const TRAIL=preload("res://mithila/space/borrowed/hunt_trail.gd")
const SHOT=preload("res://mithila/space/borrowed/hunt_shot.gd")
const CRY=preload("res://mithila/space/borrowed/hunt_cry.gd")
var scene
var flowers=preload("res://mithila/space/borrowed/hunt_flowers.gd")
var ribbon:Node3D

func begin(journey,which:String) -> void:
	match which:
		"hunt_bloom":scene=preload("res://mithila/space/borrowed/hunt_bloom.gd").new()
		"hunt_bank":scene=preload("res://mithila/space/borrowed/hunt_bank.gd").new()
		"hunt_glint","hunt_depart":scene=GROVE.new()
		"hunt_listen","hunt_ripple","hunt_prints":scene=TRAIL.new()
		"hunt_stalk","hunt_turn":scene=preload("res://mithila/space/borrowed/hunt_stalk.gd").new()
		"hunt_shot":scene=SHOT.new()
		"hunt_guard":scene=preload("res://mithila/space/borrowed/hunt_guard.gd").new()
		"hunt_echo","hunt_leave":scene=CRY.new()
	scene.begin(journey,which)
	if which!="hunt_bloom" and journey.view.lead=="sita":ribbon=flowers.put_on(journey,journey.tasks.stage)

func tick(dt:float,axis:Vector2) -> void:
	scene.tick(dt,axis)
	if ribbon:flowers.follow(scene.w,ribbon)

func secondary() -> String:return scene.secondary() if scene.has_method("secondary") else ""
func alternate() -> void:
	if scene.has_method("alternate"):scene.alternate()
	else:scene.act()
func act() -> void:scene.act()
func prompt() -> String:return scene.prompt()
func advice() -> String:return scene.advice()
func draw(g) -> void:scene.draw(g)
func point(p:Vector2) -> void:scene.point(p)
func event(e) -> bool:return scene.event(e)
func in_play() -> bool:return scene.playing
func release() -> void:scene.release()
func sample(data:Dictionary) -> void:scene.sample(data)
func end() -> void:scene.end()
