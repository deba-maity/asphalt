extends RefCounted

# Both representations use the same skeleton, pose and attachments. The field mesh merges all fabrics
# into one skinned surface so a tracking shot never pays for separate skinning passes on each garment.
var full: MeshInstance3D
var light: MeshInstance3D
var near:=true
var chosen:=false

func attach(piece: MeshInstance3D,mesh: Mesh,atlas: Texture2D=null,rows: int=2) -> void:
	full=piece
	light=MeshInstance3D.new()
	light.name=str(piece.name)+"Tracking"
	light.mesh=mesh
	piece.get_parent().add_child(light)
	light.transform=piece.transform
	light.skin=piece.skin
	light.skeleton=piece.skeleton
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.layers=piece.layers
	if atlas:
		var material:=ShaderMaterial.new()
		material.shader=preload("res://sets/field-skin.gdshader")
		material.set_shader_parameter("pigment",atlas)
		material.set_shader_parameter("canopy_light",load("res://sets/grove-light.webp"))
		material.set_shader_parameter("cell_size",Vector2(.25,1./rows))
		light.material_override=material
	else: light.material_override=piece.material_override

func detailed(value: bool) -> void:
	if chosen and value==near: return
	chosen=true
	near=value
	full.visible=value
	light.visible=not value
