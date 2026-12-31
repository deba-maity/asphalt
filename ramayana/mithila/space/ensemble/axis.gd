extends RefCounted
# Reuse the planted feet, browsing arc, hooves and chase steering. Each
# bind below maps the GLB's original joint to the live controller.
const ROOT="res://mithila/space/ensemble/deer/"
const COAT=preload("res://mithila/space/ensemble/chital.gdshader")
var skeleton:Skeleton3D
var skin:Skin
var mesh:MeshInstance3D
var paint:ShaderMaterial
var handles:Array=[]
var inv_rest:Array=[]
var palette:Resource
func reveal(amount:float)->void:
 paint.set_shader_parameter("reveal",amount)
func establish(p,identity:String)->bool:
 var filename=preload("res://mithila/space/ensemble/costumes.gd").path(ROOT+identity+".res")
 if not ResourceLoader.exists(filename):return false
 var surface:ArrayMesh=load(filename)
 var joints:PackedVector3Array=surface.get_meta("joints")
 palette=load(ROOT+"atlas.res")
 paint=ShaderMaterial.new()
 paint.shader=COAT
 for name in ["antler","portrait","summer"]:
  var key=name+"_map"
  if not palette.has_meta(key):
   var image=Image.new()
   if image.load_webp_from_buffer(palette.get_meta(name))!=OK:return false
   image.generate_mipmaps()
   palette.set_meta(key,ImageTexture.create_from_image(image))
  paint.set_shader_parameter(name,palette.get_meta(key))
 paint.set_shader_parameter("sacred",identity=="maricha")
 handles=[p.body,p.neck,p.head,p.tail,p.ears[0],p.ears[1]]
 for i in 4:handles.append_array([p.legs[i],p.shins[i],p.soles[i]])
 skin=Skin.new()
 skeleton=Skeleton3D.new()
 skeleton.name="Chital"
 p.deer.add_child(skeleton)
 for i in handles.size():
  var part:MeshInstance3D=handles[i]
  part.layers=0
  skeleton.add_bone("Axis"+str(i))
  var offset=Vector3.ZERO
  var basis=Basis.IDENTITY
  if i==0:
   offset=Vector3(0,.763,-.012)
   basis=Basis.from_scale(Vector3(.818,.82,.864))
  elif i==1:
   basis=align(joints[2]-joints[1],p.head.position,.83)
  elif i in [4,5]:
   basis=Basis(Vector3.BACK,.81 if i==5 else -.81).scaled(Vector3.ONE*.73)
  elif i<6:
   basis=Basis.from_scale(Vector3.ONE*.813)
  elif (i-6)%3<2:
   basis=align(joints[i+1]-joints[i],handles[i+1].position,.797)
  else:
   basis=Basis.from_scale(Vector3.ONE*.81)
  var mount=Transform3D(basis,offset-basis*joints[i])
  skin.add_bind(i,mount)
 if is_instance_valid(p.horns):p.horns.layers=0
 mesh=MeshInstance3D.new()
 mesh.name="Spotted coat"
 mesh.mesh=surface
 mesh.skin=skin
 mesh.skeleton=NodePath("..")
 mesh.material_override=paint
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 skeleton.add_child(mesh)
 pose(p)
 return true
func align(from:Vector3,to:Vector3,width:float)->Basis:
 var ratio=to.length()/from.length()
 var along=from.normalized()
 var scale=Basis.IDENTITY.scaled(Vector3.ONE*width)
 scale.x+=along*along.x*(ratio-width)
 scale.y+=along*along.y*(ratio-width)
 scale.z+=along*along.z*(ratio-width)
 return Basis(Quaternion(along,to.normalized()))*scale
func pose(p)->void:
 if not is_instance_valid(skeleton):return
 var model:Transform3D=p.deer.global_transform.affine_inverse()
 for i in handles.size():
  var tr:Transform3D=model*handles[i].global_transform
  skeleton.set_bone_pose(i,tr)
