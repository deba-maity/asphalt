extends RefCounted

const FIELD=preload("res://mithila/space/promise/ashram_field.gd")
const HEARTH=preload("res://mithila/space/promise/hearth.gd")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const SMOKE=preload("res://mithila/space/promise/sacrificial_smoke.gdshader")
const GOLD:=Color("e9ab42")
const WOOD:=Color("632b18")
const EDGE:=Color("ffbf54")
const TWINE:=Color("c5915b")
const KUSA:=Color("837132")
const CLOTH:=Color("ba321e")
const CHALK:=Color("fff1c6")
var gilt:=ShaderMaterial.new()
var root:=Node3D.new()
var fire:=Node3D.new()
var ink:=ShaderMaterial.new()
var cloud:=ShaderMaterial.new()
var rush:MeshInstance3D
var stone:MeshInstance3D
var ranks:=preload("res://mithila/space/promise/ashram_ranks.gd").new()
var burst:=MultiMeshInstance3D.new()
var scatter_at:=-10.
var point:=Vector3.ZERO
var rays:=PackedVector3Array()
var w
var r:=RandomNumberGenerator.new()

func build(walk) -> void:
	w=walk
	r.seed=2308427
	w.district.root.add_child(root)
	root.name="CourtsOfSiddhashrama"
	root.add_child(fire)
	fire.scale=Vector3.ONE*1.38
	fire.position=FIELD.ALTAR-HEARTH.CENTRE*fire.scale
	var grain:Texture2D=HEARTH.new().build(fire)
	gilt.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	gilt.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	gilt.set_shader_parameter("dusk",.12)
	terrace()
	offerings()
	shelters()
	plume(ink,grain,FIELD.ALTAR+Vector3.UP*2.63,Vector2(2.81,4.1),.0)
	rush=plume(cloud,grain,Vector3(.0,2.64,54.7),Vector2(7.42,6.23),1.)
	stone=w.district.object("Rock",Vector3.ZERO)
	stone.scale=Vector3(.65,.5,.56)
	stone.hide()
	fragments()

func terrace() -> void:
	# Every joint follows the same slope used for foot contact and
	# launch height. There is a clear sightline across the whole ramp.
	var stone:=FORM.new()
	var edges:=[-9.4,-8.08,-6.82,-5.48,FIELD.RAMP_TO,-3.0,FIELD.RAMP_FROM]
	for i in range(6):
		var x:float=edges[i]
		var x1:float=edges[i+1]
		for j in 21:
			var z:=58.71+.88*j
			var a:=Vector3(x,w.field.rise(x),z)
			var b:=Vector3(x1,w.field.rise(x1),z)
			var d:=Vector3.BACK*.883
			var warm:=Color("ad7855").lightened(r.randf_range(.0,.137))
			stone.section(a,a+d,b+d,b,warm.darkened(.18),warm)
			stone.rod(a,b,.009,.009,Color("765333"),4)
			stone.rod(a,a+d,.008,.008,Color("694937"),4)
			if j==0:
				var bottom:=Vector3(.0,-1.03,.0)
				stone.section(a,b,b+bottom,a+bottom,warm,warm.darkened(.5))
				stone.rod(a,b,.043,.043,EDGE,6)
			if i==3:stone.rod(b,b+d,.013,.013,TWINE,4)
	var floor_mat:=ShaderMaterial.new()
	floor_mat.shader=preload("res://mithila/space/promise/ashram_stone.gdshader")
	floor_mat.set_shader_parameter("block",preload("res://mithila/space/art/river-stone.webp"))
	floor_mat.set_shader_parameter("earth",preload("res://mithila/space/art/earth.webp"))
	floor_mat.set_shader_parameter("canopy",w.district.ground.get_shader_parameter("shade"))
	w.view.silhouette.receive(floor_mat)
	stone.finish(root).material_override=floor_mat

func frond(g,at:Vector3,tip:Vector3,shade:Color) -> void:
	var half:=at.lerp(tip,.55)
	var blade:=(tip-at).cross(Vector3.BACK).normalized()*.053
	g.section(at,half-blade,tip,half+blade,shade,shade.lightened(.19))

func offerings() -> void:
	var g:=FORM.new()
	var centre:=FIELD.ALTAR
	for s in [-1.,1.]:
		var height:float=w.field.rise(FIELD.POSTS*s)
		for z in [59.17,63.57]:
			var p:=Vector3(FIELD.POSTS*s,height,z)
			g.rod(p,p+Vector3.UP*2.92,.091,.056,WOOD)
			for h in [.19,.21,.29,2.31,2.36,2.54,2.71,2.88]:
				g.rod(p+Vector3.UP*h,p+Vector3.UP*(h+.048),.105,.103,GOLD if h>2.4 else TWINE)
			for i in 7:
				var a:=i*TAU/7.
				var v:=Vector3(cos(a),.0,sin(a))
				var frill:=p+Vector3.UP*2.78
				frond(g,frill,frill+v*.38-Vector3.UP*.31,KUSA)
			g.oval(p+Vector3.UP*2.96,Vector3(.12,.183,.12),GOLD,7)
		# A festoon on each side leaves the flight path over the centre open.
		var prev:=Vector3(FIELD.POSTS*s,height+2.71,59.17)
		for i in range(1,47):
			var t:=i/46.
			var p:=Vector3(FIELD.POSTS*s,height+2.71-.612*sin(t*PI),59.17+4.4*t)
			g.rod(prev,p,.014,.014,TWINE,5)
			g.oval(p,Vector3.ONE*.062,Color("ffbb25") if i%7<5 else CLOTH,5)
			if i%3==0:frond(g,p,p+Vector3(.11*s,-.23,.06),KUSA)
			prev=p
		for i in 4:
			var pot:=centre+Vector3(s*(.88+.11*sin(i)),.0,-.81+i*.427)
			var size:=.179 if i==1 else .106
			g.oval(pot+Vector3.UP*size,Vector3.ONE*size,Color("b85c26"))
			g.rod(pot+Vector3.UP*size*1.69,pot+Vector3.UP*size*2.14,size*.442,size*.628,GOLD)
			for j in 5:
				var q:=pot+Vector3.UP*size*2.14
				var tip:=Vector3(sin(j*1.26)*.12,.09,cos(j*1.26)*.12)
				frond(g,q,q+tip,KUSA)
	# Chalk and ochre lines encircle the altar, with a break at the sage's mat.
	for c in 3:
		var rad:=1.41+c*.09
		var begin:=centre+Vector3(.0,.018,rad)
		for j in range(1,69):
			var t:=TAU*j/68.
			var end:=centre+Vector3(sin(t)*rad,.018,cos(t)*rad)
			if j<46 or j>55:g.rod(begin,end,.014,.017,CHALK if c!=1 else CLOTH,4)
			begin=end
	# Kusha mat, ladle and fresh flowers on the approach to the hearth.
	var a:=FIELD.SAGE
	for i in 22:
		var v:=a+Vector3(-.42,.02,-.46+i*.043)
		g.rod(v,v+Vector3.RIGHT*.79,.021,.021,KUSA.lightened(.32 if i%4 else .15),4)
	for j in 75:
		var t:=r.randf_range(.0,TAU)
		var pos:=centre+Vector3(sin(t),.0,cos(t))*r.randf_range(1.17,2.17)
		if pos.x< -1.86:continue
		g.oval(pos+Vector3.UP*.024,Vector3(.042,.024,.033),CHALK if j%3 else GOLD,4)
	g.finish(root).material_override=gilt

func shelters() -> void:
	# Low thatched shelters sit outside the playable court.
	var g:=FORM.new()
	for s in [-1.,1.]:
		var hut:=Vector3(8.81*s,.0,49.73)
		for j in 31:
			var angle:=j*TAU/31.
			var pole:=hut+Vector3(2.32*cos(angle),.0,2.32*sin(angle))
			var material:=Color("805235").lightened(.079*sin(9.*angle))
			if pole.z<hut.z+1.87:
				g.rod(pole,pole+Vector3.UP*2.27,.255,.19,material,9)
			else:
				# Recess the inner face so the opening reads as a shaded doorway.
				var inner:=pole-Vector3.BACK*.62
				g.rod(inner,inner+Vector3.UP*2.27,.266,.266,Color("241b15"),8)
			for y in [.23,1.42,1.96]:
				var rim:=hut+Vector3(2.41*cos(angle),y,2.41*sin(angle))
				var theta:=angle+TAU/31.
				if rim.z<hut.z+1.92 or y>1.82:
					g.rod(rim,hut+Vector3(2.41*cos(theta),y,2.41*sin(theta)),.067,.067,WOOD,6)
		for j in [-1.,1.]:
			var pillar:=hut+Vector3(j*1.61,.0,1.95)
			g.rod(pillar,pillar+Vector3.UP*2.17,.097,.102,WOOD)
			for y in [.17,1.77,1.84]:
				g.rod(pillar+Vector3.UP*y,pillar+Vector3.UP*(y+.039),.119,.112,TWINE)
		for ring in 3:
			var centre:=hut+Vector3(.0,-.028+ring*.093,1.27)
			g.rod(centre,centre+Vector3.UP*.092,2.11-.29*ring,2.11-.29*ring,Color("755543"),27)
		for tier in 6:
			var up:=Vector3.UP*(2.08+tier*.232)
			var rad:=3.02-tier*.416
			g.rod(hut+up,hut+up+Vector3.UP*.346,rad,rad-.574,KUSA.lightened(.12+.036*tier),38)
			for k in 61:
				var t:=k*TAU/61.
				var axis:=Vector3(sin(t),.0,cos(t))
				var low:=hut+up+axis*rad
				g.rod(low-Vector3.UP*r.randf_range(.0,.11),low-axis*.457+Vector3.UP*.23,.038,.044,TWINE.darkened(r.randf_range(.0,.27)),4)
		g.rod(hut+Vector3.UP*3.21,hut+Vector3.UP*3.76,.632,.088,TWINE)
	g.finish(root).material_override=gilt

func plume(mat:ShaderMaterial,grain:Texture2D,p:Vector3,size:Vector2,broad:float) -> MeshInstance3D:
	mat.shader=SMOKE
	mat.set_shader_parameter("turbulence",grain)
	mat.set_shader_parameter("broad",broad)
	mat.set_shader_parameter("ash",broad)
	var mesh:=PlaneMesh.new()
	mesh.size=size
	mesh.orientation=PlaneMesh.FACE_Z
	mesh.subdivide_depth=14
	mesh.subdivide_width=6
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=mat
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin=3.2
	root.add_child(part)
	part.position=p
	return part

func fragments() -> void:
	var source:=MultiMesh.new()
	source.transform_format=MultiMesh.TRANSFORM_3D
	source.use_colors=true
	var chip:=PrismMesh.new()
	chip.size=Vector3(.058,.095,.082)
	source.mesh=chip
	source.instance_count=31
	var sparks:=StandardMaterial3D.new()
	sparks.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sparks.vertex_color_use_as_albedo=true
	burst.material_override=sparks
	burst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.multimesh=source
	root.add_child(burst)
	for i in source.instance_count:
		rays.append(Vector3(r.randf_range(-1.,1.),r.randf_range(-.28,1.2),r.randf_range(-1.,1.)).normalized()*r.randf_range(1.9,5.01))
	burst.hide()

func scatter(where:Vector3,heat:Color) -> void:
	point=where
	scatter_at=w.clock
	for i in rays.size():burst.multimesh.set_instance_color(i,heat.lerp(CHALK,r.randf_range(.0,.83)))

func day_six() -> void:
	var grade:ShaderMaterial=w.district.grade
	var t:float=w.age if w.phase=="days" else .0
	var storm:float=.43 if w.leg in [1,2,3,4] else .0
	if w.phase=="calm":storm*=1.-smoothstep(.0,1.52,w.age)
	var dark:=sin(PI*smoothstep(.0,2.43,t))
	grade.set_shader_parameter("dusk",.11+.67*dark)
	grade.set_shader_parameter("watch",dark*.48)
	grade.set_shader_parameter("storm",storm)
	w.district.horizon.material_override.set_shader_parameter("sunset",.16+.84*dark)
	# The shadow source pivots with the cut from dusk to the sixth dawn.
	if t>.0:
		w.view.sun.rotation_degrees=Vector3(-38.-22.*dark,14.+92.*t/2.43,.0)

func frame() -> void:
	var t:float=w.clock-scatter_at
	burst.visible=t>=.0 and t<.82
	if burst.visible:
		var shrink:=1.-smoothstep(.28,.82,t)
		for i in rays.size():
			var p:=point+rays[i]*t+Vector3.DOWN*4.9*t*t
			var b:=Basis(rays[i].normalized(),t*13.).scaled(Vector3.ONE*shrink)
			burst.multimesh.set_instance_transform(i,Transform3D(b,p))
	var wind:float=w.airflow()
	var aftermath:float=smoothstep(.0,1.08,w.age) if w.phase=="scattered" else .0
	ink.set_shader_parameter("seconds",w.clock)
	ink.set_shader_parameter("wind",wind)
	ink.set_shader_parameter("thickness",.58+.39*absf(wind))
	cloud.set_shader_parameter("seconds",w.clock)
	cloud.set_shader_parameter("wind",wind*.62)
	cloud.set_shader_parameter("thickness",(1.-aftermath)*(2.34 if w.leg==3 else 1.13))
	rush.visible=w.leg in [3,4]
	rush.position.x=wind*(.32+aftermath*9.34)
	day_six()
	ranks.frame()
	stone.visible=w.phase in ["signal","attack"] and w.leg==1 and w.wave!=1
	if stone.visible:
		if w.phase=="signal":w.shot.carry(ranks.fist)
		stone.rotation=Vector3(.5,1.,.3)*w.shot.time*3.33
		stone.position=w.shot.seen-stone.basis*stone.get_aabb().get_center()
