extends RefCounted

static func water(dusk:float) -> ShaderMaterial:
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/scenery/brook.gdshader")
	ink.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	ink.set_shader_parameter("silt",preload("res://mithila/space/art/river-stone.webp"))
	ink.set_shader_parameter("dusk",dusk)
	return ink

static func hedge(w,stage:Node3D,key:String,at:Vector3,yaw:=.0) -> void:
	var scenery=w.district.scenery
	scenery.prop(stage,key,at,yaw)
	scenery.prop(stage,key+"Leaves",at,yaw).material_override=w.props.leaves_in_view()
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	var foot:MeshInstance3D=scenery.prop(stage,key+"Shade",at,yaw)
	foot.material_override=shade
	foot.extra_cull_margin=1.83
