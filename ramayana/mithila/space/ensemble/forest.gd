extends RefCounted
# Hanuman has a fitted body and separate portrait. For the rest of the
# company, six surfaces on the shared speech mesh
# are weighted to Head. Tail vertices in the mane surface have zero offset.
const FACE=preload("res://mithila/space/ensemble/forest.gdshader")
var surfaces:Array[ShaderMaterial]=[]
var rig:Skeleton3D
var crown:int
var rest:Basis
func bind(host,data:Resource)->void:
 if not data or not data.has_meta("surfaces"):return
 var body:MeshInstance3D=host.articulation.portrait
 if not body:return
 if data.has_meta("wind_body"):
  fit_hero(host,body,data)
  return
 var swatches:Array=data.get_meta("surfaces")
 if body.mesh.get_surface_count()!=swatches.size():return
 for i in swatches.size():
  if body.mesh.surface_get_array_len(i)!=int(swatches[i][1]):return
 var sculpt=ImageTexture.create_from_image(data.get_meta("profile"))
 rig=host.rig
 crown=host.skull
 rest=rig.get_bone_global_rest(crown).basis.inverse()
 for i in swatches.size():
  var old=body.get_surface_override_material(i) as StandardMaterial3D
  if not old:continue
  var s=swatches[i]
  if i<3:
   old.albedo_color=Color(s[2],s[3],s[4]).linear_to_srgb()
   continue
  var finish=ShaderMaterial.new()
  finish.shader=FACE
  finish.set_shader_parameter("design",sculpt)
  finish.set_shader_parameter("first",int(s[0]))
  finish.set_shader_parameter("layer",i)
  finish.set_shader_parameter("pigment",Vector3(s[2],s[3],s[4]))
  if old.albedo_texture:
   finish.set_shader_parameter("painting",old.albedo_texture)
   finish.set_shader_parameter("painted",true)
  body.set_surface_override_material(i,finish)
  surfaces.append(finish)
 update()
var lead:=false
var portrait:MeshInstance3D
var actor:MeshInstance3D
var tail_base:=-1
var at_rest:=Quaternion.IDENTITY
var tension:=.0
var elapsed:=.0

func decode(data:PackedByteArray,relief:=false)->Texture2D:
 var image=Image.new()
 if image.load_webp_from_buffer(data)!=OK:
  push_error("Missing Hanuman material")
  return null
 image.generate_mipmaps(relief)
 return ImageTexture.create_from_image(image)

const WIND=preload("res://mithila/space/ensemble/wind.gdshader")
func paint(shape:Mesh,first:int)->void:
 for i in shape.get_surface_count():
  var mat=shape.surface_get_material(i) as StandardMaterial3D
  if not mat:continue
  var work=ShaderMaterial.new()
  work.shader=WIND
  work.set_shader_parameter("surface_map",decode(mat.get_meta("albedo_webp")))
  var index=first+i
  if first==0 and shape.get_surface_count()==4:index=[0,1,1,2][i]
  work.set_shader_parameter("piece",index)
  var hue=mat.albedo_color.srgb_to_linear()
  work.set_shader_parameter("dye",Vector3(hue.r,hue.g,hue.b))
  if mat.has_meta("normal_webp"):work.set_shader_parameter("relief",decode(mat.get_meta("normal_webp"),true))
  shape.surface_set_material(i,work)

var outfit:Resource
func fit_hero(host,body:MeshInstance3D,data:Resource)->void:
 lead=host.identity=="hanuman"
 outfit=data
 paint(data.get_meta("wind_body"),0)
 paint(data.get_meta("wind_face"),3)
 rig=host.rig
 crown=host.skull
 tail_base=rig.find_bone("Tail00")
 for i in body.mesh.get_surface_count():body.set_surface_override_material(i,null)
 body.mesh=data.get_meta("wind_body")
 actor=body
 var socket=BoneAttachment3D.new()
 socket.bone_name="Head"
 socket.name="HeroHead"
 rig.add_child(socket,true)
 portrait=MeshInstance3D.new()
 portrait.mesh=data.get_meta("wind_face")
 portrait.name="Wind"
 portrait.basis=rig.get_bone_global_rest(crown).basis.inverse()
 portrait.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 socket.add_child(portrait)
 host.articulation.portrait=portrait
 update()

func fitted()->bool:
 if not portrait:return surfaces.size()==6
 return actor.mesh.get_surface_count() in [3,4] and portrait.get_blend_shape_count()==5 and tail_base>=0

func restore()->void:
 if tail_base>=0:rig.set_bone_pose_rotation(tail_base,at_rest)

func update(dt:=.0,action:="idle")->void:
 if portrait:
  elapsed+=dt
  var exertion=action in ["guard","strike","ready","run","leap","stagger"]
  tension=move_toward(tension,1. if exertion else .0,dt*3.4)
  var phase=fmod(elapsed+.814,4.277)
  var blink:=smoothstep(.0,.074,phase)*(1.-smoothstep(.079,.188,phase))
  portrait.set_blend_shape_value(2,1. if action=="down" else blink)
  portrait.set_blend_shape_value(3,(1.-tension)*(.106 if action in ["idle","bow","talk"] else .0))
  portrait.set_blend_shape_value(4,.49*tension)
  at_rest=rig.get_bone_pose_rotation(tail_base)
  var spin=lerpf(-.767 if lead else -.503,-.201,tension)
  rig.set_bone_pose_rotation(tail_base,Quaternion(Vector3(.0,.95941,-.28203).normalized(),spin)*at_rest)
  return
 if surfaces.is_empty():return
 var axes=rig.get_bone_global_pose(crown).basis*rest
 for mat in surfaces:mat.set_shader_parameter("skull",axes)
