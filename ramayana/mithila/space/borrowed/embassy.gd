extends RefCounted
const WATCH=preload("res://mithila/space/borrowed/embassy_watch.gd")
const SUVELA=preload("res://mithila/space/borrowed/embassy_suvela.gd")
const PRINCE=preload("res://mithila/space/borrowed/embassy_prince.gd")
const COST=preload("res://mithila/space/borrowed/embassy_camp.gd")
var scene

func begin(journey,which:String) -> void:
	match which:
		"embassy_landing","embassy_scout","embassy_council","embassy_standards":scene=WATCH.new()
		"embassy_ascent","embassy_crown","embassy_wrestle","embassy_errand":scene=SUVELA.new()
		"embassy_approach","embassy_parley","embassy_grasp","embassy_roof","embassy_flight":scene=PRINCE.new()
		"embassy_rally","embassy_report","embassy_ready":scene=COST.new()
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
