extends RefCounted

const CARVE=preload("res://mithila/space/dandaka/carving.gd")
const PATINA=preload("res://mithila/space/dandaka/emboss.gdshader")
const NUM:=232
const BRONZE:=Color("c18c43")
const GILT:=Color("fbcc78")
const METAL:=Color("717e86")
const IRON:=Color("414548")
const EDGE:=Color("e0ded2")
const WRAP:=Color("542921")
var axe:=Node3D.new()
var leaves:=MultiMesh.new()
var speeds:=PackedVector3Array()
var seed_points:=PackedVector3Array()
var last:=Vector3.ZERO
var travel:=.0
var strength:=.0
var swirl:=.0
var settle:=.0

func forged(g,parent:Node3D) -> void:
	var mat:=ShaderMaterial.new()
	mat.shader=PATINA
	mat.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	g.finish(parent).material_override=mat

func form_axe() -> void:
	var g:=CARVE.new()
	g.rod(Vector3.DOWN*.526,Vector3.UP*.668,.022,.021,WRAP,14)
	for i in 38:
		var y:float=-.241+.012*i
		g.rod(Vector3.UP*y,Vector3.UP*(y+.008),.0235,.0235,Color("82412e"),12)
	for y:float in [-.533,-.508,-.264,-.24,.216,.242,.453,.497,.665]:
		g.rod(Vector3.UP*y,Vector3.UP*(y+.018),.028,.028,GILT if y<.0 else BRONZE,14)
	g.rod(Vector3.UP*.517,Vector3.UP*.666,.042,.037,IRON,14)
	g.rod(Vector3.UP*.672,Vector3.UP*.711,.029,.004,BRONZE,12)
	# A swept crescent cutting edge with a convex hammered cheek and a short poll.
	g.rod(Vector3.UP*.584,Vector3(.112,.584,.0),.053,.034,IRON,9)
	g.rod(Vector3(.104,.584,.0),Vector3(.123,.584,.0),.047,.047,BRONZE,10)
	for i in 18:
		var a:float=-1.+i/9.
		var b:float=a+1./9.
		var tip_a:=Vector3(-.296+.078*a*a,.568+.242*a,.0)
		var tip_b:=Vector3(-.296+.078*b*b,.568+.242*b,.0)
		for side:float in [-1.,1.]:
			var heel_a:=Vector3(-.013,.582+.062*a,.029*side)
			var heel_b:=Vector3(-.013,.582+.062*b,.029*side)
			var ridge_a:=heel_a.lerp(tip_a,.785)+Vector3(.0,.0,.006*side)
			var ridge_b:=heel_b.lerp(tip_b,.785)+Vector3(.0,.0,.006*side)
			g.section(heel_a,ridge_a,ridge_b,heel_b,IRON,METAL)
			g.section(ridge_a,tip_a,tip_b,ridge_b,METAL,EDGE)
			g.rod(ridge_a,ridge_b,.003,.003,GILT,4)
			if i%3==0:
				g.rod(heel_a.lerp(ridge_a,.24),heel_a.lerp(ridge_a,.67),.0064,.0008,BRONZE,6)
	forged(g,axe)

func build(parent:Node3D,where:Vector3) -> void:
	parent.add_child(axe)
	form_axe()
	var geo:=SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		geo.add_vertex(Vector3(.0,.017,.0))
		for j in [i,i+1]:
			var a:float=j*TAU/10.
			geo.add_vertex(Vector3(.046*sin(a),.023*cos(2.*a),.124*cos(a)))
	geo.generate_normals()
	leaves.transform_format=MultiMesh.TRANSFORM_3D
	leaves.use_custom_data=true
	leaves.mesh=geo.commit()
	leaves.instance_count=NUM
	var drawing:=MultiMeshInstance3D.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://mithila/space/promise/bowl_petals.gdshader")
	drawing.extra_cull_margin=25.
	drawing.material_override=mat
	drawing.multimesh=leaves
	drawing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(drawing)
	drawing.position=where
	var rng:=RandomNumberGenerator.new()
	rng.seed=571144
	var stains:=[Color("878730"),Color("546323"),Color("a78e29"),Color("7d531d"),Color("de8d2b"),Color("bf7319")]
	for i in NUM:
		speeds.append(Vector3(rng.randf_range(3.7,9.4),rng.randf_range(.53,2.16),rng.randf_range(-1.44,1.86)))
		seed_points.append(Vector3(rng.randf_range(.0,18.),rng.randf_range(.0,6.),rng.randf_range(-10.,5.)))
		leaves.set_instance_custom_data(i,stains[i%stains.size()])

func weather(dt:float,intensity:float,release:bool) -> void:
	strength=lerpf(strength,intensity,1.-exp(-dt*(3.2 if release else 2.1)))
	travel+=dt*strength
	swirl+=dt*(.41+strength)
	settle=settle+dt if release else .0
	var drift:=smoothstep(.0,1.78,settle)
	for i in NUM:
		var seed_p:=seed_points[i]
		var speed:=speeds[i]
		var turn:=swirl*2.77+i*7.82
		var x:=fposmod(seed_p.x+speed.x*travel,18.)-9.
		var y:=fposmod(seed_p.y-speed.y*travel,6.18)+.24*sin(turn)
		var z:=fposmod(seed_p.z+speed.z*travel,14.86)-9.65+.41*sin(turn*.73)
		var u:=clampf(1.-drift*(1.+.117*cos(i)),.0,1.)
		y=maxf(.031,y*u*u)
		var flutter:=minf(1.,y*3.1)*u
		var r:=Basis.from_euler(Vector3(flutter*(.34+.924*sin(turn)),i*2.13+travel*.764,flutter*(.68+.97*sin(.55*turn))))
		var k:=smoothstep(.02,.71,absf(y-1.54)+absf(x)+absf(z))*(.646+.218*sin(i*8.21))
		if y>2.:k*=.77+strength*.3
		leaves.set_instance_transform(i,Transform3D(r.scaled(Vector3.ONE*k),Vector3(x,y,z)))

func in_hand(man,hands) -> void:
	var body:Basis=man.global_basis.orthonormalized()
	var rail:Basis=body*Basis.from_euler(Vector3(-.423,-.205,.189))
	var shoulder:Vector3=man.rig.get_bone_global_pose(man.rig.find_bone("upperarm_r")).origin
	var grip:Vector3=man.rig.to_global(shoulder+Vector3(-.157,-.285,.289))
	axe.global_position=hands.handle(man,false,grip,rail)
	axe.global_basis=rail
