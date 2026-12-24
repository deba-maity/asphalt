extends "res://mithila/space/borrowed/rains.gd"
const ASHOKA=preload("res://mithila/space/borrowed/ashoka.gd")
const START:=Vector3(-37.,.0,37.)
const FINISH:=Vector3(-23.,.0,30.)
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

func honeycomb() -> Node3D:
	var g:=G.new()
	for j in 13:
		var angle:=j*2.39
		var center:=Vector3(sin(angle),cos(angle),.0)*sqrt(j)*.044
		g.rod(center,center+Vector3.BACK*(.041+.014*cos(j)),.042,.046,Color("de9026") if j%3 else Color("ffc553"),6)
	return g.finish(stage)

func grove() -> void:
	for i in 9:
		var root:=START+ahead*(i*2.639-1.783)+side*(-3.539 if i%2 else 3.821)
		var tree:Node3D=w.props.part("shyama",stage,root,1.21*i,false)
		tree.scale=Vector3.ONE*(.71+.031*(i%4))
		var hive:=honeycomb()
		hive.position=root+Vector3(.236,1.681,.231)
		hive.scale*=1.891
		hive.rotation.z=.174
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
			gather("rama",Vector3(-.931,0,.056))
			gather("lakshmana",Vector3(-.869,.0,-1.293))
			gather("hanuman",Vector3(.922,.0,-.137))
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
		var pos:=base+Vector3(.458-.921*u,1.193+.092*sin(u*PI),.119)
		var visit:=mode=="embrace" and index>=2
		jewel.visible=not visit and (mode!="found" or index>=3)
		jewel.position=pos
		jewel.rotation.y=.329
		if jewel.visible:
			hands.touch(standing.hanuman,false,pos+Vector3(.038,-.103,-.006),Vector3.UP,Vector3.LEFT,1.-smoothstep(.461,.931,u),.431)
			hands.touch(standing.rama,true,pos+Vector3(-.037,-.084,-.021),Vector3.UP,Vector3.RIGHT,smoothstep(.214,.583,u),.432)
		if mode=="stone" and index==0:
			frame(pos+Vector3(-.068,.091,.407),pos,42.,dt)
			return
		if visit:
			embrace(dt)
			return
	if index==0 and mode in ["found","news"]:
		frame(base+Vector3(.38,1.861,3.769),base+Vector3(0,1.143,-.49),48.,dt)
	else:dialogue(dt)

func embrace(dt:float) -> void:
	var ram=standing.rama
	var friend=standing.hanuman
	var u:=smoothstep(.0,1.571,line_age) if index==2 else 1.-smoothstep(.184,2.638,line_age) if index==3 else .0
	ram.position=base+Vector3(-.931+.751*u,.0,.056+.082*u)
	friend.position=base+Vector3(.922-.773*u,.0,-.137+.104*u)
	ram.rotation.y=lerp_angle(ram.rotation.y,1.491,u)
	friend.rotation.y=lerp_angle(friend.rotation.y,-1.493,u)
	for h in [false,true]:
		var across:=.218 if h else -.218
		hands.touch(ram,h,friend.position+Vector3(.156,1.347,across),Vector3.LEFT,Vector3.DOWN,u,.146)
		hands.touch(friend,h,ram.position+Vector3(-.193,1.154,-across),Vector3.RIGHT,Vector3.UP,u,.161)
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
