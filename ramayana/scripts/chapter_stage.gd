extends "res://scripts/stage.gd"

var figure_shadow:=preload("res://scripts/ground_shadow.gd").new()
var chapter_materials:=preload("res://scripts/chapter_light.gd").new()

func prepare_next() -> void:
	if build_phase==0:
		daylight=chapter_materials
	super.prepare_next()
	if build_phase==3:
		figure_shadow.bind(shadow,hero.rig,sun)
	elif build_phase==7:
		chapter_materials.detail(quality)

func apply_quality(value: int) -> void:
	super.apply_quality(value)
	# Both cast and contact shadows follow the pose in one floor draw.
	sun.shadow_enabled=false
	chapter_materials.detail(value)
