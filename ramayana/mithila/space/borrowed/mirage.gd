extends "res://mithila/space/borrowed/rains.gd"

const WEST=preload("res://mithila/space/borrowed/sally.gd")
const COSTUME=preload("res://mithila/space/borrowed/court_costume.gd")
const CAR=preload("res://mithila/space/borrowed/battle_car.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const SWORD=preload("res://mithila/space/company/chariot_sword.gd")
const WATER=preload("res://mithila/space/company/water_mount.gd")
const BROTHER:=Vector3(.291,.0,-.322)
const RUNNER:=Vector3(1.393,.0,1.082)
const GIVE:=Vector3(1.464,.0,-.761)
const DIRECTIONS:=["Support him","Call for water","Take the bowl","Cool his face"]
const CHOICES:=["Lakshmana","Hanuman","Rama"]
const NEED:=[0,1,1,2]
var mask:=COSTUME.new()
var wagon:=CAR.new()
var sign_kit:=SIGN.new()
var bowl:Node3D
var sword:SWORD
var last_breath:=.0
var called:=false
var marker:=0
var action_time:=.0
var caution:=.0
var moving:=false
var progress:=.0
var cup:=Vector3.ZERO
var seen:=false

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	if mode in ["hostage","blade"]:
		WEST.approach(stage,false,true)
	else:WEST.council(stage,base,mode)
	match mode:
		"breath":
			gather("sushena",Vector3(-1.064,0.,.508))
			gather("hanuman",Vector3(.714,0.,.648))
			gather("angada",Vector3(-.72,0.,-1.551))
			gather("jambavan",Vector3(1.381,0.,-.859))
		"hostage","blade":
			gather("guha",Vector3(-.437,.0,-7.484))
			mask.fit(standing.guha,"indrajit")
			gather("sita",Vector3(.356,.0,-7.478))
			standing.sita.studio_fit.assign(standing.sita,"sitaforest")
			gather("hanuman",Vector3(.304,.0,.0))
			gather("angada",Vector3(-1.397,.0,.428))
			wagon.build(stage,base+Vector3(.0,.17,-10.72))
			if mode=="blade":
				sword=SWORD.new()
				stage.add_child(sword)
				sword.build(standing.guha)
		"withdraw":
			gather("hanuman",Vector3(.673,.0,.571))
			gather("angada",Vector3(-1.217,.0,.03))
			gather("jambavan",Vector3(.138,.0,-1.81))
		"news","doubt","support","uncle","order":
			gather("rama",Vector3(.0,0.,.164))
			gather("lakshmana",Vector3(-.724,0.,-.312))
			gather("hanuman",Vector3(1.393,0.,1.082))
			if mode in ["doubt","uncle","order"]:
				gather("pilot",Vector3(1.471,0.,-.827))
				mask.fit(standing.pilot,"vibhishana")
			if mode=="order":gather("jambavan",Vector3(-1.312,.0,1.15))
			if mode in ["news","support"]:
				cup=base+WEST.POLE+Vector3.UP*.815
				bowl=sign_kit.bowl(stage,cup)
				bowl.get_child(0).position.y=.064
				bowl.scale=Vector3.ONE*.672
			if mode=="support":
				WATER.mount(bowl,WATER)
				bowl.set("stand",cup)
				bowl.set("messenger",standing.hanuman)
				bowl.set("brother",standing.lakshmana)
				selection=2
				if w.chosen.get("viii_support")=="water":selection=0
		"trace":
			gather("angada",Vector3(-.76,.0,.783))
			gather("hanuman",Vector3(.869,.0,.471))
			gather("pilot",Vector3(.047,.0,-1.681))
			mask.fit(standing.pilot,"vibhishana")
			if w.chosen.get("ix_message","cloth")=="prints":
				rows=rows.duplicate(true)
				rows[0][1]="I can place every foot I saw on that road except hers."

func entered() -> void:
	super.entered()
	speaking={"indrajit":"guha","vibhishana":"pilot"}.get(speaking,speaking)
	if mode=="blade" and index==1:
		w.impact("swing",-12.,1.13)
	if mode=="news" and index==5:w.impact("drum",-16.,.711)

func pose(dt:float,axis:Vector2) -> void:
	hands.restore()
	w.props.family.restore()
	if mode in ["hostage","blade"]:
		illusion(dt)
	elif mode in ["news","support","doubt","uncle"]:
		at_camp(dt,axis)
	else:
		present(dt)
		if index==0:frame(base+Vector3(2.611,2.276,4.034),base+Vector3.UP*.987,48.,dt)
		elif mode=="withdraw" and speaking=="hanuman":
			var focus:=sight("hanuman")
			frame(focus+Vector3(-.91,.116,-1.387),focus-Vector3.UP*.123,38.,dt)
		else:dialogue(dt)

func illusion(dt:float) -> void:
	var approach:=smoothstep(.0,3.846,elapsed) if mode=="hostage" else 1.
	var lead:=base+Vector3(.0,.211,-10.72+3.346*approach)
	wagon.run_to(lead,PI,elapsed,dt)
	var enemy=standing.guha
	var image=standing.sita
	var west:Vector3=standing.hanuman.position+Vector3.UP*1.491
	var prisoner:Vector3=lead+Vector3(.36,1.369,.0)
	enemy.position=lead+Vector3(-.412,.016,-.117)
	image.position=lead+Vector3(.354,.0,.061)
	enemy.rotation.y=.248
	image.rotation.y=-.274
	enemy.acting(enemy.rest_clip,dt,line_age,w.clock,{},.0,"warn",west,true)
	image.acting(image.rest_clip,dt,line_age,w.clock,{},.0,"loss",west,true)
	var behind:=mode=="blade" and index>0
	# The threat is seen only up to Hanuman's reaction. No contact is shown.
	if behind:
		image.hide()
		enemy.hide()
		wagon.node.hide()
		sword.hide()
	elif mode=="blade":
		# Raise the blade on the outside of the chariot. The hand owns
		# the hilt even at full reach and as the wheels rock.
		var lift:=smoothstep(.0,maxf(.1,duration),line_age)
		var axis:=Vector3(lerpf(.064,-.127,lift),.902,.364+.103*lift).normalized()
		var reach:=Vector3(-.238,.155+.376*lift,.932).slide(axis).normalized()
		var grip:=Basis(axis.cross(reach),axis,reach)
		var mark:Vector3=enemy.position+Vector3(-.244-.046*lift,1.048+.286*lift,.451-.062*lift)
		var held:Vector3=hands.handle(enemy,false,mark,grip)
		sword.global_transform=Transform3D(grip,held)
	if not behind and (mode=="blade" or index==2):
		var warn:=1. if mode=="blade" else smoothstep(.0,.31,line_age)
		var across:Vector3=enemy.position+Vector3(.456,1.231,.359)
		hands.touch(enemy,true,across,Vector3.DOWN,Vector3(.673,.076,.648),warn,.186)
	for id in ["hanuman","angada"]:
		var who=standing[id]
		who.rotation.y=PI+(.171 if id=="hanuman" else -.263)
		# Neither fighter should lower his guard just to speak while the
		# chariot approaches. The voice and gaze carry the exchange.
		var action:="stagger" if behind and index==1 else "crouch" if behind and id=="hanuman" else "guard"
		who.play(line_age,dt,action,prisoner,.943)
	if behind:
		frame(base+Vector3(-.641,1.616,-2.71),sight("hanuman").lerp(sight("angada"),.283),41.,dt)
	elif mode=="blade" or index==2:
		frame(lead+Vector3(.189,1.757,2.896),lead+Vector3(-.097,1.342,.0),43.,dt)
	elif index==0:
		frame(base+Vector3(1.421,2.22,2.21),prisoner,51.,dt)
	elif index==1:
		frame(lead+Vector3(.971,1.592,2.192),prisoner,37.,dt)
	else:frame(base+Vector3(-1.673,1.44,-2.221),sight("hanuman"),37.,dt)

func at_camp(dt:float,axis:Vector2) -> void:
	var elder=standing.rama
	var younger=standing.lakshmana
	var messenger=standing.hanuman
	var collapse:=.0
	if mode=="news" and index==5:collapse=.162*smoothstep(.0,1.151,line_age)
	if mode=="support":
		# Hold the stagger until the player steps forward to catch him.
		collapse=.162+.838*smoothstep(.24,1.,progress) if marker==0 else 1.
	if mode=="doubt":collapse=1.
	if mode=="doubt" and index>=3:collapse=1.-smoothstep(.0,2.126,elapsed-row_start(3))
	if mode=="uncle":collapse=.0
	# His hips and heels stay on the rushes while he sits back up.
	var rising:=mode=="uncle" or mode=="doubt"
	var kneel:=1. if rising else collapse
	var tend:=smoothstep(.0,.692,progress) if mode=="support" and marker==0 else 1. if rising or mode=="support" else .0
	if rising:tend*=collapse
	younger.position=base+Vector3(-.724,.0,-.312).lerp(BROTHER,tend)
	elder.rotation.y=lerpf(-.51,-.176,1.-collapse) if rising else lerpf(1.018,-.51,collapse)
	younger.rotation.y=lerpf(1.163,1.278,tend)
	elder.position=base+Vector3(.0,.0,.164)+Vector3(.621,.0,.2)*kneel
	var focus:Vector3=elder.position+Vector3(.109,.374,-.614)
	var eye:Vector3=elder.position+Vector3(-.064,.974,.226) if rising else sight("rama")
	eye=eye.lerp(focus,collapse)
	elder.acting(elder.rest_clip,dt,line_age,w.clock,{},.0,"loss",sight("lakshmana") if collapse>.0 or mode=="doubt" else sight("hanuman"),true)
	younger.acting(younger.rest_clip,dt,line_age,w.clock,{},.0,"loss",eye,true)
	if rising:
		w.props.family.body(elder).recline(collapse,.26*(1.-collapse),.312*collapse,collapse)
	elif collapse>.0:w.props.family.body(elder).fall(collapse,.312)
	var reach_low:=1.
	if mode=="support":
		if marker==2:reach_low=1.-smoothstep(.0,.438,progress)
		if marker==3:reach_low=smoothstep(.316,.861,progress)
	if kneel>.0:
		var lean:=.3+(.248+.423*reach_low)*tend
		w.props.family.body(younger).lower(kneel,lean,true,false,.042*tend)
		w.props.family.body(younger).bend("neck_01",-.237*tend)
	if tend>.0:
		var patient:Vector3=w.props.family.bind_point(elder,"upperarm_r",Vector3(.041,.031,.0))
		hands.touch(younger,false,patient,Vector3.DOWN,Vector3.RIGHT,smoothstep(.28,1.,tend),.23)
		if mode=="support" and marker==0:
			var neck:Vector3=w.props.family.bind_point(elder,"spine_03",Vector3(.0,.0,-.119))
			hands.touch(younger,true,neck,Vector3.UP,Vector3.RIGHT,tend,.207)
		younger.bends.sample()
	if "pilot" in standing:
		var ally=standing.pilot
		ally.rotation.y=-1.322
		ally.acting(ally.rest_clip,dt,line_age,w.clock,{},.0,"warn",eye,true)
	if mode!="support":
		messenger.rotation.y=-2.274
		messenger.play(elapsed,dt,"talk" if speaking=="hanuman" else "bow" if mode=="news" and index>3 else "idle",eye,.843)
	if mode=="support":
		support(dt,axis,eye)
	elif mode=="news" and index==5 or mode=="doubt":
		var aim:=base+Vector3(.506,.516+.287*(1.-collapse),-.024)
		frame(base+Vector3(-.744,1.539,2.266),aim,39.3,dt)
	elif mode=="uncle" or index==0:
		frame(base+Vector3(1.257,2.104,4.761),base+Vector3(.0,.918,.236),43.,dt)
	else:dialogue(dt)

func row_start(n:int) -> float:
	var t:=.0
	for j in mini(n,rows.size()):t+=float(rows[j][3])
	return t

func support(dt:float,axis:Vector2,eye:Vector3) -> void:
	if absf(axis.x)<.26:swayed=false
	if absf(axis.x)>.44 and not swayed:
		selection=wrapi(selection+int(signf(axis.x)),0,3)
		swayed=true
	var man=standing.hanuman
	var brother=standing.lakshmana
	var fetch:=progress if marker==1 else 1. if marker>1 else .0
	var exchange:=progress if marker==2 else 1. if marker>2 else .0
	var cool:=progress if marker==3 else .0
	var there:=smoothstep(.081,.339,fetch)
	var back:=smoothstep(.584,.951,fetch)
	var turning:=smoothstep(.474,.821,fetch)
	var pickup:=smoothstep(.405,.531,fetch)
	var present:=smoothstep(.721,.964,fetch)
	var release:=smoothstep(.367,.723,exchange)
	var step_out:=smoothstep(.71,1.,exchange)
	var stop:=Vector3(2.181,.0,.408)
	var travel_speed:=maxf(sin(there*PI),sin(back*PI))
	var run:=travel_speed>.13
	man.position=base+RUNNER.lerp(stop,there).lerp(GIVE,back)+Vector3(.321,.0,-.09)*step_out
	man.rotation.y=lerp_angle(-2.274,1.561,smoothstep(.0,.136,fetch))
	man.rotation.y=lerp_angle(man.rotation.y,-1.389,turning)
	var lean:=smoothstep(.239,.404,fetch)*(1.-smoothstep(.511,.639,fetch))+present*(1.-step_out)
	man.play(elapsed,dt,"run" if run else "crouch" if lean>.0 else "idle",cup if fetch>.0 and fetch<.53 else eye,.746*lean if not run else .128+.249*travel_speed)
	# Support the cup from below, then bring both palms under its rim.
	var meet:=base+Vector3(.924,.747,-.635)
	var travel:Vector3=man.to_global(Vector3(.137,1.08,.456))
	var serve:=cup.lerp(travel,smoothstep(.489,.591,fetch)).lerp(meet,present)
	var receive:=meet.lerp(base+Vector3(.861,.563,-.595),smoothstep(.715,.999,exchange))
	var give:=smoothstep(.278,.421,fetch)*(1.-smoothstep(.614,.874,exchange))
	var take:=smoothstep(.0,.399,exchange)
	var front:Vector3=man.global_basis.z.normalized()
	hands.touch(man,true,serve+Vector3(.056*present,-.037,.057*present),Vector3.UP,front,give,.128)
	hands.touch(brother,true,receive+Vector3(-.054,-.033,-.034),Vector3.UP,Vector3.RIGHT,take,.098)
	if cool>.0:
		var wet:=receive+Vector3(.0,.079,.061)
		var brow:Vector3=w.props.family.bind_point(standing.rama,"Head",Vector3(.019,.126,-.106))
		var reach:=smoothstep(.362,.869,cool)
		var touch:=wet.lerp(brow,reach)+Vector3.UP*.117*sin(reach*PI)
		hands.touch(brother,false,touch,Vector3.DOWN,Vector3.RIGHT,smoothstep(.0,.31,cool),.203)
	brother.bends.sample()
	bowl.set("raised",pickup)
	bowl.set("share",release)
	if moving:progress+=dt*(.282 if marker==1 else .614 if marker==3 else .812)
	if progress>=1.:
		moving=false
		progress=.0
		marker+=1
		if marker>=NEED.size():
			finish()
			return
		caution=.0
	if caution>.0:caution-=dt
	var close:=smoothstep(.629,.998,fetch)
	var wide:=Vector3(-.132,2.681,3.864)
	frame(base+wide.lerp(Vector3(1.173,1.942,2.798),close),base+Vector3(1.286,.683,.206).lerp(Vector3(.932,.76,-.236),close),lerpf(42.,35.5,close),dt)

func decide() -> void:
	if moving:return
	if selection==NEED[marker]:
		moving=true
		progress=.0
		if marker==1:w.impact("call",-14.,.714)
	else:caution=2.267

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	selection=clampi(int(3.*p.x/w.size.x),0,2)
	act()

func prompt() -> String:
	if directed:return "Skip scene"
	return "" if moving or marker>=4 else ["Support","Call","Take water","Cool"][marker]

func advice() -> String:
	if directed or marker>=4:return ""
	return ["Reach for Rama before he falls to the ground.","Ask Hanuman for water.","Take the bowl from Hanuman.","Bathe Rama’s face with water."][marker]

func draw(g) -> void:
	if directed:
		if not words.is_empty():g.speech(actor,words)
		return
	if marker>=4 or moving:return
	for i in 3:
		var p:=Vector2(g.size.x*(i+.5)/3.,g.size.y*.792)
		var ink:Color=g.GOLD if selection==i else g.CREAM
		var outline:=Rect2(p-Vector2(96.,25.),Vector2(192.,50.))
		g.draw_rect(outline,Color("3b2f20ee") if i==selection else Color("171513df"))
		if caution>.0 and i==NEED[marker]:g.draw_rect(outline,g.GOLD,false,2.3)
		g.text_ink(CHOICES[i],p+Vector2(0.,8.),22,ink,187.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.marker=marker
	data.moving=moving
	data.selection=selection

func in_play() -> bool:return moving

func end() -> void:
	w.props.family.restore()
	if mode in ["hostage","blade","doubt","uncle","order","trace"]:mask.end()
	super.end()
