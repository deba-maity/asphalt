extends RefCounted

const SEA=preload("res://mithila/space/borrowed/ocean.gdshader")
const SKY=preload("res://mithila/space/borrowed/ocean_sky.gdshader")
const G=preload("res://mithila/space/dandaka/carving.gd")
const KEEP=preload("res://mithila/space/borrowed/fortress.gd")
const ISLES=preload("res://mithila/space/borrowed/skerries.gd")
const TRIKUTA=preload("res://mithila/space/borrowed/trikuta.gd")
const HIGH:=Vector3(.0,184.,.0)
const RAMPART_Z:=41.73
var root:Node3D
var water:=ShaderMaterial.new()
var sky:=ShaderMaterial.new()
enum Bank {TRAIL, STORM, HEARTH, SIGNAL, LOOKOUT}
var vapour:Dictionary[int,ShaderMaterial]={}
var islands:ShaderMaterial
var peak:Node3D
var harbour:Node3D
var spray:Array[Node3D]=[]
var ring:Node3D

func add_piece(model:PrimitiveMesh,shader:ShaderMaterial) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=model
	mesh.material_override=shader
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)
	return mesh

func build(parent:Node3D,dusk:=.0,with_shoals:=true,surface:Shader=SEA) -> Node3D:
	root=Node3D.new()
	parent.add_child(root)
	root.global_position=HIGH
	var surf:=PlaneMesh.new()
	surf.size=Vector2(148,148)
	surf.subdivide_width=111
	surf.subdivide_depth=111
	water.shader=surface
	water.set_shader_parameter("foam_map",preload("res://mithila/space/art/earth.webp"))
	water.set_shader_parameter("evening",dusk)
	add_piece(surf,water).extra_cull_margin=.71
	var sphere:=SphereMesh.new()
	sphere.radius=83.
	sphere.height=166.
	sphere.radial_segments=32
	sphere.rings=17
	sky.shader=SKY
	sky.set_shader_parameter("heavens",preload("res://mithila/space/art/road-heavens.webp"))
	if parent.has_meta("cloud_depth"):
		sky.set_shader_parameter("cloud_depth",parent.get_meta("cloud_depth"))
	sky.set_shader_parameter("foam_map",water.get_shader_parameter("foam_map"))
	ocean_view(with_shoals)
	sky.set_shader_parameter("evening",dusk)
	add_piece(sphere,sky)
	if with_shoals:
		var scenery=parent.get_meta("location_scenery") if parent.has_meta("location_scenery") else null
		if scenery and scenery.meshes.has("ReefEye"):
			islands=ISLES.install(root,scenery,water)
		else:
			preload("res://mithila/space/promise/skyline.gd").install(root,"shoals",0,dusk)
	return root

func ocean_view(enabled:bool) -> void:
	sky.set_shader_parameter("ocean_view",enabled)
	water.set_shader_parameter("ocean_view",enabled)

func cloud(scenery,parent:Node3D,at:Vector3,axes:Vector3,yaw:=.0,kind:=Bank.TRAIL) -> MeshInstance3D:
	if not vapour.has(kind):
		var ink:=ShaderMaterial.new()
		ink.shader=preload("res://mithila/space/scenery/vapour.gdshader")
		ink.set_shader_parameter("turbulence",water.get_shader_parameter("foam_map"))
		ink.set_shader_parameter("billows",sky.get_shader_parameter("cloud_depth"))
		ink.set_shader_parameter("evening",water.get_shader_parameter("evening"))
		ink.set_shader_parameter("bank_type",kind)
		vapour[kind]=ink
	var bank:MeshInstance3D=scenery.prop(parent,"CloudBank",at,yaw)
	bank.material_override=vapour[kind]
	bank.scale=axes
	return bank

func move(t:float,run:float,bird:Vector3,shade:=.88) -> void:
	water.set_shader_parameter("distance_run",run)
	water.set_shader_parameter("clock",t)
	sky.set_shader_parameter("clock",t)
	var surface:=root.get_child(0) as MeshInstance3D
	sky.set_shader_parameter("distance_run",run)
	sky.set_shader_parameter("ocean_height",HIGH.y+surface.position.y)
	water.set_shader_parameter("horizon_swell",surface.scale.y)
	if is_instance_valid(harbour):harbour_wash()
	if islands:
		islands.set_shader_parameter("clock",t)
		islands.set_shader_parameter("distance_run",run)
		islands.set_shader_parameter("wave",Vector2(surface.position.y,surface.scale.y))
	water.set_shader_parameter("shade",Vector3(bird.x-.219*bird.y,bird.z-.131*bird.y,shade))

func island(g,at:Vector3,radius:float,height:float,gold:=false) -> void:
	var top:=at+Vector3.UP*height
	var hue:=Color("c48334") if gold else Color("5b656b")
	var sun:=Color("ffdb70") if gold else Color("9f946b")
	for k in 17:
		var a:=k*TAU/17.
		var out:=Vector3(sin(a),.0,cos(a))
		var broad:=radius*(.139+.071*cos(k*2.17))
		var p:=at+out*radius*(.32+.61*float(k%4)/3.)
		var q:=top.lerp(p,.13+.57*float(k%5)/4.)+out*broad
		g.rod(p-Vector3.UP,q,broad*1.39,broad*.515,hue.lightened(.081*sin(k*.92)),6)
		g.rod(q,q+Vector3.UP*broad*.73,broad*.52,.052,sun,6)
	g.rod(at-Vector3.UP,top,radius*.96,radius*.277,hue,13)
	g.rod(top-Vector3.UP*.56,top,radius*.356,radius*.334,sun,13)

func raise_mainaka(scenery) -> void:
	scenery.material.set_shader_parameter("sunset",water.get_shader_parameter("evening"))
	peak=scenery.prop(root,"GoldenSummit",Vector3.ZERO)
	scenery.prop(peak,"SummitLeaves",Vector3.ZERO)
	scenery.prop(peak,"WaveCutShelf",Vector3.ZERO)

func currents() -> void:
	for k in 4:
		var g:=G.new()
		for j in 16:
			var a:=TAU*j/16.
			var p:=Vector3(sin(a)*1.437,cos(a)*1.39,.0)
			var d:=Vector3(cos(a),-sin(a),.0)
			g.rod(p-d*.163,p+d*.124,.047,.009,Color("ffdc85") if j%4==0 else Color("d8f4ff"),5)
		spray.append(g.finish(root))

func ridges(scenery,threshold:=.0) -> void:
	scenery.material.set_shader_parameter("sunset",water.get_shader_parameter("evening"))
	peak=Node3D.new()
	root.add_child(peak)
	var walls:=KEEP.walls(scenery,peak,Vector3(.0,threshold,RAMPART_Z),Color("a93838"),true)
	TRIKUTA.mount(peak,scenery,walls.get_node("SiegeGate").material_override,islands,threshold)
	harbour=peak
	harbour_wash()

func harbour_wash() -> void:
	var surface:=root.get_child(0) as MeshInstance3D
	water.set_shader_parameter("harbour",Vector3(harbour.position.z,harbour.basis.z.z,harbour.position.y-surface.position.y))
