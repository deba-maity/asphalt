extends RefCounted

# The assembled wall carries the furnishings through the build, scene
# changes and reloads. No new props on the porch where the seat is moved.
static func room(w,wall:Node3D) -> void:
	var house=w.district.scenery
	house.prop(wall,"ReedRoom",Vector3.ZERO)
	house.prop(wall,"FiveLeaves",Vector3.ZERO)
	# Reuse the exact textile on the seat, including the saved panel index.
	if not w.chosen.has("thread"):return
	var cloth:MeshInstance3D=house.prop(wall,"WeddingThread",Vector3.ZERO)
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://mithila/space/scenery/keepsake.gdshader")
	paint.set_shader_parameter("brocade",preload("res://mithila/space/dandaka/dandaka-thread.webp"))
	paint.set_shader_parameter("dusk",w.view.pigments.sunset)
	paint.set_shader_parameter("chosen",float(clampi(int(w.chosen.thread),0,2)))
	cloth.material_override=paint
	cloth.visibility_range_end=27.
