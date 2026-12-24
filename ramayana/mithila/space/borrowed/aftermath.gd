extends RefCounted
const MOURNING=preload("res://mithila/space/borrowed/aftermath_mourning.gd")
const HOMES=preload("res://mithila/space/borrowed/aftermath_homes.gd")
const THRONE=preload("res://mithila/space/borrowed/aftermath_throne.gd")
var scene

func begin(journey,which:String) -> void:
	match which:
		"aftermath_brother","aftermath_queen","aftermath_rites","aftermath_linen","aftermath_south","aftermath_water":scene=MOURNING.new()
		"aftermath_names","aftermath_signs","aftermath_second","aftermath_doors":scene=HOMES.new()
		"aftermath_farewell","aftermath_vessel","aftermath_sea","aftermath_crown","aftermath_request":scene=THRONE.new()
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
