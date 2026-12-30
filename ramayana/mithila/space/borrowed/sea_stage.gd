extends RefCounted

const SEA=preload("res://mithila/space/borrowed/ocean.gdshader")
const SKY=preload("res://mithila/space/borrowed/ocean_sky.gdshader")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HIGH:=Vector3(.0,184.,.0)
var root:Node3D
var water:=ShaderMaterial.new()
var sky:=ShaderMaterial.new()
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
	water.set_shader_parameter("evening",dusk)
	add_piece(surf,water).extra_cull_margin=.71
	var sphere:=SphereMesh.new()
	sphere.radius=83.
	sphere.height=166.
	sphere.radial_segments=32
	sphere.rings=17
	sky.shader=SKY
	sky.set_shader_parameter("evening",dusk)
	add_piece(sphere,sky)
	if with_shoals:preload("res://mithila/space/promise/skyline.gd").install(root,"shoals",0,dusk)
	return root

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

func raise_mainaka() -> void:
	var stone:=G.new()
	island(stone,Vector3.ZERO,7.9,7.6,true)
	island(stone,Vector3(-5.76,.0,1.85),4.73,4.96,true)
	island(stone,Vector3(6.06,.0,.63),4.62,5.61,true)
	for k in 9:
		# Leave the approach and the open ledge clear for Hanuman.
		if k in [6,7,8]:continue
		var a:=TAU*k/9.
		var p:=Vector3(2.25*cos(a),7.44,2.25*sin(a))
		stone.rod(p,p+Vector3.UP*.89,.076,.058,Color("623728"),6)
		stone.oval(p+Vector3.UP,Vector3(.613,.55,.672),Color("477044"),6)
	peak=stone.finish(root)

func currents() -> void:
	for k in 4:
		var g:=G.new()
		for j in 16:
			var a:=TAU*j/16.
			var p:=Vector3(sin(a)*1.437,cos(a)*1.39,.0)
			var d:=Vector3(cos(a),-sin(a),.0)
			g.rod(p-d*.163,p+d*.124,.047,.009,Color("ffdc85") if j%4==0 else Color("d8f4ff"),5)
		spray.append(g.finish(root))

func ridges() -> void:
	var distant:=G.new()
	for k in 8:
		var x:float=-35.+k*10.
		island(distant,Vector3(x,.0,47.),7.1,3.568+2.4*sin(2.01*k))
	for k in 23:
		var x:float=-29.+k*2.75
		var peak_y:=9.54+1.88*cos(k*2.4)+3.48*sin(k*.403)
		var peak_at:=Vector3(x,peak_y,42.34+sin(4.1*k)*2.74)
		var gold:=Color("ecc67b")
		distant.rod(Vector3(x,.0,peak_at.z),peak_at,2.48,1.08,Color("513947"),8)
		distant.rod(peak_at,peak_at+Vector3.UP*2.641,1.614,.071,gold,8)
		for j in 3:
			var ledge:=peak_at-Vector3.UP*.84*j
			distant.rod(ledge-Vector3.UP*.184,ledge,1.32,1.414,gold,8)
	peak=distant.finish(root)
