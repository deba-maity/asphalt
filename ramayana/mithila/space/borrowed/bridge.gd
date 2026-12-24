extends RefCounted

const MAP=preload("res://mithila/space/borrowed/bridge_map.gd")
const DECK=preload("res://mithila/space/borrowed/setu.gd")
const WORK=preload("res://mithila/space/borrowed/bridgeworks.gd")
const WALKS=preload("res://mithila/space/borrowed/bridge_walk.gd")
const RESCUE=preload("res://mithila/space/borrowed/bridge_rescue.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const CAMP=preload("res://mithila/space/borrowed/embassy_set.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const PLAN:=[
	["Nala","My father Vishvakarma gave me his craft. The ocean has offered to bear our work."],
	["Rama","Tell us what you need."],
	["Nala","A straight cord and measuring poles. Where there is a firm bed, set stone. Over deep cuts we will lay trunks."],
	["Hanuman","And on the silt?"],
	["Nala","Tie the reeds in wide bundles. We will need every pair of hands."]]
const FORK:=[
	["Nala","Two beds ahead. The rock shelf goes left. We can build the other way on long trunks."],
	["Rama","Which line will keep the company together?"]]
const FINAL:=[
	["Nala","Twenty-three on the last day. One hundred yojanas from shore to shore."],
	["Rama","Let the first ranks cross. Make room along both sides for those carrying supplies."]]
const CAMPED:=[
	["Sugriva","Even the last of our people are off the bridge."],
	["Rama","Then let them rest. Keep watch on the gates."]]
var w
var key:String
var stage
var driver
var deck
var age:=.0
var t:=.0
var state:=""
var rows:Array=[]
var line:=0
var next_stage:=""
var choice:=0
var pressed:=false
var previous:=""
var cut:=true
var people:Dictionary={}
var base:=Vector3.ZERO
var route:Array[Vector3]=[]
var chosen:=0
var lead
var assist:=false
var near:=false
var cue:=.0
var point_to:=Vector3.ZERO

func begin(journey,which:String) -> void:
	w=journey
	key=which.get_slice("_",1)
	if key in MAP.BUILD:driver=WORK.new()
	elif key in MAP.STOPS:driver=WALKS.new()
	elif key in ["nila","mainda"]:driver=RESCUE.new()
	if driver:
		driver.begin(w,key)
		return
	for plane in w.view.shadow_planes.values():plane.hide()
	for actor in w.view.actors.values():actor.hide()
	stage=w.tasks.stage
	match key:
		"plans":
			base=Vector3(-16.,.0,37.)
			people.rama=human("rama",base+Vector3(-1.137,.0,-.521),.79)
			people.nala=vanara("nala",base+Vector3(.317,.0,.879),-2.218)
			people.hanuman=vanara("hanuman",base+Vector3(1.321,.0,-1.083),-.78)
			lines(PLAN,"end")
		"fork","reveal":
			deck=DECK.new()
			var overview:=key=="reveal"
			deck.build(w,MAP.shape(key,false),MAP.day(key),false)
			base=deck.at(DECK.START)
			people.rama=deck.cast_member("rama",base+Vector3(-.76,.0,-.072))
			people.nala=deck.cast_member("nala",base+Vector3(.852,.0,-.311),-1.437)
			if overview:
				procession()
				lines(FINAL,"end")
			else:
				for i in [0,4]:deck.stake(deck.at(Vector2i(i,3)),DECK.RED if i==0 else DECK.AQUA)
				lines(FORK,"choose")
		"bank":
			CAMP.camp(stage)
			CAMP.rampart(stage)
			base=Vector3(.0,.0,-12.)
			lead=human("rama",base+Vector3(.0,.0,9.324),PI)
			people.rama=lead
			people.lakshmana=human("lakshmana",base+Vector3(1.532,.0,3.76),-1.132)
			people.sugriva=vanara("sugriva",base+Vector3(-1.653,.0,.337),.947)
			people.hanuman=vanara("hanuman",base+Vector3(1.857,.0,.357),-.861)
			route=[base+Vector3(.0,.0,3.277),base]
			state="arrive"
	frame(.0)

func vanara(id:String,p:Vector3,yaw:float):
	var who=VANARA.spawn(stage,id)
	who.position=p
	who.rotation.y=yaw
	return who

func human(id:String,p:Vector3,yaw:float):
	var who=w.view.actors[id]
	who.show()
	who.walk_clearance=null
	who.position=p
	who.rotation.y=yaw
	return who

func procession() -> void:
	# Workers on the completed causeway, with a clear lane for Rama.
	var figures:=G.new()
	for key_cell:Vector2i in deck.states:
		if key_cell.y<2 or key_cell.y>deck.end.y-1 or key_cell.x==2:continue
		if deck.states[key_cell]=="L":continue
		var p:Vector3=deck.at(key_cell)
		var hue:=Color("90583c") if key_cell.x%2 else Color("cca171")
		var waist:=p+Vector3.UP*.89
		var chest:=p+Vector3.UP*1.397
		figures.rod(waist,chest,.155,.206,hue,7)
		figures.rod(waist-Vector3.UP*.191,waist+Vector3.UP*.131,.239,.162,DECK.RED if key_cell.y%2 else DECK.AQUA,7)
		figures.oval(chest+Vector3.UP*.143,Vector3(.161,.178,.167),hue,6)
		figures.rod(waist,waist+Vector3(.023,-.19,.411),.047,.031,hue,6)
		figures.rod(waist+Vector3(.023,-.19,.411),waist+Vector3(.127,.228,.742),.031,.012,hue,6)
		for s:float in [-1.,1.]:
			var leg:=waist+Vector3(.111*s,.0,.0)
			figures.rod(leg,p+Vector3(.159*s,.0,.143*s),.078,.064,hue,7)
			var top:=chest+Vector3(.167*s,.0,.0)
			figures.rod(top,waist+Vector3(.249*s,.013,-.168*s),.073,.05,hue,7)
		if key_cell.y%3==0:
			var post:=p+Vector3(.328,.0,.0)
			figures.rod(post,post+Vector3.UP*2.121,.024,.047,DECK.CORD,6)
	figures.finish(deck.root)

func lines(list:Array,after:String) -> void:
	rows=list
	next_stage=after
	line=0
	t=.0
	state="words"

func advance() -> void:
	line+=1
	t=.0
	if line>=rows.size():
		state=next_stage
		if state=="end":
			if key=="bank":w.chosen.far_bank=true
			w.tasks.complete()

func prompt() -> String:
	if driver:return driver.prompt()
	match state:
		"words":return "Skip" if key=="reveal" else "Next"
		"choose":return "Build"
		"arrive":return "Gather" if near else "Follow"
	return ""

func advice() -> String:
	if driver:return driver.advice()
	if state=="choose":return "Select the stone shelf or the timber line."
	if state=="arrive":return "Bring the scouts in from the beach."
	return ""

func act() -> void:
	if driver:
		driver.act()
		return
	if state=="words" and t>.153:
		if key=="reveal":line=rows.size()-1
		advance()
	elif state=="choose":
		w.chosen.setu_channel="wood" if choice else "stone"
		lines([["Rama","Take the timber line. Hold the trunks with reeds." if choice else "Use the shelf. Keep the foundation high."]],"end")
	elif state=="arrive":
		if not near:
			assist=true
		elif chosen==0:
			near=false
			chosen=1
			assist=false
			w.impact("wings",-25.,1.12)
		else:
			lead.stop()
			assist=false
			lines(CAMPED,"end")

func point(p:Vector2) -> void:
	if driver:
		driver.point(p)
		return
	if state=="choose":choice=0 if p.x<w.guide.size.x*.5 else 1
	act()

func in_play() -> bool:
	if driver:return driver.in_play()
	return assist and state=="arrive"

func tick(dt:float,axis:Vector2) -> void:
	if driver:
		driver.tick(dt,axis)
		return
	age+=dt
	t+=dt
	if deck:deck.tick(dt)
	match state:
		"words":
			if t>clampf(str(rows[line][1]).length()*.044+1.32,3.07,6.242):advance()
		"choose":
			if absf(axis.x)>.352:choice=1 if axis.x>.0 else 0
		"arrive":
			var delta:Vector3=route[chosen]-lead.position
			near=delta.length()<.942
			if axis.length()>.129:assist=false
			var drive:=Vector3(axis.x,.0,axis.y)
			if assist:drive=delta.limit_length()
			lead.walk(drive*3.142,dt,Rect2(-3.,-13.,6.,11.),age)
			if near:assist=false
	if state!="end":frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func frame(dt:float) -> void:
	var speaker:String=rows[line][0].to_lower() if state=="words" else ""
	var eye:=base+Vector3(3.07,2.147,3.416)
	var look:=base+Vector3(.0,1.236,.0)
	for id in people:
		if id=="rama" and state=="arrive":continue
		var actor=people[id]
		var aim:Vector3=people.rama.eye_position()
		if id=="rama":aim=people.sugriva.eye_position() if key=="bank" else people.nala.eye_position()
		if id in ["rama","lakshmana"]:
			actor.acting(actor.rest_clip,dt,age,age,{},.0,"resolve",aim,true)
		else:actor.play(age,dt,"talk" if speaker==id else "idle",aim)
	match key:
		"reveal":
			var u:=smoothstep(.0,7.217,age)
			eye=Vector3(5.23,4.971,25.86).lerp(Vector3(24.371,19.812,-7.227),u)
			look=Vector3(.0,1.546,12.6).lerp(Vector3(.0,2.143,-9.651),u)
			deck.frame(dt,eye,look,56.7)
		"fork":
			eye=base+Vector3(.0,4.212,4.65)
			look=base+Vector3(.0,.42,-3.918)
			deck.frame(dt,eye,look,49.7)
		"plans":
			if speaker=="nala":
				eye=base+Vector3(-1.477,1.911,-1.994)
				look=people.nala.eye_position()-Vector3.UP*.241
			w.view.frame(eye,look,41.2,dt,cut)
		"bank":
			if state=="arrive":
				eye=lead.position+Vector3(.952,2.854,4.031)
				look=lead.position+Vector3(.0,1.247,-1.312)
			else:
				eye=base+Vector3(2.318,2.246,5.913)
				look=base+Vector3(.0,1.218,.843)
			w.view.frame(eye,look,49.,dt,cut)
	cut=false

func draw(g) -> void:
	if driver:
		driver.draw(g)
		return
	if state=="words":g.speech(rows[line][0],rows[line][1])
	elif state=="choose":
		for j in 2:
			var box:=Rect2(g.size.x*.5-236.+238.*j,g.size.y-211.,228.,79.)
			g.strip(box)
			if j==choice:g.draw_rect(box,g.GOLD,false,2.84,true)
			g.text_ink("Timber" if j else "Stone",box.get_center()+Vector2.DOWN*8.,23,g.GOLD if j==choice else g.CREAM,201.,true,true)
			deck.marker(g,deck.at(Vector2i(j*4,3))+Vector3.UP,choice==j)
	elif state=="arrive":g.diamond(g.projected(route[chosen]+Vector3.UP*.37),17.,g.MINT,true)

func sample(data:Dictionary) -> void:
	if driver:
		driver.sample(data)
		return
	data.bridge={"state":state,"line":line,"choice":choice,"assist":assist,"near":near,"reached":chosen}

func end() -> void:
	if driver:driver.end()
	if deck:deck.end_stage()
	for plane in w.view.shadow_planes.values():plane.visible=w.view.quality==0
