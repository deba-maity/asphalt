extends RefCounted
# Three drivers, three approaches. Dushana tries to run the archer down.
# Trishira cuts behind the wrecks. Khara keeps shooting until his standard,
# harness and axle each go. Attach every shot to a part of the moving cart.
const PARTS:={
	"axle":["charge","bow","rim","axle"],
	"circuit":["pennant","charge","pin","axle"],
	"wheel":["pennant","charge","strap","pin","rim"],
	"barrage":["left","right","wide","centre"]}
const DESTRUCTION:=1.63
var ride
var mark:Node3D
var flag:Node3D
var wind:=.0
var mode:=""
var current:=""
var previous:=""
var gone:Dictionary={}
var speed:=.0
var hoof:=.0
var knock:=.0
var stagger:=false
var beat_count:=0
var flight:=.0
var steering:=.0
var approach:=.0
var route_start:=Vector3.ZERO
var ground:Node3D
var skid:=.0
var wheel_side:=0
var first:=true
var warned:=false
var shaft_down:=false
var pose:=Transform3D.IDENTITY
var saved:=Transform3D.IDENTITY
var splash:MultiMeshInstance3D
var dust:ShaderMaterial
var broken:Node3D
var wreck
var recent:=Vector3.INF
var lead:=Vector3.ZERO
var shot_lock:=false
var returning:=false
var embedded:Dictionary={}

func set_up(a) -> void:
	mode=a.mode
	ride=a.wagon
	if mode in ["axle","circuit"]:
		wreck=preload("res://mithila/space/dandaka/wreckage.gd").new()
		wreck.build(a)
	ride.canopy.hide()
	flag=a.w.props.part("dhvaja",ride.carriage,Vector3(-.937,2.07,-.607),.0,false)
	saved=flag.transform
	mark=a.w.props.bundle(ride.carriage,Vector3(-.927,.394,-.617))
	var root=a.stage
	ground=a.w.props.bundle(root,Vector3.ZERO)
	splash=MultiMeshInstance3D.new()
	ground.add_child(splash)
	splash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust=ShaderMaterial.new()
	dust.shader=preload("res://mithila/space/dandaka/dust.gdshader")
	dust.set_shader_parameter("depth",.281)
	splash.material_override=dust
	var mm:=MultiMesh.new()
	mm.mesh=QuadMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=18
	for j in mm.instance_count:
		mm.set_instance_custom_data(j,Color(1.753+.373*(j%4),.297+.061*(j%3),.636+.089*(j%4),fposmod(j*.373,1.)))
	splash.multimesh=mm
	splash.custom_aabb=AABB(Vector3(-18.,-.16,-24.),Vector3(36.,8.,29.))
	reset()

func reset() -> void:
	current=""
	previous=""
	returning=false
	if wreck:wreck.reset()
	for pin:Node3D in embedded.values():pin.queue_free()
	embedded.clear()
	recent=Vector3.INF
	lead=Vector3.ZERO
	shot_lock=false
	gone.clear()
	first=true
	flag.transform=saved
	hoop(.0)
	ride.cart.get_node("Traces").show()
	wind=.0
	approach=.0
	flight=.0
	skid=.0
	shaft_down=false
	warned=false

func next_pass() -> void:
	# Preserve the missing bow, standard, harness and rim across a retry.
	# Reset the driver's run and just the arrows still in flight.
	first=true
	previous=""
	recent=Vector3.INF
	shot_lock=false
	warned=false
	lead=Vector3.ZERO
	if wreck:
		wreck.prior=""
		wreck.hidden=false

func hoop(amount:float) -> void:
	ride.wheels[0].rotation.z=.052*sin(17.*wind)*amount
	ride.wheels[1].rotation.z=-.061*sin(13.*wind)*amount

func follow(a,dt:float,attack:float,index:int,aim:float) -> Vector3:
	var cart:Node3D=ride.cart
	current="charge" if returning else PARTS[mode][index]
	if wreck:wreck.tick(a,attack,current)
	if current!=previous:
		route_start=cart.position
		previous=current
		recent=Vector3.INF
		shot_lock=false
		warned=false
		approach=.0
	var rate:=.774 if mode=="circuit" else .411 if mode=="barrage" else .564
	wind+=dt
	flight+=dt*rate
	approach+=dt
	var turn:=sin(flight)
	var wave:=cos(flight)
	var radius:=6.46 if mode=="circuit" else 4.86
	var depth:=3.57 if mode=="circuit" else 2.33
	var point:=Vector3(radius*turn,.0,-13.16-depth*wave)
	var facing:=atan2(radius*wave,depth*turn)
	if current=="charge":
		var arrival:=smoothstep(.216,1.,attack)
		var brace:=clampf((a.w.hero.position.z-a.base.z)*.74,-1.7,.51)
		point=Vector3(aim,.0,lerpf(-16.,-5.368+brace,arrival))
		facing=.046*sin(wind)
		if wreck and wreck.braked:
			point.x=lerpf(aim,.0,clampf(wreck.turn()*.421,.0,1.))
			point.z=minf(point.z,-8.714)
		if attack>.42 and not warned:
			a.w.impact("drum",-7.,1.354)
			warned=true
	var start:=cart.position
	var old:=cart.rotation.y
	if first:
		cart.position=point
		cart.rotation.y=facing
		first=false
	else:
		# Limit both translation and turning, especially when a charge
		# runs past the hero and the driver pulls back into a circuit.
		var cap:=10.42 if current=="charge" else 8.351
		cart.position=cart.position.move_toward(point,cap*dt)
		cart.rotation.y=rotate_toward(old,facing,dt*(2.24 if current=="charge" else 1.97))
	speed=cart.position.distance_to(start)/maxf(dt,.001)
	steering=clampf(angle_difference(old,cart.rotation.y)/maxf(.001,1.72*dt),-1.,1.)
	ride.motion(speed,dt,steering)
	if wreck:
		ride.carriage.rotation.z=-wreck.rut*.132
		ride.carriage.position.y=.77-wreck.rut*.074
		ride.wheels[0].position.y=.77-wreck.rut*.139
	hoof-=dt
	if hoof<=.0 and speed>.121:
		a.w.foley.play("hoof-earth",-11. if current=="charge" else -16.)
		hoof=clampf(.346-.0321*speed,.108,.293)
	if "pennant" in gone:
		var fall:=smoothstep(.0,.817,wind-gone.pennant)
		flag.position.y=saved.origin.y-2.053*fall
		flag.rotation.z=-1.52*fall
	else:flag.rotation.z=.087*sin(3.33*wind)-.06*steering
	hoop(1. if "pin" in gone or "rim" in gone else .0)
	if mode in ["wheel","barrage"] and speed>.18:
		knock-=dt*speed
		if knock<=.0:
			var uneven:bool="strap" in gone or "pin" in gone
			stagger=not stagger
			knock=(1.274 if stagger else 3.56) if uneven else 2.419
			a.w.foley.play("axle",(-11. if stagger else -19.) if uneven else -19.)
			if uneven:beat_count+=1
	dirt(steering,speed)
	var seat:Vector3=ride.carriage.global_position-a.base+Vector3.UP*.23
	a.opponent(a.enemy,seat,dt,wind,attack)
	return aim_at(a)

func dirt(yaw:float,pace:float) -> void:
	var cart:Node3D=ride.cart
	dust.set_shader_parameter("depth",clampf(.081*pace,.0,.41))
	dust.set_shader_parameter("drift",wind)
	for j in 18:
		var f:=fposmod(j*.39+wind*1.31,1.)
		var side:=1. if j%2==0 else -1.
		var local:=Vector3(side*(1.318+.62*f)+yaw*f*f*.91,.21+.42*f,-.164-f*pace*.794)
		splash.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,cart.transform*local))

func aim_at(a) -> Vector3:
	var cart:Node3D=ride.cart
	var point:Vector3
	match current:
		"pennant":point=mark.global_position+Vector3.UP*1.24
		"bow":point=a.fighters[0].weapon.global_position+Vector3.UP*.174
		"charge":point=cart.to_global(Vector3(.0,1.24,4.11))
		"strap":point=cart.to_global(Vector3(-.28,1.152,2.28))
		"pin","rim":
			if not shot_lock:wheel_side=1 if ride.wheels[1].global_position.z>ride.wheels[0].global_position.z else 0
			point=ride.wheels[wheel_side].global_position
			if current=="rim":point+=Vector3.UP*.493
		"axle":point=cart.to_global(Vector3(.0,.57,.0))
		_:point=a.enemy.eye_position()
	return point-a.base

func observe(a,point:Vector3,dt:float) -> void:
	if wreck:wreck.sight(a,point)
	if recent.is_finite() and dt>.0:
		var speed_now:Vector3=(point-recent)/dt
		# A new near wheel can jump across the cart. That is not cart speed.
		if speed_now.length()<10.67:lead=speed_now
	else:lead=Vector3.ZERO
	recent=point

func lodge(shaft:Node3D,hit:Vector3,direction:Vector3) -> bool:
	# Keep the shaft in the rotating wheel or falling standard, including
	# the clipped run after a retry. A snapped bow or strap falls away.
	var holder:Node3D
	match current:
		"pennant":holder=flag
		"pin","rim":holder=ride.wheels[wheel_side]
		"axle":holder=ride.cart
		_:return false
	if current in embedded:return false
	var axis:=direction.normalized()
	shaft.align_from(hit-axis*(shaft.LENGTH-.051),axis)
	shaft.scale=Vector3(1.893,1.893,1.)
	shaft.reparent(holder,true)
	embedded[current]=shaft
	return true

func damage(a,last:bool) -> void:
	if wreck:wreck.record(current)
	gone[current]=wind
	match current:
		"pennant","strap":a.w.impact("splinter",-12.,1.57)
		"bow":
			shaft_down=true
			a.w.impact("splinter",-7.,1.49)
			a.fighters[0].weapon.hide()
		"pin","rim","axle":a.w.impact("iron",-11.,1.28 if current=="pin" else .89)
		"charge":a.w.foley.play("snort",-12.)
	if current=="strap":
		ride.cart.get_node("Traces").hide()
		knock=.241
		stagger=false
	if not last or mode=="barrage":return
	a.w.impact("splinter",-5.,.89)
	a.fighters[0].weapon.hide()
	ride.cart.get_node("Traces").hide()
	pose=ride.cart.transform
	broken=ride.wheels[wheel_side]
	route_start=broken.position
	skid=.0
	shaft_down=true

func collapse(a,progress:float,dt:float) -> void:
	var side:=1. if wheel_side==1 else -1.
	var drop:=smoothstep(.02,.44,progress)
	var roll:=smoothstep(.13,1.,progress)
	wind+=dt
	var cart:Node3D=ride.cart
	cart.position=pose.origin+pose.basis.z*(.73*drop)
	ride.motion(3.9,dt,.124)
	ride.carriage.position.y=.77-.481*drop
	ride.carriage.rotation.z=-side*drop*.193
	ride.carriage.rotation.x=-.143*drop
	broken.position=route_start+Vector3(side*(2.43*progress),-.649*roll+.412*sin(progress*PI),progress*2.71)
	broken.rotation.z=-side*1.523*roll
	broken.rotation.x+=dt*8.3*(1.-roll)
	flag.position.y=2.04-1.687*drop
	flag.rotation.z=-1.57*drop
	for i in 2:
		var mount:Node3D=ride.horses[i].horse
		mount.position.z+=dt*5.24
		mount.position.x+=dt*(-1. if i==0 else 1.)*.71
	ride.contacts.visible=progress<.32
	var landing:=smoothstep(.087,.747,progress)
	var leap:=Vector3(-side*(.82+2.24*landing),.98*(1.-landing)+.84*sin(PI*landing),landing*.94)
	a.opponent(a.enemy,cart.transform*leap,dt,wind,.0,landing>.51)
	if drop>=.93 and skid<=.0:
		a.w.impact("drum",-8.,.74)
		skid=wind
	dirt(.14,6.4*(1.-roll))
	if a.w.director.profile.reduce_motion:drop*=.23
	var center:Vector3=cart.global_position+Vector3.UP*.99
	var focus:Vector3=lerp(a.base+Vector3(.0,1.26,-5.71),center,smoothstep(.0,.431,progress))
	var eye:Vector3=a.base+Vector3(2.13-side*2.31*drop,3.54,4.64-6.83*drop)
	a.w.view.frame(eye,focus,47.,dt)
