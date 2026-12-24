extends RefCounted
const KING=preload("res://mithila/space/borrowed/giant_king.gd")
const WAKE=preload("res://mithila/space/borrowed/giant_wake.gd")
const FRACTURE=preload("res://mithila/space/borrowed/giant_fracture.gd")
const RESCUE=preload("res://mithila/space/borrowed/giant_rescue.gd")
const LAST=preload("res://mithila/space/borrowed/giant_last.gd")
const SONS=preload("res://mithila/space/borrowed/giant_sons.gd")
var scene

func begin(journey,which:String) -> void:
	match which:
		"giant_advance","giant_challenge","giant_mercy":scene=KING.new()
		"giant_wake","giant_weight","giant_counsel","giant_armour":scene=WAKE.new()
		"giant_rally","giant_fault","giant_recover","giant_stand":scene=FRACTURE.new()
		"giant_boulder","giant_spike","giant_shoulder","giant_escape":scene=RESCUE.new()
		"giant_deflect","giant_peak","giant_climb","giant_storm","giant_fallen":scene=LAST.new()
		"giant_grief","giant_remnant","giant_armoured","giant_wind","giant_cloud","giant_silence":scene=SONS.new()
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
