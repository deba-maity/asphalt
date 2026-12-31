extends RefCounted
const ROOT:="res://mithila/space/ensemble/wild/"
const FINISH=preload("res://mithila/space/ensemble/finish.gdshader")
static func pieces(key:String)->Array:
 var path=preload("res://mithila/space/ensemble/costumes.gd").path(ROOT+key.to_lower()+".res")
 if not ResourceLoader.exists(path):return []
 var data=load(path)
 return data.get_meta("mounts",[])
static func finish()->ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=FINISH
 return m
static func jewel(key:String)->ArrayMesh:
 var items=pieces(key)
 if items.is_empty():return null
 return items[0][1]
static func attach(anchor:Node3D,mesh:ArrayMesh,material:ShaderMaterial,distance:float)->MeshInstance3D:
 var part=MeshInstance3D.new()
 part.name=mesh.resource_name
 part.mesh=mesh
 part.material_override=material
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.visibility_range_end=distance
 part.visibility_range_end_margin=2.
 anchor.add_child(part,true)
 return part
static func horse(neck:MeshInstance3D,role:String)->void:
 var harness=jewel(role)
 if harness:attach(neck,harness,finish(),28.)
static func raptor(body:Node3D,role:String)->void:
 var mount=finish()
 for pair in pieces(role):
  var joint=body.find_child(pair[0],true,false)
  if joint:attach(joint,pair[1],mount,54.)
static func sea(root:Node3D,upper:Node3D,lower:Node3D,serpent:bool)->bool:
 var parts=pieces("Surasa" if serpent else "Simhika")
 if parts.size()!=3:return false
 var finish_work=finish()
 for item in parts:
  var displayed=attach(upper if item[0]=="Gaze" else lower if item[0]=="Jaw" else root,item[1],finish_work,0.)
  displayed.visibility_range_end_margin=.0
  displayed.rotation.y=PI
 return true
static func kabandha(actor)->void:
 var parts=pieces("Kabandha")
 if parts.size()!=7:return
 var polish=finish()
 for item in parts:
  var parent:String=item[0]
  var mesh:ArrayMesh=item[1]
  var target:MeshInstance3D
  match mesh.resource_name:
   "The hollow":target=actor.body
   "Single eye":target=actor.iris
   "Grinding teeth":target=actor.mouth
   "Tendons":target=actor.limbs[0 if parent.ends_with("-1") else 1][0 if parent.begins_with("Shoulder") else 1]
  if target:
   target.mesh=mesh
   target.material_override=polish
static func bird(role:String,chest:MeshInstance3D,head:MeshInstance3D,wings:Array)->void:
 # A separate eye and movable primaries drive the crow's story beat.
 var colour=finish()
 var small=role in ["Crow","Kingfisher"]
 var lake=role=="Waterbird"
 var y=.139 if lake else .0
 for pair in pieces(role):
  var mesh:ArrayMesh=pair[1]
  match mesh.resource_name:
   "Ruff and fan":
    chest.layers=0
    var back=attach(chest,mesh,colour,44.)
    back.position.y=y
    back.scale=Vector3.ONE*(.434 if role=="Crow" else .337) if small else Vector3(1.04,.693 if lake else .82,.965)
   "Bird portrait":
    if role=="Crow":continue
    if head:head.layers=0
    var skull=attach(head if head else chest,mesh,colour,44.)
    skull.scale=Vector3.ONE*(.394 if small else .78)
    if not head:skull.position=Vector3(.0,.498,.284) if lake else Vector3(.0,.19,.277)
   "Separated flight feathers":
    if small:continue
    var side=1. if pair[0].ends_with(" 1") else -1.
    var wing=wings[1 if side>0. else 0]
    wing.layers=0
    var tips=attach(wing,mesh,colour,44.)
    tips.rotation.y=-.592*side
    tips.scale=Vector3(1.068,.746,1.07) if lake else Vector3(1.881,.919,1.638)
static func snake(root:Node3D,last:Vector3)->bool:
 var pieces_here=pieces("Serpent")
 if pieces_here.size()!=2:return false
 var polish=finish()
 var scale=.509
 for item in pieces_here:
  var part=attach(root,item[1],polish,38.)
  part.position=last
  part.scale=Vector3.ONE*scale
  if item[0]=="Gaze":part.position+=Vector3(-.155,.666,.094)*scale
 return true
