extends RefCounted

# Normal has one opaque/cutout surface program. Texture, skin relief, dye, and baked
# occlusion stay independent. High and Extreme restore the original Godot materials.
const PROGRAM:=preload("res://sets/daylight.gdshader")
var surfaces: Array=[]
var materials: Dictionary={}
var stage_id:=""
var source_direction:=Vector3.UP

func inspect(stage: Node3D,sun: DirectionalLight3D,location: String="") -> void:
	stage_id=location if not location.is_empty() else stage.stage_id
	source_direction=sun.global_basis.z.normalized()
	for item: GeometryInstance3D in stage.find_children("*","GeometryInstance3D",true,false):
		if item.material_override:
			remember(item,-1,item.material_override,item.material_override)
		elif item is MeshInstance3D and item.mesh:
			for i in item.mesh.get_surface_count():
				remember(item,i,item.get_surface_override_material(i),item.get_active_material(i))
		elif item is MultiMeshInstance3D and item.multimesh and item.multimesh.mesh:
			var mesh: Mesh=item.multimesh.mesh
			if mesh.get_surface_count()==1: remember(item,-1,null,mesh.surface_get_material(0))

func remember(item: GeometryInstance3D,surface: int,original: Material,source: Material) -> void:
	var material:=source as StandardMaterial3D
	if material==null or material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED: return
	if material.transparency not in [BaseMaterial3D.TRANSPARENCY_DISABLED,BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]: return
	var character_fill:=stage_id=="roof" and (item.layers & 2)!=0
	var key:=material.get_instance_id()*2+int(character_fill)
	if not materials.has(key):
		var cheap:=ShaderMaterial.new()
		cheap.shader=surface_shader(material)
		cheap.set_shader_parameter("dye",material.albedo_color)
		cheap.set_shader_parameter("pigment",material.albedo_texture)
		cheap.set_shader_parameter("metallic",material.metallic)
		cheap.set_shader_parameter("roughness",material.roughness)
		cheap.set_shader_parameter("vertex_pigment",material.vertex_color_use_as_albedo)
		cheap.set_shader_parameter("uv_transform",Vector4(material.uv1_scale.x,material.uv1_scale.y,material.uv1_offset.x,material.uv1_offset.y))
		if material.normal_enabled and material.normal_texture:
			cheap.set_shader_parameter("relief",material.normal_texture)
			cheap.set_shader_parameter("relief_strength",material.normal_scale)
		if material.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			cheap.set_shader_parameter("cutoff",material.alpha_scissor_threshold)
		if material.emission_enabled:
			cheap.set_shader_parameter("emitted",material.emission*material.emission_energy_multiplier)
			cheap.set_shader_parameter("emission_mask",material.emission_texture)
		cheap.set_shader_parameter("key_direction",source_direction)
		if stage_id=="roof":
			cheap.set_shader_parameter("key_rgb",Vector3(.70,.45,.31))
			cheap.set_shader_parameter("firelight_amount",.052)
			cheap.set_shader_parameter("sky_rgb",Vector3(.48,.46,.50))
			if character_fill:
				cheap.set_shader_parameter("fill_direction",Basis.from_euler(Vector3(deg_to_rad(-34.),deg_to_rad(27.),0.)).z)
				cheap.set_shader_parameter("fill_rgb",Vector3(.40,.48,.57))
		elif stage_id in ["forest-film","palace-film"]:
			var palace:=stage_id=="palace-film"
			cheap.set_shader_parameter("key_rgb",Vector3(.70,.55,.40) if palace else Vector3(.68,.62,.50))
			cheap.set_shader_parameter("sky_rgb",Vector3(.51,.47,.44) if palace else Vector3(.50,.54,.53))
			cheap.set_shader_parameter("fill_direction",Basis.from_euler(Vector3(deg_to_rad(-30.),deg_to_rad(144.),0.)).z)
			cheap.set_shader_parameter("fill_rgb",Vector3(.17,.13,.095) if palace else Vector3(.13,.16,.17))
		elif stage_id=="lift":
			cheap.set_shader_parameter("key_rgb",Vector3(.73,.65,.50))
			cheap.set_shader_parameter("sky_rgb",Vector3(.52,.51,.48))
		finish_material(cheap,material,item)
		materials[key]=cheap
	surfaces.append([item,surface,original,materials[key]])

func select(normal: bool) -> void:
	for surface: Array in surfaces:
		var item:=surface[0] as GeometryInstance3D
		if not is_instance_valid(item): continue
		var value: Material=surface[3] if normal else surface[2]
		if surface[1]==-1: item.material_override=value
		else: (item as MeshInstance3D).set_surface_override_material(surface[1],value)

func surface_shader(_source: StandardMaterial3D) -> Shader:
	return PROGRAM

func finish_material(_target: ShaderMaterial,_source: StandardMaterial3D,_item: GeometryInstance3D) -> void:
	pass
