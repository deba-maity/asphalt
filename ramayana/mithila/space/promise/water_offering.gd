extends RefCounted
# A spun copper vessel. The lower body, band, lip, water and reflected
# flower geometry all follow the same two-hand placement.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const PETALS=preload("res://mithila/space/promise/bowl_petals.gdshader")
const SURFACE=preload("res://mithila/space/promise/hospitality.gdshader")
const SIZE:=.189
const LINE:=.044
const CORAL:=Color("c74d3d")
const SAFFRON:=Color("ffa723")
const IVORY:=Color("fff9e0")
const COUNT:=346
var bowl:=Node3D.new()
var cascade:=Node3D.new()
var falling:=MultiMesh.new()
var pigment:=ShaderMaterial.new()
var mirror:=ShaderMaterial.new()
var material:=ShaderMaterial.new()
var error:=.0
var elapsed:=-1.

var reflection:=Vector3.ZERO
var low:Vector3

func hoop(g,radius:float,height:float,width:float,hue:Color) -> void:
	var start:=Vector3(.0,height,radius)
	for j in range(1,53):
		var a:=TAU*j/52.
		var end:=Vector3(sin(a)*radius,height,radius*cos(a))
		g.rod(start,end,width,width,hue,6)
		start=end

func spin() -> void:
	var g:=FORM.new()
	var brass:=Color("dda85a")
	var copper:=Color("b3572b")
	var shade:=Color("773116")
	g.rod(Vector3.DOWN*.092,Vector3.DOWN*.077,.088,.079,shade,54)
	g.rod(Vector3.DOWN*.077,Vector3.DOWN*.031,.079,.156,copper,54)
	g.rod(Vector3.DOWN*.031,Vector3.UP*.038,.156,SIZE,copper,54)
	g.rod(Vector3.UP*.038,Vector3.UP*.071,SIZE,.182,copper,54)
	g.rod(Vector3.UP*.071,Vector3.UP*.038,.18,.173,brass,54)
	for i in 53:
		var a:=TAU*i/53.
		var axis:=Vector3(sin(a),.0,cos(a))
		var side:=Vector3(axis.z,.0,-axis.x)
		g.section(axis*.164-Vector3.UP*.023,axis*.178+side*.008,axis*.19+Vector3.UP*.029,axis*.178-side*.008,shade,brass)
	for h in [.033,.041,.048,.069]:hoop(g,SIZE,h,.003 if h<.06 else .0056,brass if h!=.041 else shade)
	hoop(g,.156,-.032,.004,brass)
	hoop(g,.092,-.084,.007,brass)
	var metal:=ShaderMaterial.new()
	metal.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	metal.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	g.finish(bowl).material_override=metal
	var surface:=CylinderMesh.new()
	surface.top_radius=.177
	surface.bottom_radius=.172
	surface.height=.008
	surface.radial_segments=60
	var disc:=MeshInstance3D.new()
	disc.position.y=LINE-.004
	disc.mesh=surface
	disc.material_override=material
	bowl.add_child(disc)

func build(w,p:Vector3) -> void:
	low=p
	w.district.root.add_child(bowl)
	w.district.root.add_child(cascade)
	bowl.position=low
	material.shader=SURFACE
	material.set_shader_parameter("sky",w.district.heavens)
	spin()
	# The in-air and reflected petals are two views of one set of transforms.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a:=TAU*i/8.
		var b:=TAU*(i+1)/8.
		surface.add_vertex(Vector3.ZERO)
		for t in [a,b]:
			surface.add_vertex(Vector3(.031*sin(t),.014*absf(sin(t)),.041*cos(t)))
	surface.generate_normals()
	falling.mesh=surface.commit()
	falling.transform_format=MultiMesh.TRANSFORM_3D
	falling.use_custom_data=true
	falling.instance_count=COUNT
	for mat in [pigment,mirror]:
		mat.shader=PETALS
		var part:=MultiMeshInstance3D.new()
		part.multimesh=falling
		part.material_override=mat
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin=14.
		cascade.add_child(part)
	mirror.set_shader_parameter("reflected",true)
	mirror.render_priority=2
	var rng:=RandomNumberGenerator.new()
	rng.seed=49107
	for i in COUNT:
		var pos:=Vector3(rng.randf_range(-1.92,1.91),rng.randf_range(2.13,7.51),rng.randf_range(-1.61,1.82))
		var at:=Vector3(low.x-.509,.0,low.z+.134)+pos
		var size:=rng.randf_range(.661,1.331)
		falling.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),at))
		var ink:Color=[IVORY,IVORY,SAFFRON,IVORY,CORAL][i%5]
		falling.set_instance_custom_data(i,Color(ink,rng.randf()))
	cascade.hide()

func give(person,grip,amount:float,hold:float) -> void:
	var raised:=Vector3(low.x,1.142,low.z)
	var center:Vector3=person.position+person.global_basis.z.normalized()*.508+Vector3.UP*1.079
	var arc:=low.lerp(raised,smoothstep(.0,.39,amount)).lerp(center,smoothstep(.19,1.,amount))
	bowl.position=grip.balance(person,arc,SIZE) if amount>.0 else low
	error=grip.carry(person,bowl.position,SIZE,hold,.26)
	reflection=bowl.position+Vector3.UP*LINE
	material.set_shader_parameter("water_level",reflection)
	mirror.set_shader_parameter("water_level",reflection)

func bloom(t:float) -> void:
	elapsed=t
	cascade.visible=t>=.0
	material.set_shader_parameter("moment",maxf(.0,t))
	if t<.0:return
	# Both passes read the same render time. Each flower's seed is fixed
	# when we enter the clearing, including on a return from Pause.
	pigment.set_shader_parameter("moment",t)
	mirror.set_shader_parameter("moment",t)
	if t>10.44:cascade.hide()
