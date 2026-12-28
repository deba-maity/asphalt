extends Node3D
# Brass standing lamps and the points of light reflected by the court.
# These are solid objects in the set, never a foreground image.
var groups={}
var random=RandomNumberGenerator.new()
var brass
var rim
var fire
var pollen
func material(tone,metal=.0,glow=.0):
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(tone)
 mat.metallic=metal
 mat.roughness=.384
 if glow>0:
  mat.emission_enabled=true
  mat.emission=Color(tone)
  mat.emission_energy_multiplier=glow
 return mat
func shape(label,mat,c,s,tilt=0.):
 if not groups.has(label):groups[label]=[mat,[]]
 var b=Basis(Vector3(0,0,1),tilt)*Basis.from_scale(s)
 groups[label][1].append(Transform3D(b,c))
func lamp(p,scale):
 for layer in [[.026,.19,.022],[.078,.141,.052],[.21,.088,.184],[.635,.026,.483],[1.,.063,.063],[1.107,.114,.048],[1.141,.186,.028],[1.27,.031,.153]]:
  shape("base",brass,p+Vector3.UP*(layer[0]*scale),Vector3(layer[1],layer[2],layer[1])*scale)
 for y in [.348,.651,.917,1.045,1.291]:
  shape("rim",rim,p+Vector3.UP*y*scale,Vector3(.052,.014,.052)*scale)
 for i in range(7):
  var angle=i*TAU/7
  var pt=p+Vector3(.152*cos(angle),1.159,.152*sin(angle))*scale
  shape("rim",rim,pt,Vector3(.057,.014,.041)*scale)
  shape("light",fire,pt+Vector3.UP*.045*scale,Vector3(.021,.053,.021)*scale,.21*sin(angle+scale*13.))
func finish():
 for key in groups:
  var mesh=SphereMesh.new()
  mesh.radius=1.
  mesh.height=2.
  mesh.radial_segments=12
  mesh.rings=6
  mesh.material=groups[key][0]
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=mesh
  mm.instance_count=groups[key][1].size()
  for i in mm.instance_count:mm.set_instance_transform(i,groups[key][1][i])
  var field=MultiMeshInstance3D.new()
  field.multimesh=mm
  field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(field)
func build(setting):
 random.seed=48703
 brass=material("74432e",.62)
 rim=material("c08135",.43)
 fire=material("ff8626",.02,1.27)
 pollen=material("e9ad5a",.1,.74)
 if setting=="night":pollen=material("ff661e",.1,1.47)
 for k in range(0 if setting=="night" else 13):
  var theta=-1.92+k*.314
  var x=sin(theta)
  var z=-cos(theta)
  var d=random.randf_range(4.15,6.981)
  var scale=random.randf_range(.86,1.41)
  if k%4!=1:lamp(Vector3(x*d,.0,z*d),scale)
  if k%5==0:lamp(Vector3(x*(d-.86)+.53,.0,z*(d-.86)),.747)
 for j in range(612 if setting=="night" else 184):
  var at=Vector3(random.randf_range(-9.,9.),random.randf_range(.0,4.97),random.randf_range(-9.,-.707))
  var radius=.002+pow(random.randf(),4.)*.012
  if setting=="night":radius*=1.31
  shape("motes",pollen,at,Vector3(radius,radius*.698,radius),random.randf()*TAU)
 finish()
