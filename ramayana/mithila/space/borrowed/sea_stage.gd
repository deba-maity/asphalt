extends RefCounted

const SEA=preload("res://mithila/space/borrowed/ocean.gdshader")
const SKY=preload("res://mithila/space/borrowed/ocean_sky.gdshader")
const G=preload("res://mithila/space/dandaka/carving.gd")
const KEEP=preload("res://mithila/space/borrowed/embassy_set.gd")
const HIGH:=Vector3(.0,184.,.0)
var root:Node3D
var water:=ShaderMaterial.new()
var sky:=ShaderMaterial.new()
var vapour:=ShaderMaterial.new()
var peak:Node3D
var spray:Array[Node3D]=[]
var ring:Node3D

func add_piece(model:PrimitiveMesh,shader:ShaderMaterial) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=model
	mesh.material_override=shader
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)
	return mesh

func build(parent:Node3D,dusk:=.0,with_shoals:=true) -> Node3D:
	root=Node3D.new()
	parent.add_child(root)
	root.global_position=HIGH
	var surf:=PlaneMesh.new()
	surf.size=Vector2(148,148)
	surf.subdivide_width=111
	surf.subdivide_depth=111
	water.shader=SEA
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
	sky.set_shader_parameter("evening",dusk)
	add_piece(sphere,sky)
	if with_shoals:preload("res://mithila/space/promise/skyline.gd").install(root,"shoals",0,dusk)
	return root

func cloud(scenery,parent:Node3D,at:Vector3,axes:Vector3,yaw:=.0) -> MeshInstance3D:
	if not vapour.shader:
		vapour.shader=preload("res://mithila/space/scenery/vapour.gdshader")
		vapour.set_shader_parameter("turbulence",water.get_shader_parameter("foam_map"))
		vapour.set_shader_parameter("evening",water.get_shader_parameter("evening"))
	var bank:MeshInstance3D=scenery.prop(parent,"CloudBank",at,yaw)
	bank.material_override=vapour
	bank.scale=axes
	return bank

func move(t:float,run:float,bird:Vector3,shade:=.88) -> void:
	water.set_shader_parameter("distance_run",run)
	water.set_shader_parameter("clock",t)
	sky.set_shader_parameter("clock",t)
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

func currents() -> void:
	for k in 4:
		var g:=G.new()
		for j in 16:
			var a:=TAU*j/16.
			var p:=Vector3(sin(a)*1.437,cos(a)*1.39,.0)
			var d:=Vector3(cos(a),-sin(a),.0)
			g.rod(p-d*.163,p+d*.124,.047,.009,Color("ffdc85") if j%4==0 else Color("d8f4ff"),5)
		spray.append(g.finish(root))

func ridges(scenery) -> void:
	scenery.material.set_shader_parameter("sunset",water.get_shader_parameter("evening"))
	var distant:=G.new()
	for k in 12:
		var x:float=-33.+k*6.
		var height:=8.35+1.88*cos(k*2.4)+2.48*sin(k*.831)
		var base:=Vector3(x,.0,43.91+sin(4.1*k)*1.94)
		KEEP.watchtower(distant,base,height,k)
		KEEP.box(distant,Vector3(x,2.71,41.73),Vector3(6.024,5.49,1.456),KEEP.ROCK)
		KEEP.box(distant,Vector3(x,5.445,41.73),Vector3(6.039,.34,1.777),KEEP.BRASS)
		for j in 4:
			var parapet:=Vector3(x+(j-1.5)*1.5,5.967,41.411)
			KEEP.box(distant,parapet,Vector3(.79,.779,.92),KEEP.ROCK)
		if k%2==0:
			KEEP.watchtower(distant,base+Vector3(3.18,.0,7.631),height*1.28+3.47,k+13)
	peak=KEEP.CRAFT.finish(distant,root,KEEP.CRAFT.Place.GATE)
	scenery.prop(peak,"RampartReef",Vector3.ZERO)
	for side:float in [-1.,1.]:
		scenery.prop(peak,"SeaStacks",Vector3(25.7*side,.0,31.7),side*.715,1.17)
