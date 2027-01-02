extends "res://mithila/space/borrowed/rains.gd"

const SET=preload("res://mithila/space/borrowed/nik_set.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const CLOTHES=preload("res://mithila/space/borrowed/court_costume.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const HALL=preload("res://mithila/space/borrowed/court_hall.gd")
const RIVAL=preload("res://mithila/space/borrowed/rival.gd")
const ARROW=preload("res://scripts/arrow.gd")
var costumes:=[]
var king:=KING.new()
var archer:=RIVAL.new()
var embers:=[]
var shallows:Node3D
var loose:=false
var messenger
var arrow
var travel:=.0
var breath:=.0
var origin:=Vector3.ZERO
var at_rest:=false
var move_time:=.0

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	if mode=="lanka":
		HALL.hall(stage,w.district.scenery)
		gather("warden",Vector3(-.476,.0,-2.841))
		gather("sumantra",Vector3(1.147,.0,-1.369))
		standing.sumantra.studio_fit.assign(standing.sumantra,"suparshva")
		king.build(standing.warden)
		return
	if mode=="embrace":
		YARD.camp(stage)
		gather("rama",Vector3(-.946,.0,.118))
		gather("lakshmana",Vector3(.437,.0,.026))
		gather("pilot",Vector3(1.836,.0,-1.494))
		gather("hanuman",Vector3(-.739,.0,-2.04))
		gather("sushena",Vector3(-2.314,.0,.512))
	else:
		SET.wood(w,stage,base)
		gather("lakshmana",Vector3(-.828,.0,.137))
		gather("pilot",Vector3(.837,.0,-.376))
		gather("hanuman",Vector3(.127,.0,1.414))
		if mode in ["road","line","return","cost"]:
			gather("angada",Vector3(-1.584,.0,-1.174))
			gather("jambavan",Vector3(1.347,.0,1.129))
		if mode in ["uncle","armour","breath","prayer","cost"]:
			SET.tree(w,stage,base+Vector3(-4.816,.0,-7.548))
			var fire:=base+Vector3(1.384,.0,-6.361)
			SET.altar(w,stage,fire)
			embers=SET.coals(w,stage,fire)
		if mode=="uncle":
			gather("guha",Vector3(-.191,.0,-3.586))
			standing.pilot.position=base+Vector3(1.063,.0,-.791)
		if mode=="prayer":
			gather("guha",Vector3(.091,.0,-8.949))
			standing.lakshmana.rotation.y=PI
			standing.pilot.position=base+Vector3(1.537,.0,.148)
			standing.hanuman.position=base+Vector3(-2.014,.0,1.416)
			archer.fit(w,standing.lakshmana)
			arrow=ARROW.new()
			stage.add_child(arrow)
			arrow.get_child(0).material_override=w.props.shafts
			arrow.hide()
		if mode in ["cost","return"]:SET.scatter(stage,base+Vector3(.0,.0,-3.473))
	for id in ["guha","pilot"]:
		if id in standing:
			var clothes:=CLOTHES.new()
			clothes.fit(standing[id],"vibhishana" if id=="pilot" else "indrajit")
			costumes.append(clothes)

func entered() -> void:
	super.entered()
	speaking={"vibhishana":"pilot","indrajit":"guha","ravana":"warden","suparshva":"sumantra"}.get(speaking,speaking)
	if mode=="prayer" and index==1:
		standing.guha.hide()
		archer.bow.hide()
		arrow.hide()
	if mode=="return" and index==1:w.impact("march",-13.,.971)
	if mode=="lanka" and index==3:w.impact("iron",-17.,1.317)

func pose(dt:float,_axis:Vector2) -> void:
	w.props.family.restore()
	hands.restore()
	for i in embers.size():
		embers[i].scale.y=.629+.277*sin(elapsed*9.43+i*1.618)
	match mode:
		"prayer":prayer(dt)
		"embrace":together(dt)
		"lanka":palace(dt)
		_:
			present(dt)
			if mode=="uncle":
				for pair in [["pilot","guha"],["guha","pilot"]]:
					var relative=standing[pair[0]]
					var aim:=sight(pair[1])
					var direction:Vector3=aim-relative.position
					relative.rotation.y=atan2(direction.x,direction.z)
					relative.acting(relative.rest_clip,.0,line_age,w.clock,{},.0,"warn",aim,true)
				if index==0 or index==7:frame(base+Vector3(-3.097,2.504,3.644),base+Vector3(.0,1.175,-1.17),53.,dt)
				elif speaking=="guha":frame(base+Vector3(1.034,1.736,-1.331),sight("guha")-Vector3.UP*.13,36.,dt)
				else:frame(base+Vector3(1.935,1.694,-2.127),sight("pilot")-Vector3.UP*.104,38.,dt)
			elif index==0:frame(base+Vector3(2.617,2.319,4.252),base+Vector3(.109,1.136,.0),49.,dt)
			else:dialogue(dt)

func prayer(dt:float) -> void:
	var brother=standing.lakshmana
	var prince=standing.guha
	var uncle=standing.pilot
	var ally=standing.hanuman
	var mark:Vector3=prince.position+Vector3.UP*1.278
	if index==0:
		var load_amount:=smoothstep(.24,duration*.632,line_age)
		var fired:=maxf(.0,line_age-duration+.917)
		archer.pose(dt,mark,load_amount,fired)
		prince.rotation.y=.0
		prince.acting(prince.rest_clip,dt,elapsed,w.clock,{},.0,"warn",sight("lakshmana"),true)
		if fired>.0:
			if not loose:
				origin=archer.origin
				loose=true
				w.impact("shafts",-11.,.82)
			var dir:Vector3=mark-origin
			var t:=clampf(fired/.781,.0,1.)
			arrow.visible=t<.88
			var p:=origin.lerp(mark,t)+Vector3.UP*.331*sin(PI*t)
			arrow.align_from(p-dir.normalized()*ARROW.LENGTH,dir)
			if t>.748:prince.hide()
		if line_age<duration*.583:frame(base+Vector3(.248,1.786,-1.861),sight("lakshmana")-Vector3.UP*.081,36.,dt)
		else:frame(base+Vector3(-2.769,1.861,1.294),base+Vector3(.041,1.321,-3.184),49.,dt)
	else:
		brother.acting(brother.rest_clip,dt,elapsed,w.clock,{},.0,"loss",mark,true)
		w.props.family.body(brother).lower(smoothstep(.0,.93,line_age) if index==1 else .98,.274,true,false)
		if index==1:frame(base+Vector3(.617,1.43,-2.138),sight("pilot")-Vector3.UP*.149,37.,dt)
		else:frame(base+Vector3(-2.114,1.597,-2.781),base+Vector3(-.943,1.159,.273),44.,dt)
	uncle.rotation.y=PI
	uncle.acting(uncle.rest_clip,dt,elapsed,w.clock,{},.0,"loss",mark,true)
	ally.rotation.y=2.316
	if index>=2:ally.position=ally.position.move_toward(brother.position+Vector3(-.532,.0,.284),dt*1.41)
	ally.play(elapsed,dt,"crouch" if index>=2 else "guard",sight("lakshmana"))

func together(dt:float) -> void:
	var rama=standing.rama
	var brother=standing.lakshmana
	var t:=smoothstep(.0,1.117,line_age) if index==2 else 1.-smoothstep(.0,1.37,line_age) if index==3 else .0
	rama.position=base+Vector3(-.847+.616*t,.0,.142)
	brother.position=base+Vector3(.5-.314*t,.0,-.113)
	rama.rotation.y=1.567
	brother.rotation.y=-1.566
	present(dt)
	if t>.0:
		var family=w.props.family
		family.body(rama).bend("Head",-.125*t)
		family.body(brother).bend("Head",-.112*t)
		# Each arm goes round its own side of the other torso. On each
		# side only one arm reaches over the opposite shoulder.
		for side:float in [-1.,1.]:
			var height:=1.219+side*.158
			var back:Vector3=brother.position+Vector3(.114,height,-side*.194)
			var shoulder:Vector3=rama.position+Vector3(-.121,height,side*.198)
			hands.touch(rama,side>.0,back,Vector3.LEFT,Vector3(.0,-.32,side),t,.146)
			hands.touch(brother,side>.0,shoulder,Vector3.RIGHT,Vector3(.0,-.32,-side),t,.146)
	if index in [0,1]:dialogue(dt)
	else:frame(base+Vector3(.437,1.755,2.682),base+Vector3(.0,1.213,.0),42.,dt)

func palace(dt:float) -> void:
	king.restore()
	var lord=standing.warden
	var adviser=standing.sumantra
	lord.rotation.y=1.117
	adviser.rotation.y=-2.401
	lord.acting(lord.rest_clip,dt,elapsed,w.clock,{},.0,"loss" if index<3 else "warn",sight("sumantra"),true)
	adviser.acting("promise/Indicate" if index in [4,5] else adviser.rest_clip,dt,line_age,w.clock,{},.0,"warn",sight("warden"),true)
	king.pose(elapsed,index in [3,4,5],.291)
	if index==0 or index==6:frame(base+Vector3(.031,2.584,3.637),base+Vector3(.0,1.067,-2.04),45.,dt)
	elif speaking=="warden":frame(base+Vector3(.931,1.81,-1.244),sight("warden")-Vector3.UP*.051,44.,dt)
	else:frame(base+Vector3(-.291,1.691,-2.732),sight("sumantra")-Vector3.UP*.138,39.,dt)

func result() -> void:
	if mode=="prayer":w.chosen.ix_prayer=true
	if mode=="lanka":w.chosen.ix_news=true

func end() -> void:
	w.props.family.restore()
	if mode=="prayer":archer.end()
	if mode=="lanka":king.end()
	for costume in costumes:costume.end()
	super.end()
