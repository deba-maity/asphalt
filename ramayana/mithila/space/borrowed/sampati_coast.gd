extends "res://mithila/space/borrowed/sampati.gd"

# The first trip down the cliff is on foot. Choose a direct rock face and
# clear the fallen bough, or find footholds on the longer, gentler beach.
# Both reach the same water. The offering belongs to Sampati.
const CUP:=Vector3(-28.31,.0,43.372)
var state:=""
var hero
var kneeling:=preload("res://mithila/space/kosala/family.gd").new()
var phase_age:=.0
var go:=Vector3.ZERO
var active:=false
var wave:=.0
var high:=false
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
	# The water surface now runs right into the sand, including its timed wash.
	if mode=="margin":
		for path in [CROSS,BEACH]:crossing_marks(path,5)
		var wood:=G.new()
		# The root is on the seaward side. The fork swings away from
		# the walker, leaving the next stone on the west side clear.
		var bark:=Color("83522f")
		var elbow:=Vector3(-.934,.095,.136)
		var fork_base:=Vector3(-1.464,.098,.0)
		var limb:=[Vector3.ZERO,elbow,fork_base,Vector3(-2.276,.031,-.231),Vector3(-2.869,.064,-.069)]
		for j in 4:
			var a:Vector3=limb[j]
			var z:Vector3=limb[j+1]
			var r:=.185-.022*j
			wood.rod(a,z,r,r-.016,bark,13)
			wood.oval(a,Vector3.ONE*r,bark,9)
			for i in 8:
				var ray:=Vector3(.0,cos(i*.785),sin(i*.785))
				wood.rod(a+ray*r,z+ray*(r-.024),.019,.009,Color("54311d"),5)
		wood.rod(fork_base,FORK,.121,.062,bark,10)
		wood.rod(FORK,FORK+Vector3(-.317,.093,.144),.062,.028,bark,8)
		wood.rod(FORK-Vector3.UP*.169,FORK+Vector3(.336,.178,-.128),.059,.021,bark,8)
		wood.rod(elbow,Vector3(-.785,.221,.729),.071,.031,bark,8)
		for i in 6:
			var tip:=Vector3(.143+.174*cos(i*1.132),.193*sin(i*2.641),.463*cos(i*1.19))
			wood.rod(Vector3.ZERO,tip,.076,.021,bark,7)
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
		const MOUNT=preload("res://mithila/space/company/bowl_mount.gd")
		MOUNT.mount(bowl,MOUNT)
		# The bowl is level and supported by both hands until Sampati
		# receives it. Keep the pour at the bird's resting place.
		bowl.prepare(null,null,signwork)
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
		"fill":bowl.bearer=hero
		"return":go=END+Vector3(.862,.0,.942)
		"stand":
			bowl.bearer=null
			bowl.rotation=Vector3.ZERO
			go=END+Vector3(2.01,.0,-.312)
			bowl.position=END+Vector3(.477,.074,.718)

func pose(dt:float,axis:Vector2) -> void:
	kneeling.restore()
	phase_age+=dt
	wave=.5+.5*sin(elapsed*1.433)
	high=wave>.752
	w.district.water.set_shader_parameter("beach_wave",wave)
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
		var low:=smoothstep(.0,.358,phase_age)
		hero.position=hero.position.lerp(CUP+Vector3.FORWARD*.433,low)
		hero.face_direction(CUP-hero.position,dt,8.41)
		hero.play(elapsed,dt,"kneel",bowl.position)
		kneeling.body(hero).lower(low,.876,true,false,.085)
		if active and wave>.196:fill=minf(1.,fill+dt*.847)
		var contact:=CUP+Vector3.UP*(.391+.063*wave-.249*float(active))
		var reach:Vector3=hero.hands.balance(hero,contact,.188)
		hero.hands.carry(hero,reach,.188,1.,.371)
		if fill>=1.:begin_phase("return")
		frame(CUP+Vector3(-1.574,1.087,.783),CUP+Vector3(.0,.461,-.193),42.,dt)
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
		frame(END+Vector3(-1.286,1.173,2.721),END+Vector3(.279,.458,.414),36.,dt)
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

func end() -> void:
	kneeling.restore()
	w.district.water.set_shader_parameter("beach_wave",-1.)
	super.end()

func sample(data:Dictionary) -> void:
	data.state=state
	var delta:Vector3=go-hero.position
	data.coast={"next":[-delta.x,-delta.z],"step":foot,"sand":footing==BEACH,"rising":high,"roll":opening,"fill":fill,"close":reachable}
