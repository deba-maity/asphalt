extends RefCounted

# Hanuman can make himself small enough to cross the lit pool by its
# stones. In his larger shape the same distance is a single leap.
const GROVE=preload("res://mithila/space/borrowed/grove.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const SPOTS:=[
	Vector3(.0,3.311,.896),
	Vector3(-4.028,2.712,-2.12),Vector3(-8.069,2.104,-3.461),Vector3(-8.291,3.034,-8.227),Vector3(-5.017,3.482,-8.073),
	Vector3(2.36,2.927,-1.557),Vector3(5.996,2.306,-3.577),Vector3(7.088,3.672,-7.314),Vector3(5.669,3.147,-12.534),Vector3(2.353,2.58,-15.812),
	Vector3(-1.292,3.837,-15.751),Vector3(-4.781,3.821,-13.481),Vector3(-2.092,2.336,-5.416),
	Vector3(1.166,.298,-5.37),Vector3(1.792,.217,-7.747),Vector3(-.863,.216,-7.217),Vector3(-3.71,.677,-7.113),
	Vector3(-1.227,4.12,-10.39)]
# The easy waterside route has short steps and a low profile. There are
# also passages through the tree crowns. Passages stay open in reverse.
const EDGES:=[
	[1,5,12],[2,12,0],[3,1],[4,2],[17,3,16,11],
	[6,13,0],[7,5,13],[8,6,14],[9,7],[10,8],[11,9],[4,10],[1,13,15,0],
	[14,15,5,12,6],[15,13,7],[16,13,14,12],[4,15],[]]
const NAMES:=["Gate","Orange flowers","Eaves","Outer wall","High bough","West rail","Well","Fig","Birds","Wall tree","Pollen","Footprints","Palm","Pool","Lotus","Third stone","Steps","Simsapa"]
const SILENT:=.263
const LARGE:=.565
const ROSE:=Color("d56633")
const POOL:=Color("194849")
var w
var stage:Node3D
var garden:=GROVE.new()
var hero
var guard
var lantern:Node3D
var shine:Node3D
var shadow:Node3D
var tiny:=false
var current:=0
var destination:=1
var phase:="choose"
var target:=Vector3.ZERO
var tick_time:=.0
var duration:=.0
var warning:=""
var age:=.0
var period:=.0
var guided:=false
var hints:=.0
var camera:=Vector3.ZERO
var gaze:=Vector3.ZERO
var missed:=0
var evidence:=[]
var visits:=[0]
var shortcut:=false
var light:=Vector3.ZERO
var tap_lock:=false
var first_frame:=true

func begin(journey,_which:String) -> void:
	w=journey
	stage=w.tasks.stage
	garden.build(w,false)
	hero=garden.messenger
	hero.scale=garden.hero_scale*LARGE
	hero.position=SPOTS[0]
	hero.rotation.y=PI
	guard=w.view.actors.kaikeyi
	guard.show()
	guard.position=Vector3(2.061,.0,-8.114)
	guard.walk_clearance=null
	shortcut=bool(w.chosen.get("vii_inner_mark",false))
	if w.chosen.get("garden_route","dyer")=="copper":destination=5
	if shortcut:destination=12
	if w.chosen.get("vii_wall_mark",false):evidence.append("bird")
	make_stage()
	tick(.0,Vector2.ZERO)

func make_stage() -> void:
	var art:=G.new()
	var water:=Vector3(.0,.017,-6.616)
	art.oval(water,Vector3(3.413,.087,2.539),POOL,24)
	for i in range(1,SPOTS.size()):
		var p:Vector3=SPOTS[i]
		if i in [13,14,15,16]:
			art.rod(p-Vector3.UP*p.y,p,.531,.438,Color("858077"),9)
			art.rod(p,p+Vector3.UP*.014,.447,.447,Color("b3966a"),10)
			continue
		var trunk:=Vector3(p.x+(-1.484 if i%2 else 1.447),.0,p.z-.783)
		if i in [4,17]:trunk=GROVE.TREE
		var limb:=trunk.lerp(p,.481)+Vector3.UP*.791
		var end:=p-Vector3.UP*.148
		art.rod(trunk,limb,.261,.182,GROVE.SHADE,7)
		art.rod(limb,end,.201,.096,Color("87533b"),7)
		art.rod(end,end+Vector3(.5,.187,-.247),.112,.048,GROVE.SHADE,7)
		for j in 11:
			var node:=end+Vector3(.557*cos(j*1.31),-.087+.08*sin(j*.86),.413*sin(j*1.31))
			art.rod(end,node,.041,.009,GROVE.SHADE,5)
			art.oval(node,Vector3(.224,.072,.114),Color("63804a") if j%2 else Color("39583e"),6)
			if j%3==0:art.oval(node+Vector3.UP*.084,Vector3(.083,.091,.081),ROSE,5)
	for i in 29:
		var phi:=i*1.3464
		var leaf:=water+Vector3(2.774*sin(phi),.094,1.712*cos(phi))
		art.oval(leaf,Vector3(.229,.018,.188),Color("41603e"),7)
		if i%4==1:art.oval(leaf+Vector3.UP*.073,Vector3(.093,.084,.091),Color("e2a7a0"),7)
	art.finish(stage)
	var fire:=G.new()
	fire.rod(Vector3.ZERO,Vector3.UP*.178,.054,.102,GROVE.GOLD,9)
	fire.rod(Vector3.UP*.167,Vector3.UP*.413,.077,.0,Color("ffcb61"),8)
	lantern=fire.finish(stage)
	var spot:=G.new()
	spot.rod(Vector3.ZERO,Vector3.UP*.003,.698,.682,Color("c08046"),15)
	shine=spot.finish(stage)
	var shade:=G.new()
	shade.rod(Vector3.ZERO,Vector3.UP*.004,.183,.182,Color("192831"),13)
	shadow=shade.finish(stage)

func light_path(time:float) -> Vector3:
	return Vector3(4.787*sin(time*.642)-.187,.147,-6.621+2.131*sin(time*1.27))

func exposed(a:Vector3,b:Vector3) -> bool:
	if tiny or missed>2:return false
	for i in 6:
		var u:=float(i+1)/7.
		var p:=a.lerp(b,u)
		var eye:=light_path(period+u*.94)
		if Vector2(p.x-eye.x,p.z-eye.z).length()<2.091:return true
	return false

func reach(i:int) -> float:
	return SPOTS[current].distance_to(SPOTS[i])

func crossing(i:int) -> bool:
	return i in [13,14,15,16]

func status(i:int) -> String:
	if reach(i)>3.6 and tiny and not crossing(i):return "Grow to reach this branch."
	if crossing(i) and not tiny:return "Shrink to land on a narrow stone."
	if exposed(SPOTS[current],SPOTS[i]):return "Let the lamp pass before you leap."
	return ""

func choose(i:int) -> void:
	destination=i
	warning=""
	hints=.0

func connections() -> Array:
	var next:Array=EDGES[current].duplicate()
	if current==12 and shortcut:next.push_front(4)
	if current==17:return next
	if not next.is_empty():
		var old:Array=visits.duplicate()
		next.sort_custom(func(a,b):return a not in old and b in old)
	return next

func begin_jump() -> void:
	phase="leap"
	tick_time=.0
	target=SPOTS[destination]
	duration=clampf(.338+reach(destination)*.104,.536,.951)
	guided=false
	w.impact("swing",-24.,1.063)

func act() -> void:
	if phase=="words":
		if current==17:w.tasks.complete()
		else:phase="choose"
		return
	if phase!="choose":return
	var reason:=status(destination)
	if reason!="":
		hints=2.
		warning=reason
		if reason.begins_with("Let"):
			guided=true
			missed+=1
		else:alternate()
		return
	begin_jump()

func alternate() -> void:
	if phase=="choose":
		tiny=not tiny
		hints=.0
		guided=false
		phase="change"
		tick_time=.0
	elif phase=="words":act()

func point(p:Vector2) -> void:
	if phase!="choose":
		act()
		return
	var winner:=-1
	var best:=105.
	for i:int in connections():
		var pos:=screen(i)
		var dist:=pos.distance_to(p)
		if dist<best:
			winner=i
			best=dist
	if winner<0:
		var dir:=1 if p.x>w.size.x*.5 else -1
		next_spot(dir)
		return
	choose(winner)
	act()

func next_spot(dir:int) -> void:
	var list:=connections()
	choose(list[posmod(list.find(destination)+dir,list.size())])
	guided=false

func arrive() -> void:
	current=destination
	visits.append(current)
	hero.position=SPOTS[current]
	tick_time=.0
	if current==17:
		w.chosen.vii_grove_path=visits.duplicate()
		w.chosen.vii_grove_witness=evidence.duplicate()
		if 15 in visits:w.chosen.vii_grove_route="pool"
		elif 10 in visits:w.chosen.vii_grove_route="flowers"
		else:w.chosen.vii_grove_route="eaves"
		phase="words"
		warning="There, at the foot of the tree. Why are there guards around just one woman?"
		return
	phase="choose"
	destination=connections()[0]
	var clue:Dictionary={2:["fruit","A plate has been left here. The fruit has not been touched."],8:["birds","The birds fled when the guards went by. I can use the far bough."],15:["water","Two sets of footprints from the water. Both stop at the same tree."],11:["soil","Nothing but bare earth at the roots. Someone has been sitting there."]}
	if current in clue and clue[current][0] not in evidence:
		evidence.append(clue[current][0])
		phase="words"
		warning=clue[current][1]

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	tick_time+=dt
	hints=maxf(.0,hints-dt)
	period+=dt
	light=light_path(period)
	guard.position.x=light.x*.72
	guard.position.z=light.z-2.281
	guard.rotation.y=atan2(light.x-guard.position.x,light.z-guard.position.z)
	guard.acting(guard.rest_clip,dt,age,age,{},.0,"look",light,true)
	lantern.position=guard.to_global(Vector3(-.239,.917,.321))
	shine.position=light
	var sita=garden.sita
	w.props.family.restore()
	sita.acting(sita.rest_clip,dt,age,age,{},.0,"loss",GROVE.SPOT+Vector3(.39,.3,1.),true)
	w.props.family.body(sita).lower(.78,.19,true,true)
	if phase=="words" and tick_time>4.731:
		act()
		if w.tasks.done:return
	if phase=="change":
		var u:=smoothstep(.0,.423,tick_time)
		hero.scale=garden.hero_scale*lerpf(LARGE,SILENT,u if tiny else 1.-u)
		if u>=1.:phase="choose"
	if phase=="choose":
		if absf(axis.x)<.24:tap_lock=false
		elif absf(axis.x)>.427 and not tap_lock:
			tap_lock=true
			next_spot(1 if axis.x>.0 else -1)
		if guided and status(destination)=="":begin_jump()
	if phase=="leap":
		var u:=minf(1.,tick_time/duration)
		var origin:Vector3=SPOTS[current]
		var flight:=target-origin
		hero.rotation.y=atan2(flight.x,flight.z)
		hero.position=origin.lerp(target,u)+Vector3.UP*duration*duration*9.01*u*(1.-u)
		hero.leap(.49+.81*u,"LedgeLeap")
		if u>=1.:arrive()
	else:
		hero.face_direction(SPOTS[destination]-hero.position,dt,7.31)
		hero.play(age,dt,"crouch",SPOTS[destination])
	shadow.position=SPOTS[current]+Vector3.UP*.022
	shadow.visible=phase!="leap"
	var mid:Vector3=hero.position
	var pt:Vector3=mid.lerp(GROVE.SPOT+Vector3.UP*.84,.217)
	var far:=Vector3(.0,7.38,6.17)
	if phase=="words":
		pt=mid.lerp(GROVE.SPOT+Vector3.UP*1.021,.482)
		far=Vector3(3.517,2.312,3.467)
	var goal:=pt+far
	var easing:=1. if first_frame else 1.-exp(-dt*5.861)
	camera=camera.lerp(goal,easing)
	gaze=gaze.lerp(pt,easing)
	w.view.frame(camera,gaze,56.,dt,first_frame)
	first_frame=false

func in_play() -> bool:return phase!="words"

func prompt() -> String:
	if phase=="words":return "Listen" if current!=17 else "Look below"
	if phase!="choose":return ""
	var hint:=status(destination)
	if hint.begins_with("Grow"):return "Grow"
	if hint.begins_with("Shrink"):return "Shrink"
	if hint!="":return "Wait for lamp"
	return "Leap"

func secondary() -> String:
	return ("Grow" if tiny else "Shrink") if phase=="choose" else ""

func advice() -> String:
	if phase=="words":return ""
	if hints>.0:return warning
	if phase=="leap":return "Crossing to "+NAMES[destination]
	if phase=="change":return "Small enough to walk on a petal." if tiny else "Longer reach."
	var tip:=status(destination)
	return NAMES[destination]+"   ·   "+(tip if tip!="" else "Choose a branch left or right and leap. Reach Simsapa behind the pool.")

func screen(i:int) -> Vector2:
	var pixel:Vector2=w.guide.projected(SPOTS[i]+Vector3.UP*.376)
	return pixel.clamp(Vector2(91.,158.),w.size-Vector2(112.,172.))

func draw(g) -> void:
	if phase=="words":
		g.speech("Hanuman",warning)
		return
	if phase!="choose":return
	for i:int in connections():
		var selected:bool=i==destination
		var color:Color=g.MINT if status(i).is_empty() else g.GOLD
		var p:=screen(i)
		g.draw_arc(p,29. if selected else 19.,.0,TAU,38,g.INK,6.3,true)
		g.draw_arc(p,29. if selected else 19.,.0,TAU,38,color,2.37,true)
		g.diamond(p,11.,g.CREAM if i not in visits else g.GOLD,selected)
		g.text_ink(NAMES[i],p+Vector2.DOWN*53.,18,g.CREAM,138.,true,true)
	var a:=screen(17)
	g.draw_arc(a,9.,.0,TAU,26,g.CREAM,2.3,true)

func sample(data:Dictionary) -> void:
	data.grove={"state":phase,"here":current,"next":destination,"shape":"small" if tiny else "large","path":visits,"clues":evidence}

func end() -> void:
	garden.end()
