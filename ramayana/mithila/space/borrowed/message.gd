extends "res://mithila/space/borrowed/rains.gd"
const ASHOKA=preload("res://mithila/space/borrowed/ashoka.gd")
const HONEY=preload("res://mithila/space/borrowed/honey_garden.gd")
const START:=HONEY.START
const FINISH:=HONEY.FINISH
const PRINCE:=Vector3(-.608,0,.074)
const ENVOY:=Vector3(.631,.0,.048)
const DIST:=15.652476
const SWARM:=[Vector2(-.92,3.42),Vector2(1.07,6.01),Vector2(-1.,9.872),Vector2(.72,13.432)]
var clouds:=[]
var clumps:=[]
var jewel:Node3D
var comb:Node3D
var lane:=0.
var progress:=.0
var run:=false
var leap:=0.
var motion:=0.
var return_to:=INF
var struck:=[]
var attended:=[]
var ahead:=(FINISH-START).normalized()
var side:=ahead.cross(Vector3.UP).normalized()
var gap:=.0

func honeycomb(spent:=false) -> Node3D:
	var piece:MeshInstance3D=w.district.scenery.prop(stage,"ForestComb",Vector3.ZERO)
	var nectar:=ShaderMaterial.new()
	nectar.shader=preload("res://mithila/space/scenery/nectar.gdshader")
	nectar.set_shader_parameter("spent",spent)
	piece.material_override=nectar
	return piece

func grove() -> void:
	if mode=="honey":
		for i in 2:
			var hive:=honeycomb()
			hive.position=HONEY.origin(START,ahead,side,i)
			hive.rotation.x=1.197
			hive.scale*=1.462
			HONEY.twig(w,stage,hive.position)
	if mode!="bees":return
	for i in 4:
		var cloud:=G.new()
		for j in 38:
			var point:=Vector3(sin(j*.82)*.511,.43+.487*cos(j*.491),.41*sin(j*2.36))
			cloud.oval(point,Vector3(.027,.043,.024),Color("41281a"),4)
			cloud.oval(point+Vector3(.0,.021,.0),Vector3(.031,.013,.028),Color("ffba4e"),4)
			cloud.oval(point+Vector3(.011,.025,.0),Vector3(.054,.014,.022),Color("fff7c6"),4)
		clouds.append(cloud.finish(stage))
		var cluster:=honeycomb()
		cluster.scale=Vector3.ONE*1.39
		cluster.rotation.x=1.571
		cluster.position=START+ahead*SWARM[i].y+side*SWARM[i].x+Vector3.UP*.063
		clumps.append(cluster)

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	match mode:
		"honey","bees","keeper":
			grove()
			if mode!="keeper":gather("hanuman",Vector3(-1.33,0,.381))
			gather("angada",Vector3(1.236,.0,-.721))
			if mode!="honey":
				gather("dadhimukha",Vector3(-.834,0,1.173))
				standing.dadhimukha.position=FINISH+Vector3(1.23,.0,-.08)
				if mode=="keeper":standing.angada.position=FINISH+Vector3(-1.026,.0,.489)
		"news":
			gather("lakshmana",Vector3(.581,.0,-1.641))
			gather("sugriva",Vector3(-1.366,0,.372))
			gather("dadhimukha",Vector3(1.1,.0,.712))
			comb=honeycomb()
		_:
			gather("rama",PRINCE)
			gather("lakshmana",Vector3(-.869,.0,-1.293))
			gather("hanuman",ENVOY)
			gather("sugriva",Vector3(1.12,.0,-1.61))
			jewel=ASHOKA.crest(stage)
			if mode in ["home","crow"]:
				var personal:="brownews" if w.chosen.get("vii_private","brother")=="earth" else "lakshmananews"
				var early:bool=w.chosen.get("vii_first_word","crow")=="private"
				passage=personal if (mode=="crow")==early else "crownews"
				rows=w.book[passage]

func entered() -> void:
	super.entered()
	if mode=="stone" or mode=="embrace":cut=true

func pose(dt:float,axis:Vector2) -> void:
	hands.restore()
	if mode=="bees":
		swarm(dt,axis)
		return
	present(dt)
	if comb:
		var at:Vector3=standing.dadhimukha.position+Vector3(-.291,1.193,-.273)
		hands.touch(standing.dadhimukha,false,at-Vector3.UP*.154,Vector3.UP,Vector3.LEFT,1.,.641)
		comb.position=at
		comb.rotation.y=-.817
	if jewel:
		# Keep the messenger's hand outstretched until the player's reply.
		var u:=.0 if mode=="found" else 1.
		var visit:=mode=="embrace" and index>=2
		jewel.visible=not visit and (mode!="found" or index>=3)
		var pos:=carry_jewel(u) if jewel.visible else base
		if mode=="stone" and index==0:
			frame(pos+Vector3(.104,.351,.378),pos,37.,dt)
			return
		if visit:
			embrace(dt)
			return
	if speaking=="rama" and standing.has("rama"):
		var face:=sight("rama")
		var aim:=sight("hanuman")-face
		var towards:=aim.slide(Vector3.UP).normalized()
		frame(face+towards*.961+Vector3.BACK*1.171+Vector3.UP*.111,face-Vector3.UP*.134,38.,dt)
	elif index==0 and mode in ["found","news"]:
		frame(base+Vector3(.38,1.861,3.769),base+Vector3(0,1.143,-.49),48.,dt)
	else:dialogue(dt)

func carry_jewel(amount:float, high:=.0, spin:=.0) -> Vector3:
	var messenger=standing.hanuman
	var prince=standing.rama
	var raise_jewel:=Vector3(-.064,.147,.071)*high
	# Wait until the receiver's fingers have slipped below the sender's
	# before the two hands part. Neither wrist has to span the whole gap.
	var passing:=smoothstep(.428,.61,amount)
	var meet:=sin(PI*amount)
	var mark:=base+Vector3(.164-.315*amount,1.131+.062*meet,.136-.206*meet)+raise_jewel
	var give:=mark+Vector3(.043+.098*smoothstep(.628,.893,amount),.018,.012)
	var take:=mark+Vector3(-.056-.108*(1.-smoothstep(.143,.398,amount)),-.034,-.014)
	hands.touch(messenger,false,give,Vector3.UP,Vector3.LEFT,1.-smoothstep(.648,.976,amount),.188)
	# Once Rama has the jewel he turns to the others. Bring it with
	# him or his left forearm passes through his chest as he turns.
	var home:=smoothstep(.583,.972,amount)
	var close:Vector3=prince.to_global(Vector3(.148,1.154+.146*high,.421-.036*high))
	var forward:Vector3=prince.global_basis.z.normalized()
	var outside:Vector3=prince.global_basis.x.normalized()
	var along:=Vector3.RIGHT.lerp(forward,home)
	var pole:=outside*.837-Vector3.UP*.671-forward*.371
	hands.slot(prince,true).target(take.lerp(close,home),Vector3.UP,along,smoothstep(.119,.391,amount),.185,pole)
	jewel.offer(messenger,false,prince,true,passing,.21+spin)
	var palm:Vector3=hands.slot(prince,true).position
	return palm+Vector3(.013,.066,.025)

func embrace(dt:float) -> void:
	var ram=standing.rama
	var friend=standing.hanuman
	var u:=smoothstep(.0,1.571,line_age) if index==2 else 1.-smoothstep(.184,2.638,line_age) if index==3 else .0
	ram.position=base+PRINCE.lerp(Vector3(-.18,.0,.138),u)
	friend.position=base+ENVOY.lerp(Vector3(.149,.0,-.033),u)
	ram.rotation.y=lerp_angle(ram.rotation.y,1.491,u)
	friend.rotation.y=lerp_angle(friend.rotation.y,-1.493,u)
	# With the two actors face to face, Rama's left hand and
	# Hanuman's right travel around the same side of the embrace.
	for h in [false,true]:
		var s:float=-1. if h else 1.
		var shoulder:Vector3=friend.position+Vector3(.114,1.397,s*.212)
		var back:Vector3=ram.position+Vector3(-.204,1.128,-s*.163)
		hands.slot(ram,h).target(shoulder,Vector3.LEFT,Vector3.DOWN,u,.146,Vector3(.0,-.246,s))
		hands.slot(friend,h).target(back,Vector3.RIGHT,Vector3.UP,u,.161,Vector3(.0,-.398,-s))
	if index==2:frame(base+Vector3(1.218,1.642,2.11),base+Vector3.UP*1.347,36.,dt)
	else:frame(base+Vector3(-2.114,2.234,3.333),base+Vector3(.0,1.163,-.532),47.,dt)

func swarm(dt:float,axis:Vector2) -> void:
	var who=standing.angada
	var companion=standing.hanuman
	var host=standing.dadhimukha
	if axis.length()>.15:
		run=true
		return_to=INF
	var move:=axis.x
	if is_finite(return_to):move=clampf((return_to-lane)*2.48,-1.,1.)
	if run:
		lane=clampf(lane+move*dt*3.061,-1.84,1.84)
		motion=move_toward(motion,1. if gap>0. else 2.981,dt*6.72)
		progress=minf(DIST,progress+motion*dt)
	gap=maxf(.0,gap-dt)
	leap=maxf(.0,leap-dt)
	var jump:=sin(PI*leap/.851)
	who.position=START+ahead*progress+side*lane+Vector3.UP*jump*1.426
	who.rotation.y=atan2(ahead.x,ahead.z)+move*.421
	who.play(.851-leap if leap>.0 else elapsed,dt,"leap" if leap>.0 else "run" if run else "ready",host.position+Vector3.UP,.711)
	companion.position=START+ahead*(progress-.92)-side*1.676+Vector3.UP*maxf(.0,jump-.338)
	companion.rotation.y=atan2(ahead.x,ahead.z)
	companion.play(elapsed,dt,"run" if run else "ready",host.position+Vector3.UP,.693)
	host.rotation.y=atan2(-ahead.x,-ahead.z)
	host.play(elapsed,dt,"ready",who.position+Vector3.UP)
	for i in clouds.size():
		var dx:float=SWARM[i].x+.693*cos(2.74*elapsed+3.16*i)
		var offset:=Vector3.UP*(.223+.134*cos(elapsed*5.13+i))
		clouds[i].position=START+ahead*SWARM[i].y+side*dx+offset
		clouds[i].rotation.y=elapsed*.903+i
		if progress>SWARM[i].y-.372 and i not in attended:
			attended.append(i)
			if absf(lane-dx)<.893 and jump<.54:
				struck.append(i)
				gap=.719
				w.impact("wings",-19.,1.18)
	var center:=START+ahead*progress+side*lane*.603
	frame(center-ahead*4.612+Vector3.UP*(2.91+.197*jump),center+ahead*2.221+Vector3.UP*.793,52.,dt)
	if progress>=DIST:
		w.chosen.vii_swarm=struck.size()
		finish()

func decide() -> void:
	if mode!="bees":return
	if run and leap<=.0:leap=.851
	run=true

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	run=true
	if absf(p.x/w.size.x-.5)<.18:act()
	else:return_to=-1.719 if p.x<w.size.x*.5 else 1.719

func in_play() -> bool:return mode=="bees" and run
func advice() -> String:
	return "Run to the keeper. Weave between the bees or jump." if not directed else ""
func prompt() -> String:
	if directed:return "Skip scene"
	return "Run" if not run else "Leap" if leap<=.0 else ""

func draw(g) -> void:
	if directed:g.speech(actor,words)
	elif gap>.0:g.text_ink("Move out of the swarm",Vector2(g.size.x*.5,g.size.y*.724),22,g.GOLD,438.,true)

func result() -> void:
	if mode=="embrace":w.chosen.vii_return=true
func sample(data:Dictionary) -> void:
	super.sample(data)
	data.distance=progress
	data.bees=attended.size()
