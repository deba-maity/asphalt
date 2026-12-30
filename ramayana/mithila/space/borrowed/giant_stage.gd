extends "res://mithila/space/borrowed/embassy_stage.gd"
const QUIVER=preload("res://mithila/space/borrowed/quiver.gd")
const COMPANY=preload("res://mithila/space/borrowed/warband.gd")
const CART=preload("res://actors/panchavati-chariot.glb")
# At this scale Guha's foot bones (not the toe markers) are just
# over two metres above the ground in the planted stance.
const GROWTH:=5.
const GIANT:=5.814*GROWTH
const ENTRY:=Vector3(.0,.0,-28.583)
const LINE:=Vector3(.0,.0,-18.617)
const AMBER:=Color("b06829")
const PLATE:=Color("6f4050")
var giant
var factor:=1.
var paces:=.56
var tremors:=0
var aftershock:=.0
var force:=.0
var dust:Node3D
var spike:Node3D
var hammer:Node3D
var timber:Node3D
var cart:Node3D
var wheels:=[]
var held_keys:=[]
var filings:=[]
var company
var quiver:=QUIVER.new()
var archer:=""
var previous_archer
var pulling:=false
var auto_release:=false
var shooting:=false
var glint:=Vector3.ZERO
var clear:=false
var velocity:=Vector3.ZERO
var target_id:=0
const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
var charge:=.0
var formation:=[]
var cuts:=[]
var circle:Node3D
var tempo:=.0
var action_count:=0
var field_scar:=0
var ready:=false
var action_clock:=.0
var strength:=.0
var fall:=.0
var altitude:=.0
var phase_fire:=false

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	base=w.tasks.base
	stage=w.tasks.stage
	line_prefix="giant_"
	role=leader()
	listener=role
	for id in w.view.actors:
		w.acting.showing(id,false)
		w.view.actors[id].walk_clearance=null
	lead=friend(role,COUNCIL,PI)
	setup()
	tick(.0,Vector2.ZERO)

func field(id:="north",tents:=true) -> void:
	wall=SET.rampart(stage,WALL,id)
	if tents:camp=SET.camp(stage)
	flag(Vector3(-6.953,.0,-14.28),id)

func brothers(p:=COUNCIL,separation:=2.244) -> void:
	actor("rama","rama",p,PI)
	actor("lakshmana","lakshmana",p+Vector3(-separation,.0,-.331),PI)

func chief(at:=ENTRY,large:=GIANT) -> void:
	giant=actor("kumbhakarna","guha",at)
	factor=large
	giant.scale*=Vector3(large*1.146,large,large*1.114)
	# Heavy upper-arm bands and a broad brow distinguish the brother
	# even when the palace walls take away every other scale reference.
	var dyes:=WARDROBE.new()
	for name in ["DushanaCrown","river_turban","court_knot"]:
		var old:Node3D=giant.find_child(name,true,false)
		if old and old.visible:
			dyes.hidden.append(old)
			old.hide()
	for pigment in [giant.portrait.material_override,giant.facial_hair.fibre]:
		dyes.dye(pigment,"expression_lines",Vector4(.565,.0016,.008,.12))
		dyes.dye(pigment,"face_shape",Vector4.ZERO if giant.studio_fit.resource else Vector4(.067,.066,.0029,.0038))
	dyes.dye(giant.facial_hair.fibre,"beard_cut",Vector3(.016,.038,-.028))
	for cloth:ShaderMaterial in giant.shadows.fabrics:
		if cloth.shader and cloth.shader.resource_path.ends_with("brocade.gdshader"):
			dyes.dye(cloth,"silk_colour",Vector3(.326,.138,.073))
			dyes.dye(cloth,"border_colour",Vector3(.931,.756,.371))
	var g:=G.new()
	g.rod(Vector3(.0,.079,-.017),Vector3(.0,.145,-.017),.131,.131,PLATE,21)
	for y:float in [.079,.131]:
		g.rod(Vector3(.0,y,-.017),Vector3(.0,y+.012,-.017),.137,.136,GOLD,21)
	for s:float in [-1.,1.]:
		var p:=Vector3(.113*s,-.037,-.01)
		for i in 13:
			var q:=TAU*i/13.
			var v:=TAU*(i+1)/13.
			g.rod(p+Vector3(.027*cos(q),.041*sin(q),.0),p+Vector3(.027*cos(v),.041*sin(v),.0),.007,.007,GOLD,5)
	g.oval(Vector3(.0,.111,.119),Vector3(.022,.026,.016),Color("602033"),8)
	dyes.crown=g.finish(giant.portrait)
	if giant.studio_fit.voice=="kumbhakarna" and giant.studio_fit.resource:dyes.crown.hide()
	dress.append(dyes)

# The short playable approaches are on the palace floor. Drive the
# pace take by distance, so a blocked or paused giant cannot stamp.
func lumber(wish:Vector3,dt:float) -> void:
	var p:Vector3=giant.position
	var goal:Vector3=p+wish*dt
	goal.x=clampf(goal.x,FIELD.position.x,FIELD.end.x)
	goal.z=clampf(goal.z,FIELD.position.y,FIELD.end.y)
	var delta:=p.distance_to(goal)
	if delta<.001:
		giant.acting(giant.rest_clip,dt,age,w.clock,{},.0,"look",Vector3.INF,true)
		return
	giant.rotation.y=rotate_toward(giant.rotation.y,atan2(wish.x,wish.z),dt*2.82)
	giant.position=goal
	var old:=floori(paces)
	paces+=delta/4.38
	var span:float=giant.player.get_animation(giant.pace_clip).length
	giant.acting(giant.pace_clip,dt,(paces*.5-giant.pace_offset)*span,w.clock,{},.0,"firm",Vector3.INF,true)
	if floori(paces)>old:
		var foot:Vector3=giant.sole(floori(paces)%2==0)
		foot.y=.09
		stamp(foot)

func stamp(at:Vector3,power:=1.) -> void:
	tremors+=1
	aftershock=.72
	force=power
	w.impact("drum",-7.,.59)
	scatter(at,.98*power,SET.ROCK,12)
	# Broken arcs of kicked-up soil recede into the ground as the pulse
	# passes. A footfall is scenery, distinct from the gold jump cue.
	if not is_instance_valid(dust):
		var g:=G.new()
		for i in 48:
			var angle:=TAU*i/48.
			var r:=1.+.054*sin(i*7.31)
			var a:=Vector3(r*cos(angle),.0,r*sin(angle))
			var b:=Vector3(cos(angle+.076),.0,sin(angle+.076))
			g.rod(a,b,.021+.012*sin(i*2.1),.009,Color("966747") if i%3 else Color("c69960"),4)
		dust=g.finish(stage)
	dust.position=at
	dust.show()

func tremble(dt:float) -> void:
	aftershock=maxf(.0,aftershock-dt)
	var elapsed:=.72-aftershock
	var r:=1.92+elapsed*18.1
	dust.scale=Vector3(r,8.*aftershock+.13,r)
	dust.position.y=.025+sin(elapsed*PI/.72)*.18
	dust.visible=aftershock>.001
	if w.director.profile.reduce_motion:return
	var weight:=force*aftershock*aftershock
	# frame() caches its unshaken position. Offset only the rendered
	# camera and let the displacement decay completely before the next.
	w.view.camera.position=w.view.camera_eye+Vector3(.118*sin(39.*elapsed),.256*sin(26.*elapsed),.0)*weight

func spear() -> Node3D:
	var g:=G.new()
	var y:=Vector3.UP
	g.rod(-y*3.086,y*3.227,.087,.073,AMBER,10)
	g.rod(-y*3.471,-y*2.899,.031,.144,GOLD,9)
	g.rod(y*3.162,y*3.493,.121,.27,GOLD,9)
	g.rod(y*3.493,y*4.971,.271,.0,Color("d6d9d0"),5)
	for j in 7:g.rod(y*(.273*j-1.126),y*(.273*j-.998),.092,.097,GOLD,8)
	var weapon:=g.finish(stage)
	weapon.scale*=GROWTH
	return weapon

func mace() -> Node3D:
	var weapon:=preload("res://mithila/space/borrowed/giant_mace.gd").build(stage)
	weapon.scale*=GROWTH
	return weapon

func wield(item:Node3D,focus:Vector3,amount:float,other:=false,grasp:=1.) -> void:
	var s:=1. if other else -1.
	var p:Vector3=giant.to_global(Vector3(.389*s,1.091+.369*sin(amount*PI),.198+.254*amount))
	# The arm drives the blow. The shaft passes across the palm instead
	# of pointing down the fingers and folding the hand over the wrist.
	var forward:Vector3=giant.global_basis.z.normalized()
	var across:Vector3=giant.global_basis.x.normalized()
	var knuckles:Vector3=forward+Vector3.UP*(.162-.49*amount+.66*sin(PI*amount))+across*(s*.083)
	hands.touch(giant,other,p,across*(-s),knuckles,grasp,.98)
	item.global_position=giant.palm(other)
	# Sweep around the outside of the arm. A straight interpolation of
	# near-opposing axes can invert the weapon halfway through this arc.
	var swing:=smoothstep(.064,.99,amount)
	var strike:=item.global_position.direction_to(focus)
	var shaft:=Vector3.UP.lerp(strike,swing)
	shaft+=sin(PI*swing)*(.656*forward+.735*across*s)
	shaft=shaft.normalized()
	var right:=shaft.cross(across).normalized()
	var size:=Vector3.ONE*GROWTH
	if item==hammer and amount>.94:
		# The head of the mace must reach the marked impact point.
		size.y=lerpf(size.y,item.global_position.distance_to(focus)/4.08,smoothstep(.94,1.,amount))
	item.global_basis=Basis(right,shaft,right.cross(shaft)).orthonormalized().scaled_local(size)

func chariot(at:Vector3) -> void:
	cart=CART.instantiate()
	stage.add_child(cart)
	for part:MeshInstance3D in cart.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var mat:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:mat.vertex_color_use_as_albedo=true
	for end in ["L","R"]:
		wheels.append(cart.find_child("Wheel"+end,true,false))
		cart.find_child("Canopy"+end,true,false).hide()
	cart.position=at
	cart.rotation.y=PI

func mark_floor(at:Vector3,r:float,tint:=GOLD) -> Node3D:
	var g:=G.new()
	for j in 36:
		var x:=TAU*j/36.
		var y:=TAU*(j+1)/36.
		g.rod(Vector3(cos(x)*r,.06,sin(x)*r),Vector3(cos(y)*r,.06,sin(y)*r),.046,.046,tint,5)
	return g.finish(stage,at)

func block(at:Vector3,span:=1.) -> Node3D:
	var g:=G.new()
	g.oval(Vector3.ZERO,Vector3(1.18,.968,1.041),SET.ROCK,8,.127)
	g.oval(Vector3(-.591,.077,.204),Vector3(.796,.683,.787),SET.SHADE,6,-.238)
	g.oval(Vector3(.13,.892,-.187),Vector3(.611,.27,.717),Color("777854"),6,.389)
	var rock:=g.finish(stage,at)
	rock.scale*=span
	return rock

func scatter(at:Vector3,energy:=1.,tint:=SET.ROCK,n:=12) -> void:
	for j in n:
		var g:=G.new()
		var size:=.074+.071*(j%4)
		g.oval(Vector3.ZERO,Vector3(1.2,.701,.907)*size*energy,tint,5)
		var bit:=g.finish(stage,at)
		var speed:=Vector3(3.776*sin(j*2.36),1.677+1.334*sin(j*4.713),4.39*cos(j*2.112))*energy
		filings.append({"body":bit,"speed":speed,"clock":.0})
	w.foley.play("timber",-12.)

func shot(id:String,other:String,dt:float) -> bool:
	if id=="kumbhakarna":
		var p:=eye(id)
		var direction:=Vector3(sin(giant.rotation.y),.0,cos(giant.rotation.y))
		var side:=direction.cross(Vector3.UP)
		if mode=="giant_deflect":side=-side
		lens(p+direction*factor*1.417+side*factor*.786-Vector3.UP*.157*factor,p-Vector3.UP*.141*factor,39.,dt)
		return true
	if other=="kumbhakarna":
		var p:=eye(id)
		lens(p+p.direction_to(eye(other))*1.75+Vector3.RIGHT*2.32,p+Vector3.DOWN*.218,39.,dt)
		return true
	return false

func draw_bow(id:String) -> void:
	archer=id
	var person=actors[id]
	if not person.player.has_animation_library("range"):person.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
	previous_archer=w.archery.hero
	if id=="lakshmana":
		w.archery.hero=person
		w.archery.bow.reparent(person.rig,false)
	quiver.mount(w,person,w.archery)
	if id=="lakshmana" and w.props.armoury.carried.size()>=2:
		w.props.armoury.carried[0].show()
		w.props.armoury.carried[1].hide()
	quiver.focus()
	shooting=true

func stop_bow() -> void:
	if not shooting:return
	quiver.clear()
	if archer=="lakshmana":
		w.archery.hero=previous_archer
		w.archery.bow.reparent(previous_archer.rig,false)
		if w.props.armoury.carried.size()>=2:w.props.armoury.carried[1].show()
	shooting=false
	auto_release=false
	pulling=false

func target_bow(dt:float,axis:Vector2,at:Vector3,ok:=true,speed:=Vector3.ZERO,threshold:=.079) -> void:
	glint=at
	velocity=speed
	clear=ok
	quiver.update(dt,axis,glint,threshold)
	quiver.step(dt)
	if auto_release and quiver.ready() and clear:fire()
	for record in quiver.hits:
		if record.id!=target_id:continue
		if record.near:impact(record.to)
		else:
			misses+=1
			CHALLENGE.setback(w)
			quiver.focus()
			say(archer.capitalize(),"A little closer.",1.261)

func impact(_at:Vector3) -> void:pass

func fire() -> void:
	if quiver.recoil>=.0:return
	if not quiver.lifting:
		quiver.raise()
		if CHALLENGE.guided(w):auto_release=true
		return
	if not quiver.ready() or not clear:
		auto_release=not CHALLENGE.pro(w)
		return
	if quiver.loose(target_id,velocity):auto_release=false

func special(e:InputEvent) -> bool:
	if not shooting:return false
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:
			if w.guide.hits_button(e.position):return false
			pulling=true
			quiver.pin(e.position)
			if not quiver.lifting:quiver.raise()
		elif pulling:
			pulling=false
			fire()
		return true
	if e is InputEventMouseMotion and pulling:
		quiver.pin(e.position)
		return true
	return false

func tap(p:Vector2) -> void:
	if shooting and state!="dialogue":
		quiver.pin(p)
		fire()
	else:act()

func act() -> void:
	if shooting and state!="dialogue":fire()
	else:super.act()

func release() -> void:
	super.release()
	pulling=false
	auto_release=false

func prompt() -> String:
	if not shooting or state=="dialogue":return super.prompt()
	if quiver.recoil>=.0:return ""
	if not quiver.lifting:return "Draw"
	return "Release" if clear and quiver.ready() else "Wait" if quiver.ready() else "Drawing"

func alternate() -> void:
	if shooting:
		quiver.lower()
		quiver.focus()
		auto_release=false
	else:act()

func secondary() -> String:return "Lower bow" if shooting and quiver.lifting else ""

func draw(g) -> void:
	super.draw(g)
	if shooting and state!="dialogue":quiver.reticle(g,true,clear)

func tick(dt:float,axis:Vector2) -> void:
	super.tick(dt,axis)
	if aftershock>.0:tremble(dt)
	for j in range(filings.size()-1,-1,-1):
		var part:Dictionary=filings[j]
		part.clock+=dt
		part.speed.y-=9.81*dt
		part.body.position+=part.speed*dt
		part.body.rotation.x+=dt*4.191
		if part.clock>=1.394 or part.body.position.y<.03:
			part.body.queue_free()
			filings.remove_at(j)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.ready=ready
	data.bow=shooting
	data.fired=quiver.fired
	data.pull=quiver.draw
	data.lifting=quiver.lifting
	data.clear=clear
	data.target=target_id
	data.steps=action_count
	data.terrain=field_scar
	data.footfalls=tremors

func leave() -> void:
	stop_bow()
	super.leave()
