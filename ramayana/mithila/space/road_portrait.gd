extends RefCounted

const PIGMENT := preload("res://mithila/space/road_portrait.gdshader")

static func paint(source: StandardMaterial3D, hair: bool, vertex_tone: bool) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = PIGMENT
	finish.set_shader_parameter("pigment", source.albedo_texture)
	finish.set_shader_parameter("hair", hair)
	finish.set_shader_parameter("vertex_tone", 1.0 if vertex_tone else 0.0)
	if source.normal_texture and not hair:
		finish.set_shader_parameter("relief", source.normal_texture)
		finish.set_shader_parameter("microrelief", 0.045 if vertex_tone else 0.022)
	return finish

static func fit(actor: Node3D, head: MeshInstance3D) -> void:
	head.material_override = paint(head.material_override as StandardMaterial3D, false, false)
	var hair_material: ShaderMaterial
	var gold_material: ShaderMaterial
	for piece: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		if piece == head or not piece.mesh:
			continue
		for index in piece.mesh.get_surface_count():
			var source := piece.get_active_material(index) as StandardMaterial3D
			if source == null:
				continue
			if source.resource_name == "Skin":
				piece.set_surface_override_material(index, paint(source, false, true))
			elif source.resource_name == "SweptHair":
				if hair_material == null:
					hair_material = paint(source, true, false)
				piece.set_surface_override_material(index, hair_material)
			elif source.resource_name == "KnotBinding":
				if gold_material == null:
					gold_material = ShaderMaterial.new()
					gold_material.shader = PIGMENT
					gold_material.set_shader_parameter("gold", true)
				piece.set_surface_override_material(index, gold_material)


static func seat_head(rig: Skeleton3D, head_index: int) -> void:
	# Assembly can finish between skeleton updates. Seat the portrait for its first frame.
	for socket: BoneAttachment3D in rig.find_children("*", "BoneAttachment3D", false, false):
		if socket.bone_name == "Head":
			socket.transform = rig.get_bone_global_pose(head_index)
			break
