extends RefCounted

const INK:=preload("res://mithila/space/pigment.gdshader")
const BANNER:=preload("res://mithila/space/banner.gdshader")
const LINING:=preload("res://mithila/space/lining.gdshader")
const GARDEN:=preload("res://mithila/space/garden.gdshader")
var mixes: Dictionary={}

func surface(source: StandardMaterial3D,identity: String,paint_vertices:=false) -> ShaderMaterial:
	var name_text:=source.resource_name.to_lower()
	var tailor:=identity=="rama" and name_text in ["indigo","journeybrocade","saffron"]
	var key:=str(source.get_instance_id())+("rama" if tailor else "")+("v" if paint_vertices else "")
	if mixes.has(key): return mixes[key]
	var finish:=ShaderMaterial.new()
	var color:=source.albedo_texture
	if name_text=="banner":
		finish.shader=BANNER
		finish.set_shader_parameter("silk",color)
	elif name_text in ["leaves","herbs"]:
		finish.shader=GARDEN
		finish.set_shader_parameter("painting",color)
		finish.set_shader_parameter("crown",1. if name_text=="leaves" else 0.)
	else:
		finish.shader=LINING if source.cull_mode==BaseMaterial3D.CULL_DISABLED else INK
		if tailor:
			color=preload("res://mithila/space/art/saffron-silk.webp") if name_text=="saffron" else preload("res://mithila/space/art/jade-brocade.webp")
		if color: finish.set_shader_parameter("pigment",color)
		var dye:=Color.WHITE if tailor else source.albedo_color
		if name_text=="skin": dye=dye.lightened(.075)
		finish.set_shader_parameter("dye",dye)
		finish.set_shader_parameter("burnished",clampf(source.metallic*1.45,0.,1.))
		finish.set_shader_parameter("vertex_dye",1. if paint_vertices or source.vertex_color_use_as_albedo else 0.)
		finish.set_shader_parameter("skin",1. if name_text=="skin" or name_text=="portrait" else 0.)
		finish.set_shader_parameter("tile",Vector2(source.uv1_scale.x,source.uv1_scale.y))
		finish.set_shader_parameter("offset",Vector2(source.uv1_offset.x,source.uv1_offset.y))
		if source.normal_enabled and source.normal_texture:
			finish.set_shader_parameter("relief",source.normal_texture)
			finish.set_shader_parameter("relief_strength",clampf(source.normal_scale*.74,0.,.61))
	mixes[key]=finish
	return finish

func finish_mesh(mesh: MeshInstance3D,identity: String="") -> void:
	if not mesh.mesh: return
	if mesh.material_override is StandardMaterial3D:
		mesh.material_override=surface(mesh.material_override,identity)
		return
	for index in mesh.mesh.get_surface_count():
		var material:=mesh.get_active_material(index) as StandardMaterial3D
		if material and material.resource_name!="horizon":
			mesh.set_surface_override_material(index,surface(material,identity,bool(mesh.mesh.surface_get_format(index)&Mesh.ARRAY_FORMAT_COLOR)))

func finish_tree(root: Node3D,identity: String="") -> void:
	if root is MeshInstance3D: finish_mesh(root,identity)
	for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		finish_mesh(mesh,identity)
