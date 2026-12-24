extends "res://mithila/space/borrowed/nala_stage.gd"

# Lever the boulder onto a bed of rollers. The crew reuses the timber
# behind the stone to lay the track ahead, rather than spawning new logs.
const BENDS:=[Vector2i(1,5),Vector2i(3,9),Vector2i(1,13),Vector2i(2,16)]
const RADIUS:=.172
var rollers:=[]
var handles:=[]
var levers:=[]
var line:=[]
var sled:Node3D
var rock:Node3D
var haul:=[]
var workers:=[]
var run:=.0
var row:=0
var long_way:=false
var travel:=.0
var set_from:=Vector3.ZERO
var set_to:=Vector3.ZERO
var yaw:=.0
var course:=.0
var extra_turns:=0
var recover_at:=Vector3.ZERO

func setup() -> void:
	var footing:=[]
	for j in 19:footing.append("RRRRR" if j%3 else "RRTRR")
	build(footing,1)
	position=site(2,2)
	safe=position
	add("nila",position+Vector3(2.361,.0,.0))
	workers=[add("mainda",position+Vector3(-1.68,.0,1.14)),add("hanuman",position+Vector3(1.68,.0,1.14))]
	add("nala",site(4,1))
	for i in 2:
		var hue:Color=GREEN if i==0 else BRICK
		deck.stake(site(i*4,3),hue)
		levers.append(stick(position,position+Vector3.RIGHT*3.371*AXES[i],.066,TAN))
		handles.append(stick(position,position+Vector3.UP*1.,.037))
	var loaded:=G.new()
	for s:float in AXES:
		var a:=Vector3(1.073*s,.0,1.286)
		loaded.rod(a,a+Vector3.FORWARD*2.581,.119,.118,DECK.WOOD,8)
		for i in 5:
			var across:=Vector3.FORWARD*(.269+i*.516)
			loaded.rod(Vector3(-1.164,.0,1.314)+across,Vector3(1.164,.0,1.314)+across,.081,.079,TAN,7)
	sled=loaded.finish(deck.root,position+Vector3.UP*.161)
	var block:=G.new()
	block.oval(Vector3.ZERO,Vector3(1.282,1.114,1.323),DECK.STONE,9,.201)
	block.oval(Vector3(-.146,.477,.343),Vector3(1.173,.671,1.038),DECK.STONE.lightened(.126),7,.323)
	rock=block.finish(deck.root,sled.position+Vector3.UP*1.107)
	for i in 7:
		var log:=G.new()
		log.rod(Vector3.LEFT*1.724,Vector3.RIGHT*1.724,RADIUS,RADIUS,DECK.WOOD,8)
		for side:float in AXES:
			var tip:=Vector3.RIGHT*1.731*side
			log.rod(tip,tip+Vector3.RIGHT*.011*side,.157,.151,TAN,8)
			log.rod(tip-Vector3.RIGHT*.233*side,tip-Vector3.RIGHT*.134*side,.18,.184,CORD,8)
		var piece:=log.finish(deck.root)
		rollers.append(piece)
		piece.position=position+Vector3(-3.341,RADIUS,(i-3)*.391)
		piece.rotation.y=PI*.496
	for m:Vector2i in BENDS:
		var p:=site(m.x,m.y)
		stamp(p,GREEN,1.179)
		for s:float in AXES:
			var point:=p+Vector3.RIGHT*2.212*s
			deck.stake(point,BRICK,.896)
	if w.chosen.get("viii_guest_first","water")=="standard":
		explain("Nala","The men from the awning have marked the bends. Bring this stone between their flags.",4.19)
	else:explain("Nila","The four guests brought water to the workers. I can take the next stone.")
	start("lever",true)

func enter(what:String) -> void:
	match what:
		"lift":
			long_way=choice==0
		"rollers":
			row=0
			offer_roll()
		"drag":
			aim=site(BENDS[way].x,BENDS[way].y)
			intake()
		"stop":
			recover_at=position
			reset_count+=1
			w.foley.play("timber",-15.)
			explain("Nala","The sled is wide. Bring its centre between the two posts.",2.461)
		"relay":
			w.impact("splinter",-23.,.79)
			explain("Mainda","The last roller is clear. Pass it to the front.",2.385)

func offer_roll() -> void:
	set_from=rollers[row].position
	set_to=position+Vector3(.0,RADIUS,(row-3)*.414)
	effort=.0

func intake() -> void:
	tie_track()
	course=.0
	run=.0

func tie_track() -> void:
	for i in rollers.size():
		var piece=rollers[i]
		var z:=fposmod(.414*i+travel,2.898)-1.449
		piece.position=position+Vector3(.0,RADIUS,z)
		piece.rotation=Vector3(-travel/RADIUS,.0,.0)

func update(dt:float,axis:Vector2) -> void:
	if state in ["lever","lift","rollers"]:load_rollers(dt,axis)
	else:pull_sled(dt,axis)
	if end_of_story:return
	var inspect:=state in ["lever","lift","rollers"]
	var raised:=.161 if state=="lever" else .161+.384*effort if state=="lift" else .545 if state=="rollers" else .471
	sled.position=position+Vector3.UP*raised
	rock.position=sled.position+Vector3.UP*1.132
	sled.rotation.y=yaw
	rock.rotation.y=yaw
	for i in 2:
		var x:float=AXES[i]
		var worker=workers[i]
		var at:=position+Vector3(x*.937,.0,2.147)
		body(worker,at,dt,position,.831,"ready")
		var end:=position+Vector3(x*.937,.713,1.198)
		var start:Vector3=worker.palm("r")-HIGH
		connect_points(handles[i],start,end,.037)
		levers[i].visible=inspect and state!="rollers"
		if levers[i].visible:
			var raised_end:=position+Vector3((3.294 if i==0 else 2.411)*x,1.18-.872*(effort if choice==i else .0),.0)
			connect_points(levers[i],sled.position+Vector3.RIGHT*.571*x,raised_end,.071)
	var nala=roster[3]
	var where:=position+Vector3(2.717 if position.x<.0 else -2.717,.0,-1.461)
	if inspect:where=site(4,1)
	body(nala,where,dt,position,.73,"talk" if actor=="Nala" and speech>.0 else "idle")
	if inspect:look(dt,position,Vector3(.0,5.114,7.672),49.,Vector3.UP*.792)
	else:look(dt,position,Vector3(.0,8.989,6.336),58.14,Vector3(.0,.861,-2.781))

func load_rollers(dt:float,axis:Vector2) -> void:
	if state=="lever" and absf(axis.x)>.23:choice=0 if axis.x<.0 else 1
	if state=="lift":
		var power:=1. if held>.0 else maxf(.0,axis.y)
		active=power>.15
		effort=minf(1.,effort+power*dt*(.784 if long_way else .526))
		if effort>=1.:
			w.foley.play("timber",-18.)
			start("rollers")
	if state=="rollers":
		var push:=1. if held>.0 else maxf(.0,axis.x)
		effort=minf(1.,effort+push*dt*1.383)
		active=push>.131
		var along:=smoothstep(.0,1.,effort)
		var p:=set_from.lerp(set_to,along)
		rollers[row].position=p
		rollers[row].rotation.y=PI*.496*(1.-smoothstep(.0,.542,along))
		var place:=p+Vector3.LEFT*1.934
		place.x=maxf(place.x,-4.716)
		body(lead,place-Vector3.UP*RADIUS,dt,position,.846,"crouch")
		hands.touch(lead,true,HIGH+p+Vector3.LEFT*1.522,Vector3.UP,Vector3.RIGHT,.792,.476)
		if effort>=1.:
			row+=1
			w.foley.play("timber",-21.)
			if row==rollers.size():start("drag")
			else:offer_roll()
	else:
		var x:float=AXES[choice]
		var p:=position+Vector3(x*(3.314 if choice==0 else 2.499),.0,.594)
		body(lead,p,dt,position,.647+.266*effort,"crouch")
		hands.carry(lead,HIGH+p+Vector3(.0,1.174-.853*effort,-.551),.187,.911,.137)

func pull_sled(dt:float,axis:Vector2) -> void:
	if state=="drag":
		var power:=1. if guide else maxf(.0,-axis.y)
		var steering:=axis.x
		if guide:steering=clampf((aim.x-position.x)*.967-course*.27,-1.,1.)
		run=move_toward(run,power*(2.67 if long_way else 2.346),dt*(1.344 if power>.1 else 4.116))
		var breeze:=.473*sin(elapsed*1.647+way)*power
		course=move_toward(course,steering*2.931+breeze,dt*7.135)
		yaw=move_toward(yaw,-course*.091,dt*1.169)
		position.x=clampf(position.x+course*dt,-3.331,3.331)
		position.z-=run*dt
		travel+=run*dt
		active=absf(course)+absf(run)>.127
		if active and foley<=.0:
			w.foley.play("timber",-24.)
			foley=.514
		if position.z<=aim.z+.117:
			if absf(position.x-aim.x)>1.048+minf(.839,.31*extra_turns):
				extra_turns+=1
				start("stop")
			else:
				position=aim
				safe=aim
				way+=1
				extra_turns=0
				if way==BENDS.size():
					w.chosen.setu_haul="lever" if long_way else "short"
					w.chosen.setu_turns=reset_count
					finish()
					return
				start("relay")
	elif state=="stop":
		position=recover_at.lerp(safe,smoothstep(.0,1.29,clock))
		if clock>=1.29:start("drag")
	elif state=="relay":
		active=held>.0 or axis.y<-.17
		if active:effort=minf(1.,effort+dt*1.214)
		if effort>=1.:start("drag")
	tie_track()
	if state=="relay":
		var piece=rollers[-1]
		piece.position=position+Vector3(-2.106*sin(effort*PI),RADIUS+.586*sin(effort*PI),1.344-2.688*effort)
	var p:=position+Vector3(.0,.0,-2.021)
	body(lead,p,dt,p+Vector3.FORWARD,.756,"ready")
	if line.is_empty():
		for x in AXES:line.append(stick(p,position,.036))
	for i in 2:
		var a:Vector3=lead.palm("r" if i else "l")-HIGH
		connect_points(line[i],a,position+Vector3(.849*AXES[i],.479,-1.152),.034)

func decide() -> void:
	match state:
		"lever":start("lift")
		"lift":held=1.074
		"rollers":held=.803
		"drag":guide=not guide
		"relay":held=1.144

func point(p:Vector2) -> void:
	if state=="lever":choice=0 if p.x<w.size.x*.5 else 1
	act()

func advice() -> String:
	match state:
		"lever":return "Choose a long lever on the left or a short one on the right."
		"lift":return "Pull down to lift the stone."
		"rollers":return "Push right to roll each log under the stone."
		"drag":return "Pull forward. Steer the stone between the red flags."
		"relay":return "Pass the last roller to the front. Push forward."
		"stop":return "Pull back to the last bend."
	return ""

func prompt() -> String:
	match state:
		"lever":return "Long lever" if choice==0 else "Short lever"
		"lift":return "Pull"
		"rollers":return "Roll log"
		"drag":return "Take over" if guide else "Pull together"
		"relay":return "Pass log"
	return ""

func overlay(g) -> void:
	if state in ["lift","rollers","relay"]:
		meter(g,effort,false,"Rollers   ·   %d / 7"%row if state=="rollers" else "")
	elif state=="drag":
		var clear:=absf(aim.x-position.x)<1.046
		deck.marker(g,aim,clear)
		meter(g,float(way)/BENDS.size(),clear,"Bends   ·   %d / 4"%way)

func observe() -> Dictionary:
	return {"lever":choice,"logs":row,"spans":way,"manual":not guide,"progress":effort}
