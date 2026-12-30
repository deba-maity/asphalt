extends "res://mithila/space/borrowed/sampati.gd"

# The first trip down the cliff is on foot. Choose a direct rock face and
# clear the fallen bough, or find footholds on the longer, gentler beach.
# Both reach the same water. The offering belongs to Sampati.
const SEA_GREEN:=Color("597e7d")
const SAND:=Color("dfbd91")
const BASALT:=Color("746357")
const CUP:=Vector3(-28.31,.0,43.372)
var state:=""
var hero
var phase_age:=.0
var go:=Vector3.ZERO
var active:=false
var wave:=.0
var high:=false
var foam:Node3D
var wash:Node3D
var log_tip:Node3D
var approach:=Vector3.ZERO
const FORK:=Vector3(-1.667,.864,.0)
var opening:=.0
var pulling:=.0
var markers:=[]
var reachable:=false
var fill:=.0
var liquid:Node3D
var drops:=[]
var going_to:=Vector3.INF
var feet:=.0

func setup() -> void:
	super.setup()
	hero=explorers.hanuman
	var shore:=G.new()
	for j in 10:
		var x:=-34.+j*1.9
		var a:=Vector3(x,.049,43.67+.164*cos(x))
		var b:=Vector3(x+1.903,.049,43.67+.164*cos(x+1.903))
		shore.section(a,b,b+Vector3.BACK*6.,a+Vector3.BACK*6.,SEA_GREEN,SEA_GREEN.darkened(.21))
	shore.finish(stage)
	var tide:=G.new()
	var lace:=G.new()
	for j in 81:
		var x:=-34.+j*.244
		var a:=Vector3(x,.0,.107*cos(x*4.7))
		var b:=Vector3(x+.247,.0,.107*cos((x+.247)*4.7))
		tide.section(a,b,b+Vector3.BACK*2.663,a+Vector3.BACK*2.663,SEA_GREEN.lightened(.267),SEA_GREEN)
		lace.oval(a,Vector3(.313,.021,.081+.063*sin(j*4.14)),Color("e0ebd5"),4)
	wash=tide.finish(stage)
	foam=lace.finish(stage)
	if mode=="margin":
		for path in [CROSS,BEACH]:
			var stone:=G.new()
			for j in range(1,path.size()):
				var a:Vector3=path[j-1]
				var b:Vector3=path[j]
				for k in 5:
					var p:=a.lerp(b,k*.2)-Vector3.UP*.121
					stone.oval(p,Vector3(.664,.172,.746),BASALT if path==CROSS else SAND,7)
			stone.finish(stage)
		var wood:=G.new()
		# The root is on the seaward side. The fork swings away from
		# the walker, leaving the next stone on the west side clear.
		var bark:=Color("83522f")
		wood.rod(Vector3.ZERO,Vector3.LEFT*2.857,.169,.117,bark,9)
		wood.rod(Vector3.LEFT*1.474,FORK,.098,.061,bark,8)
		wood.rod(FORK+Vector3.LEFT*.384,FORK+Vector3.RIGHT*.418,.051,.041,bark,8)
		wood.rod(Vector3.LEFT*.873,Vector3(-.785,.221,.729),.064,.034,bark,7)
		log_tip=wood.finish(stage,CROSS[2]+Vector3(1.667,.148,-.214))
		for i in range(1,BEACH.size()-1):
			var bundle:=G.new()
			bundle.rod(Vector3.ZERO,Vector3.UP*.778,.036,.026,Color("907455"),6)
			bundle.rod(Vector3.UP*.68,Vector3.UP*.784,.054,.044,Color("f8d770"),6)
			var marker:=bundle.finish(stage,BEACH[i]+Vector3.BACK*.471)
			marker.hide()
			markers.append(marker)
		hero.position=START+Vector3(.0,.0,1.14)
		begin_phase("pick")
	else:
		focus=END
		bird.root.position=END
		bird.root.rotation.y=.498
		explorers.jambavan.position=END+Vector3(-1.932,.0,-.811)
		explorers.angada.position=END+Vector3(.681,.0,-1.664)
		hero.position=END+Vector3(1.463,.0,.453)
		bowl=signwork.bowl(stage,CUP,false)
		liquid=signwork.bead(bowl,Vector3.UP*.132,Vector3(.384,.014,.384),"9acac3")
		for i in 11:
			var drop=signwork.bead(stage,CUP,Vector3(.014,.046,.014),"b3d3cf")
			drop.hide()
			drops.append(drop)
		begin_phase("bring")

func begin_phase(next:String) -> void:
	state=next
	cut=state in ["pick","roll","fill","stand","pour"]
	phase_age=.0
	reachable=false
	going_to=Vector3.INF
	active=false
	match state:
		"walk":go=footing[foot]
		"roll":approach=hero.position
		"bring":go=CUP+Vector3(.0,.0,-.53)
		"return":go=END+Vector3(.862,.0,.942)
		"stand":
			go=END+Vector3(1.751,.0,.137)
			bowl.position=END+Vector3(.477,.074,.718)

func pose(dt:float,axis:Vector2) -> void:
	phase_age+=dt
	wave=.5+.5*sin(elapsed*1.433)
	high=wave>.752
	wash.position=Vector3(.0,.067,43.518-1.847*wave)
	foam.position=wash.position+Vector3.UP*.027
	bird.testimony(elapsed,state=="pour")
	bird.body.rotation.z*=.29
	for id in ["angada","jambavan"]:
		var member=explorers[id]
		member.face_direction(focus-member.position,dt,5.92)
		member.play(elapsed,dt,"crouch" if id=="angada" else "idle",bird.eye_position(),.641)
	if mode=="margin":trace(dt,axis)
	else:water(dt,axis)

func stride(axis:Vector2,dt:float,pace:float) -> void:
	var wish:=Vector3(-axis.x,.0,-axis.y).limit_length(1.)
	if wish.length()>.1:going_to=Vector3.INF
	elif going_to.is_finite():
		var to:Vector3=going_to-hero.position
		wish=(to*2.981).limit_length(1.)
		if to.length()<.131:going_to=Vector3.INF
	var p:Vector3=hero.position+wish*dt*pace
	p.x=clampf(p.x,-31.314,-19.44)
	p.z=clampf(p.z,35.234,43.452)
	if state=="walk":
		var route:Vector3=footing[foot]-footing[foot-1]
		var line:Vector3=footing[foot-1]+route*clampf((p-footing[foot-1]).dot(route)/route.length_squared(),.0,1.)
		p=line+(p-line).limit_length(1.126)
	var move:Vector3=p-hero.position
	active=move.length()>.008
	if active:hero.face_direction(move,dt,8.31)
	hero.position=p
	hero.play(elapsed,dt,"run" if active else "idle",go+Vector3.UP*.5,pace/5.36)
	reachable=p.distance_to(go)<.754
	feet-=dt
	if active and feet<=.0:
		w.director.audio.effect("stone-step",-22.,.84)
		feet=.357

func trace(dt:float,axis:Vector2) -> void:
	if state=="pick":
		if absf(axis.x)>.23:answer=1 if axis.x<.0 else 0
		hero.face_direction((BEACH[1] if answer else CROSS[1])-hero.position,dt,4.17)
		hero.play(elapsed,dt,"idle",bird.eye_position())
		frame(START+Vector3(.0,8.522,-4.416),START+Vector3(.147,.0,3.912),57.,dt)
		return
	if state=="walk":
		stride(axis,dt,2.686)
		if reachable:
			if footing==CROSS and foot==2:begin_phase("roll")
			elif footing==BEACH and foot<footing.size()-1:begin_phase("stake")
			else:next()
	elif state=="stake":
		hero.play(elapsed,dt,"crouch",go)
		if active:
			var p=markers[foot-1]
			p.position.y=move_toward(p.position.y,.0,dt*1.172)
			if p.position.y<=.0:next()
	elif state=="roll":
		# Push with the shoulders over planted feet, release the fork,
		# then let the branch swing through. Do not ride the moving tip.
		var push:=maxf(axis.x,.944 if pulling>.0 else .0)
		if phase_age>.19:opening=minf(1.,opening+dt*maxf(.0,push)*.942)
		pulling-=dt
		active=push>.02
		var angle:=1.509*smoothstep(.0,1.,opening)
		log_tip.rotation.y=angle
		var swing:=minf(angle,.34)
		var ahead:=Vector3.BACK.rotated(Vector3.UP,swing)
		var at:Vector3=log_tip.position+FORK.rotated(Vector3.UP,swing)
		var stance:=at-ahead*.458
		stance.y=CROSS[2].y
		var grasp:=smoothstep(.0,.234,phase_age)*(1.-smoothstep(.235,.361,opening))
		hero.position=approach.lerp(stance,smoothstep(.0,.266,phase_age))
		hero.face_direction(ahead,dt,13.6)
		hero.play(elapsed,dt,"crouch",at,grasp*.55)
		if grasp>.001:hero.hands.carry(hero,at-Vector3.UP*.009,.209,grasp,.358)
		if opening>=1.:next()
	elif state=="summon":
		hero.play(elapsed,dt,"talk",bird.eye_position())
	var centre:Vector3=hero.position.lerp(go,.441)
	frame(centre+Vector3(.0,4.393,-4.334),centre+Vector3.UP*.514,53.,dt)

func next() -> void:
	foot+=1
	if foot>=footing.size():begin_phase("summon")
	else:begin_phase("walk")

func water(dt:float,axis:Vector2) -> void:
	if state in ["bring","return"]:
		stride(axis,dt,2.39 if state=="bring" else 1.712)
		if state=="return":
			bowl.position=hero.to_global(Vector3(.0,.932,.449))
			hero.hands.carry(hero,bowl.position+Vector3.UP*.068,.194,.938,.1)
		var p:Vector3=hero.position
		frame(p+Vector3(-1.51,3.439,-3.454),p+Vector3.UP*.689,48.,dt)
	elif state=="fill":
		hero.play(elapsed,dt,"crouch",bowl.position,.92)
		hero.face_direction(CUP-hero.position,dt,4.41)
		if active and wave>.196:fill=minf(1.,fill+dt*.847)
		bowl.position=CUP+Vector3.UP*(.328+.091*wave-.32*float(active))
		hero.hands.carry(hero,bowl.position+Vector3.UP*.083,.187,.911,dt)
		if fill>=1.:begin_phase("return")
		frame(CUP+Vector3(1.871,1.961,-1.841),CUP+Vector3.UP*.392,42.,dt)
	elif state=="stand":
		stride(axis,dt,1.57)
		if reachable:begin_phase("pour")
		frame(END+Vector3(2.321,2.176,-3.362),END+Vector3.UP*.621,53.,dt)
	elif state=="pour":
		hero.play(elapsed,dt,"bow",bird.eye_position(),.651)
		var t:=smoothstep(.487,1.438,phase_age)
		bird.head.rotation.x+=.461*t
		bowl.rotation.x=1.016*t
		fill=1.-smoothstep(.841,2.317,phase_age)
		for j in drops.size():
			var v:=fposmod(phase_age*2.431+j*.103,1.)
			drops[j].visible=t>.51 and fill>.016
			drops[j].position=bowl.position+Vector3(.036*sin(j*1.571),.18-.233*v*v,.149+.272*v)
		frame(END+Vector3(-1.574,1.292,2.526),END+Vector3(.262,.524,.318),37.,dt)
		var callout:=["Sampati","Rama offered you water. Now your brother can do the same."] if w.chosen.get("vi_jatayu","flight")=="water" else ["Sampati","For Jatayu, my brother, who rose alone against Ravana."]
		if phase_age>=w.director.audio.event_span(callout,4.218):finish()
	liquid.visible=fill>.03
	liquid.position.y=.081+.051*fill

func decide() -> void:
	match state:
		"pick":
			footing=BEACH if answer else CROSS
			foot=1
			begin_phase("walk")
		"walk","stand":going_to=go
		"stake":
			if active or (foot>=4 and high):return
			active=true
			markers[foot-1].show()
			markers[foot-1].position.y=.392
			w.foley.play("timber",-18.)
		"roll":pulling=.646
		"summon":
			w.chosen.vi_shore="sand" if footing==BEACH else "stones"
			finish()
		"bring","return":
			if reachable:begin_phase("fill" if state=="bring" else "stand")
			else:going_to=go
		"fill":active=true
		"pour":finish()

func point(p:Vector2) -> void:
	if state=="pick":answer=1 if p.x<w.size.x*.5 else 0
	act()

func advice() -> String:
	match state:
		"pick":return "Scout the long beach or clear a steeper way over the rocks."
		"walk":return "Mark a firm path. Watch for waves." if footing==BEACH else "Clear a path wide enough to carry Sampati."
		"roll":return "Push right to swing the branch clear."
		"stake":return "Wait for the water to pull back." if foot>=4 and high else "Set a branch to mark the firm sand."
		"summon":return "Signal to the party on the cliff."
		"bring":return "Find the bowl at the water’s edge."
		"fill":return "Lower the bowl into the water."
		"return":return "Bring the water to Sampati."
		"stand":return "Give him room for his offering."
	return ""

func prompt() -> String:
	match state:
		"pick":return "Beach" if answer else "Rocks"
		"walk":return "Go on"
		"roll":return "Push"
		"stake":return "" if active or (foot>=4 and high) else "Mark sand"
		"summon":return "Call"
		"bring":return "Take bowl" if reachable else "Approach"
		"return":return "Set down" if reachable else "Bring water"
		"stand":return "Step back"
		"fill":return "" if active else "Lower"
		"pour":return "Continue"
	return ""

func draw(g) -> void:
	match state:
		"pick":
			var mid:Vector2=g.size*.5
			g.text_ink("Beach",mid+Vector2(-214.,124.),24,g.GOLD if answer else g.CREAM,183.,true,true)
			g.text_ink("Rocks",mid+Vector2(214.,124.),24,g.CREAM if answer else g.GOLD,183.,true,true)
		"walk","bring","return","stand":
			g.diamond(g.projected(go+Vector3.UP*.167),13.,g.GOLD)
		"pour":
			if w.chosen.get("vi_jatayu","flight")=="water":g.speech("Sampati","Rama offered you water. Now your brother can do the same.")
			else:g.speech("Sampati","For Jatayu, my brother, who rose alone against Ravana.")

func in_play() -> bool:return active or state=="fill"

func sample(data:Dictionary) -> void:
	data.state=state
	var delta:Vector3=go-hero.position
	data.coast={"next":[-delta.x,-delta.z],"step":foot,"sand":footing==BEACH,"rising":high,"roll":opening,"fill":fill,"close":reachable}
