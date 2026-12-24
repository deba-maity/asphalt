extends "res://mithila/space/borrowed/hunt_field.gd"
# Sita asked for the animal alive. First get within arm's reach. After
# seeing his turn in the soil, try ending the pursuit instead.
const HAVEN:=[Vector3(-2.941,.0,-5.71),Vector3(2.941,.0,-5.71)]
const RISE:=[Vector3(-2.328,.0,-3.697),Vector3(2.328,.0,-3.697)]
const RETURN:=[Vector3(-2.81,.0,-1.234),Vector3(2.81,.0,-1.234)]
var animal
var side:=0
var creep:=false
var alarm:=.0
var attention:=.0
var surprise:=.0
var step:=.0
var cutback:=false
var quiet:=false
var bounds:=Rect2()
var target:=Vector3.ZERO
var desired:=Vector3.ZERO
var reach:=1.627
var bracken:=false

func hedge() -> void:
	var clumps:=FORM.new()
	for i in 2:
		var root:Vector3=base+RISE[i]
		for j in 13:
			var leaf:=root+Vector3(-.899+.144*j,.0,.136*cos(4.139*j))
			var top:=leaf+Vector3(.199*sin(7.17*j),1.052+.372*sin(1.67*j),-.125)
			clumps.rod(leaf,top,.016,.011,Color("68703e"),5)
			clumps.oval(leaf.lerp(top,.673),Vector3(.324,.353,.166),Color("4c693b") if j%2 else Color("698437"),4)
	clumps.finish(stage)

func setup() -> void:
	for id in w.view.actors:w.acting.showing(id,id=="rama")
	w.hero.walk_clearance=null
	bounds=Rect2(base.x-5.241,base.z-8.817,10.49,9.51)
	quiet=w.chosen.get("iv_quiet",false)
	side=1 if int(w.chosen.get("iv_pool",0))==0 else 0
	animal=stag(base+HAVEN[side],-1.327 if side==1 else 1.327)
	hedge()
	choices.append(animal.centre())
	if mode=="hunt_stalk":
		change("stalk",true)
		say("Rama","Let me see if I can take him alive.",1.76)
		target=base+HAVEN[side]
		desired=base+RISE[side]
		attention=.0 if quiet else 1.129
	else:
		change("follow",true)
		var early:bool=w.chosen.get("iv_first_reach",false)
		if early:say("Rama","He stood still until I reached for him.",2.261)
		else:say("Rama","I could follow him until sunset.",2.31)
		target=base+HAVEN[side]
		desired=base+RISE[side]
		for i in 2:w.props.part("shyama",stage,base+Vector3(-4.464 if i==0 else 4.464,.0,-1.751),1.414*i,false).scale=Vector3.ONE*.414

func distance() -> float:return w.hero.position.distance_to(animal.deer.position)

func ready() -> bool:
	if state=="stalk":return distance()<reach and (alarm<.604 or bracken)
	if state=="circle":return cutback and animal.deer.position.distance_to(target)<2.729
	return false

func prompt() -> String:
	match state:
		"stalk":return "Reach out" if ready() else "Approach"
		"follow":return "Follow"
		"home":return "Turn back"
		"circle":return "Watch him" if not ready() else "Catch the turn"
	return ""

func secondary() -> String:
	if state!="stalk":return ""
	return "Stand up" if creep else "Stay low"

func alternate() -> void:
	if state=="stalk":
		creep=not creep
		moving_to=Vector3.INF

func advice() -> String:
	match state:
		"stalk":
			if ready():return "Reach out while he feeds."
			if alarm>.602 and not bracken:return "Stop until the ears drop, or slip behind the leaves."
			return "Approach while he feeds. Use the bushes to stay hidden."
		"follow":return "Try to catch him at the next bend."
		"home":return "Stop chasing him. Turn back toward either tree behind you."
		"circle":
			if ready():return "Now! Signal where he doubles back."
			return "Stay by the tree. Watch who follows you."
	return ""

func point(p:Vector2) -> void:
	if state=="home":
		side=0 if p.x<w.size.x*.5 else 1
		desired=base+RETURN[side]
	act()

func act() -> void:
	match state:
		"stalk":
			if not ready():
				creep=true
				moving_to=desired
				return
			w.chosen.iv_first_reach=mistakes==0
			w.hero.stop()
			animal.pose(.0,.0,.0,1.,w.hero.position)
			change("slip")
			target=base+Vector3(-2.37 if side else 2.37,.0,-10.436)
		"follow","home":moving_to=desired
		"circle":
			if ready():
				w.chosen.iv_lure="west" if side==0 else "east"
				w.chosen.iv_tricked=mistakes==0
				change("caught")
				w.hero.stop()
				say("Rama","As soon as I leave, you follow me.",2.282)
				target=base+Vector3(.0,.0,-13.63)

func stalk(dt:float,axis:Vector2) -> float:
	var pulse:=fposmod(time+attention,5.116)
	alarm=smoothstep(2.577,3.072,pulse)*(1.-smoothstep(3.991,4.783,pulse))
	var p:Vector3=w.hero.position
	var blind:Vector3=base+RISE[side]
	bracken=absf(p.x-blind.x)<1.142 and p.z>=blind.z-.286 and p.z<blind.z+2.081
	desired=blind+Vector3.BACK*.34 if p.z>blind.z+.744 else base+HAVEN[side]+Vector3.BACK*1.199
	if moving_to.is_finite() and alarm>.542 and not bracken and axis.length()<.1:
		move(w.hero,Vector3.ZERO,dt,bounds,animal.centre())
		playing=false
	else:
		walk(axis,dt,1.837 if creep else 3.842,bounds,animal.centre())
		if moving_to.is_finite() and p.distance_to(blind+Vector3.BACK*.34)<.488:moving_to=desired
	var running:bool=w.hero.velocity.length()>2.25
	if not bracken and distance()<4.537 and alarm>.551 and w.hero.velocity.length()>.346:
		surprise+=dt*(1. if running else .56)
	else:surprise=maxf(.0,surprise-dt*1.82)
	if surprise>.232 and mistakes<2:
		surprise=.0
		mistakes+=1
		side=1-side
		change("escape")
		target=base+HAVEN[side]
		alarm=1.
		w.foley.play("leaves",-11.)
		say("Rama","Too soon. He heard me.",1.626)
	if distance()<1.096:
		var away:Vector3=animal.deer.position.direction_to(w.hero.position)
		var foot:Vector3=animal.deer.position+away*1.103
		w.hero.position=foot
	return .0

func escape(dt:float) -> float:
	listen(w.hero,dt,animal.centre(),"warn")
	var rate:float=animal.advance(target,5.217,dt)
	if state=="escape":
		if time>1.13 and animal.deer.position.distance_to(target)<.136:
			change("stalk")
			creep=true
			attention=.0
			reach=1.94
	elif state=="slip":
		var weight:=smoothstep(.0,.532,time)
		w.hero.acting("promise/Indicate",dt,weight*1.098,w.clock,{},.0,"show",animal.centre())
		if time>1.896:w.tasks.complete()
	return rate

func lure(dt:float,axis:Vector2) -> float:
	var p:Vector3=w.hero.position
	if state=="follow":
		walk(axis,dt,4.21,bounds,animal.centre())
		if p.distance_to(desired)<1.42 or distance()<3.391:
			change("home")
			side=1-side
			selected=side
			target=base+Vector3(-4.287 if side==0 else 4.287,.0,-8.711)
			desired=base+RETURN[side]
			say("Rama","Enough. I am going home.",1.842)
	elif state=="home":
		if absf(axis.x)>.22:side=0 if axis.x<.0 else 1
		desired=base+RETURN[side]
		walk(axis,dt,4.43,bounds)
		if w.hero.position.distance_to(desired)<1.27:
			change("circle")
			w.hero.stop()
			cutback=true
			target=base+Vector3(1.486 if side==0 else -1.486,.0,-3.17)
			w.foley.play("leaves",-14.)
	elif state=="circle":
		walk(axis,dt,3.743,bounds,animal.centre())
		if time>3.617 and mistakes<2:
			mistakes+=1
			change("home")
			side=1-side
			cutback=false
			target=base+HAVEN[side]
			desired=base+RETURN[side]
			say("Rama","He ran ahead again. Try the other tree.",2.336)
	elif state=="caught":
		listen(w.hero,dt,animal.centre(),"resolve")
		if time>2.288:w.tasks.complete()
	return animal.advance(target,5.84 if state=="circle" else 4.927,dt)

func update(dt:float,axis:Vector2) -> void:
	var rate:=.0
	if mode=="hunt_turn":rate=lure(dt,axis)
	elif state=="stalk":rate=stalk(dt,axis)
	else:rate=escape(dt)
	var nose:=.86*(1.-alarm) if state=="stalk" else .0
	animal.pose(dt,rate,nose,alarm if state=="stalk" else .88,w.hero.position)
	choices[0]=animal.centre()
	step-=dt
	if step<=.0 and rate>1.:
		w.foley.play("hoof-earth",-17.)
		step=.273
	var actor:Vector3=w.hero.position
	var centre:Vector3=actor.lerp(animal.centre(),.372)
	if mode=="hunt_turn":
		var eye:=base+Vector3(.484*centre.x,6.14,3.52)
		lens(eye,base+Vector3(.51*centre.x,.36,-3.309),56.,dt)
	else:
		var eye:=actor+Vector3(.71,2.691,3.88)
		lens(eye,centre+Vector3.UP*.664,49.,dt)

func overlay(g) -> void:
	if state=="stalk":
		if ready():ring(g,animal.centre(),39.,g.MINT)
		else:
			var head:Vector2=g.projected(animal.head.global_position)
			g.diamond(head+Vector2.UP*29.,11.,Color("ff8854") if alarm>.551 and not bracken else g.GOLD)
	elif state=="home":
		for i in 2:
			g.diamond(g.projected(base+RETURN[i]+Vector3.UP*.121),13.,g.GOLD if side==i else g.CREAM)
	elif state=="circle":
		ring(g,animal.centre(),28. if ready() else 42.,g.MINT if ready() else g.GOLD)

func report(data:Dictionary) -> void:
	data.distance=distance()
	data.ready=ready()
	data.alert=alarm
	data.screened=bracken
	data.side=side
	data.low=creep
	var q:Vector3=desired-w.hero.position
	data.seek=[q.x,q.z]
