extends RefCounted
const GROVE=preload("res://mithila/space/borrowed/court_orchard.gd")
const CAPTURE=preload("res://mithila/space/borrowed/court_capture.gd")
const AUDIENCE=preload("res://mithila/space/borrowed/court_hall.gd")
var scene

func begin(journey,which:String) -> void:
	match which:
		"court_tree","court_orchard","court_gate","court_guard":scene=GROVE.new()
		"court_aksha","court_indrajit","court_snare","court_bonds":scene=CAPTURE.new()
		"court_audience","court_message","court_intercede","court_sentence":scene=AUDIENCE.new()
	scene.begin(journey,which)

func tick(dt:float,axis:Vector2) -> void:scene.tick(dt,axis)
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
