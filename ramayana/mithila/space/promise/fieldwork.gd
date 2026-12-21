extends RefCounted
# The river targets, swinging frame, bow and loose arrows share one finish.
# Keeping the same material during the draw avoids compiling separate
# forward lighting passes on the first sight of the bow in WebGL.
static func paint(sunset:float)->ShaderMaterial:
	var shafts:=ShaderMaterial.new()
	shafts.shader=preload("res://mithila/space/kosala/archer.gdshader")
	shafts.set_shader_parameter("dusk",sunset)
	shafts.set_shader_parameter("grain",preload("res://actors/bow-laminate.webp"))
	shafts.set_shader_parameter("leather",preload("res://actors/bow-grip.webp"))
	return shafts

static func dress_bow(bow,shafts:ShaderMaterial) -> void:
	# A released arrow uses the same ink as the arrow on the string.
	for i in 3:
		var ink:ShaderMaterial=shafts.duplicate()
		ink.set_shader_parameter("surface_kind",i+1)
		var parts:Array=bow.wood if i==0 else [bow.grip_wrap] if i==1 else bow.cord
		for part_mesh:MeshInstance3D in parts:part_mesh.material_override=ink
	bow.arrow.get_child(0).material_override=shafts
