extends RefCounted
# Small independent volumes lean into the same updraft. The close camera
# can move around the fire without revealing a cut-out or a billboard edge.
const BURN=preload("res://mithila/space/promise/burn.gdshader")
const GLOW=preload("res://mithila/space/promise/char.gdshader")
const CENTRE:=Vector3(.0,.0,-1.25)
var rng:=RandomNumberGenerator.new()

func group(root: Node3D,shape: Mesh,ink: ShaderMaterial,items: Array) -> void:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=shape
	batch.use_custom_data=true
	batch.instance_count=items.size()
	for i in items.size():
		batch.set_instance_transform(i,items[i][0])
		batch.set_instance_custom_data(i,items[i][1])
	var actor:=MultiMeshInstance3D.new()
	actor.multimesh=batch
	actor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.material_override=ink
	actor.extra_cull_margin=.97
	actor.position=CENTRE
	root.add_child(actor)

func pose(p: Vector3,angle: float,rad: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,angle)*Basis.IDENTITY.scaled(rad),p)

func build(root: Node3D) -> Texture2D:
	rng.seed=827244
	var fire:=ShaderMaterial.new()
	fire.shader=BURN
	var ash:=ShaderMaterial.new()
	ash.shader=GLOW
	var centre:=root.to_global(CENTRE)
	for mat:ShaderMaterial in [fire,ash]:
		mat.set_shader_parameter("fire_pit",centre)
		mat.set_shader_parameter("pit_scale",maxf(root.global_basis.x.length(),.001))
	var noise:=FastNoiseLite.new()
	noise.seed=15314
	noise.frequency=.067
	noise.fractal_octaves=4
	noise.fractal_gain=.59
	var texture:=ImageTexture.create_from_image(noise.get_seamless_image(160,160))
	fire.set_shader_parameter("smoke",texture)
	ash.set_shader_parameter("bark",texture)
	preload("res://mithila/space/promise/altar.gd").new().build(root,texture,CENTRE)
	var plate:=BoxMesh.new()
	plate.size=Vector3.ONE
	var trim: Array=[]
	trim.append([pose(Vector3(0.,.442,0.),0.,Vector3(.678,.048,.677)),Color(.1,.0,.0,.0)])
	for i in 4:
		var a:=PI*.5*i
		var dir:=Vector3(sin(a),0.,cos(a))
		var loc:=dir*.33+Vector3.UP*.45
		trim.append([pose(loc,a,Vector3(.69,.083,.033)),Color(.2,.0,.0,.15)])
		trim.append([pose(loc+Vector3.UP*.045,a,Vector3(.697,.011,.04)),Color(.3,.0,.0,.25)])
	group(root,plate,ash,trim)
	var stone:=SphereMesh.new()
	stone.height=1.
	stone.radius=.5
	stone.rings=4
	stone.radial_segments=8
	var coals: Array=[]
	for x in range(-4,5):
		for z in range(-4,5):
			var p:=Vector3(.066*x+rng.randf_range(-.013,.013),rng.randf_range(.464,.477),.065*z+rng.randf_range(-.014,.014))
			var fit:=Vector3(.104,rng.randf_range(.048,.081),.078)
			coals.append([pose(p,rng.randf_range(.0,PI),fit),Color(rng.randf(),.0,.0,.53)])
	group(root,stone,ash,coals)
	var wood:=CylinderMesh.new()
	wood.radial_segments=21
	wood.rings=14
	wood.top_radius=.036
	wood.bottom_radius=.038
	wood.height=.50
	var billets: Array=[]
	for i in 7:
		var top:=i>=4
		var off:=(i-(5. if top else 1.5))*.106
		var loc:=Vector3(.0 if top else off,.571 if top else .509,off if top else .0)
		var axis:=Basis(Vector3.UP,(PI*.5 if top else .0)+.184*sin(i*1.714))*Basis(Vector3.RIGHT,PI*.5+.05*sin(i))
		billets.append([Transform3D(axis,loc),Color(rng.randf(),.0,.0,.86)])
	group(root,wood,ash,billets)
	var flame:=SphereMesh.new()
	flame.radial_segments=12
	flame.height=1.
	flame.radius=.5
	flame.rings=23
	var tongues: Array=[]
	for i in 12:
		var u:=i*2.3999632
		var r:=sqrt(i/11.)*.198
		var loc:=Vector3(sin(u)*r,.498+.012*cos(u),cos(u)*r)
		var height:=(.563-r*.91)*rng.randf_range(.76,1.16)
		var width:=.155-.24*r
		var spin:=Color(rng.randf(),height,width,.0)
		tongues.append([Transform3D(Basis.IDENTITY,loc),spin])
	group(root,flame,fire,tongues)
	return texture
