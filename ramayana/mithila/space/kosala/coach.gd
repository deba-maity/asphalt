extends RefCounted
const RATHA=preload("res://mithila/space/kosala/ratha.gdshader")
const RAIL_X:=1.072
const RAIL_HEIGHT:=1.281
var cart:Node3D
var canopy:MeshInstance3D
var deck:ShaderMaterial
var riders:=PackedVector2Array()
var carriage:Node3D
var wheels:Array[MeshInstance3D]=[]
var horses:Array=[]
var contacts:Node3D
var stride:=.0
var clock:=.0
var reins:=ImmediateMesh.new()
var traces:=ImmediateMesh.new()
var pads:=MultiMesh.new()
var harness:MeshInstance3D
var leather:=StandardMaterial3D.new()
var contact:=.0
var tension:=.0
var settled:=false
var last_pose:=Transform3D.IDENTITY

# Use the chapter's silhouette pass, which accepts a separate shape for
# the light camera. Broad shapes cast the team, spokes and canopy.
# The neck shadow follows the moving skull.
class CoachShadows:
	var props
	var shapes:={}
	var sphere:=SphereMesh.new()
	var box:=BoxMesh.new()

	func _init(prop) -> void:
		props=prop
		sphere.radius=1.
		sphere.height=2.
		sphere.radial_segments=12
		sphere.rings=5
		box.size=Vector3.ONE
		var shell:=SurfaceTool.new()
		shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		add(shell,sphere,Vector3(.0,1.18,.0),Vector3(.421,.442,.807))
		add(shell,sphere,Vector3(.0,1.243,.611),Vector3(.393,.467,.443))
		add(shell,sphere,Vector3(.0,1.243,-.656),Vector3(.394,.401,.447))
		shapes.mare=shell.commit()
		shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		add(shell,sphere,Vector3(.0,.393,.354),Vector3(.249,.586,.288),.704)
		add(shell,sphere,Vector3(.0,.674,.792),Vector3(.193,.231,.224))
		add(shell,sphere,Vector3(.0,.502,1.073),Vector3(.141,.137,.329),.724)
		shapes.crest=shell.commit()
		shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		add(shell,box,Vector3(.0,.157,.0),Vector3(2.552,.226,3.31))
		add(shell,box,Vector3(.0,.589,1.551),Vector3(2.44,.706,.118))
		add(shell,box,Vector3(.0,-.276,-1.856),Vector3(2.,.062,.35))
		add(shell,box,Vector3(.0,.209,3.074),Vector3(.131,.129,3.23),-.104)
		for s in [-1.,1.]:
			add(shell,box,Vector3(1.21*s,.548,.0),Vector3(.103,.709,3.24))
		shapes.carriage=shell.commit()
		shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		add(shell,box,Vector3(.0,2.476,-.25),Vector3(2.907,.238,3.192))
		add(shell,box,Vector3(.0,2.684,-.25),Vector3(2.117,.261,3.192))
		for s in [-1.,1.]:
			add(shell,box,Vector3(1.12*s,1.355,.9),Vector3(.115,2.267,.115))
			add(shell,box,Vector3(1.178*s,1.355,-1.49),Vector3(.242,2.267,.261))
		shapes.canopy=shell.commit()
		shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim:=TorusMesh.new()
		rim.inner_radius=.604
		rim.outer_radius=.77
		rim.rings=27
		rim.ring_segments=6
		shell.append_from(rim,0,Transform3D(Basis(Vector3.BACK,PI*.5),Vector3.ZERO))
		add(shell,sphere,Vector3.ZERO,Vector3(.204,.158,.158))
		for i in 7:add(shell,box,Vector3.ZERO,Vector3(.074,1.244,.074),PI*i/7.)
		shapes.wheel=shell.commit()

	func add(shell:SurfaceTool,mesh:Mesh,at:Vector3,size:Vector3,pitch:=.0) -> void:
		var pose:=Basis(Vector3.RIGHT,pitch)*Basis.from_scale(size)
		shell.append_from(mesh,0,Transform3D(pose,at))

	func part(key:String,parent:Node3D,at:=Vector3.ZERO) -> MeshInstance3D:
		var node:MeshInstance3D=props.part(key,parent,at,.0,false)
		props.w.view.silhouette.cast_mesh(node,shapes[key])
		return node

func finish(prop,section:int) -> ShaderMaterial:
	var surface:=ShaderMaterial.new()
	surface.shader=RATHA
	surface.set_shader_parameter("timber",prop.material.get_shader_parameter("bark"))
	surface.set_shader_parameter("silk",prop.material.get_shader_parameter("fabric"))
	surface.set_shader_parameter("dusk",prop.material.get_shader_parameter("dusk"))
	surface.set_shader_parameter("section",section)
	return surface

func build(prop) -> void:
	cart=prop.bundle(prop.root,Vector3.ZERO)
	carriage=prop.bundle(cart,Vector3.UP*.77)
	var shade:=CoachShadows.new(prop)
	deck=finish(prop,0)
	riders.resize(4)
	rider_shadows()
	shade.part("carriage",carriage).material_override=deck
	add_handrails()
	canopy=shade.part("canopy",carriage)
	canopy.material_override=finish(prop,1)
	var brass:=finish(prop,2)
	for s in [-1.,1.]:
		wheels.append(shade.part("wheel",cart,Vector3(s*1.414,.77,.0)))
		wheels.back().material_override=brass
		var mare:=preload("res://mithila/space/kosala/team.gd").new()
		mare.build(prop,cart,horses.size(),shade)
		horses.append(mare)
	add_shadows(prop)
	attach()
	cart.rotation.y=PI
	motion(.0,.0,.0)

func add_handrails() -> void:
	var rails:=preload("res://mithila/space/dandaka/carving.gd").new()
	var gold:=Color("f9bc56")
	for side:float in [-1.,1.]:
		var grip:=Vector3(RAIL_X*side,RAIL_HEIGHT,.0)
		rails.rod(grip+Vector3.FORWARD*1.481,grip+Vector3.BACK*.928,.035,.035,Color("893d24"),12)
		for z:float in [-1.359,-.336,.808]:
			var p:=grip+Vector3.BACK*z
			rails.rod(Vector3(1.203*side,.881,z),p,.041,.028,gold,10)
			rails.rod(p-Vector3.BACK*.039,p+Vector3.BACK*.039,.047,.047,gold,12)
	rails.finish(carriage)

func brace(w,person,seat:Vector3,weight:float) -> void:
	if weight<=.0:return
	var side:=signf(seat.x)
	var point:=carriage.to_global(Vector3(RAIL_X*side,RAIL_HEIGHT+.018,seat.z+.214))
	var along:=carriage.global_basis
	var fingers:Vector3=along.x*side+along.z*.39-Vector3.UP*.277
	w.props.hands.touch(person,side>.0,point,-along.y,fingers,weight,.737)
	person.bends.sample()
	if person.sari:person.sari.sleeves()

func update_leg(w) -> void:
	var stop:Vector3={"departure":Vector3(3.2,0,71.3),"ganga":Vector3(-25.,0.,44.)}.get(w.area,Vector3(0,0,68))
	cart.position=stop
	cart.visible=w.area!="ganga" or w.leg<7
	if w.area=="tamasa":
		if w.leg>=1:
			cart.position=Vector3(-30.,0.,20.)
			cart.rotation.y=.93
		if w.leg>=4:cart.rotation.y=PI

func rider_shadows(w=null) -> void:
	# The normal ground shadows are hidden while travelling. Project a
	# contact onto the carpet for each actor actually aboard, including
	# Sumantra's solo decoy and Bharata's uncovered return.
	riders.fill(Vector2(4.,4.))
	if w:
		var n:=0
		for person in w.view.actors.values():
			if not is_instance_valid(person) or not person.visible:continue
			var p:=carriage.to_local(person.global_position)
			if absf(p.y-.27)>.138 or absf(p.x)>1.24 or absf(p.z)>1.62:continue
			riders[n]=Vector2(p.x,p.z)
			n+=1
			if n==riders.size():break
	deck.set_shader_parameter("riders",riders)

func idle(dt:float) -> void:
	if harness:harness.hide()
	if riders[0].x<4.:rider_shadows()
	motion(.0,dt,.0)

func motion(speed:float,dt:float,steer:float) -> void:
	# Match passage.gd's yaw. The outer wheel covers more ground than the
	# inner wheel, and the mares step across when pivoting at low speed.
	var turn:=1.72*steer*(1.15-.43*absf(speed)/5.85)
	var side_speed:=turn*3.93
	var rate:=Vector2(speed,side_speed).length()
	var active:=smoothstep(.0,.82,rate)
	clock+=dt
	var trot:=smoothstep(2.05,3.87,rate)
	var step:=lerpf(1.448,2.798,trot)
	# Take shorter steps in a side pass. The tow pole constrains the
	# mares' yaw at the shoulder, so match diagonal travel at the ground.
	var bend:=clampf(steer*2.62,-1.,1.)*clampf(speed/1.736,-1.,1.)
	var cross_speed:=absf(side_speed-speed*bend*.252)
	var side_rate:=lerpf(.67,.387,trot)*cross_speed/.447
	var limit:=2.75+.465*smoothstep(4.67,7.75,cross_speed)
	var cadence:=minf(limit,maxf(maxf(rate,1.641)/step,side_rate)) if rate>.001 else .0
	stride=fposmod(stride+cadence*dt,1.)
	var rise:=sin(stride*TAU*2.)
	carriage.position.y=.77+.009*active*rise
	carriage.rotation.z=-steer*.012+.003*active*sin(stride*TAU)
	deck.set_shader_parameter("covered",canopy.visible)
	canopy.material_override.set_shader_parameter("breeze",Vector2(clock,active))
	contacts.visible=cart.position.y>-.08
	# A parked team still breathes, grazes and flicks its ears. Reuse the
	# solved feet, contact pads and traces until the cart changes pose.
	var stopped:bool=rate==.0 and absf(horses[0].turning)<.0001
	var resting:=settled and stopped and cart.global_transform.is_equal_approx(last_pose)
	settled=stopped
	last_pose=cart.global_transform
	for i in 2:
		var wheel:=wheels[i]
		wheel.rotation.x+=(speed-turn*wheel.position.x)*dt/.77
		var horse=horses[i]
		var travel:=Vector3(side_speed,.0,speed-turn*horse.horse.position.x)/maxf(.001,cadence)
		travel.z=clampf(travel.z,-step*1.113,step*1.113)
		horse.animate(stride+float(i)*.251,rate,dt,bend,travel,trot,resting)
		if not resting and contacts.visible:
			for j in 4:
				var foot:Vector3=cart.to_local(horse.soles[j].global_position)
				var weight:=1.-.984*smoothstep(.008,.213,foot.y)
				foot.y=.002
				pads.set_instance_transform(5+4*i+j,Transform3D(Basis.from_scale(Vector3(.274*weight,1.,.353*weight)),foot))
	if not resting:hitch(active)

func add_shadows(prop) -> void:
	contacts=prop.bundle(cart,Vector3.UP*.018)
	var material:=ShaderMaterial.new()
	material.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	material.set_shader_parameter("strength",.71)
	var quad:=PlaneMesh.new()
	quad.size=Vector2.ONE
	var mm:=pads
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=quad
	mm.instance_count=13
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
	leather.albedo_color=Color("592b1c")
	leather.cull_mode=BaseMaterial3D.CULL_DISABLED
	harness.material_override=leather
	harness.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cart.add_child(harness)
	harness.hide()
	var straps:=MeshInstance3D.new()
	straps.name="Traces"
	straps.mesh=traces
	straps.material_override=leather
	straps.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cart.add_child(straps)

func strap(mesh:ImmediateMesh,a:Vector3,b:Vector3,width:float,sag:float,bow:float,count:int) -> void:
	var prior:=a
	for j in range(1,count+1):
		var f:=float(j)/count
		var p:=a.lerp(b,f)+Vector3(bow,-sag,.0)*sin(PI*f)
		for edge in [Vector3.UP*width,Vector3.RIGHT*(.53*width)]:
			for vertex:Vector3 in [prior-edge,prior+edge,p+edge,prior-edge,p+edge,p-edge]:
				mesh.surface_add_vertex(vertex)
		prior=p

func hitch(active:float) -> void:
	# Pull from the girths to the whippletrees. The two leather traces
	# on each side clear the flank as the animal leans into a bend.
	traces.clear_surfaces()
	traces.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var horse:Node3D=horses[i].horse
		var side:=1. if i else -1.
		var chest:=horse.transform*Vector3(-side*.416,1.145,.745)
		strap(traces,chest,carriage.transform*Vector3(side*.129,.374,4.681),.023,.028,.0,3)
		for s in [-1.,1.]:
			var buckle:=horse.transform*Vector3(.436*s,1.172,.128)
			var guide_point:=horse.transform*Vector3(.447*s,1.162,-.812)
			var bar:=carriage.transform*Vector3(horse.position.x+.483*s,.39,1.758)
			strap(traces,buckle,guide_point,.021,.067-.049*active,.013*s,4)
			strap(traces,guide_point,bar,.021,.083-.069*active,.014*s,4)
	traces.surface_end()

func guide(w,lean:float,dt:float,driver_id:="sumantra") -> void:
	rider_shadows(w)
	var driver=w.view.actors[driver_id]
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
		if driver_id!="sumantra":
			# Keep the reins within this driver's own reach at full lock.
			palm+=w.props.hands.slot(driver,k==1).correction(palm,towards,facing)
		var residual:float=w.props.hands.touch(driver,k==1,palm,towards,facing,1.,.77)
		contact=maxf(contact,residual)
		var a:=cart.to_local(driver.palm(k==1))
		var to:=cart.to_local(horses[k].bridle())
		var guide_point:Vector3=horses[k].horse.transform*Vector3(side*.359,1.567,.588)
		var sag:=.128+.028*sin(clock*3.+float(k))-side*tension*.59
		strap(reins,a,guide_point,.012,sag,side*.102,9)
		strap(reins,guide_point,to,.012,.53*sag,side*.083,6)
	reins.surface_end()
