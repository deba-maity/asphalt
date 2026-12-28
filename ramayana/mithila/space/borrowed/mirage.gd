extends "res://mithila/space/borrowed/rains.gd"

const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const COSTUME=preload("res://mithila/space/borrowed/court_costume.gd")
const CAR=preload("res://mithila/space/borrowed/battle_car.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const DIRECTIONS:=["Support him","Call for water","Take the bowl","Cool his face"]
const CHOICES:=["Lakshmana","Hanuman","Rama"]
const NEED:=[0,1,1,2]
var mask:=COSTUME.new()
var wagon:=CAR.new()
var sign_kit:=SIGN.new()
var bowl:Node3D
var sword:Node3D
var last_breath:=.0
var called:=false
var marker:=0
var action_time:=.0
var caution:=.0
var sword_raised:=false
var moving:=false
var progress:=.0
var cup:=Vector3.ZERO
var seen:=false

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	if mode in ["hostage","blade"]:
		YARD.rampart(stage,Vector3(0,0,-35),"west")
	else:YARD.camp(stage)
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
			standing.sita.studio_fit.assign(standing.sita,"falsesita")
			gather("hanuman",Vector3(.304,.0,.0))
			gather("angada",Vector3(-1.397,.0,.428))
			wagon.build(stage,base+Vector3(.0,.17,-10.72))
			sword=Node3D.new()
			stage.add_child(sword)
			var blade:=G.new()
			blade.rod(Vector3.DOWN*.23,Vector3.UP*.02,.021,.028,Color("97451e"))
			blade.rod(Vector3(-.11,0.,0.),Vector3(.11,0.,0.),.024,.024,Color("ffc770"))
			blade.rod(Vector3.ZERO,Vector3.UP*.931,.044,.016,Color("d6dfe4"),5)
			blade.finish(sword)
			sword.visible=mode=="blade"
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
			if mode=="support":
				bowl=sign_kit.bowl(stage,base+Vector3(3.37,.0,1.74))
				cup=bowl.position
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
		sword_raised=true
	if mode=="news" and index==5:w.impact("drum",-16.,.711)

func pose(dt:float,axis:Vector2) -> void:
	w.props.family.restore()
	if mode in ["hostage","blade"]:
		illusion(dt)
	elif mode in ["news","support","doubt","uncle"]:
		at_camp(dt,axis)
	else:
		present(dt)
		if index==0:frame(base+Vector3(2.611,2.276,4.034),base+Vector3.UP*.987,48.,dt)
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
	enemy.acting("promise/Indicate" if mode=="blade" or index==2 else enemy.rest_clip,dt,line_age,w.clock,{},.0,"warn",west,true)
	image.acting(image.rest_clip,dt,line_age,w.clock,{},.0,"loss",west,true)
	var behind:=mode=="blade" and index>0
	# The threat is seen only up to Hanuman's reaction. No contact is shown.
	if behind:
		image.hide()
		enemy.hide()
		wagon.node.hide()
		sword.hide()
	elif mode=="blade":
		sword.global_position=enemy.position+Vector3(-.362,1.326,.323)
		sword.rotation.z=lerpf(-1.324,.329,smoothstep(.0,duration,line_age))
	for id in ["hanuman","angada"]:
		var who=standing[id]
		who.rotation.y=PI+(.171 if id=="hanuman" else -.263)
		var action:="stagger" if behind and index==1 else "crouch" if behind and id=="hanuman" else "talk" if speaking==id else "guard"
		who.play(line_age,dt,action,prisoner,.943)
	if behind:
		frame(base+Vector3(-.641,1.616,-2.71),sight("hanuman").lerp(sight("angada"),.283),41.,dt)
	elif mode=="blade" or index==2:
		frame(lead+Vector3(-.983,1.781,3.162),lead+Vector3(.0,1.281,.0),39.,dt)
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
	if mode=="news" and index==5:collapse=smoothstep(.0,1.151,line_age)
	if mode=="support" or mode=="doubt":collapse=1.
	if mode=="doubt" and index>=3:collapse=1.-smoothstep(.0,2.126,elapsed-row_start(3))
	if mode=="uncle":collapse=.0
	var kneel:=1. if mode=="uncle" or mode=="doubt" else collapse
	elder.rotation.y=-.51*collapse+1.018*(1.-collapse)
	younger.rotation.y=1.163
	elder.position=base+Vector3(.0,.0,.164)+Vector3(.621,.0,.2)*collapse
	var focus:Vector3=elder.position+Vector3(.109,.374,-.614)
	var eye:Vector3=sight("rama").lerp(focus,collapse)
	elder.acting(elder.rest_clip,dt,line_age,w.clock,{},.0,"loss",sight("lakshmana") if collapse>.0 or mode=="doubt" else sight("hanuman"),true)
	younger.acting("promise/Indicate" if mode=="support" and marker==1 else younger.rest_clip,dt,line_age,w.clock,{},.0,"loss",eye,true)
	if collapse>.0:w.props.family.body(elder).recline(collapse,.0,.312,1.)
	elif kneel>.0:w.props.family.body(elder).lower(.833,.321,true,false)
	if kneel>.0:w.props.family.body(younger).lower(kneel,.3,true,false)
	if "pilot" in standing:
		var ally=standing.pilot
		ally.rotation.y=-1.322
		ally.acting(ally.rest_clip,dt,line_age,w.clock,{},.0,"warn",eye,true)
	messenger.rotation.y=-2.274
	messenger.play(elapsed,dt,"talk" if speaking=="hanuman" else "bow" if mode=="news" and index>3 else "idle",eye,.843)
	if mode=="support":
		support(dt,axis,eye)
	elif mode=="news" and index==5 or mode=="doubt":
		frame(base+Vector3(.681,1.421,3.157),eye.lerp(sight("lakshmana")-Vector3.UP*.491,.591),47.,dt)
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
	var reached:=base+Vector3(.297,.883,.332)
	var delivered:=base+Vector3(-.333,.671,-.119)
	var direction:Vector3=delivered-man.position
	if marker==1 and moving:
		progress=clampf(progress+dt*.326,.0,1.)
		var p:=base+Vector3(1.393,0.,1.082)
		var q:=base+Vector3(1.262,0.,.489)
		var walk_t:=smoothstep(.0,.451,progress)
		man.position=p.lerp(cup,walk_t).lerp(q,smoothstep(.55,1.,progress))
		if progress>.436:bowl.position=man.palm("l")
		man.rotation.y=atan2(direction.x,direction.z) if progress>.451 else 1.279
		man.play(elapsed,dt,"crouch" if progress>.39 and progress<.62 else "run",eye,.94)
	elif marker==2:bowl.position=man.palm("l").lerp(delivered,progress)
	elif marker==3:bowl.position=delivered.lerp(eye+Vector3.RIGHT*.143,progress)
	if marker!=1 and moving:progress+=dt*.882
	if progress>=1.:
		moving=false
		progress=.0
		marker+=1
		if marker>=NEED.size():
			finish()
			return
		caution=.0
	if caution>.0:caution-=dt
	frame(base+Vector3(1.239,3.716,4.877),base+Vector3(.491,.49,.241),48.,dt)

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
	if marker>=4:return
	for i in 3:
		var p:=Vector2(g.size.x*(i+.5)/3.,g.size.y*.675)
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
