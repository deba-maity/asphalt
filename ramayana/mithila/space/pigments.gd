extends RefCounted

const INK:=preload("res://mithila/space/pigment.gdshader")
const BANNER:=preload("res://mithila/space/banner.gdshader")
const LINING:=preload("res://mithila/space/lining.gdshader")
const GARDEN:=preload("res://mithila/space/garden.gdshader")
var mixes: Dictionary={}
var sunset:=0.
var fire:=false
var location:=""
const LIGHTING_MARKS:=["road","ford","city","court","janaka","vigil","wedding"]

func reflections(mat: ShaderMaterial) -> void:
	var mark:=LIGHTING_MARKS.find(location)
	if mark<0:mark=4
	mat.set_shader_parameter("tile_origin",Vector2((mark%4)*.25,.5 if mark>=4 else .0))
	mat.set_shader_parameter("surroundings",load("res://mithila/space/art/road-gold-reflection.webp"))

func tint(mat: ShaderMaterial) -> void:
	if sunset<=.0:return
	mat.set_shader_parameter("sunset",sunset)
	mat.set_shader_parameter("wedding_fire",fire)

func finish_portrait(mat: Material) -> void:
	if not mat is ShaderMaterial or not mat.shader:return
	if mat.shader.resource_path.get_file() in ["road_portrait.gdshader","brocade.gdshader","portrait.gdshader","diadem.gdshader","mantle.gdshader","bindings.gdshader"]:reflections(mat)
	if sunset<=.0:return
	if mat.shader.resource_path.get_file() in ["road_portrait.gdshader","portrait.gdshader","skin.gdshader","hair.gdshader","groom.gdshader","diadem.gdshader","mantle.gdshader","mala.gdshader","brocade.gdshader","bindings.gdshader"]:
		tint(mat)

func surface(source: StandardMaterial3D,_identity: String,paint_vertices:=false) -> ShaderMaterial:
	var name_text:=source.resource_name.to_lower()
	var key:=str(source.get_instance_id())+("v" if paint_vertices else "")
	if mixes.has(key): return mixes[key]
	var finish:=ShaderMaterial.new()
	var color:=source.albedo_texture
	if name_text=="tiedflowers" and _identity in ["rama","sita"]:
		finish.shader=preload("res://mithila/space/promise/garland.gdshader")
		tint(finish)
	elif name_text=="weddinggold":
		finish.shader=preload("res://mithila/space/road_portrait.gdshader")
		reflections(finish)
		tint(finish)
	elif name_text=="banner":
		finish.shader=BANNER
		finish.set_shader_parameter("silk",color)
	elif name_text in ["leaves","herbs"]:
		finish.shader=GARDEN
		finish.set_shader_parameter("sunset",sunset)
		finish.set_shader_parameter("painting",color)
		finish.set_shader_parameter("crown",1. if name_text=="leaves" else 0.)
	else:
		finish.shader=LINING if source.cull_mode==BaseMaterial3D.CULL_DISABLED else INK
		tint(finish)
		if color: finish.set_shader_parameter("pigment",color)
		if name_text=="bark" and _identity=="":finish.set_shader_parameter("timber",true)
		if name_text=="leather" and _identity in ["rama","lakshmana"]:finish.set_shader_parameter("stitched",true)
		var dye:=source.albedo_color
		if name_text=="skin": dye=dye.lightened(.075)
		finish.set_shader_parameter("dye",dye)
		finish.set_shader_parameter("burnished",clampf(source.metallic*1.45,0.,1.))
		finish.set_shader_parameter("vertex_dye",1. if paint_vertices or source.vertex_color_use_as_albedo else 0.)
		finish.set_shader_parameter("skin",1. if name_text in ["skin","portrait"] else (.62 if name_text=="companyskin" else 0.))
		finish.set_shader_parameter("tile",Vector2(source.uv1_scale.x,source.uv1_scale.y))
		finish.set_shader_parameter("offset",Vector2(source.uv1_offset.x,source.uv1_offset.y))
		if source.normal_enabled and source.normal_texture:
			finish.set_shader_parameter("relief",source.normal_texture)
			finish.set_shader_parameter("relief_strength",clampf(source.normal_scale*.74,0.,.61))
	mixes[key]=finish
	return finish

func finish_mesh(mesh: MeshInstance3D,identity: String="") -> void:
	if not mesh.mesh: return
	finish_portrait(mesh.material_override)
	if mesh.material_override is StandardMaterial3D:
		mesh.material_override=surface(mesh.material_override,identity)
		return
	for index in mesh.mesh.get_surface_count():
		var active:=mesh.get_active_material(index)
		finish_portrait(active)
		var material:=active as StandardMaterial3D
		if material and material.resource_name!="horizon":
			mesh.set_surface_override_material(index,surface(material,identity,bool(mesh.mesh.surface_get_format(index)&Mesh.ARRAY_FORMAT_COLOR)))

func finish_tree(root: Node3D,identity: String="") -> void:
	if root is MeshInstance3D: finish_mesh(root,identity)
	for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		finish_mesh(mesh,identity)
