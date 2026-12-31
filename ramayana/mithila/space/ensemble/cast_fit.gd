extends RefCounted
# One live character may speak several roles. Replace only this layer when the
# cast changes so the hands, mouth shapes and cutscene equipment remain owned
# by the acting and combat systems.
const ROOT:="res://mithila/space/ensemble/parts/"
const COSTUMES=preload("res://mithila/space/ensemble/costumes.gd")
const FINISH=preload("res://mithila/space/ensemble/finish.gdshader")
var royal:=false
var voice:=""
var borrowed:=""
var speaking:=""
const NAMES:={"charioteer":"lankadriver","guardian of lanka":"lankini","captain":"rakshasacaptain","attendant0":"attendant01","attendant1":"attendant02","attendant2":"attendant03","attendant3":"attendant04","kinsman0":"bearer","kinsman1":"islandelder","kinsman3":"bearer","archer0":"rakshasaarcher","archer1":"rakshasaarcher","archer2":"rakshasaarcher","archer3":"rakshasaarcher"}
# Body, eyes and voice remain under the same actor when the story changes dress.
func costume(person,location:String)->void:
 if location in ["fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma"] and person.speaking_as in ["prince","sumantra","vasishtha"]:
  assign(person,{"prince":"matali","sumantra":"lankadriver","vasishtha":"agastya"}[person.speaking_as])
  return
 # The adviser accompanies Rama down to the shore before the prayer begins.
 if location in ["threewatches","southbier"] and person.speaking_as=="pilot":
  assign(person,"vibhishana")
  return
 if location=="thresholdiv" and person.speaking_as=="vasishtha":
  assign(person,"visitor")
  return
 if location=="silentbough" and person.speaking_as=="kaikeyi":
  assign(person,"groveguard")
  return
 if location=="fireescape" and person.speaking_as in ["pilot","ferryman","potter"]:
  assign(person,{"pilot":"rakshasacaptain","ferryman":"guard","potter":"resident"}[person.speaking_as])
  return
 if location=="matanga" and person.speaking_as=="mother":
  assign(person,"shabari")
  return
 if location in ["citygate","highlanes","nightwatch"] and person.speaking_as in ["potter","pilot","ferryman"]:
  assign(person,{"potter":"islanddyer","pilot":"carrier","ferryman":"watchman"}[person.speaking_as])
  return
 if person.speaking_as=="bharata" and location in ["nandigrama","waitingking","sandalsback","homestreet","mothers","abhisheka"]:
  assign(person,"bharataregent")
  return
 if not person.speaking_as.is_empty() and person.speaking_as!=person.actor:return
 if person.actor not in ["rama","sita","lakshmana"]:return
 if location=="wedding" and person.actor=="rama":
  assign(person,"ramagroom")
  return
 if person.actor=="sita" and location in ["janaka","lift","thunder","vigil","court","city"]:
  assign(person,"sitacourtyard")
  return
 if location=="homeward":return
 if location not in ["road","ford","city","court","janaka","thunder","vigil","lift","wedding","ayodhya","farewell","sarayu","departure","tamasa","ganga","bereft","nandigrama","homestreet","mothers","abhisheka"]:
  assign(person,person.actor+"forest")
func assign(person,key:String)->void:
 borrowed=key
 speaking=person.speaking_as
 update(person)
func mount_kin(body:Skeleton3D,key:String)->bool:
 var path=COSTUMES.path(ROOT+key+"-ape.res")
 if not ResourceLoader.exists(path):return false
 resource=load(path)
 voice=key
 mount_jewels(body)
 return not mounted.is_empty()
var mounted:=[]
var dye:ShaderMaterial
var resource:Resource
var offset:ImageTexture
var portrait:ShaderMaterial
var body_skin:ShaderMaterial
var neck:=-1
var upper_chest:=-1
var connection:=Transform3D.IDENTITY
var head_rest:=Basis.IDENTITY
var scene:=""
func bind(person,place:String)->void:
 scene=place
 portrait=person.portrait.material_override as ShaderMaterial
 var rig:Skeleton3D=person.rig
 neck=rig.get_bone_parent(person.head_index)
 upper_chest=rig.find_bone("spine_03")
 var bind_pose=rig.get_bone_global_rest(person.head_index)
 head_rest=bind_pose.basis.orthonormalized()
 connection=Transform3D(Basis.IDENTITY,bind_pose.origin)
 if person.actor=="sita":
  portrait.set_shader_parameter("fine_nacre",true)
  for mat in person.shadows.fabrics:
   if mat is ShaderMaterial and mat.shader.resource_path.ends_with("/skin.gdshader"):
    body_skin=mat
    break
 update(person)
func fit(person,role:String)->void:
 voice=role
 for node in mounted:
  if is_instance_valid(node):
   node.hide()
   node.queue_free()
 mounted.clear()
 offset=null
 resource=null
 if portrait:
  portrait.set_shader_parameter("rehearsed",false)
  portrait.set_shader_parameter("fit_deltas",null)
 var target=COSTUMES.path(ROOT+role+"-"+person.actor+".res")
 if not ResourceLoader.exists(target):return
 resource=load(target)
 if not resource:return
 if not royal and portrait and resource.has_meta("profile") and person.portrait.mesh.surface_get_array_len(0)==int(resource.get_meta("vertices")):
  offset=ImageTexture.create_from_image(resource.get_meta("profile"))
  portrait.set_shader_parameter("fit_deltas",offset)
  portrait.set_shader_parameter("rehearsed",true)
 mount_jewels(person.rig)
func mount_jewels(rig:Skeleton3D)->void:
 if not dye:
  dye=ShaderMaterial.new()
  dye.shader=FINISH
 var anchors={}
 for pair in resource.get_meta("mounts",[]):
  var joint:String=pair[0]
  var mesh:ArrayMesh=pair[1]
  var index=rig.find_bone(joint)
  if index<0:continue
  if not anchors.has(joint):
   var anchor=BoneAttachment3D.new()
   anchor.name="Studio_"+joint
   anchor.bone_name=joint
   rig.add_child(anchor,true)
   mounted.append(anchor)
   anchors[joint]=anchor
  var item=MeshInstance3D.new()
  item.name="Craft_"+mesh.resource_name
  item.mesh=mesh
  item.material_override=body_skin if mesh.resource_name=="Neck join" else dye
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if voice not in ["kumbhakarna","viradha","ravana","tataka"]:
   item.visibility_range_end=12.5 if joint=="Head" else 14.0
  item.visibility_range_end_margin=1.0
  item.basis=rig.get_bone_global_rest(index).basis.inverse()
  anchors[joint].add_child(item,true)
func update(person)->void:
 var part:String=person.speaking_as if person.speaking_as!="" else person.actor
 if speaking==person.speaking_as and not borrowed.is_empty():part=borrowed
 part=NAMES.get(part,part)
 # The Lanka guardian shares a spoken name with the elder in Ayodhya.
 if part=="trijata" and borrowed=="trijatalanka":part=borrowed
 if part=="hanuman" and person.actor=="lakshmana":part="hanumanascetic"
 if royal:part="ravana"
 if voice!=part:fit(person,part)
 if person.actor=="sita" and portrait:
  var rig:Skeleton3D=person.rig
  var axes=(rig.global_transform*rig.get_bone_global_pose(neck)*Transform3D(rig.get_bone_global_rest(neck).basis.inverse(),Vector3.ZERO)).affine_inverse()
  if body_skin:body_skin.set_shader_parameter("throat_frame",axes)
  portrait.set_shader_parameter("throat_frame",axes)
  var inv=(rig.get_bone_global_pose(person.head_index)*Transform3D(head_rest.inverse(),Vector3.ZERO)).affine_inverse()
  portrait.set_shader_parameter("throat_pose",inv*rig.get_bone_global_pose(neck)*rig.get_bone_global_rest(neck).affine_inverse()*connection)
  portrait.set_shader_parameter("chest_pose",inv*rig.get_bone_global_pose(upper_chest)*rig.get_bone_global_rest(upper_chest).affine_inverse()*connection)
