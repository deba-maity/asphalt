extends RefCounted
var cart:Node3D
var carriage:Node3D
var wheels:Array[MeshInstance3D]=[]
var horses:Array=[]
var contacts:Node3D
var stride:=.0
var clock:=.0
var reins:=ImmediateMesh.new()
var harness:MeshInstance3D
var leather:=StandardMaterial3D.new()
var contact:=.0
var tension:=.0

func build(prop) -> void:
	cart=prop.bundle(prop.root,Vector3.ZERO)
	carriage=prop.bundle(cart,Vector3.UP*.77)
	prop.part("carriage",carriage)
	prop.part("canopy",carriage)
	for s in [-1.,1.]:
		wheels.append(prop.part("wheel",carriage,Vector3(s*1.414,0.,.0)))
		var mare:=preload("res://mithila/space/kosala/team.gd").new()
		mare.build(prop,cart,horses.size())
		horses.append(mare)
	add_shadows(prop)
	attach()
	cart.rotation.y=PI

func update_leg(w) -> void:
	var stop:Vector3={"departure":Vector3(3.2,0,71.3),"ganga":Vector3(-25.,0.,44.)}.get(w.area,Vector3(0,0,68))
	cart.position=stop
	cart.visible=w.area!="ganga" or w.leg<7
	if w.area=="tamasa":
		if w.leg>=1:
			cart.position=Vector3(-30.,0.,20.)
			cart.rotation.y=.93
		if w.leg>=4:cart.rotation.y=PI

func idle(dt:float) -> void:
	if harness:harness.hide()
	motion(.0,dt,.0)

func motion(speed:float,dt:float,steer:float) -> void:
	var rate:=maxf(absf(speed),absf(steer)*.772)
	var active:=smoothstep(.0,.82,rate)
	clock+=dt
	var trot:=smoothstep(2.05,3.87,rate)
	var step:=lerpf(1.448,2.798,trot)
	stride=fposmod(stride+rate*dt/step,1.)
	for wheel in wheels:wheel.rotation.x+=speed*dt/.77
	var rise:=sin(stride*TAU*2.)
	carriage.position.y=.77+.009*active*rise
	carriage.rotation.z=-steer*.012
	contacts.visible=cart.position.y>-.08
	for i in 2:
		horses[i].animate(stride+float(i)*.251,speed,dt,steer,step,trot)

func add_shadows(prop) -> void:
	contacts=prop.bundle(cart,Vector3.UP*.018)
	var material:=ShaderMaterial.new()
	material.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	material.set_shader_parameter("strength",.71)
	var quad:=PlaneMesh.new()
	quad.size=Vector2.ONE
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=quad
	mm.instance_count=5
	mm.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3(4.18,1.,5.25)),Vector3.ZERO))
	for i in 2:
		var side:=1. if i else -1.
		mm.set_instance_transform(1+i,Transform3D(Basis.from_scale(Vector3(.47,1.,1.33)),Vector3(side*1.412,.0,.0)))
		mm.set_instance_transform(3+i,Transform3D(Basis.from_scale(Vector3(1.65,1.,3.61)),Vector3(side*.78,.0,3.98)))
	var draw:=MultiMeshInstance3D.new()
	draw.multimesh=mm
	draw.material_override=material
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contacts.add_child(draw)

func attach() -> void:
	harness=MeshInstance3D.new()
	harness.name="Reins"
	harness.mesh=reins
	leather.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	leather.albedo_color=Color("784323")
	leather.cull_mode=BaseMaterial3D.CULL_DISABLED
	harness.material_override=leather
	harness.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cart.add_child(harness)
	harness.hide()

func guide(w,lean:float,dt:float) -> void:
	var driver=w.view.actors.sumantra
	harness.show()
	tension=lerpf(tension,lean,1.-exp(-dt*9.))
	reins.clear_surfaces()
	reins.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var side:float=1. if k==1 else -1.
		var mount:=driver.rig.find_bone("upperarm_l" if k==1 else "upperarm_r") as int
		var shoulder:Vector3=driver.rig.get_bone_global_pose(mount).origin
		var palm:Vector3=driver.to_global(shoulder+Vector3(-side*.061,-.223+.016*sin(clock*3.6+side),.366+tension*side*.42))
		var towards:Vector3=cart.global_basis.x*(-side)
		var facing:Vector3=cart.global_basis.z+Vector3.UP*.18
		var residual:float=w.props.hands.touch(driver,k==1,palm,towards,facing,1.,.77)
		contact=maxf(contact,residual)
		var a:=cart.to_local(driver.palm(k==1))
		var to:=cart.to_local(horses[k].bridle())
		var sag:=.227+.038*sin(clock*3.+float(k))
		var prior:=a
		for j in range(1,13):
			var f:=float(j)/12.
			var p:=a.lerp(to,f)
			p.y-=sin(PI*f)*(sag-side*tension*.81)
			p.x+=side*.194*sin(PI*f)
			for width in [Vector3.UP*.013,Vector3.RIGHT*.009]:
				for vertex:Vector3 in [prior-width,prior+width,p+width,prior-width,p+width,p-width]:
					reins.surface_add_vertex(vertex)
			prior=p
	reins.surface_end()
