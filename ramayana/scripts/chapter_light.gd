extends "res://scripts/daylight.gd"

const OPAQUE := preload("res://sets/chapter-opaque.gdshader")
const LEAVES := preload("res://sets/chapter-leaves.gdshader")

func surface_shader(source: StandardMaterial3D) -> Shader:
	return LEAVES if source.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else OPAQUE

func finish_material(target: ShaderMaterial, source: StandardMaterial3D, item: GeometryInstance3D) -> void:
	var court := stage_id in ["lift","palace-film"]
	target.set_shader_parameter("key_rgb",Vector3(.87,.74,.55) if court else Vector3(.80,.74,.54))
	target.set_shader_parameter("sky_rgb",Vector3(.62,.57,.57) if court else Vector3(.54,.62,.65))
	target.set_shader_parameter("fill_rgb",Vector3(.22,.16,.12) if court else Vector3(.13,.20,.22))
	var vegetation := item is MultiMeshInstance3D and source.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	target.set_shader_parameter("wind",.038 if vegetation else 0.)
	target.set_shader_parameter("ink",.28 if vegetation else .64)
	var surface:=source.resource_name
	if stage_id=="hunt":
		target.set_shader_parameter("forest_light",true)
		target.set_shader_parameter("canopy_light",load("res://sets/grove-light.webp"))
		target.set_shader_parameter("thin_leaf",surface in ["LeafSprays","fern_02","shrub_02"])
	var close_face:=str(item.name).begins_with("WayfarerFace") or str(item.name).begins_with("Portrait")
	var flesh:=surface=="Skin" or close_face
	if flesh:
		target.set_shader_parameter("skin_wrap",1.)
		target.set_shader_parameter("portrait",close_face)
	elif surface in ["Drape","Indigo","Saffron","Choli","WovenGold","WovenBorder","JourneyBrocade"]:
		target.set_shader_parameter("woven",1.)

func detail(quality: int) -> void:
	for material: ShaderMaterial in materials.values():
		material.set_shader_parameter("fine_light",quality*.5)

func select(_normal: bool) -> void:
	super.select(true)
