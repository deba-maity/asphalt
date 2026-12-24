extends RefCounted
const RIDGE=preload("res://mithila/space/borrowed/search_pass.gd")
const BIRDS=preload("res://mithila/space/borrowed/search_wings.gd")
const CAVE=preload("res://mithila/space/borrowed/search_cavern.gd")
const GROVE=preload("res://mithila/space/borrowed/search_refuge.gd")
const SEA=preload("res://mithila/space/borrowed/search_headland.gd")
var scene

func begin(journey,which:String) -> void:
	match which:
		"search_scout","search_crossing","search_signals","search_vine":scene=RIDGE.new()
		"search_wings":scene=BIRDS.new()
		"search_chain","search_echo","search_rift","search_lamps":scene=CAVE.new()
		"search_sanctuary","search_rest","search_errand","search_eyes":scene=GROVE.new()
		"search_shore","search_counsel":scene=SEA.new()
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
