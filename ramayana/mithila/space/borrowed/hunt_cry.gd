extends "res://mithila/space/borrowed/hunt_field.gd"
# The audience has seen who spoke. Sita has only the broken cry. No
# dialogue choice is treated as a test of her loyalty or a cause of blame.
const APPEAL:=["Ask for his help","Promise to wait"]
const PLEA:=["Please. Bring your brother back to me.","I will stay by the door. Go to him, Lakshmana."]
var brother
var calls:=0
var distance:=.0
var heard:=false
var answered:=false
const LISTEN_TIME:=1.65
var listening:=.0
var exit_at:=Vector3.ZERO
var path:=Rect2(-14.,-11.49,20.,18.7)
var heading:=Vector3.ZERO

func setup() -> void:
	brother=w.view.actors.lakshmana
	w.acting.showing("lakshmana",true)
	if mode=="hunt_echo":
		change("echo",true)
		w.hero.rotation.y=.0
		brother.position=base+Vector3(-1.53,.0,.224)
		choices.append(base+Vector3(.726,.0,4.54))
		choices.append(base+Vector3(5.93,.0,3.12))
		say("A voice in the trees","Sita!",1.864)
	else:
		change("plea",true)
		brother.position=base+Vector3(1.34,.0,.17)
		exit_at=Vector3(5.86,.0,-8.28)
		heading=brother.position
		choices.append(base+Vector3(-.3,1.,.0))
		choices.append(brother.position+Vector3.UP)
		w.hero.rotation.y=1.416
		brother.rotation.y=-1.713

func prompt() -> String:
	if state=="plea":return "Speak"
	if state in ["echo","quiet"]:return "Call back" if distance<1.61 else "Follow cry"
	return ""

func secondary() -> String:
	if state=="echo" and calls==1 and distance<1.61 and w.chosen.get("heard_string",false) and listening==.0:
		return "Listen"
	return ""

func alternate() -> void:
	if secondary().is_empty():
		act()
		return
	moving_to=Vector3.INF
	playing=false
	w.hero.stop()
	change("quiet")
	say("Sita","At the cave I could hear his bow above an army.",LISTEN_TIME+1.4)

func advice() -> String:
	if state=="quiet":return "Listen for the bowstring, or call back now."
	if state=="echo":
		if not secondary().is_empty():return "Listen for Rama’s bow, or call back now."
		if distance<1.61:return "Call back to Rama."
		return "Move towards the cry in the trees."
	if state=="plea":return "Choose Sita’s words. Move left or right."
	return ""

func point(p:Vector2) -> void:
	if state in ["echo","quiet"]:act()
	elif state=="plea":
		selected=0 if p.x<w.size.x*.5 else 1
		act()

func act() -> void:
	if state in ["echo","quiet"]:
		if distance>=1.61:
			moving_to=choices[calls]
			return
		change("answer")
		w.hero.stop()
		say("Sita","Rama! Where are you?" if calls==0 else "We’re coming!",1.44)
	elif state=="plea":
		change("leave")
		say("Sita",PLEA[selected],2.36)
		w.chosen.iv_plea="help" if selected==0 else "wait"

func echo(dt:float,axis:Vector2) -> void:
	var seek:Vector3=choices[calls]
	var focus:=seek+Vector3.UP*1.32+Vector3.BACK*.32
	if state=="echo":
		walk(-axis,dt,3.28,path,focus)
		distance=w.hero.position.distance_to(seek)
		if not heard and time>.14:
			heard=true
			w.foley.play("leaves",-12.)
	elif state=="quiet":
		listening=minf(LISTEN_TIME,listening+dt)
		w.hero.acting("promise/HearCall",dt,time,w.clock,{},.0,"warn",focus)
		if listening>=LISTEN_TIME and remaining<=.0:
			w.chosen.iv_bow_silence=true
			change("echo")
			say("Sita","Only his voice. Lakshmana, listen for what comes back.",3.12)
	else:
		w.hero.acting("promise/HearCall",dt,time,w.clock,{},.0,"warn",focus)
		if time>1.44 and remaining<=.0:
			if calls==1:
				w.tasks.complete()
				return
			calls=1
			heard=false
			distance=w.hero.position.distance_to(choices[calls])
			change("echo")
			say("A voice beyond the grove","Lakshmana!",1.89)
	listen(brother,dt,w.hero.position+Vector3.UP*1.39,"warn")
	var at:Vector3=w.hero.position.lerp(seek,.54)
	lens(at+Vector3(.08,4.46,-6.24),at+Vector3.UP*.88,54.,dt)

func depart(dt:float,axis:Vector2) -> void:
	var at:Vector3=w.hero.position+Vector3.UP*1.34
	var other:Vector3=brother.position+Vector3.UP*1.422
	if state=="plea":
		cycle(axis,2,dt)
		listen(w.hero,dt,other,"grief")
		listen(brother,dt,at,"look")
	else:
		if time<2.38:
			w.hero.acting("promise/Answer",dt,time,w.clock,{},.0,"grief",other)
		else:listen(w.hero,dt,other,"grief")
		if time<=3.83:listen(brother,dt,at,"grief")
		else:
			var delta:Vector3=exit_at-brother.position
			move(brother,delta.limit_length(5.38),dt,path)
		if time>2.38 and remaining<=.0 and not answered:
			answered=true
			say("Lakshmana","May the forest keep you safe until we return.",2.85)
		if time>6.12 and answered and remaining<=.0:
			w.chosen.iv_alone=true
			w.tasks.complete()
	var departing:=smoothstep(3.84,5.64,time) if state=="leave" else .0
	var aim:Vector3=at.lerp(heading+Vector3.UP*1.42,.5*(1.-departing))
	var eye:=aim+Vector3(.37+.66*departing,.329+.417*departing,2.941)
	lens(eye,aim,41.,dt)

func update(dt:float,axis:Vector2) -> void:
	if mode=="hunt_echo":echo(dt,axis)
	else:depart(dt,axis)
	w.view.sync_shadow("lakshmana")

func overlay(g) -> void:
	if state=="quiet":
		var p:Vector2=g.projected(choices[calls]+Vector3.UP*.39)
		g.draw_arc(p,42.,.0,TAU,52,g.INK,8.,true)
		g.draw_arc(p,42.,-PI*.5,TAU*listening/LISTEN_TIME-PI*.5,52,g.MINT,4.,true)
		g.diamond(p,12.,g.GOLD)
	elif state=="echo":
		var at:Vector3=choices[calls]+Vector3.UP*.39
		var p:Vector2=g.projected(at)
		for i in 3:
			var u:=fposmod(time*.723+i/3.,1.)
			var radius:float=g.size.y*(.032+.093*u)
			g.draw_arc(p,radius,-PI*.867,-PI*.133,26,Color(g.INK,1.-u),5.72,true)
			g.draw_arc(p,radius,-PI*.867,-PI*.133,26,Color(g.GOLD,1.-u),2.73,true)
		g.diamond(p,12.,g.GOLD)
	elif state=="plea":
		for i in 2:
			var centre:=Vector2(g.size.x*.5+(i-.5)*312.,g.size.y*.722)
			var box:=Rect2(centre-Vector2(149.,44.),Vector2(298.,88.))
			g.strip(box)
			var color:Color=g.GOLD if selected==i else g.CREAM
			if selected==i:g.draw_rect(box,color,false,2.74)
			g.text_ink(APPEAL[i],centre+Vector2.DOWN*7.,22 if w.director.profile.large_text else 20,color,281.,true)

func report(data:Dictionary) -> void:
	data.distance=distance
	data.calls=calls
	data.listening=listening
	if mode=="hunt_echo":
		var delta:Vector3=w.hero.position-choices[calls]
		data.seek=[delta.x,delta.z]
	else:data.points=[[.5-156./w.size.x,.722],[.5+156./w.size.x,.722]]

func end() -> void:
	if mode=="hunt_leave":w.acting.showing("lakshmana",false)
