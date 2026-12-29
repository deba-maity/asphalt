extends Node3D
const Wardrobe=preload("res://mithila/space/road_portrait.gd")
const Videha=preload("res://mithila/space/promise/videha.gd")
const Files=preload("res://mithila/space/assets.gd")
const Contact=preload("res://mithila/space/promise/occluders.gd")
var role=""
var version=""
var rig:Skeleton3D
var face:MeshInstance3D
var player:AnimationPlayer
var contact=Contact.new()
var head=-1
var neck=-1
var chest=-1
var left=-1
var right=-1
var head_rest:Basis
var clip=""
var finishes=[]
var cache={}

# PBR viewers see portable colours and UVs. In Godot select the theatre
# channels for painted masks, cornea, lash and jewel shading in this same GLB.
static func shading_stream(bytes:PackedByteArray) -> PackedByteArray:
 var length=bytes.decode_u32(12)
 var data=JSON.parse_string(bytes.slice(20,20+length).get_string_from_utf8())
 for node in data.nodes:
  if node.get("extras",{}).has("mount"):node.translation=node.extras.mount
  if node.get('extras',{}).has('standing'):node.rotation=node.extras.standing
 for mesh in data.meshes:
  for part in mesh.primitives:
   if part.get("extras",{}).has("stage"):
    part.attributes.merge(part.extras.stage,true)
 var header=JSON.stringify(data,"",false,true).to_utf8_buffer()
 while header.size()%4:header.append(32)
 var glb=bytes.slice(0,20)
 glb.append_array(header)
 glb.append_array(bytes.slice(20+length))
 glb.encode_u32(12,header.size())
 glb.encode_u32(8,glb.size())
 return glb

func install(label:String,bytes:PackedByteArray) -> String:
 role=label.to_lower()
 if bytes.size()<24:return "No bytes for "+label
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 state.set_handle_binary_image(GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED)
 var code=doc.append_from_buffer(shading_stream(bytes),"",state)
 if code!=OK:return "GLB error "+str(code)
 var body=doc.generate_scene(state)
 if body==null:return "Could not load "+label
 add_child(body)
 rig=body.find_children("*","Skeleton3D",true,false).front()
 player=body.find_children("*","AnimationPlayer",true,false).front()
 if not rig or not player:return "Missing motion for "+label
 head=rig.find_bone("Head")
 neck=rig.get_bone_parent(head)
 chest=rig.get_bone_parent(neck)
 left=rig.find_bone("hand_l")
 right=rig.find_bone("hand_r")
 head_rest=rig.get_bone_global_rest(head).basis.orthonormalized()
 var pieces=body.find_children("*","MeshInstance3D",true,false)
 var labels=[]
 var alloys={}
 for piece in pieces:
  piece.lod_bias=5.
  if not piece.mesh:continue
  for i in piece.mesh.get_surface_count():
   var mat=piece.mesh.surface_get_material(i)
   if mat:
    labels.append(mat.resource_name)
    if mat.resource_name in ["Vermilion train","Padma | rose"]:
     var surface=ShaderMaterial.new()
     if mat.resource_name=="Vermilion train":
      surface.shader=preload("res://mithila/space/promise/dawn.gdshader")
      surface.set_shader_parameter("train",true)
     else:
      surface.shader=preload("res://petals.gdshader")
     piece.set_surface_override_material(i,surface)
    var family=["Jasmine buds","Jasmine petals","Rose heart","Rose petal","Rose sepal","Saffron pollen","Seed pearl"]
    if mat.resource_name=="Dipa halo":
     var aureole=ShaderMaterial.new()
     aureole.shader=preload("res://aureole.gdshader")
     piece.set_surface_override_material(i,aureole)
    if mat.resource_name=="Deepam":
     var light=ShaderMaterial.new()
     light.shader=preload("res://deepam.gdshader")
     piece.set_surface_override_material(i,light)
    if mat.resource_name in family:
     var bud=ShaderMaterial.new()
     bud.shader=preload("res://jasmine.gdshader")
     bud.set_shader_parameter("flower",family.find(mat.resource_name))
     piece.set_surface_override_material(i,bud)
    if alloys.has(mat.resource_name):
     piece.set_surface_override_material(i,alloys[mat.resource_name])
     continue
    var honey={"Hammered sun gold":1,"Solar ruby":3,"Polished fillets":2,"Raised gold":1,"Antique gold":0,"Sun facets":2,"Cabochons":10,"Bow stones":10,"Wrist hide":11,"Jewel lining":12,"Inlaid horn":10,"Blackwood":13,"Reed":14,"Bound handle":11}
    if honey.has(mat.resource_name):
     var gilt=ShaderMaterial.new()
     gilt.shader=preload("res://metal.gdshader")
     gilt.set_shader_parameter("part",honey[mat.resource_name])
     var pigment=mat.albedo_color
     gilt.set_shader_parameter("inlay",Vector3(pigment.r,pigment.g,pigment.b))
     alloys[mat.resource_name]=gilt
     piece.set_surface_override_material(i,gilt)
     continue
    if mat.resource_name.begins_with("Lanka | "):
     var league=ShaderMaterial.new()
     league.shader=preload("res://metal.gdshader")
     var iden=mat.resource_name.trim_prefix("Lanka | ")
     league.set_shader_parameter("part",["bronze","gold","burnished","garnet","obsidian","sindoor","armour","blackened","sand","heart"].find(iden))
     alloys[mat.resource_name]=league
     piece.set_surface_override_material(i,league)
    if mat.resource_name.begins_with("Hair | "):
     var strands=ShaderMaterial.new()
     strands.shader=preload("res://lock.gdshader")
     var al=mat.albedo_color
     strands.set_shader_parameter("earth",Vector3(al.r,al.g,al.b))
     if role=="ravana":strands.set_shader_parameter("silver",.191)
     alloys[mat.resource_name]=strands
     piece.set_surface_override_material(i,strands)
    if mat.resource_name in ["Wootz","Ridge","Edge"]:
     var metal=ShaderMaterial.new()
     metal.shader=preload("res://steel.gdshader")
     metal.set_shader_parameter("facet",float(["Wootz","Ridge","Edge"].find(mat.resource_name)))
     piece.set_surface_override_material(i,metal)
    if mat.resource_name=="Expression":
     face=piece
     face.material_override=mat
 if not face:return "Missing expression material "+str(labels)
 var scene="road" if role in ["rama","lakshmana"] else "janaka"
 var id="dasharatha" if role=="ravana" else role
 for path in Files.files(id,scene):
  if path.get_extension() in ["webp","res","jpg"] and ResourceLoader.exists(path):cache[path]=load(path)
 if role=="sita":
  Videha.fit(body,face,cache,scene,role)
  face.material_override.set_shader_parameter("fine_nacre",true)
 else:
  Wardrobe.fit(body,face,cache,scene,id)
  if role=="ravana":
   var portrait=face.material_override
   portrait.set_shader_parameter("collar_pigment",Vector3.ZERO)
   portrait.set_shader_parameter("iris_tint",Vector3(1.64,.947,.556))
   portrait.set_shader_parameter("maturity",.39)
   portrait.set_shader_parameter("corneal_centre",Vector3(.0304,.091,.080))
 for piece in body.find_children("*","MeshInstance3D",true,false):
  if piece.mesh:
   for i in piece.mesh.get_surface_count():
    var mat=piece.get_active_material(i)
    if mat is ShaderMaterial and not finishes.has(mat):finishes.append(mat)
 if version!="":dress(pieces)
 elif role in ["rama","lakshmana","sita"]:
  for m in finishes:
   if m.shader==preload("res://mithila/space/promise/skin.gdshader"):
    m.set_shader_parameter("barefoot",true)
    if role=="sita":m.set_shader_parameter("lotus_plate",true)
 if role=="ravana":
  for m in finishes:m.set_shader_parameter("lanka",true)
 contact.bind(body)
 clip=player.get_animation_list()[0]
 player.play(clip)
 player.speed_scale=.0
 pose(0.)
 print("Mounted ",label," · ",face.get_blend_shape_count()," expressions · ",finishes.size()," stage materials · ",clip)
 return ""

func at(i:int) -> Vector3:
 return rig.global_transform*rig.get_bone_global_pose(i).origin

func pose(t:float):
 if not player:return
 player.seek(fposmod(t,player.current_animation_length),true)
 rig.force_update_all_bone_transforms()
 contact.update(rig,head,at(left),at(right))
 if role in ["rama","lakshmana","sita"]:
  var local=rig.get_bone_global_pose(neck)
  var view=rig.global_transform*local*Transform3D(rig.get_bone_global_rest(neck).basis.inverse(),Vector3.ZERO)
  for m in finishes:
   m.set_shader_parameter("throat_frame",view.affine_inverse())
   m.set_shader_parameter("neck_definition",role!="sita")
 var skin=face.material_override
 skin.set_shader_parameter("close_lid",face.get_blend_shape_value(0))
 var shifted=Transform3D(Basis.IDENTITY,rig.get_bone_global_rest(head).origin)
 var inv=(rig.get_bone_global_pose(head)*Transform3D(head_rest.inverse(),Vector3.ZERO)).affine_inverse()
 if role in ["sita","rama","lakshmana"]:
  var model_head=inv*rig.global_transform.affine_inverse()
  for m in finishes:
   m.set_shader_parameter("track_rest",true)
   m.set_shader_parameter("mandible",model_head)
   m.set_shader_parameter("jaw_rest",model_head)
 skin.set_shader_parameter("throat_pose",inv*rig.get_bone_global_pose(neck)*rig.get_bone_global_rest(neck).affine_inverse()*shifted)
 skin.set_shader_parameter("chest_pose",inv*rig.get_bone_global_pose(chest)*rig.get_bone_global_rest(chest).affine_inverse()*shifted)

func dress(pieces):
 var textiles={
  "SitaCourtyard":[Vector3(.026,.309,.316),Vector3(.556,.079,.116),Vector4(.035,.119,.132,-.87),2],
  "SitaForest":[Vector3(.717,.311,.112),Vector3(.424,.12,.044),Vector4(.293,.067,.032,.66),6],
  "SitaQueen":[Vector3(.091,.102,.323),Vector3(.51,.047,.087),Vector4(.409,.077,.058,.931),3],
  "FalseSita":[Vector3(.433,.042,.105),Vector3(.114,.029,.122),Vector4(.209,.037,.083,-.72),1],
 }
 for piece in pieces:
  for i in piece.mesh.get_surface_count():
   var cloth=piece.get_active_material(i)
   var mat=piece.mesh.surface_get_material(i)
   if not mat or not cloth is ShaderMaterial:continue
   var key=mat.resource_name
   if version in ["RamaForest","LakshmanaForest","RamaKing","RamaGroom"] and key in ["RoadIndigo","RoadJourneyBrocade","RoadSaffron"]:
    if version.ends_with("Forest"):
     cloth.set_shader_parameter("ascetic",true)
     cloth.set_shader_parameter("hermit_dye",Vector3(1.13,1.06,.91) if version=="RamaForest" else Vector3(.771,.711,.697))
    else:
     var king=version=="RamaKing"
     cloth.set_shader_parameter("ceremony",true)
     cloth.set_shader_parameter("silk_colour",Vector3(.041,.214,.334) if king else Vector3(.589,.032,.046))
     cloth.set_shader_parameter("border_colour",Vector3(.898,.573,.234) if king else Vector3(.939,.813,.592))
   if version in textiles and key in ["Drape","Choli"]:
    var shades=textiles[version]
    cloth.set_shader_parameter("dye",shades[0] if key=="Drape" else shades[1])
    if key=="Drape":
     cloth.set_shader_parameter("fold_trim",shades[2])
     cloth.set_shader_parameter("sari_weave",shades[3])
    else:
     cloth.set_shader_parameter("choli_dye",shades[1])
     cloth.set_shader_parameter("spun_cotton",version=="SitaForest")
