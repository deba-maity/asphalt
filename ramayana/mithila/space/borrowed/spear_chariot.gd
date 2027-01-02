extends "res://mithila/space/borrowed/giant_stage.gd"
const RIDE=preload("res://mithila/space/kosala/coach.gd")
const POINT:=1.926
const DEFENDER:=Vector3(.0,.0,-19.467)
const ONFOOT:=Vector3(.0,.0,-29.172)
const BOWMAN:=Vector3(-2.331,.0,-12.207)
var coach
var defender
var brother
var lord_bow
var club:Node3D
var bells:Node3D
var lights:=[]
var arch:=.0
var side:=1.
var broke:=false
var contact_point:=Vector3.ZERO
var speed:=.0
var shielded:=false
var trailed:=false
var away:=false

func setup() -> void:
	line_prefix="spear_"
	field()
	brothers(COUNCIL)
	lead.position=COUNCIL+Vector3(4.83,.0,-1.884)
	brother=actors.lakshmana
	brother.position=BOWMAN
	defender=actor("vibhishana","pilot",DEFENDER,PI)
	sovereign(ONFOOT)
	listener="lakshmana"
	if mode in ["spear_archer","spear_team"]:
		coach=RIDE.new()
		coach.build(w.props)
		coach.cart.reparent(stage,false)
		coach.canopy.hide()
		coach.cart.rotation.y=.0
		coach.cart.position=ONFOOT
		lord.position=coach.carriage.global_position+Vector3.UP*.231
		if mode=="spear_archer":
			bow("ravana")
			lord_bow=archers.ravana
			lord_bow.hide()
			tell("horse","draw")
		else:
			club=mace()
			# The giant's mace uses a fivefold scale. Fit the grip
			# and shaft directly to the human hand instead.
			club.scale=Vector3(.225,.318,.225)
			enter("which")
	else:
		bells=lance(mode=="spear_shield")
		bells.position=lord.palm(false)
		if mode=="spear_triple":tell("debt","aim")
		else:tell("second","flank")

func lance(fastened:bool) -> Node3D:
	var g:=G.new()
	var axis:=Vector3.UP
	var rim:=Color("e2a344") if fastened else SET.SHADE
	g.rod(-axis*1.53,axis*1.274,.037,.028,rim,9)
	g.rod(-axis*1.61,-axis*1.474,.027,.068,GOLD,9)
	g.rod(axis*1.237,axis*1.413,.042,.074,Color("ad622a"),12)
	g.rod(axis*1.413,axis*1.519,.073,.082,Color("ecbb64"),12)
	g.rod(axis*1.519,axis*POINT,.082,.001,Color("a1927d"),8)
	for i in 5:g.rod(axis*(i*.087-.243),axis*(i*.087-.191),.042,.043,PLATE,6)
	if fastened:
		for i in 8:
			var u:=PI*i*.25
			var at:=axis*1.179+Vector3(.133*sin(u),.0,.133*cos(u))
			g.rod(axis*1.267,at,.009,.009,GOLD,6)
			g.rod(at,at-axis*.088,.021,.041,GOLD,7)
			g.oval(at-axis*.094,Vector3.ONE*.016,SET.TIMBER,5)
	return g.finish(stage)

func arrive(phase:String) -> void:
	match phase:
		"draw":
			draw_bow("lakshmana")
			lord_bow.show()
		"which":options=["Left trace","Right trace"]
		"rush":
			mark=coach.cart.to_global(Vector3(1.619*side,.0,4.411))
			origin=defender.position
		"strike":
			origin=club.position
			landing=coach.cart.to_global(Vector3(1.188*side,1.281,4.227))
		"aim":
			draw_bow("lakshmana")
			quiver.draw_time=.461
			quiver.delay=.227
			tempo=.0
		"flank":options=["Left approach","Right approach"]
		"shield":
			mark=DEFENDER+Vector3(.938*side,.0,-1.211)
			origin=brother.position
			tempo=.0
		"return":
			draw_bow("lakshmana")
			quiver.draw_time=.394
			quiver.delay=.255
			target_id=0
		"throw":
			origin=bells.position
			landing=brother.to_global(Vector3(.0,1.266,.087))
		"fall":
			origin=brother.position
			landing=DEFENDER
		"shatter":bells.hide()

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	super.face(id,focus,dt,gesture,weight,mood)
	if id=="ravana" and bells and state=="dialogue":grasp_lance(focus,.437)

func aim_enemy(direction:Vector3,pull:float,dt:float) -> void:
	face("ravana",direction,dt,"strike",pull,"firm")
	grasp_lance(direction,pull)

func grasp_lance(direction:Vector3,pull:float) -> void:
	var h:Vector3=lord.to_global(Vector3(-.397,1.415+.129*pull,.292+.211*pull))
	var axis:Vector3=Vector3.UP.lerp(h.direction_to(direction),.677*pull).normalized()
	var across:Vector3=lord.global_basis.x.slide(axis).normalized()
	bells.basis=Basis(across,axis,across.cross(axis))
	bells.position=hands.handle(lord,false,h,bells.basis,1.)

func action_walk(body,axis:Vector2,dt:float,pace:float) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.147:destination=Vector3.INF
	elif destination.is_finite():wish=((destination-body.position)*1.712).limit_length(1.)
	playing=wish.length()>.111
	body.walk(wish*pace,dt,FIELD,w.clock)
	distance=mark.distance_to(body.position)

func through(dt:float,axis:Vector2) -> void:
	var u:=.5+.5*sin(time*1.918)
	coach.cart.position=ONFOOT+Vector3(-3.28+6.56*u,.0,1.231)
	coach.cart.rotation.y=cos(time*1.918)*.574
	coach.motion(3.645,dt,coach.cart.rotation.y*.5)
	lord.position=coach.carriage.global_position+Vector3.UP*.231
	aim_bow("ravana",eye("lakshmana"),dt,u)
	face("vibhishana",eye("ravana"),dt)
	face("rama",eye("ravana"),dt)
	var aim_at:Vector3=lord_bow.to_global(Vector3(.0,.616 if target_id==0 else -.344,.0))
	var side_open:=u>.631 if target_id==0 else u<.397
	lens(BOWMAN+Vector3(.561,1.826,1.527),ONFOOT+Vector3(.0,1.741,.0),41.,dt)
	target_bow(dt,axis,aim_at,side_open,Vector3.RIGHT*cos(time*1.918)*5.631,.091)

func team(dt:float,axis:Vector2) -> void:
	var u:=smoothstep(.0,.873,time) if state=="strike" else .0
	coach.motion(.0,dt,.0)
	if state=="rush":
		action_walk(defender,axis,dt,4.691)
		w.view.sync_shadow("pilot")
		ready=sin(time*2.99)>.024-minf(.572,misses*.154)
	elif state=="strike":
		face("vibhishana",landing,dt,"strike",sin(PI*u),"firm")
	else:face("vibhishana",lord.eye_position(),dt)
	face("ravana",eye("vibhishana"),dt,"strike",.614)
	var palm:Vector3=defender.to_global(Vector3(-.286,1.227,.374))
	hands.touch(defender,false,palm,Vector3.RIGHT,defender.global_basis.z,.971,.96)
	club.position=defender.palm(false)
	club.rotation.z=side*(-.398+1.741*u)
	if state=="strike":
		if u>=.451 and not broke:
			broke=true
			scatter(landing,.978,SET.TIMBER,22)
			coach.cart.get_node("Traces").hide()
		if broke:
			var v:=smoothstep(.442,1.,u)
			for i in 2:
				var horse:Node3D=coach.horses[i].horse
				horse.rotation.x=-1.311*v
				horse.position.y=-.513*v
			lord.position=coach.carriage.global_position.lerp(ONFOOT+Vector3.RIGHT*2.167,v)+Vector3.UP*(.226*(1.-v)+5.336*v*(1.-v))
			if v>=1.:w.tasks.complete()
	var p:Vector3=defender.position
	lens(p+Vector3(3.683,2.446,4.121),p.lerp(coach.cart.position,.431)+Vector3.UP*1.184,52.,dt)

func flight(dt:float,axis:Vector2) -> void:
	# Three separate hits land on the same moving weapon. Slowing the
	# crossing on a miss lets the player keep the hits already earned.
	face("vibhishana",eye("ravana"),dt)
	var span:=4.531+minf(2.166,misses*.377)
	if tempo>.0 or quiver.lifting:tempo+=dt
	var u:=clampf((tempo-1.169)/span,.0,1.)
	var tip:Vector3=defender.to_global(Vector3(.0,1.249,.0))
	if tempo<1.169:
		aim_enemy(tip,minf(1.,tempo/.898),dt)
		origin=bells.position
	else:
		face("ravana",tip,dt,"strike",1.)
		var g:=Vector3.UP*2.033
		bells.position=origin.lerp(tip,u)+g*u*(1.-u)
		velocity=(tip-origin+g*(1.-2.*u))/span
		var f:=velocity.normalized()
		var right:=Vector3.UP.cross(f).normalized()
		bells.basis=Basis(right,f,right.cross(f))
	if u>.974:
		tempo=.113
		misses+=1
		say("Lakshmana","Keep the shaft in sight.",1.317)
		quiver.focus()
	lens(BOWMAN+Vector3(.73,1.821,1.314),bells.position.lerp(tip,.167),39.,dt)
	var point:Vector3=bells.global_position+bells.global_basis.y*(1.-target_id*.811)
	target_bow(dt,axis,point,u>.0,velocity,.101)

static func at_chest(weapon:Node3D, wounded, angle:float) -> void:
	# The transfer to the next activity uses this same point and pose.
	var rig:Skeleton3D=wounded.rig
	var chest:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("spine_03")).origin)
	weapon.basis=Basis(Vector3.RIGHT,angle)
	weapon.position=chest-weapon.basis.y*(POINT-.024)

func protect(dt:float,axis:Vector2) -> void:
	if state in ["return","throw","fall"]:
		# Leave the landing clear without crossing the archer or the lens.
		var flank:=DEFENDER+Vector3(-1.742*side,.0,.617)
		if defender.position.distance_to(flank)>.195:travel("vibhishana",flank,2.861,dt,.079)
		else:face("vibhishana",brother.position+Vector3.UP*.738,dt,"idle",1.,"loss")
	var focus:Vector3=eye("vibhishana")
	match state:
		"flank":
			aim_enemy(focus,.53,dt)
			face("lakshmana",focus,dt)
			lens(BOWMAN+Vector3(2.116,2.394,3.977),DEFENDER+Vector3.UP*1.183,44.,dt)
		"shield":
			action_walk(brother,axis,dt,5.897)
			tempo=minf(.994,tempo+dt*.371)
			aim_enemy(focus,.41+.39*tempo,dt)
			w.view.sync_shadow("lakshmana")
			lens(brother.position+Vector3(.463,3.681,4.019),brother.position+Vector3(.0,1.441,-3.017),54.,dt)
			if distance<.823:
				w.chosen.x_shield="left" if side<.0 else "right"
				enter("return")
		"return":
			# Cut to the ready grip. Blending the last running arm swing
			# through a strung bow can pull the draw hand across his neck.
			if camera_cut:brother.choose("range/Shoot",.0)
			aim_enemy(focus,.729,dt)
			var target:Vector3=lord.to_global(Vector3(-.263 if target_id==0 else .241,1.347,.094))
			lens(brother.position+Vector3(.683*side,1.891,1.636),target,41.,dt)
			target_bow(dt,axis,target)
		"throw":
			var u:=smoothstep(.0,.814,time)
			face("ravana",eye("lakshmana"),dt,"strike",1.)
			var f:=origin.direction_to(landing)
			bells.position=origin.lerp(landing-f*POINT,u)
			var right:=Vector3.UP.cross(f).normalized()
			bells.basis=Basis(right,f,right.cross(f))
			face("lakshmana",eye("ravana"),dt)
			lens(brother.position+Vector3(3.251,1.838,-1.657),brother.position+Vector3.UP*1.179,45.,dt)
			if u>=1.:
				w.foley.play("timber",-13.)
				enter("fall",false)
		"fall":
			var u:=smoothstep(.0,1.297,time)
			brother.position=origin.lerp(landing,u)
			face("lakshmana",WALL,dt)
			w.props.family.body(brother).fall(u,.336)
			# Keep the point at the breast as he goes down. Rotate the shaft
			# in world space to avoid inheriting the roll of the thrown lance.
			at_chest(bells,brother,lerpf(1.641,2.646,u))
			lens(brother.position+Vector3(3.387,2.489,-1.181),brother.position+Vector3.UP*.738,41.,dt)
			if u>=1.:w.tasks.complete()

func step(dt:float,axis:Vector2) -> void:
	match state:
		"draw":through(dt,axis)
		"which","rush","strike":team(dt,axis)
		"aim":flight(dt,axis)
		"shatter":
			if time>.493:w.tasks.complete()
		"flank","shield","return","throw","fall":protect(dt,axis)

func impact(at:Vector3) -> void:
	scatter(at,.591,GOLD,9)
	success+=1
	target_id+=1
	quiver.focus()
	match state:
		"draw":
			if target_id>=2:
				lord_bow.hide()
				stop_bow()
				w.chosen.x_brokenbow=quiver.fired
				w.tasks.complete()
		"aim":
			if target_id>=3:
				stop_bow()
				w.chosen.x_lance=quiver.fired
				enter("shatter",false)
		"return":
			if target_id>=2:
				stop_bow()
				tell("aim","throw")

func press() -> void:
	match state:
		"which":
			side=-1. if selected==0 else 1.
			enter("rush")
		"rush":
			if distance>1.461:destination=mark
			elif ready:enter("strike",false)
			else:misses+=1
		"flank":
			side=1. if selected else -1.
			enter("shield")
		"shield":destination=mark

func hint() -> String:
	match state:
		"draw":return "As Lakshmana, cut the upper and lower limbs of Ravana’s bow."
		"which":return "Choose Vibhishana’s approach to the chariot."
		"rush":return "Reach the team. Strike as the mark turns gold."
		"aim":return "Three arrows to break the spear before it lands.  %d / 3" % target_id
		"flank":return "Which side can Lakshmana reach first?"
		"shield":return "Run between Vibhishana and the spear."
		"return":return "Turn Ravana’s aim away from Vibhishana."
	return ""

func verb() -> String:
	match state:
		"which","flank":return "Choose"
		"rush":return "Strike" if distance<1.461 else "Run"
		"shield":return "Protect"
	return ""

func overlay(g) -> void:
	if state=="rush":
		var p:Vector2=g.projected(mark+Vector3.UP*1.816)
		g.draw_arc(p,21.,.0,TAU,28,g.CREAM,2.873,true)
		g.diamond(p,19. if ready else 9.,g.GOLD if ready else g.CREAM,ready)

func leave() -> void:
	if coach:
		# Remove only shadow copies owned by the temporary team before
		# quality changes can revisit the disposed meshes.
		var study=w.view.silhouette
		for i in range(study.sources.size()-1,-1,-1):
			var part=study.sources[i]
			if is_instance_valid(part) and coach.cart.is_ancestor_of(part):
				study.sources.remove_at(i)
				study.shapes.remove_at(i)
				if i<study.casters.size():study.casters.remove_at(i)
	super.leave()
