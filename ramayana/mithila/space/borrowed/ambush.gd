extends "res://mithila/space/borrowed/rains.gd"

const CAR=preload("res://mithila/space/borrowed/battle_car.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const FRONT=preload("res://mithila/space/borrowed/frontline.gd")
const WARDROBE=preload("res://mithila/space/borrowed/court_costume.gd")
const BEARINGS:=["West","At the gate","East"]
const IMPACTS:=["left","roof","right"]
const ROUTE:=[2,0,1,2]
const WIND:=[1,2,0,1]
var vehicle:=CAR.new()
var dress:=WARDROBE.new()
var phase:=0
var tactic:=0
var progress:=.0
var passing:=.0
var ready:=false
var recovery:=.0
var failures:=0
var total:=0
var latched:=false
var fighter
var rider
var mallet:Node3D
var approach:=Vector3.ZERO
var hit:=Vector3.ZERO
var move:=false
var ripples:=[]
var lamps:=[]
var pulse:=.0
var sound:=false
var sign_at:=-1
var length:=.0
var swing:=false
var prompt_hold:=.0

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	YARD.first_line(stage)
	FRONT.line(stage,true)
	if mode=="mace":
		gather("angada",Vector3.ZERO)
		gather("guha",Vector3(.0,.0,-8.417))
		rider=standing.guha
		dress.fit(rider,"indrajit")
		fighter=standing.angada
		vehicle.build(stage,base+Vector3(0,0,-9.77))
		mallet=Node3D.new()
		stage.add_child(mallet)
		var club:=G.new()
		var gold:=Color("de962e")
		club.rod(Vector3.DOWN*.14,Vector3.UP*.9,.031,.039,gold,7)
		club.oval(Vector3.UP*.847,Vector3(.174,.213,.174),Color("773e26"),10)
		for k in 10:
			var dir:=Vector3(sin(k*TAU*.1),0.,cos(k*TAU*.1))
			club.rod(Vector3.UP*.717+dir*.117,Vector3.UP*.898+dir*.172,.037,.031,gold,5)
		club.oval(Vector3.UP*1.05,Vector3(.06,.08,.06),gold,6)
		club.finish(mallet)
		restart()
	else:
		gather("lakshmana",Vector3(.0,.0,.613))
		fighter=standing.lakshmana
		gather("pilot",Vector3(-2.967,.0,.78))
		dress.fit(standing.pilot,"vibhishana")
		FRONT.WAR.tyre(stage,base+Vector3(2.17,.0,-3.58),1)
		for i in 3:
			var p:=base+Vector3((i-1)*4.291,.0,-5.173 if i!=1 else -7.59)
			lamps.append(FRONT.WAR.standard(stage,p,["west","north","east"][i]))
			var node:=Node3D.new()
			stage.add_child(node)
			node.position=p+Vector3.UP*1.74
			ripples.append(node)
			var band:=G.new()
			for n in 15:
				var a0:=n*TAU/15.
				var a1:=(n+1)*TAU/15.
				band.rod(Vector3(cos(a0),sin(a0),0.),Vector3(cos(a1),sin(a1),0.),.032,.032,Color("ffc970"),5)
			band.finish(node)
		selection=1
		restart()

func restart() -> void:
	passing=.0
	progress=.0
	move=false
	swing=false
	ready=false
	sound=false
	pulse=.0
	if mode=="mace":
		approach=base+Vector3(-1.26 if phase==0 else .96 if phase==2 else .0,.0,.83)
		fighter.position=approach
		length=2.387+.312*phase
	else:
		sign_at=-1
		length=3.59+minf(1.915,failures*.511)

func pose(dt:float,axis:Vector2) -> void:
	recovery=maxf(.0,recovery-dt)
	prompt_hold=maxf(.0,prompt_hold-dt)
	if prompt_hold<=.0:words=""
	if mode=="mace":
		battle(dt)
	else:
		if absf(axis.x)<.291:latched=false
		if absf(axis.x)>.431 and not latched:
			selection=wrapi(selection+int(signf(axis.x)),0,3)
			latched=true
		trace(dt)

func battle(dt:float) -> void:
	passing+=dt
	var approach_time:=smoothstep(.0,length,passing)
	var target_time:float=length*.684
	var limit:=length+.187+minf(1.4,failures*.382)
	var side:float=[-1.,1.,1.][phase]
	var at:=base+Vector3(side*(1.-approach_time)*3.773,.111,-9.67+approach_time*7.79)
	if not move:
		vehicle.run_to(at,PI-side*.082,elapsed,dt)
		hit=vehicle.aim(IMPACTS[phase])
		if passing>target_time and not sound:
			sound=true
			w.impact("swing",-10.,1.23)
		ready=passing>target_time and passing<limit
		if failures>=3 and ready:passing=target_time+.091
		if passing>=limit+.2:
			recovery=.461
			failures+=1
			total+=1
			w.impact("iron",-11.,.81)
			restart()
	else:
		progress+=dt
		vehicle.run_to(vehicle.node.position,vehicle.node.rotation.y,elapsed,dt)
		var t:=clampf(progress/.573,.0,1.)
		var jump:=sin(t*PI)
		var to:=hit+Vector3.BACK*.786
		to.y=base.y
		fighter.position=approach.lerp(to,smoothstep(.0,.827,t))+Vector3.UP*jump*(1.33 if phase==1 else .443)
		if progress>.443 and not swing:
			swing=true
			vehicle.damage(IMPACTS[phase])
			if phase==1:vehicle.damage("flag")
			w.impact("splinter",-7.,.87+phase*.197)
		if progress>1.146 and phase<2:
			phase+=1
			failures=0
			restart()
			cut=true
		elif phase==2 and progress>1.913:
			w.chosen.ix_broken=total
			finish()
			return
	var fall:=smoothstep(.51,1.464,progress) if phase==2 else .0
	rider.position=vehicle.frame.to_global(Vector3(.0,.008,.05))+Vector3(1.761*fall,.841*sin(fall*PI),-.473*fall)
	rider.position.y=maxf(base.y,rider.position.y)
	rider.rotation.y=-.327+.814*fall
	rider.acting("promise/Indicate" if ready and not move else rider.rest_clip,dt,elapsed,w.clock,{},.0,"warn",fighter.position+Vector3.UP,true)
	if fall>.81:rider.hide()
	var offset:Vector3=hit-fighter.position
	fighter.rotation.y=atan2(offset.x,offset.z)
	var kind:="stagger" if recovery>.0 else "strike" if move and progress<.711 else "ready" if ready else "guard"
	fighter.play(progress if move else elapsed,dt,kind,hit,.95)
	var palm:Vector3=fighter.palm("r")
	mallet.position=palm
	var direction:=Vector3(.236,.91,-.277)
	if move:direction=direction.lerp((hit-palm).normalized(),smoothstep(.06,.409,progress)*(1.-smoothstep(.493,.776,progress)))
	mallet.quaternion=Quaternion(Vector3.UP,direction.normalized())
	var aim:Vector3=fighter.position.lerp(vehicle.node.position,.48)+Vector3.UP*1.014
	frame(base+Vector3(4.521*side,2.542,3.314),aim,56.,dt)

func trace(dt:float) -> void:
	if move:
		progress+=dt
		if progress>.811:
			phase+=1
			if phase==4:
				w.chosen.ix_traces=total
				finish()
				return
			failures=0
			restart()
	else:passing+=dt
	var t:=passing/length
	if t>.393 and not sound:
		sound=true
		w.impact("shafts",-11.,1.32)
		pulse=.574
	pulse=maxf(.0,pulse-dt)
	ready=t>.393
	sign_at=ROUTE[phase] if ready else -1
	if failures>=2 and ready:passing=.69*length
	if passing>=length:
		total+=1
		failures+=1
		restart()
	for i in 3:
		var decoy:bool=i==WIND[phase] and t<.4
		var show_hint:=i==sign_at and (pulse>.0 or failures>=2)
		var strength:=pulse if show_hint else .183 if decoy else .039
		lamps[i].rotation.z=strength*cos(elapsed*13.141+i)
		ripples[i].visible=show_hint
		ripples[i].scale=Vector3.ONE*(.173+(1.-pulse/.574)*.837)
	var point_at:Vector3=lamps[selection].position+Vector3.UP*1.801
	var aim:Vector3=point_at-fighter.position
	fighter.rotation.y=lerp_angle(fighter.rotation.y,atan2(aim.x,aim.z),1.-exp(-11.*dt))
	fighter.acting("promise/Indicate" if move else fighter.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",point_at,true)
	var companion=standing.pilot
	companion.rotation.y=2.318
	companion.acting(companion.rest_clip,dt,elapsed,w.clock,{},.0,"warn",point_at,true)
	frame(base+Vector3(.0,2.74,4.403),base+Vector3(.0,1.231,-4.925),58.,dt)

func decide() -> void:
	if move or recovery>.0:return
	if mode=="mace":
		if ready:
			move=true
			progress=.0
			w.impact("swing",-8.,.783)
		else:
			recovery=.374
			fighter.play(.0,.0,"guard")
	elif selection==sign_at:
		move=true
		w.impact("march",-17.,1.61)
	else:
		actor="Vibhishana"
		words="Wait for the bowstring. Watch where the cloth snaps back."
		prompt_hold=1.626
		recovery=.53
		total+=1
		failures+=1

func point(p:Vector2) -> void:
	if mode=="dark":selection=clampi(int(3.*p.x/w.size.x),0,2)
	act()

func prompt() -> String:
	if move:return ""
	if mode=="dark":return "Call out"
	return "Strike" if ready else "Guard"

func advice() -> String:
	if mode=="dark":return "Ignore the breeze. Mark the flag that snaps when he draws."
	return ["Wait for the wheel to come within reach.","Vault over the rail and break the canopy.","Strike the last wheel."][phase]

func draw(g) -> void:
	if not words.is_empty():g.speech(actor,words)
	var mid:Vector2=g.size*.5
	if mode=="mace":
		var t:=clampf(passing/(length+.187),.0,1.)
		var p:=Vector2(mid.x-171.,g.size.y*.711)
		g.draw_rect(Rect2(p,Vector2(342.,8.)),Color("241c1cf1"))
		g.draw_rect(Rect2(p+Vector2(209.,.0),Vector2(133.,8.)),Color("ae7138"))
		g.draw_rect(Rect2(p+Vector2(334.*t,-6.),Vector2(8.,20.)),g.CREAM)
		if ready and not move:g.text_ink("Strike now",p+Vector2(171.,-19.),22,g.GOLD,291.,true)
	else:
		for i in 3:
			var p:=Vector2(g.size.x*(i+.5)/3.,g.size.y*.627)
			var c:Color=g.GOLD if i==selection else g.CREAM
			var bg:=Color("724128ec") if i==sign_at else Color("151922cf")
			g.draw_rect(Rect2(p-Vector2(87.,26.),Vector2(174.,52.)),bg)
			g.text_ink(BEARINGS[i],p+Vector2(0,8),22,c,166.,true)
			if i==sign_at:g.text_ink("Bowstring",p-Vector2(0,37),20,g.CREAM,170.,true)
	var n:=3 if mode=="mace" else 4
	for i in n:g.diamond(Vector2(mid.x+(i-(n-1)*.5)*25.,g.size.y*.775),6.,g.GOLD if i<phase or i==phase and move else g.CREAM)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.phase_number=phase
	data.open=ready
	data.bearing=selection
	data.sign_at=sign_at
	data.move=move
	data.failures=failures

func in_play() -> bool:return move or passing>.0 and failures<2

func end() -> void:
	dress.end()
	super.end()
