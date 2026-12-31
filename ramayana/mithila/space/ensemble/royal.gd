extends RefCounted
# The original speaker retains all cue times, joint transforms and mouth samples.
# The replacement uses the same 28 channels on both render paths.
const MASK="res://mithila/space/ensemble/king.res"
const COSTUMES=preload("res://mithila/space/ensemble/costumes.gd")
const FILES=preload("res://mithila/space/assets.gd")
var saved:={}
func mount(person)->MeshInstance3D:
 var mask_path=COSTUMES.path(MASK)
 if person.actor!="ketu" or not ResourceLoader.exists(mask_path):return null
 var fit=person.studio_fit
 if not ResourceLoader.exists(COSTUMES.path(fit.ROOT+"ravana-ketu.res")):return null
 var mesh:ArrayMesh=load(mask_path)
 var acting=person.face_acting
 if not mesh or not "web_shapes" in acting:return null
 var names=mesh.get_meta("channels")
 if names.size()!=acting.last.size():return null
 for i in names.size():
  if acting.slots.get(names[i],-1)!=i:return null
 var head=person.portrait
 var shader=head.material_override as ShaderMaterial
 var textures={}
 for key in ["pigment","relief"]:
  var map=Image.new()
  if map.load_webp_from_buffer(mesh.get_meta(key))!=OK:return null
  map.generate_mipmaps()
  textures[key]=ImageTexture.create_from_image(map)
 textures["iris_tint"]=Vector3(1.64,.947,.556)
 textures["maturity"]=.39
 textures["collar_pigment"]=Vector3.ZERO
 textures["corneal_centre"]=Vector3(.0304,.091,.080)
 textures["face_shape"]=Vector4.ZERO
 textures["expression_lines"]=Vector4.ZERO
 var visibility=FILES.files("dasharatha","janaka")[4]
 if ResourceLoader.exists(visibility):textures["visibility"]=load(visibility)
 var before={}
 for key in textures.keys()+["has_expressions","expression_factor","expression_rows"]:
  before[key]=shader.get_shader_parameter(key)
 saved={"web":acting.web_shapes,"binding":acting.shape_material,"mesh":head.mesh,"uniforms":before}
 var silver=head.get_node_or_null("Silver")
 if silver:
  saved["groom"]=silver.visible
  silver.hide()
 head.mesh=mesh
 for key in textures:shader.set_shader_parameter(key,textures[key])
 acting.web_shapes=true
 acting.install()
 fit.royal=true
 fit.fit(person,"ravana")
 for anchor in fit.mounted:
  for item in anchor.get_children():
   if item.mesh.resource_name=="Ten crowns":return item
 remove(person)
 return null
func remove(person)->void:
 if saved.is_empty() or not is_instance_valid(person):return
 var head=person.portrait
 var acting=person.face_acting
 head.mesh=saved.mesh
 for key in saved.uniforms:head.material_override.set_shader_parameter(key,saved.uniforms[key])
 acting.web_shapes=saved.web
 acting.shape_material=saved.binding
 if saved.web:acting.submit()
 else:
  for i in acting.last.size():head.set_blend_shape_value(i,acting.last[i])
 if saved.has("groom"):head.get_node("Silver").visible=saved.groom
 var fit=person.studio_fit
 fit.royal=false
 fit.fit(person,"")
 fit.update(person)
 saved.clear()
