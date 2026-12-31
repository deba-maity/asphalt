extends RefCounted

const CITY=preload("res://mithila/space/borrowed/lanka_stage.gd")
const RUN=preload("res://mithila/space/borrowed/roof_run.gd")
const GARDEN=preload("res://mithila/space/borrowed/grove.gd")
const ASHOKA=preload("res://mithila/space/borrowed/ashoka.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const ROCK=preload("res://mithila/space/borrowed/rockpath.gd")
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const FIRE=preload("res://scripts/roof_fire.gd")
const FOAM:=[
	["Hanuman","What have I done? My anger ran with the wind. Sita was in that city."],
	["Voices above the smoke","The whole city burns, and the daughter of Janaka is unharmed."],
	["Hanuman","I must see her with my own eyes."]]
const SAFE:=[
	["Hanuman","Mother, I feared the fire had reached you. Forgive me."],
	["Sita","I am safe. When they told me they had set your tail alight I prayed the fire would be cool."],
	["Sita","You have seen the way. How will Rama and his people cross that water?"]]
const NEWS:=[
	["Hanuman","I saw Sita."],
	["Jambavan","You found her! How does she fare?"],
	["Hanuman","She lives, in a grove of ashoka trees. Guards watch her day and night."],
	["Angada","And this jewel?"],
	["Hanuman","She put it in my hand. Rama will know it. We have to go now."]]
const PERCH:=Vector3(-37.,.0,37.)
const TOP:=Vector3(-24.,11.487,31.)
const HIT:=Vector3(.0,.0,-1.81)
const TOUCH:=Vector3(-1.04,7.6,-1.262)
var w
var runner
var city
var grove
var sea
var hero
var escort
var elder
var prince
var fighter
var keeper
var stone
var mode:String
var state:=""
var after:=""
var age:=.0
var t:=.0
var last:=""
var words:Array=[]
var line:=0
var phase:=0
var fixed:=false
var misses:=0
var choice:=0
var held:=false
var mark:=.0
var power:=.0
var pressed:=false
var shown:=.0
var start:=Vector3.ZERO
var base:=Vector3.ZERO
var trace:=Vector3.ZERO
var marker:=Vector3.ZERO
var position:=Vector3.ZERO
var wind:=.0
var assist:=false
var lit:=true
var eye:=Vector3.ZERO
var focus:=Vector3.ZERO
var hands:=HANDS.new()
var tail
var rope:Node3D
var bar:Node3D
var jewel:Node3D
var post:Node3D
var gap:=1.
var cut:=true
var target:=Vector2.ZERO
var bias:=Vector2.ZERO
var role:=""
var banners:Array[Node3D]=[]
var covered:=0

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	if RUN.ROUTES.has(mode):
		runner=RUN.new()
		runner.begin(w,mode)
		return
	for who in w.view.actors.values():who.hide()
	for plane in w.view.shadow_planes.values():plane.hide()
	if mode=="returnsky_climb":
		runner=ROCK.new()
		runner.begin(w,mode)
		return
	if mode in ["returnsky_prayer","returnsky_safe"]:
		grove=GARDEN.new()
		grove.build(w)
		hero=grove.messenger
		if mode=="returnsky_prayer":
			hero.hide()
			lines([["A guard","They have wound cloth round the vanara’s tail. They are leading him through the city with it ablaze."]],"pray")
		else:lines(SAFE,"answer")
	elif mode in ["returnsky_bonds","returnsky_gate","returnsky_save"]:street()
	elif mode in ["returnsky_foam","returnsky_friend"]:over_water()
	else:mountain()
	frame(.0)

func street() -> void:
	city=CITY.new()
	city.build(w,true)
	hero=city.hanuman
	base=city.center(2 if mode=="returnsky_save" else 0)
	hero.position=base
	hero.rotation.y=PI
	if mode!="returnsky_save":
		# At first only the tail burns. The city catches as he breaks away.
		city.fire.positions=[]
		for plume in city.fire.layers:plume.hide()
		fighter=city.place("ferryman",base+Vector3(-1.514,.0,-1.24),.743)
		keeper=city.place("pilot",base+Vector3(1.49,.0,-1.47),-.662)
		fighter.studio_fit.assign(fighter,"guard")
		keeper.studio_fit.assign(keeper,"rakshasacaptain")
	if mode=="returnsky_bonds":
		var cord:=G.new()
		for i in 92:
			var angle:=TAU*i/23.
			var a:=Vector3(.344*cos(angle),.923+i*.0044,.237*sin(angle))
			var b:=Vector3(.344*cos(angle+.274),.9274+i*.0044,.237*sin(angle+.274))
			cord.rod(a,b,.025,.023,Color("d4b27c"),6)
		rope=cord.finish(city.root,base)
		lines([["Hanuman","The flame feels cold. Sita must have prayed for me."],["Hanuman","They have shown me every post on their own streets. Now to get clear of these ropes."]],"gather")
	elif mode=="returnsky_gate":
		var iron:=G.new()
		iron.rod(Vector3(-.79,.0,.0),Vector3(.819,.0,.0),.047,.048,Color("657182"),11)
		for side:float in [-1.,1.]:
			var tip:=Vector3(.74*side,.0,.0)
			iron.rod(tip,tip+Vector3(.14*side,.0,.0),.069,.116,Color("ac7945"),9)
		bar=iron.finish(city.root,base+Vector3(.0,1.238,-.481))
		enter("bar")
	else:
		escort=city.place("potter",base+Vector3(1.864,.0,-1.22),-1.47)
		w.tasks.speak_as(escort,"Resident")
		for j in 3:
			var at:=base+Vector3((j-1)*1.979,.0,-2.023)
			banners.append(city.banner(at,[city.RED,city.TEAL,city.SUN][j],j))
		var pool:Array=[]
		for loc:Array in city.fire.positions:
			var pos:=Vector3(loc[0],loc[1],loc[2])
			if pos.distance_to(banners[1].position)>3.2:pool.append(loc)
		city.fire.positions=pool
		lines([["Resident","The fire is in the next street! Where can we go?"],["Hanuman","The blue standard. That house belongs to Vibhishana, who spoke for me in court. I will keep the fire away."]],"protect")

func over_water() -> void:
	sea=SEA.new()
	sea.build(w.tasks.stage,.872 if mode=="returnsky_foam" else .438)
	hero=VANARA.spawn(sea.root,"hanuman")
	if mode=="returnsky_foam":
		hero.position=Vector3(.0,3.34,.0)
		hero.rotation.y=PI
		tail=FIRE.new()
		sea.root.add_child(tail)
		tail.detail(0)
		for plume in tail.layers:plume.hide()
		sea.ridges(w.district.scenery)
		sea.peak.position.z=-13.71
		enter("foam")
	else:
		sea.raise_mainaka(w.district.scenery)
		sea.water.set_shader_parameter("island",Vector2.ZERO)
		hero.position=Vector3(1.63,8.623,-4.228)
		enter("pass")

func mountain() -> void:
	hero=VANARA.spawn(w.tasks.stage,"hanuman")
	if mode=="returnsky_depart":
		var g:=G.new()
		ROCK.new().ledge(g,TOP,19,false)
		g.finish(w.tasks.stage)
		hero.position=TOP
		hero.rotation.y=-2.47
		enter("aim")
		return
	prince=VANARA.spawn(w.tasks.stage,"angada")
	elder=VANARA.spawn(w.tasks.stage,"jambavan")
	prince.position=PERCH+Vector3(-1.427,.0,-.924)
	elder.position=PERCH+Vector3(1.218,.0,-.993)
	prince.rotation.y=.92
	elder.rotation.y=-.85
	hero.rotation.y=PI
	if mode=="returnsky_land":
		hero.position=PERCH+Vector3(.0,8.64,9.22)
		enter("call")
	else:
		hero.position=PERCH+Vector3(.0,.0,.474)
		jewel=ASHOKA.crest(w.tasks.stage)
		enter("news")

func enter(next:String) -> void:
	state=next
	start=hero.position
	t=.0
	held=false
	assist=false
	mark=.0
	if next=="end":w.tasks.complete()

func lines(rows:Array,next:String) -> void:
	enter("words")
	words=rows
	line=0
	after=next

func advance() -> void:
	w.director.audio.finish_line()
	t=.0
	line+=1
	if line>=words.size():enter(after)

func prompt() -> String:
	if runner:return runner.prompt()
	match state:
		"words":return "Next"
		"pray":return "Pray"
		"gather":return "Grow"
		"release":return "Shrink"
		"bar":return "Counter"
		"protect":return "Shelter"
		"turn":return "Turn"
		"foam":return "Dive"
		"answer":return "Reassure"
		"aim":return "Leap" if fixed else "Align"
		"pass":return "Touch" if fixed else "Approach"
		"call":return "Call"
		"soar":return "Land" if fixed else "Descend"
		"news":return "Speak"
	return ""

func advice() -> String:
	if runner:return runner.advice()
	if shown>.0:return "Try the next opening."
	match state:
		"pray":return "Pray for the safety of the messenger."
		"gather":return "Grow against the bonds."
		"release":return "Shrink while the ropes are stretched."
		"bar":return "Face the marked guard. Counter at his nearest step."
		"protect":return "Which standard marks Vibhishana’s house?"
		"turn":return "Turn away from the blue standard as the wind shifts."
		"foam":return "Dive into the crest to put out the flame."
		"answer":return "Reassure Sita. Promise help from the shore."
		"aim":return "Leap across the north wind." if fixed else "Find the line of the mainland with the stick or arrows."
		"pass":return "Touch Mainaka in passing." if fixed else "Bank right to greet Mainaka again."
		"call":return "Let your companions know you have succeeded."
		"soar":return "Land in the clearing." if fixed else "Steer between Angada and Jambavan."
		"news":return "Tell the searchers about Sita."
	return ""

func retry() -> void:
	misses+=1
	shown=1.21
	t=.0

func succeed() -> void:
	if mode=="returnsky_news":w.chosen.saw_sita=true
	enter("end")

func act() -> void:
	if runner:
		runner.act()
		return
	match state:
		"words":
			if t>.151:advance()
		"pray":
			w.chosen.sita_fire=true
			lines([["Sita","Agni, hear me. If I have held true to Rama, let your touch be cool on Hanuman."]],"end")
		"gather":enter("release")
		"release":
			if mark>.714-minf(.193,.061*misses):
				w.impact("swing",-16.,1.173)
				power=mark
				enter("free")
			else:retry()
		"bar":
			if choice==phase%2 and mark>.663-minf(.17,.051*misses):enter("swing")
			else:retry()
		"protect":
			if choice==1:
				w.chosen.spared_home=true
				choice=1
				enter("turn")
			else:retry()
		"turn":
			if choice!=1 and (wind>0.)==(choice==2) and absf(wind)>.38:
				w.chosen.shelter_side=choice
				enter("divert")
			else:retry()
		"foam":
			if mark>.684-minf(.24,.038*misses):enter("dive")
			else:retry()
		"answer":
			w.chosen.grove_safe=true
			var memory:="I will tell him about the mark of red earth." if w.chosen.get("vii_private","brother")=="earth" else "Lakshmana will hear what you said of him."
			lines([["Hanuman","Sugriva has many who can cross as I did. Rama and Lakshmana will be with them."],["Hanuman",memory+" I have your jewel safe."],["Sita","Go swiftly. Bring them here."]],"end")
		"aim","pass","soar":
			if not fixed:assist=true
			else:
				var next:={"aim":"launch","pass":"touch","soar":"landing"}
				w.impact("swing",-17.,.84)
				enter(next[state])
		"call":
			w.chosen.mahendra_cry=true
			lines([["Jambavan","Listen to that cry. He would never call like that unless his search had gone well."]],"soar")
		"news":
			w.chosen.saw_sita=true
			lines(NEWS,"end")

func point(p:Vector2) -> void:
	if runner:
		runner.point(p)
		return
	if state=="bar":
		choice=0 if p.x<w.guide.size.x*.5 else 1
	elif state in ["turn","protect"]:
		var d:=INF
		for j in 3:
			var at:Vector2=w.guide.projected(CITY.HIGH+banners[j].position+Vector3.UP)
			if at.distance_squared_to(p)<d:
				choice=j
				d=at.distance_squared_to(p)
	act()

func in_play() -> bool:
	if runner:return runner.in_play()
	return assist or state in ["release","free","swing","divert","dive","launch","touch","landing"]

func steer(axis:Vector2,dt:float) -> void:
	if axis.length()>.123:assist=false
	var goal:=Vector2.ZERO
	var max_reach:=Vector2(2.,1.35)
	if state=="aim":
		goal=Vector2(1.17,.37)
	elif state=="pass":
		goal=Vector2(2.68,.41)
		max_reach=Vector2(3.72,1.86)
	else:
		goal=Vector2(-.924,.719)
	if assist:bias=bias.move_toward(goal,dt*1.87)
	else:bias=(bias+axis*dt*2.531).clamp(-max_reach,max_reach)
	trace=Vector3(goal.x,goal.y,.0)
	fixed=goal.distance_to(bias)<.476
	if state=="aim":
		hero.rotation.y=-2.47-.326*bias.x
	elif state=="pass":
		hero.position=start+Vector3(-bias.x,-bias.y,.0)
	else:hero.position=start+Vector3(bias.x,-bias.y,.0)

func tick(dt:float,axis:Vector2) -> void:
	if runner:
		runner.tick(dt,axis)
		return
	t+=dt
	age+=dt
	shown=maxf(.0,shown-dt)
	if state in ["bar","protect","turn"]:
		if absf(axis.x)<.311:held=false
		elif not held:
			held=true
			if state=="bar":choice=1 if axis.x>.0 else 0
			else:choice=posmod(choice+(1 if axis.x>.0 else -1),3)
	match state:
		"words":
			if t>=w.director.audio.event_span(words[line],clampf(str(words[line][1]).length()*.046+1.271,2.719,6.324)):advance()
		"release","bar","foam":mark=.5-.5*cos(t*(3.147 if state=="bar" else 2.593))
		"free":
			if t>1.38:succeed()
		"swing":
			if t>.647:
				w.impact("iron",-15.,.926)
				phase+=1
				if phase>=2:lines([["Hanuman","Ravana will know what one messenger can do."]],"end")
				else:enter("bar")
		"turn":wind=sin(t*1.341)
		"divert":
			if t>1.34:lines([["Resident","Over here! There is room inside!"]],"end")
		"dive":
			if t>.531:lit=false
			if t>1.533:lines(FOAM,"end")
		"aim","pass","soar":steer(axis,dt)
		"launch":
			hero.position=start+Vector3(.0,5.67*t-.72*t*t,-5.491*t*t)
			if t>1.327:succeed()
		"touch":
			if t>1.41:
				w.chosen.mainaka_return=true
				succeed()
		"landing":
			var u:=smoothstep(.0,1.773,t)
			hero.position=start.lerp(PERCH+Vector3(.0,.0,.474),u)+Vector3.UP*1.811*sin(u*PI)
			if u>=1.:succeed()
	frame(dt)
	if last!=prompt():
		last=prompt()
		w.guide.refresh()

func frame(dt:float) -> void:
	hands.restore()
	var voice:String=words[line][0] if state=="words" else ""
	if grove:
		if mode=="returnsky_prayer":
			grove.performance(dt,age,voice,.631)
			var actor=grove.sita
			var focus_point:=GARDEN.SPOT+Vector3.UP*1.047
			if state=="pray" or voice=="Sita":
				hands.carry(actor,actor.to_global(Vector3(.0,.879,.37)),.044,smoothstep(.0,.436,t),.29)
			w.view.frame(focus_point+Vector3(1.627,.38,1.619),focus_point,39.,dt,cut)
		else:grove.reunion(dt,age,voice)
	elif city:street_frame(dt)
	elif sea:sea_frame(dt)
	else:ridge_frame(dt,voice)
	cut=false

func street_frame(dt:float) -> void:
	var ground:=base.y
	eye=base+Vector3(1.176,2.173,4.37)
	focus=base+Vector3(.0,1.117,-.286)
	if mode=="returnsky_bonds":
		var factor:=1.
		var coil:=1.
		if state=="release":factor=1.+.621*mark
		coil=factor
		if state=="free":
			var u:=smoothstep(.0,.438,t)
			coil=1.+.621*power
			factor=lerpf(coil,.296,u)+.704*smoothstep(.749,1.277,t)
			hero.position=start+Vector3(.0,.0,-1.521)*smoothstep(.317,.989,t)
			rope.position.y=ground-1.197*coil*smoothstep(.276,.82,t)
		hero.scale=Vector3.ONE*factor
		rope.scale=Vector3.ONE*coil
		hero.play(age,dt,"crouch" if state=="free" else "idle")
		for id in ["ferryman","pilot"]:city.face(id,hero.position+Vector3.UP,dt,"warn")
		eye=base+Vector3(-3.714,2.111,3.017)
	elif mode=="returnsky_gate":
		var u:=smoothstep(.0,.621,t) if state=="swing" else .0
		var push:=sin(u*PI)
		var turn:=1. if choice else -1.
		hero.rotation.y=PI-turn*.687
		hero.play(age,dt,"ready",CITY.HIGH+base+Vector3(turn,1.13,-1.))
		for i in 2:
			var s:=1. if i else -1.
			var person=keeper if i else fighter
			var close:=.492*mark if phase==i else .0
			if state=="swing" and i==phase:close=.482-.848*u
			if i<phase:close=-.433
			var place:=base+Vector3((1.411-close)*s,.0,-1.297+close*.942)
			person.global_position=CITY.HIGH+place
			city.face("pilot" if i else "ferryman",base+Vector3.UP*1.256,dt,"warn","promise/HearCall" if i<phase else "")
		bar.position=base+Vector3(turn*(.257+.473*push),1.091+.211*push,-.417-.218*push)
		bar.rotation=Vector3(.0,turn*(.601-.816*push),turn*.268)
		for s:float in [-1.,1.]:
			var grip:Vector3=bar.to_global(Vector3(-s*.198,.0,.0))
			hands.touch(hero,s>.0,grip,bar.global_basis.x*s,Vector3.FORWARD,1.,.91)
		# Frame the fight from inside the parapet, clear of the
		# tower behind Hanuman and both swaying banners.
		eye=base+Vector3(-.114,2.437,2.889)
		focus=base+Vector3(.0,1.181,-.682)
	else:
		var u:=smoothstep(.0,1.333,t) if state=="divert" else 1. if state=="words" and after=="end" else .0
		var dir:=1. if choice==2 else -1.
		hero.position=base+Vector3(dir*1.842*u,1.314*sin(u*PI),-1.21*u)
		hero.rotation.y=PI-dir*.681*u
		hero.play(.256+1.44*u if state=="divert" else age,dt,"leap" if state=="divert" else "ready")
		escort.global_position=CITY.HIGH+base+Vector3(1.864,.0,-1.22).lerp(Vector3(.0,.0,-1.816),u)
		city.face("potter",base+Vector3(.0,1.5,-2.31),dt,"alarm")
		eye=base+Vector3(.0,2.714,5.716)
		focus=base+Vector3(.0,1.186,-1.13)
	city.view(dt,eye,focus,44.1,ground)

func sea_frame(dt:float) -> void:
	eye=Vector3(4.129,4.547,-6.76)
	focus=Vector3(.0,2.683,.0)
	if mode=="returnsky_foam":
		if state=="foam":hero.position.y=3.117+.312*sin(t*2.593)
		elif state=="dive":
			var u:=smoothstep(.0,1.529,t)
			hero.position.y=lerpf(start.y,3.226,u)-3.62*sin(PI*u)
			hero.rotation.x=lerpf(1.878,.442,u)
		else:
			hero.rotation.x=.299
			hero.rotation.y=lerp_angle(PI,.0,smoothstep(.0,1.431,t) if line==0 else 1.)
			eye=Vector3(1.811,4.326,-4.149)
			focus=Vector3(.0,4.214,1.77)
		hero.play(.684+.059*cos(age*2.306),dt,"leap")
		tail.step(dt,hero.position,hero.tail_tip()-SEA.HIGH)
		tail.tail_fire.visible=lit
		if state=="dive":focus.y=maxf(.617,hero.position.y+.575)
	else:
		var u:=smoothstep(.0,1.41,t) if state=="touch" else .0
		hero.rotation.x=1.073
		if state=="touch":hero.position=start.lerp(Vector3(-1.173,11.248,4.27),u)
		hero.play(.58+.118*u,dt,"leap",SEA.HIGH+TOUCH)
		var press:=smoothstep(.163,.369,u)*(1.-smoothstep(.58,.833,u))
		hero.position+=(SEA.HIGH+TOUCH-hero.palm("r"))*press
		eye=Vector3(2.911,10.512,-9.641)
		focus=Vector3(-.416,7.578,-1.013)
	sea.move(age,age*.29,hero.position)
	w.view.frame(SEA.HIGH+eye,SEA.HIGH+focus,43.7,dt,cut)

func ridge_frame(dt:float,voice:String) -> void:
	if mode=="returnsky_depart":
		var launch:=state in ["launch","end"]
		hero.play(.259+minf(t,.79)*.516 if launch else age,dt,"leap" if launch else "crouch")
		eye=hero.position+Vector3(2.573,2.377,4.317)
		focus=hero.position+Vector3(.0,.967,-1.34)
		if launch:hero.rotation.x=smoothstep(.0,.724,t)*.741
	else:
		var flyer:=mode=="returnsky_land"
		var aim:Vector3=hero.eye_position()
		elder.play(age,dt,"talk" if voice=="Jambavan" else "idle",aim)
		prince.play(age,dt,"talk" if voice=="Angada" else "ready" if flyer else "idle",aim)
		if flyer:
			var u:=smoothstep(.0,1.758,t) if state=="landing" else 1. if state=="end" else .0
			hero.rotation.x=.729*(1.-u)
			hero.play(.563+.973*u,dt,"leap",elder.eye_position())
			eye=PERCH+Vector3(5.66,4.46,-6.65)
			focus=hero.position.lerp(PERCH+Vector3.UP*1.279,.591)
		else:
			hero.play(age,dt,"talk" if voice=="Hanuman" else "idle",elder.eye_position())
			var hand:Vector3=hero.to_global(Vector3(-.317,1.184,.497))
			var reach:Vector3=hero.global_basis.z.normalized()
			hands.touch(hero,false,hand-Vector3.UP*.063,Vector3.UP,reach,1.,.236)
			jewel.offer(hero,false,null,false,.0,hero.rotation.y)
			eye=PERCH+Vector3(2.83,2.196,-4.331)
			focus=PERCH+Vector3(.0,1.28,-.13)
			if voice=="Hanuman" and line==0:
				eye=PERCH+Vector3(.753,1.737,-1.494)
				focus=hero.eye_position()-Vector3.UP*.135
	w.view.frame(eye,focus,47.1,dt,cut)

func draw(g) -> void:
	if runner:
		runner.draw(g)
		return
	match state:
		"words":g.speech(words[line][0],words[line][1])
		"bar","foam","release":
			var span:=minf(421.,g.size.x*.43)
			var p:=Vector2((g.size.x-span)*.5,g.size.y-154.)
			g.strip(Rect2(p-Vector2(15.,27.),Vector2(span+30.,54.)))
			var bound:=.714-minf(.193,.061*misses) if state=="release" else .684-minf(.24,.038*misses) if state=="foam" else .663-minf(.17,.051*misses)
			g.draw_line(p,p+Vector2.RIGHT*span,g.GOLD,3.)
			g.draw_rect(Rect2(p+Vector2(bound*span,-9.),Vector2(span*(1.-bound),18.)),g.MINT)
			var x:=p+Vector2.RIGHT*mark*span
			g.draw_line(x-Vector2.UP*19.,x+Vector2.UP*19.,Color.WHITE,5.,true)
			if state=="bar":
				var who=keeper if phase else fighter
				city.mark(g,who.global_position-CITY.HIGH+Vector3.UP*1.774,choice==phase)
		"turn","protect":
			for i in 3:city.mark(g,banners[i].position+Vector3.UP*1.218,choice==i)
			if state=="turn" and absf(wind)>.38:g.arrow(Vector2(signf(wind),.0),33.,Vector2(g.size.x*.5,157.),g.GOLD)
		"aim","pass","soar":
			var center:=Vector2(g.size.x*.5,g.size.y*.497)
			var pos:=center+Vector2(trace.x,trace.y)*84.
			g.draw_arc(pos,40.,.0,TAU,32,g.INK,7.,true)
			g.draw_arc(pos,40.,.0,TAU,32,g.MINT if fixed else g.GOLD,3.36,true)
			g.diamond(center+bias*84.,17.,g.MINT,true)

func sample(data:Dictionary) -> void:
	if runner:
		runner.sample(data)
		data.home=data.roofs if data.has("roofs") else data.monkey
		return
	data.home={"state":state,"line":line,"phase":phase,"choice":choice,"aligned":fixed,"wind":wind,
		"lit":lit,"power":mark,"miss":misses,"prompt":prompt()}

func end() -> void:
	if runner:
		runner.end()
		return
	hands.restore()
	if grove:grove.end()
	if city:city.finish()
	for plane in w.view.shadow_planes.values():plane.visible=w.view.quality==0
