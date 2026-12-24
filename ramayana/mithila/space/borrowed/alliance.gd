extends RefCounted
const PACT=preload("res://mithila/space/borrowed/alliance_pact.gd")
const DUEL=preload("res://mithila/space/borrowed/alliance_duel.gd")
const COURT=preload("res://mithila/space/borrowed/alliance_family.gd")
var scene

func begin(journey,which:String) -> void:
	match which:
		"alliance_fire","alliance_jewels","alliance_cave","alliance_salas":scene=PACT.new()
		"alliance_clash","alliance_mark","alliance_warning","alliance_arrow":scene=DUEL.new()
		"alliance_question","alliance_kin","alliance_rites","alliance_river":scene=COURT.new()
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
