extends RefCounted

# The grass picked up on the meadow travels back to the actual team.
# A restored checkpoint reattaches both loads before the first step.
const BROTHERS:=["rama","lakshmana"]
var w
var point:=Vector3.ZERO
var sheaves:Array[MeshInstance3D]=[]
var selected:=false
var active:=false
var feeding:=false
var met:=[false,false]
var witnesses:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var positions:=[Vector3.ZERO,Vector3.ZERO]
var prior:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var time:=.0
var gap:=[INF,INF]

func build(journey) -> void:
	w=journey
	var sample:MeshInstance3D=w.props.pickup.fodder
	point=sample.position
	sheaves.append(sample)
	sheaves.append(w.props.part("sheaf",w.props.root))
	for j in 2:
		var x:=.522 if j else -.522
		var p:=point+Vector3(x,.0,.0)
		sheaves[j].position=p
		positions[j]=p
		sheaves[j].scale=Vector3(.872,.954,.862)

func update_leg() -> void:
	var coach=w.props.coach
	coach.cart.rotation.y=.0
	coach.cart.position=Vector3(-24.839,.0,44.386)
	selected=w.leg==2
	active=w.leg<3
	feeding=w.leg>2 and w.leg<6
	for j in 2:
		var mare=coach.horses[j]
		var sheaf:=sheaves[j]
		sheaf.visible=active or feeding
		if feeding:
			mare.look_to_feed=.967
			sheaf.position=coach.cart.to_global(Vector3(.78 if j else -.78,.0,5.62))
			sheaf.scale=Vector3(.88,.68,.84)
		else:mare.look_to_feed=.0

func hold(j:int,person,at:Vector3,grip:float) -> void:
	var sheaf:=sheaves[j]
	if grip>.0:at=at.lerp(w.props.hands.balance(person,at,.227),grip)
	var base:=at-Vector3.UP*.18
	sheaf.rotation.y=person.rotation.y+.186
	sheaf.rotation.x=.151
	sheaf.position=base
	sheaf.show()
	if grip>.0:
		w.props.hands.carry(person,at,.227,grip,.41)
		person.bends.sample()

func chest(person) -> Vector3:
	return w.props.family.bind_point(person,"spine_03",Vector3(.0,-.168,.396))

func follow() -> void:
	if not active or not selected or w.phase!="roam":return
	for j in 2:
		var actor=w.view.actors[BROTHERS[j]]
		hold(j,actor,chest(actor),1.)

func start(give:bool) -> void:
	feeding=give
	time=.0
	var cart:Node3D=w.props.coach.cart
	for j in 2:
		var actor=w.view.actors[BROTHERS[j]]
		prior[j]=actor.transform
		actor.stop()
		actor.travelling=false
		actor.position=cart.to_global(Vector3(.773 if j else -.773,.0,6.361)) if give else positions[j]+Vector3.BACK*.523
		actor.rotation.y=PI
		var other=w.view.actors[["sita","guha"][j]]
		witnesses[j]=other.transform
		if other.visible:
			other.position=cart.to_global(Vector3(2.37 if j else -2.39,.0,6.07)) if give else point+Vector3(2.46,.0,-.89)
			other.rotation.y=-1.739 if not give or j else 1.533
	w.view.has_shown=false

func leave() -> void:
	for j in 2:
		w.view.actors[BROTHERS[j]].transform=prior[j]
		w.view.actors[["sita","guha"][j]].transform=witnesses[j]

func pose(dt:float,f:float) -> void:
	var coach=w.props.coach
	time+=dt
	for j in 2:
		var mare=coach.horses[j]
		var offset:=f-.046*j
		if feeding:mare.look_to_feed=.311*smoothstep(.017,.326,offset)+.657*smoothstep(.592,.822,offset)
	coach.motion(.0,dt,.0)
	for j in 2:
		var person=w.view.actors[BROTHERS[j]]
		var animal=coach.horses[j]
		var pace:=f-.046*j
		var reach:=smoothstep(.043,.305,pace)
		var rise:=smoothstep(.423,.86,pace)
		var give:=smoothstep(.483,.767,pace)
		var lift:=smoothstep(.322,.73,pace)
		person.acting("promise/GatherHands",dt,time+.38*j,w.clock,{},.0,"warm",animal.head if feeding else positions[j],true)
		var family=w.props.family
		var bend:=reach*(1.-rise)
		if feeding:
			family.body(person).lower(give*(1.-smoothstep(.751,.968,pace)),.415,false,false)
			family.body(person).bow(.113*reach)
			var spot:=chest(person)
			var mouth:Vector3=animal.head
			var hand:=Vector3(mouth.x,mouth.y-.169,mouth.z+.279)
			var here:=spot.lerp(hand,smoothstep(.113,.348,pace))
			var dropped_at:Vector3=coach.cart.to_global(Vector3(.78 if j else -.78,.182,5.62))
			var let_go:=smoothstep(.53,.737,pace)
			here=here.lerp(dropped_at,smoothstep(.591,.829,pace))
			hold(j,person,here,1.-let_go)
			if pace>.344 and pace<.535:
				var centre:Vector3=sheaves[j].position+Vector3.UP*.283
				gap[j]=minf(gap[j],mouth.distance_to(centre))
				if gap[j]<.373:met[j]=true
		else:
			family.body(person).lower(bend,.927,false,false)
			var root:Vector3=positions[j]+Vector3.UP*.185
			var here:=root.lerp(chest(person),lift)
			hold(j,person,here,smoothstep(.189,.466,pace))
		w.view.sync_shadow(BROTHERS[j])
		var onlooker=w.view.actors[["sita","guha"][j]]
		if onlooker.visible:
			onlooker.acting(onlooker.rest_clip,dt,time+.447*j,w.clock,{},.0,"warm",person.eye_position(),true)
			w.view.sync_shadow(["sita","guha"][j])
	if feeding:
		var focus:Vector3=coach.cart.to_global(Vector3(-.768,.957-.311*smoothstep(.53,.928,f),5.824))
		var eye:Vector3=focus+Vector3(-2.937-.31*f,.396+.114*f,1.366+1.84*f)
		w.view.frame(eye,focus,36.+f*5.,dt,false)
	else:
		var focus:=point+Vector3(.013,.78+.348*smoothstep(.477,.881,f),.247)
		w.view.frame(focus+Vector3(-1.771+.433*f,1.264-.523*f,-3.38),focus,36.45,dt,false)
