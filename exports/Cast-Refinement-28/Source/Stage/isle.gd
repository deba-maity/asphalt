extends Node3D
var surface=ShaderMaterial.new()
var gilded=StandardMaterial3D.new()
var rock=StandardMaterial3D.new()
var soot=StandardMaterial3D.new()
var groups={}
func register(key:String,mesh:Mesh,mat:Material,t:Transform3D):
 if not groups.has(key):
  mesh.material=mat
  groups[key]=[mesh,[]]
 groups[key][1].append(t)
func pier(key,p,bottom,top,h,mat):
 var piece=CylinderMesh.new()
 piece.top_radius=top
 piece.bottom_radius=bottom
 piece.height=h
 piece.radial_segments=16
 piece.rings=1
 register(key,piece,mat,Transform3D(Basis.IDENTITY,p))
func flame(at,seed_id):
 var mesh=ArrayMesh.new()
 var pts=PackedVector3Array()
 var uv=PackedVector2Array()
 var tri=PackedInt32Array()
 for i in range(14):
  var t=i/13.
  for j in 12:
   var angle=j*TAU/12.
   var r=(.142+.043*sin(PI*t*1.671))*(1.-t)*(1.+.25*cos(3*angle+9*t))
   pts.append(Vector3(r*cos(angle),t*.6,r*sin(angle)))
   uv.append(Vector2(j/12.,t))
   if i<13:
    var k=i*12+j
    var n=i*12+(j+1)%12
    tri.append_array(PackedInt32Array([k,n,n+12,k,n+12,k+12]))
 var streams=[]
 streams.resize(Mesh.ARRAY_MAX)
 streams[Mesh.ARRAY_VERTEX]=pts
 streams[Mesh.ARRAY_TEX_UV]=uv
 streams[Mesh.ARRAY_INDEX]=tri
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,streams)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://fire.gdshader")
 mat.set_shader_parameter("phase",seed_id*.891)
 mesh.surface_set_material(0,mat)
 var torch=MeshInstance3D.new()
 torch.mesh=mesh
 torch.position=at
 torch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(torch)
func build():
 var platform=CylinderMesh.new()
 platform.top_radius=6.4
 platform.bottom_radius=6.46
 platform.height=.69
 platform.radial_segments=72
 var disk=MeshInstance3D.new()
 disk.mesh=platform
 disk.position.y=-.346
 surface.shader=preload("res://basalt.gdshader")
 disk.material_override=surface
 disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(disk)
 rock.albedo_color=Color("14131d")
 rock.roughness=.82
 gilded.albedo_color=Color("513018")
 gilded.metallic=.59
 gilded.roughness=.461
 gilded.emission_enabled=true
 gilded.emission=Color("311810")
 gilded.emission_energy_multiplier=.219
 soot.albedo_color=Color("160e19")
 for i in 13:
  var a=-1.95+.304*i
  var x=Vector3(sin(a),0,-cos(a))
  var p=x*6.14
  pier("columns",p+Vector3.UP*3.,.459,.376,6.,rock)
  pier("plinth",p+Vector3.UP*.331,.649,.591,.766,soot)
  for h in [.648,.737,.771,.853,2.844,2.907,2.989,3.04,4.712]:
   pier("bands",p+Vector3.UP*h,.553,.534,.054,gilded)
  for j in 8:
   var k=j*PI*.25
   pier("inlay",p+Vector3(.45*cos(k),1.782,.45*sin(k)),.049,.021,2.014,soot)
  if i%2==1:continue
  var pt=x*4.858
  var h=1.27+.207*cos(a*6.3)
  pier("stem",pt+Vector3.UP*(h-.614),.152,.103,1.294,soot)
  for dy in [-.32,-.236,-.191]:
   pier("knots",pt+Vector3.UP*(h+dy),.162,.165,.031,gilded)
  pier("bowl",pt+Vector3.UP*h,.124,.423,.316,rock)
  pier("lip",pt+Vector3.UP*(h+.137),.443,.437,.046,gilded)
  for j in 3:
   flame(pt+Vector3(.173*sin(j*2.),h+.124,.141*cos(j*2.)),i*3+j)
  var burn=OmniLight3D.new()
  burn.light_color=Color("ff5a1f")
  burn.light_energy=3.27
  burn.omni_range=3.469
  burn.position=pt+Vector3.UP*(h+.42)
  add_child(burn)
 for key in groups:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=groups[key][0]
  mm.instance_count=groups[key][1].size()
  for i in mm.instance_count:mm.set_instance_transform(i,groups[key][1][i])
  var view=MultiMeshInstance3D.new()
  view.multimesh=mm
  view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(view)
