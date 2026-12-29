extends Node3D
const Architecture=preload("res://canopy.gdshader")
var tile_materials=[]
var place=""
var court
var extras
var isle
var surf
func dress(opt,who,hero):
 var setting=opt.get("room","court")
 if place!=setting:
  place=setting
  tile_materials.clear()
  for node in get_children():node.hide();node.queue_free()
  var folder="res://mithila/space/art/"
  var path={"court":folder+"janakas-courtyard.glb","gate":folder+"river-gate.glb","night":"res://sets/lanka.glb"}[setting]
  court=load(path).instantiate()
  add_child(court)
  for part in court.find_children("*","MeshInstance3D",true,false):
   part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if "CameraShell" in part.name:part.hide()
   for k in part.mesh.get_surface_count():
    var original=part.get_active_material(k)
    if not original:continue
    var label=original.resource_name.to_lower()
    var material=ShaderMaterial.new()
    material.shader=Architecture
    var c=original.albedo_color
    material.set_shader_parameter("tint",Vector3(c.r,c.g,c.b))
    material.set_shader_parameter("textured",original.albedo_texture!=null)
    if original.albedo_texture:material.set_shader_parameter("painting",original.albedo_texture)
    material.set_shader_parameter("leaf",label in ["leaves","herbs","turf"])
    material.set_shader_parameter("rock",label in ["stone","marble","terracotta","path"])
    material.set_shader_parameter("gold","gold" in label)
    material.set_shader_parameter("night",setting=="night")
    if part.name in ["MarbleCourt","Riverbank"]:
     material.set_shader_parameter("floor_tile",true)
     tile_materials.append(material)
    part.set_surface_override_material(k,material)
  if setting=="night":
   isle=preload("res://isle.gd").new()
   add_child(isle)
   surf=MeshInstance3D.new()
   surf.mesh=PlaneMesh.new()
   surf.mesh.size=Vector2(82,82)
   surf.mesh.subdivide_depth=397
   surf.mesh.subdivide_width=397
   surf.position.y=.032
   surf.material_override=ShaderMaterial.new()
   surf.material_override.shader=load("res://tide.gdshader")
   add_child(surf)
   isle.build()
   tile_materials.append(isle.surface)
  extras=preload("res://lamps.gd").new()
  add_child(extras)
  extras.build(setting)
 if setting=="night":
  isle.rotation_degrees.y=opt.get("pillars",.0)
  surf.visible=who in ["Surasa","Simhika"]
  surf.material_override.set_shader_parameter("take",float(opt.time))
  isle.visible=not surf.visible
  court.visible=not surf.visible
  isle.scale=Vector3.ONE*float(opt.get("colonnade",1.))
  isle.position.y=.001*isle.scale.y if who in ["Kabandha","Vibhishana"] else 0.
  isle.surface.set_shader_parameter("wide_stance",who=="Kabandha")
 extras.visible=opt.get("lamps",true)
 extras.rotation_degrees.y=opt.get("lanterns",.0)
 court.rotation_degrees.y=opt.get("turn",32.)
 court.position=Vector3(opt.get("hallx",-4.7),opt.get("hally",-1.7 if setting=="night" else .0),opt.get("hallz",1.))
 for mat in tile_materials:
  var rig=hero.rig
  mat.set_shader_parameter("barefoot",who in ["Rama","Lakshmana","Sita"])
  if setting=="gate":
   mat.set_shader_parameter("avian_stance",float(opt.get("stance",.0)))
   var chital=rig!=null and rig.find_bone("ForeL3")>=0
   mat.set_shader_parameter("chital",chital)
   if chital:
    mat.set_shader_parameter("hooves",false)
    mat.set_shader_parameter("pads",Vector4.ZERO)
    var names=["ForeL3","ForeR3","HindL4","HindR4"]
    for i in range(4):
     var p=hero.at(rig.find_bone(names[i]))
     mat.set_shader_parameter(["heel_a","heel_b","toe_a","toe_b"][i],p)
    continue
  if setting!="night":
   mat.set_shader_parameter("pads",Vector4(float(opt.get("pad_x",.0)),float(opt.get("pad_z",.0)),float(opt.get("pad_rear",.0)),float(opt.get("pad_radius",.0))))
   mat.set_shader_parameter("hooves",opt.has("hooves"))
   if opt.has("hooves"):
    for i in range(4):
     var pos=opt.hooves[i]
     mat.set_shader_parameter(["heel_a","heel_b","toe_a","toe_b"][i],Vector3(pos[0],0.,pos[1]))
    continue
  if not rig or rig.find_bone("foot_l")==-1:
   for key in ["heel_a","heel_b","toe_a","toe_b"]:mat.set_shader_parameter(key,Vector3(20,20,20))
   continue
  mat.set_shader_parameter("heel_a",hero.at(rig.find_bone("foot_l")))
  mat.set_shader_parameter("heel_b",hero.at(rig.find_bone("foot_r")))
  mat.set_shader_parameter("toe_a",hero.at(rig.find_bone("ball_l")))
  mat.set_shader_parameter("toe_b",hero.at(rig.find_bone("ball_r")))
