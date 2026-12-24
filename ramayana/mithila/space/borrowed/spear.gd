extends RefCounted
const ROAD=preload("res://mithila/space/borrowed/spear_road.gd")
const CHARIOT=preload("res://mithila/space/borrowed/spear_chariot.gd")
const CARRY=preload("res://mithila/space/borrowed/spear_carry.gd")
var scene

func begin(journey,which:String) -> void:
	match which:
		"spear_word","spear_turn","spear_advance","spear_counter","spear_pair","spear_shadow":scene=ROAD.new()
		"spear_archer","spear_team","spear_triple","spear_shield":scene=CHARIOT.new()
		"spear_lift","spear_path","spear_carry","spear_pulse":scene=CARRY.new()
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

func alternate() -> void:scene.alternate()
func secondary() -> String:return scene.secondary()
