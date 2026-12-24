extends RefCounted
const RIVER=preload("res://mithila/space/kosala/riverside.gd")
const CAMP:=RIVER.CAMP
const BEDS:=RIVER.BEDS
const SHORE:=Vector3(7.,.0,65.)
const QUAY:=Vector3(-23.,.0,31.)
const DOCK:=Vector3(-23.,-.155,24.31)
const PERSONS:=["guha","bharata","kausalya","kaikeyi","shatrughna","sumantra"]
const PLACES:=[Vector3(.395,.271,2.184),Vector3(-.465,.177,1.491),Vector3(.418,.143,-.704),
	Vector3(-.411,.143,-.841),Vector3(.413,.237,-1.874),Vector3(-.416,.287,-2.024)]
const ROUTES:=[Vector3(-35.149,-.169,18.583),Vector3(-22.93,-.169,22.413),Vector3(4.48,-.169,17.721)]
var w
var column:=preload("res://mithila/space/kosala/column.gd").new()
var pilots:=preload("res://mithila/space/kosala/ferry.gd").new()
var boats:Array[Node3D]=[]
var rudders:Array[MeshInstance3D]=[]
var family_ship:Node3D
var embroidery:MeshInstance3D
var thread:=Vector3.ZERO
var pin:=Vector3.ZERO
var crossed:=false
var signalled:=false
var dt:=.0
var elapsed:=.0
var sunset:=.0
var next_step:=.0
var first:=.0
var second:=.0

func build(journey) -> void:
	w=journey
	var p=w.props
	w.district.sward.material.set_shader_parameter("clearing",Vector4(CAMP.x,CAMP.z-1.316,1.569,1.247))
	column.distance=-7.421
	column.begin(w,false)
	for j in BEDS.size():
		preload("res://mithila/space/kosala/sedge.gd").scatter(p.root,CAMP+BEDS[j],j==1)
	thread=CAMP+BEDS[1]+Vector3(.025,.042,-.151)
	embroidery=p.part("silk_thread",p.root,thread,.08,false)
	var tree:=p.part("camp_embers",p.root,CAMP+RIVER.EMBERS,.0,false) as MeshInstance3D
	tree.material_override=p.material.duplicate()
	tree.material_override.set_shader_parameter("dusk",1.)
	family_ship=p.bundle(p.root,DOCK)
	p.part("riverboat",family_ship,Vector3.ZERO,.0,false)
	p.part("svasti",family_ship,Vector3.ZERO,.0,false)
	family_ship.rotation.y=PI
	for j in 3:
		var boat:Node3D=p.bundle(p.root,ROUTES[j])
		boats.append(boat)
		boat.rotation.y=PI
		p.part("riverboat",boat,Vector3.ZERO,.0,false)
		p.part("signal",boat,Vector3(.0,.42,3.186),.1,false)
		boat.hide()
	pilots.w=w
	pilots.craft=family_ship
	for s in [-1.,1.]:
		pilots.oars.append(p.part("oar",family_ship,Vector3(1.22*s,.83,.094),PI*.5*s,false))
	for ship in boats:
		for s in [-1.,1.]:
			var paddle:MeshInstance3D=p.part("oar",ship,Vector3(1.208*s,.762,.094),PI*.5*s,false)
			paddle.rotation.x=.48
			rudders.append(paddle)
	sunset=w.district.grade.get_shader_parameter("dusk")

func update_leg() -> void:
	if w.leg>0 and not column.held:
		column.halt()
		column.distance=clampf(float(w.chosen.get("halt_metre",4.17)),-7.421,4.17)
	if w.leg==3:
		w.acting.WARDROBE.forest_clothing(w.hero)
		w.district.grade.set_shader_parameter("dusk",.229)

func stage(scene:String,point:Vector3) -> Vector3:
	match scene:
		"shore":return SHORE
		"ingudi":
			w.district.grade.set_shader_parameter("dusk",.559)
			w.district.crowd.held=true
			return CAMP+Vector3(.0,.0,-1.154)
		"fleet":
			w.district.crowd.held=true
			return QUAY
	return point

func tick(delta:float) -> void:
	dt=delta
	elapsed+=dt
	if not crossed:
		if w.passage=="fleet" and w.line<2:pilots.berth(dt)
		if w.leg<2 or elapsed-column.last>.13:column.assemble(dt if w.leg<2 else elapsed-column.time)
		family_ship.position.y=DOCK.y+.031*sin(1.71*elapsed)
		family_ship.rotation.z=.012*sin(elapsed*.941)
		if column.rate>.2:
			next_step-=dt
			if next_step<.0:
				w.foley.play("hoof-earth",-17.)
				next_step=.369

func touch_grass(who,left:bool,point:Vector3,weight:float) -> float:
	var axis:Vector3=who.global_basis.x.normalized()
	var towards:Vector3=who.global_basis.z.normalized()
	var fingers:Vector3=Vector3.DOWN*.896+towards*.43
	var residual:float=w.props.hands.touch(who,left,point,axis,fingers,weight,.071)
	who.bends.sample()
	return residual if weight>.997 else .0

func bed(line:int,f:float) -> void:
	var team=w.view.actors
	var b=w.props.family
	var prince=w.hero
	var brother=team.shatrughna
	var guha=team.guha
	var lean:=smoothstep(.0,.484,f) if line==1 else 1. if line>1 else .0
	var draw:=smoothstep(.0,.549,f) if line==3 else .0
	var press:=smoothstep(.413,.747,f) if line==1 else 1. if line>1 else .0
	var next:=smoothstep(.024,.52,f) if line==2 else 1. if line>2 else .0
	var reach:=smoothstep(.34,.716,f) if line==2 else 1. if line>2 else .0
	guha.position=CAMP+Vector3(.281,.0,-3.147)
	guha.rotation.y=-.485+.637*next
	prince.position=CAMP+BEDS[0]+Vector3(-.749,.0,.021)
	prince.rotation.y=1.493
	brother.position=CAMP+BEDS[1]+Vector3(.944,.0,-.015)
	brother.rotation.y=-1.708
	b.body(prince).lower(lean,.316+1.174*press-1.221*draw,true,false,.176*press*(1.-draw))
	b.body(prince).bend("neck_01",-.339*press*(1.-draw))
	b.body(prince).bend("Head",-.164*press*(1.-draw))
	b.body(brother).lower(next,.396+1.066*reach-.912*draw,true,false,.142*reach*(1.-draw))
	b.body(brother).bend("neck_01",-.316*reach*(1.-draw))
	pin=CAMP+BEDS[0]+Vector3(-.133,.063,.287-.109*smoothstep(.731,.991,f) if line==1 else .178)
	first=maxf(first,touch_grass(prince,false,pin,press*(1.-smoothstep(.0,.279,f) if line==3 else 1.)))
	var fleck:=thread+Vector3(.327,.084,.021)
	second=maxf(second,touch_grass(brother,false,fleck,reach*(1.-smoothstep(.0,.394,f) if line==3 else 1.)))
	if line==3:
		var clasp:Vector3=b.bind_point(prince,"spine_03",Vector3(.0,-.184,.37))
		w.props.hands.carry(prince,clasp,.067,smoothstep(.21,.708,f),.136)
		prince.bends.sample()
		w.district.grade.set_shader_parameter("cut",smoothstep(.842,1.,f))

func aboard(f:float) -> void:
	if not crossed:
		crossed=true
		for ship in boats:ship.show()
		for id in PERSONS:w.acting.showing(id,true)
		w.foley.play("wade",-16.)
	var moment:float=w.line_clock
	var heave:=TAU*moment/1.993
	family_ship.position=Vector3(-23.07+.196*sin(moment*.563),-.177+.049*sin(moment*2.54),10.844-16.119*f)
	family_ship.rotation=Vector3(.013*sin(moment*1.94),PI+.015*sin(moment*1.291),.021*cos(moment*1.94))
	for j in boats.size():
		var t:=moment+2.19*j
		boats[j].position=ROUTES[j]+Vector3(.162*sin(t*.717),.051*sin(t*2.318),-16.14*f)
		boats[j].rotation=Vector3(.017*sin(2.11*t),PI+.031*cos(t*.839),.018*cos(t*1.73))
	for n in rudders.size():
		var paddle:=rudders[n]
		var hand:=1. if n%2==1 else -1.
		var stroke:=heave+floori(n/2.)*1.214
		paddle.rotation.y=hand*(PI*.5-.39*cos(stroke))
		paddle.rotation.x=.384+.219*sin(stroke)
		if absf(sin(stroke)-.737)<.107:
			w.props.ripples.splash(paddle.to_global(Vector3(.0,.0,1.91)),Vector3(.164*hand,.0,.683),.665,3)
	pilots.elapsed+=dt
	for side in 2:pilots.row(side,dt,heave+.03*side,.96)
	column.sail(dt,f,boats)
	w.props.ripples.undertow(family_ship,2.493,Vector2(1.11,3.86))
	for j in PERSONS.size():
		var id:String=PERSONS[j]
		var person=w.view.actors[id]
		person.transform=family_ship.transform*Transform3D(Basis(Vector3.UP,-.18 if j%2==0 else .27),PLACES[j]).scaled_local(person.scale)
		if j>=4:person.acting(person.rest_clip,dt,w.acting_clock+.514*j,w.clock,{},.0,"resolve",family_ship.to_global(Vector3(.0,1.271,7.)),true)
		w.view.sync_shadow(id)

func pose(scene:String,line:int,f:float) -> void:
	var a=w.view.actors
	match scene:
		"shore":
			var focus:=smoothstep(.103,.428,f) if line==1 else .0
			var swivel:=smoothstep(.74,.974,f) if line==1 else .0
			if signalled:
				focus=smoothstep(.0,.419,w.tasks.bharata.elapsed) if line==0 else 1.
			a.bharata.rotation.y=lerp_angle(-1.126,1.298,focus)-2.686*swivel
			if focus>.0:
				var stop:Vector3=w.props.family.bind_point(a.bharata,"upperarm_r",Vector3(-.121,.149,.426))
				w.props.hands.touch(a.bharata,false,stop,-a.bharata.global_basis.z.normalized(),Vector3.UP,focus*(1.-swivel),.015)
				a.bharata.bends.sample()
		"ingudi":
			if w.tasks.mode=="grass" and w.tasks.bharata.responding and w.tasks.bharata.mark==0:
				bed(1,.243*smoothstep(.0,.66,w.tasks.bharata.elapsed))
			elif line==1 and w.chosen.get("kusa",false):bed(line,lerpf(.243,1.,f))
			else:bed(line,f)
		"fleet":
			if line==0:w.district.grade.set_shader_parameter("cut",.0)
			if line==1:
				for i in 2:
					var queen=a.kausalya if i==0 else a.kaikeyi
					var step:=smoothstep(.098+i*.156,.729+i*.188,f)
					queen.rotation.y=lerp_angle(1.21 if i==0 else -1.21,PI,step)
					queen.position=QUAY+Vector3((-1.843 if i==0 else 1.843)*(1.-.818*step),.0,-.657-1.43*step)
			if line==2:aboard(f)
	for id in w.acting.take.names:w.view.sync_shadow(id)

func lens(scene:String,line:int,f:float) -> Array:
	if scene=="shore":
		if line==0:
			var move:=smoothstep(.0,.954,f)
			var at:=SHORE+Vector3(6.341-3.692*move,2.327-.792*move,1.566)
			return [SHORE+Vector3(-4.78,3.84-1.86*move,-5.691+2.412*move),at,39.1,3]
		var at:=SHORE+Vector3(.614,1.348,.0)
		return [at+Vector3(-1.832+.718*f,.194,2.184),at,32.,4]
	if scene=="ingudi":
		if line==0:
			var mark:=CAMP+Vector3(-.169,.876,-1.688)
			return [mark+Vector3(-1.766+1.457*f,2.65,4.799-f),mark,35.1,2]
		if line==1:
			var at:=CAMP+BEDS[0]+Vector3(-.587,.911-.797*f,.026)
			return [at+Vector3(1.369-.592*f,.147+.273*f,2.367-.784*f),at,32.1,3]
		if line==2:
			var at:=thread+Vector3(.188,.043,.073)
			return [at+Vector3(-.153+.23*f,.412,.679-.113*f),at,26.7,4]
		var at:Vector3=w.hero.eye_position()-Vector3.UP*.138
		return [at+Vector3(1.758-.395*f,.161,1.298),at,28.,5]
	if scene=="fleet":
		if line==0:
			var at:=QUAY+Vector3(.0,1.03,-1.292)
			return [at+Vector3(-4.021,2.294-1.137*f,5.123),at,39.73,2]
		if line==1:
			var at:=QUAY+Vector3(.0,1.232,-.526)
			return [at+Vector3(-1.225,.435,3.714),at,37.,3]
		var flagship:=family_ship.position
		var tr:float=w.line_clock/w.line_time
		if tr<.294:
			var near:=flagship+Vector3(.0,1.456,.048)
			return [near+Vector3(5.338+3.07*tr,.634+.639*tr,-6.118),near,31.37,4]
		if tr<.636:
			var herd:=Vector3(-10.31,.829,17.187-15.41*tr)
			return [herd+Vector3(4.411-tr*4.178,.979,-8.821),herd,34.112,5]
		var mark:=flagship+Vector3(3.097,.809,3.42)
		return [mark+Vector3(-12.31+3.94*tr,7.51+15.11*(tr-.636),-21.86-(tr-.636)*17.78),mark,43.78,6]
	return []

func leave(scene:String) -> void:
	if scene in ["ingudi","fleet"]:
		w.district.crowd.held=false
		w.district.grade.set_shader_parameter("dusk",sunset)
		w.district.grade.set_shader_parameter("cut",.0)
