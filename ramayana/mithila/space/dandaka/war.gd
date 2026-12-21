extends RefCounted
# The same clearing survives three visits. Reconstruct the advancing line,
# broken wheels and spent arrows from the current checkpoint after a load.
const HOST=preload("res://mithila/space/dandaka/formation.gd")
const ARROW=preload("res://scripts/arrow.gd")
const DUST=preload("res://mithila/space/dandaka/dust.gdshader")
const SHADE=preload("res://mithila/space/kosala/groundshade.gdshader")
var root:Node3D
var p
var w
var host
var ruins:Array[Node3D]=[]
var layers:Array[Node3D]=[]
var screen:ShaderMaterial
var phase:=.0
var last:=.0
var pressure:=.0
var seedling:=RandomNumberGenerator.new()

func build(owner_props) -> void:
	p=owner_props
	w=p.w
	seedling.seed=1728
	root=p.bundle(p.root,Vector3.ZERO)
	if w.area=="janasthana":
		host=HOST.new()
		host.form(w,root,19,4)
		host.root.position.z=-25.71
	for at:Vector3 in [Vector3(-8.8,.0,-.38),Vector3(8.1,.0,-8.48),Vector3(-8.,.0,-15.72)]:
		ruins.append(cart(at))
	var volley:=ARROW.new()
	root.add_child(volley)
	var shaft:Mesh=volley.get_child(0).mesh
	for j in 4:layers.append(scatter(shaft,j))
	volley.queue_free()
	atmosphere()
	advance()
	p=null

func cart(at:Vector3) -> Node3D:
	var ruin:Node3D=p.bundle(root,at)
	ruin.rotation.y=seedling.randf_range(-1.8,.78)
	var box:MeshInstance3D=p.part("carriage",ruin,Vector3(.0,.091,.0),.0,false)
	box.rotation.z=.472
	box.rotation.x=-.263
	var hub:MeshInstance3D=p.part("wheel",ruin,Vector3(1.513,.733,.0),-.13,false)
	hub.rotation.z=.411
	var wheel:MeshInstance3D=p.part("wheel",ruin,Vector3(-2.152,.197,.82),.2,false)
	wheel.rotation.z=1.417
	var flag:MeshInstance3D=p.part("dhvaja",ruin,Vector3(.048,.286,.483),.0,false)
	flag.rotation.z=-1.34
	flag.rotation.y=.47
	var mat:=ShaderMaterial.new()
	mat.shader=SHADE
	mat.set_shader_parameter("strength",.71)
	var floor_piece:=PlaneMesh.new()
	floor_piece.size=Vector2(5.91,6.4)
	var shade:=MeshInstance3D.new()
	shade.mesh=floor_piece
	shade.material_override=mat
	ruin.add_child(shade)
	shade.position.y=.017
	return ruin

func scatter(shaft:Mesh,index:int) -> Node3D:
	var ground:Node3D=p.bundle(root,Vector3(.0,.0,12.-index*8.))
	var embed:=MultiMeshInstance3D.new()
	embed.material_override=p.shafts
	embed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=shaft
	mm.instance_count=46
	for i in mm.instance_count:
		var at:=Vector3(seedling.randf_range(-13.,13.),.017,seedling.randf_range(-7.,7.))
		if absf(at.x)<2.47:at.x+=signf(at.x)*3.91
		var turn:=Basis.from_euler(Vector3(seedling.randf_range(-.24,-1.33),seedling.randf_range(-.96,.96),.0))
		mm.set_instance_transform(i,Transform3D(turn.scaled(Vector3(2.1,1.,1.37)),at))
	embed.multimesh=mm
	ground.add_child(embed)
	for i in 4:
		var side:float=-1. if i%2 else 1.
		var flag:MeshInstance3D=p.part("dhvaja",ground,Vector3(side*seedling.randf_range(9.,15.),.72,seedling.randf_range(-6.,5.)),.0,false)
		flag.rotation=Vector3(seedling.randf_range(-.36,.361),i*2.14,side*seedling.randf_range(.417,1.23))
	return ground

func atmosphere() -> void:
	screen=ShaderMaterial.new()
	screen.shader=DUST
	var drift:=MultiMeshInstance3D.new()
	root.add_child(drift)
	drift.material_override=screen
	drift.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=29 if w.view.quality==0 else 45
	mm.mesh=QuadMesh.new()
	for j in mm.instance_count:
		var x:=seedling.randf_range(-17.,17.)
		var z:=seedling.randf_range(-31.,9.)
		var y:=seedling.randf_range(.14,1.21)
		if absf(x)<5.2 and z> -19.:x+=signf(x)*6.83
		var scale:=seedling.randf_range(5.91,12.11)
		var alpha:=seedling.randf_range(.65,1.) if z< -19. else seedling.randf_range(.312,.61)
		mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,Vector3(x,y,z)))
		mm.set_instance_custom_data(j,Color(scale,seedling.randf_range(.21,.476),alpha,seedling.randf()))
	drift.custom_aabb=AABB(Vector3(-28.,-.3,-41.),Vector3(56.,8.,58.))
	drift.multimesh=mm

func advance() -> void:
	var area:String=w.area
	var leg:int=w.leg
	if host:host.root.visible=leg<6
	ruins[0].visible=area!="janasthana" or leg>=3
	ruins[1].visible=area=="khara" or area=="trishira" and leg>=1
	ruins[2].visible=area=="khara" and leg>=2
	for j in layers.size():
		layers[j].visible=area!="janasthana" or leg>[0,1,3,5][j]
	pressure=.33 if area=="janasthana" and leg<6 else .19 if area=="trishira" else .14

func tick(dt:float) -> void:
	# The marching host flushes the doves that usually feed beside the path.
	for dove in w.district.birds.flock:
		if absf(dove.home.x)<14. and absf(dove.home.z)<24. and dove.elapsed< -1.:
			dove.elapsed=-.36*dove.seed
			dove.loops=31
	phase+=dt
	screen.set_shader_parameter("drift",phase)
	screen.set_shader_parameter("depth",pressure+.04*sin(.71*phase))
	if host and host.root.visible and phase-last>.138:
		host.advance(phase-last,.241 if host.distance<2.1 else .0)
		host.root.position.z-=25.71
		last=phase
