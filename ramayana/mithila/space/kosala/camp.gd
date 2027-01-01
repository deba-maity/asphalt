extends RefCounted
# Residents who left Ayodhya on foot. Keep the trail beside the occupied
# mats walkable, with an outer road reserved for the returning horses.
const SLEEP=preload("res://mithila/space/kosala/sleeping.gdshader")
const FILES=preload("res://mithila/space/assets.gd")
const COLOURS:=["b26535","a65c35","80342e","c8843e","2a725f","be9b63","49667f"]
var w
var marks:=preload("res://mithila/space/kosala/ruts.gd").new()
var camp:Node3D
var materials:Array[ShaderMaterial]=[]
var alert:=.0
var elapsed:=.0
var road:=Curve2D.new()
var progress:=.0
var distance:=.0
var ready:=false
var pace:=.0
var torches:Array[MeshInstance3D]=[]

func group(name:String,mesh:Mesh,surface:Material,beds:Array,lift:=.0) -> void:
	var set_of:=MultiMesh.new()
	set_of.transform_format=MultiMesh.TRANSFORM_3D
	set_of.use_colors=true
	set_of.use_custom_data=true
	set_of.mesh=mesh
	set_of.instance_count=beds.size()
	for j in beds.size():
		var row:Array=beds[j]
		var yaw:float=row[2]
		var seed:=fposmod(row[0]*1.817+row[1]*.313+.45,1.)
		var coat:=Color(COLOURS[floori(seed*COLOURS.size())])
		var size:=Vector3(.94+.083*cos(13.*seed),1.,.887+.144*seed)
		var basis:=Basis(Vector3.UP,yaw).scaled_local(size)
		set_of.set_instance_transform(j,Transform3D(basis,Vector3(row[0],lift,row[1])))
		set_of.set_instance_color(j,Color.WHITE)
		set_of.set_instance_custom_data(j,Color(coat.r,coat.g,coat.b,seed))
	var draw:=MultiMeshInstance3D.new()
	draw.multimesh=set_of
	draw.material_override=surface
	draw.name=name
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camp.add_child(draw)

func build(journey) -> void:
	w=journey
	marks.build(w.props.root)
	var cache:Dictionary=w.director.resources.active
	camp=w.props.bundle(w.props.root,Vector3.ZERO)
	camp.name="TamasaCamp"
	var beds:Array=w.layout.beds
	preload("res://mithila/space/kosala/tamasa.gd").unpack(w.district.scenery,camp,beds)
	var shadows:=ShaderMaterial.new()
	shadows.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	shadows.set_shader_parameter("strength",.68)
	var shadow_mesh:=PlaneMesh.new()
	shadow_mesh.size=Vector2(1.69,3.32)
	group("Contact",shadow_mesh,shadows,beds,.013)
	group("Reeds",w.props.PARTS.get_meta("reed_mat"),w.props.material,beds)
	var quilts:=ShaderMaterial.new()
	quilts.shader=SLEEP
	quilts.set_shader_parameter("cloth",w.props.material.get_shader_parameter("fabric"))
	quilts.set_shader_parameter("blanket",true)
	materials.append(quilts)
	group("Quilts",w.props.PARTS.get_meta("quilt"),quilts,beds)
	for k in FILES.GUESTS:
		var members:=beds.filter(func(row):return int(row[3])==k)
		if members.is_empty():continue
		var portrait:=ShaderMaterial.new()
		portrait.shader=SLEEP
		portrait.set_shader_parameter("portrait",cache[FILES.guest_face(k)])
		materials.append(portrait)
		group("Travellers"+str(k),cache[FILES.visitor(k)],portrait,members)
	for at:Vector3 in [Vector3(-17.,0.,8.47),Vector3(-4.86,0.,15.6),Vector3(8.04,0.,10.26),Vector3(16.,.0,17.8)]:
		var bonfire=w.props.part("camp_embers",camp,at,.0,false)
		var lamp:=MeshInstance3D.new()
		var point:=QuadMesh.new()
		point.size=Vector2(1.11,.67)
		lamp.mesh=point
		var glow:=ShaderMaterial.new()
		glow.shader=preload("res://mithila/space/kosala/wick.gdshader")
		glow.set_shader_parameter("strength",.68)
		lamp.material_override=glow
		bonfire.add_child(lamp)
		lamp.position.y=.147
		torches.append(lamp)
	for p in w.tracks.lead:road.add_point(Vector2(p[0],p[1]))
	distance=road.get_baked_length()
	camp.hide()

func update_leg() -> void:
	camp.visible=w.leg in [1,2,3,4,5]
	if w.leg==3:
		w.props.coach.cart.position=Vector3(27.,.0,11.)
		w.props.coach.cart.rotation.y=PI
	elif w.leg in [4,5]:
		w.props.coach.cart.position=Vector3(23.,.0,-18.)
		w.props.coach.cart.rotation.y=PI
	elif w.leg>=6:
		w.props.coach.cart.position=Vector3(14.5,.0,-18.82)
		w.props.coach.cart.rotation.y=-1.926

func nearest() -> float:
	var gap:=INF
	var player:Vector2=w.at()
	for b in w.layout.beds:gap=minf(gap,player.distance_squared_to(Vector2(b[0],b[1])))
	return sqrt(gap)

func tick(dt:float) -> void:
	if w.phase=="activity":
		marks.draw(w.props.coach.cart,w.tasks.mode,w.tasks.ride.index)
	else:marks.break_trail()
	if not camp.visible:return
	elapsed+=dt
	if elapsed<.049:return
	if w.phase=="activity" and w.tasks.mode=="quiet":
		var state=w.tasks.escort
		alert=move_toward(alert,state.exposed,elapsed*1.53)
	for mat in materials:
		mat.set_shader_parameter("clock",w.clock)
		mat.set_shader_parameter("visitor",w.hero.position)
		mat.set_shader_parameter("commotion",alert)
	elapsed=.0

func leave_camp() -> void:
	var driver=w.view.actors.sumantra
	driver.stop()
	driver.show()
	w.view.shadow_planes.sumantra.hide()
	ready=false

func outer_road(dt:float) -> void:
	# Sumantra leaves by the road around the sleeping city. He can wait for
	# the family, and finishes the turn at the ford under his own power.
	var target:float=distance*clampf((w.at().x+28.)/49.,.0,1.)
	var old:=progress
	pace=move_toward(pace,clampf((target-progress)*2.4,.0,3.217),dt*1.964)
	progress=minf(distance,progress+pace*dt)
	var place:=road.sample_baked(progress)
	var dir:=(road.sample_baked(minf(distance,progress+2.71))-road.sample_baked(maxf(.0,progress-2.5))).normalized()
	var coach=w.props.coach
	coach.cart.position=w.place(place)
	coach.cart.rotation.y=rotate_toward(coach.cart.rotation.y,atan2(dir.x,dir.y),dt*1.739)
	coach.motion((progress-old)/maxf(dt,.00001),dt,.0)
	var driver=w.view.actors.sumantra
	driver.show()
	driver.position=coach.carriage.to_global(Vector3(-.14,.27,1.))
	driver.rotation.y=coach.cart.rotation.y
	driver.acting("promise/GatherHands",dt,w.clock,w.clock,{},.0,"resolve",driver.position+Vector3(dir.x*4.,1.25,dir.y*4.),true)
	coach.guide(w,.0,dt)
	ready=progress>distance-.18


# Two staggered boarding lanes keep the hems and the quivers apart.
# Give each climber the full rise of the footboard before they step in.
func boarding(dt:float,time:float) -> void:
	var coach=w.props.coach
	var cart:Node3D=coach.cart
	var carriage:Node3D=coach.carriage
	var move:=maxf(.0,time-4.47)
	var pace_now:=minf(move*1.47,3.17)
	var forward:=cart.basis.z
	cart.position+=forward*dt*pace_now
	coach.motion(pace_now,dt,.0)
	for id:String in ["sumantra","sita","lakshmana","rama"]:
		var actor=w.view.actors[id]
		actor.show()
		var start:float={"sumantra":-5.,"sita":.94,"lakshmana":.0,"rama":1.773}[id]
		var seat:Vector3={"sumantra":Vector3(-.14,.27,1.),"rama":Vector3(-.56,.27,-.21),
			"sita":Vector3(.43,.27,-.92),"lakshmana":Vector3(.64,.27,.32)}[id]
		var t:=time-start
		var sign_x:=signf(seat.x)
		var first:=Vector3(.538*sign_x,.0,-3.49)
		# Sita follows Lakshmana up the same step. Give her a place in
		# the queue while he clears it and walk her up during his lead.
		if id=="sita":first.z-=1.197*(1.-smoothstep(-.94,.0,t))
		var at:=first.lerp(Vector3(.531*sign_x,.0,-2.223),clampf(t/.815,.0,1.))
		at=at.lerp(Vector3(.51*sign_x,.51,-1.93),smoothstep(.748,1.13,t))
		at=at.lerp(Vector3(.51*sign_x,1.036,-1.44),smoothstep(1.12,1.534,t))
		var inside:=1.532+(.461 if id=="sita" else 1.16)
		at=at.lerp(cart.to_local(carriage.to_global(seat)),smoothstep(1.511,inside,t))
		actor.position=cart.to_global(at)
		actor.rotation.y=cart.rotation.y
		var clip:String=actor.rest_clip
		var mark:=time
		if id=="sumantra":clip="promise/GatherHands"
		elif t<inside and (t>.0 or id=="sita"):
			clip=actor.pace_clip
			mark=t*1.138*actor.player.get_animation(clip).length
		actor.acting(clip,dt,mark,w.clock,{},.0,"resolve",actor.position+forward*3.+Vector3.UP*(.26 if t<1.54 else 1.57),true)
		if id!="sumantra":coach.brace(w,actor,seat,smoothstep(inside-.064,inside+.49,t))
		w.view.shadow_planes[id].visible=t<1.23
		if t<1.23:w.view.sync_shadow(id)
	coach.guide(w,.0,dt)
	var target:=cart.to_global(Vector3(.0,1.67,-1.66))
	var close:=smoothstep(.0,4.58,time)
	var wide:=smoothstep(4.4,7.2,time)
	var eye:=cart.to_global(Vector3(-3.43-1.69*close-4.1*wide,1.16+close*.27+1.01*wide,-5.2+.68*close+4.*wide))
	target=target.lerp(cart.to_global(Vector3(.0,1.66,1.479)),wide)
	w.view.frame(eye,target,39.3+wide*6.,dt,false)
