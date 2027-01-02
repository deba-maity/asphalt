extends RefCounted

# Control stays with Sita at both pauses in the audience. She can take the
# ring as soon as she wishes or ask what happened on the brothers' journey.
const GROVE=preload("res://mithila/space/borrowed/grove.gd")
const RING=preload("res://mithila/space/borrowed/rains.gd")
const HAND=preload("res://mithila/space/kosala/grip.gd")
const CROW=preload("res://mithila/space/kosala/corvid.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const S=GROVE.SPOT
const H=GROVE.LAND
const GILT:=Color("da9d33")
const REED:=Color("c1ac5d")
const MARK:=Vector3(.362,.018,-10.725)
const ROADS:=["The brothers","The way here","Sugriva’s search","See the ring"]
const STONES:=["The prince","The blade of grass","At his feet"]
const KNOTS:=["Red silk","White jasmine","The forest hem"]
var garden:=GROVE.new()
var hands:=HAND.new()
var w
var mode:=""
var stage
var root
var rama
var hero
var sita
var ring:Node3D
var cloth:Node3D
var bird
var seed
var flower:Node3D
var spots:Array[Vector3]=[]
var words:Array=[]
var choice:=0
var held:=false
var heard:=[]
var phase:="choose"
var time:=.0
var age:=.0
var reading:=0
var choices:Array=[]
var duration:=.0
var history:=false

func begin(journey,which:String) -> void:
	w=journey
	stage=w.tasks.stage
	mode=which.get_slice("_",1)
	garden.build(w,false)
	hero=garden.messenger
	sita=garden.sita
	ring=RING.make_ring(stage)
	root=Node3D.new()
	stage.add_child(root)
	if mode=="ask":
		choices=ROADS
		ring.hide()
	elif mode=="remember":
		choices=STONES
		prepare_memory()
	else:
		choices=KNOTS
		seal()
	tick(.0,Vector2.ZERO)

func prepare_memory() -> void:
	history=w.chosen.get("sheltered_crow",false)
	rama=w.view.actors.rama
	rama.position=S+Vector3(.156,.0,.687)
	rama.rotation.y=PI*.398
	rama.walk_clearance=null
	bird=CROW.new()
	bird.build(w,root)
	var reeds:=G.new()
	var mat:=S+Vector3(.0,.013,.31)
	for i in 25:
		var row:=mat+Vector3(-.904+.074*i,.0,.0)
		reeds.rod(row+Vector3.FORWARD*.6,row+Vector3.BACK*.673,.039,.039,REED if i%4 else GROVE.BRICK,6)
	reeds.finish(root)
	spots=[S+Vector3(.41,.781,.682),MARK+Vector3(.731,.076,-.211),S+Vector3(.814,.054,1.238)]
	var blade:=G.new()
	var first:=spots[1]-Vector3.UP*.074
	for i in 17:
		var p:=first+Vector3(.139*cos(i*1.8),.0,.111*sin(i*1.8))
		blade.rod(p,p+Vector3(sin(i*1.281)*.077,.216+.101*cos(i),.063),.008,.001,REED,4)
	blade.finish(root)
	var tip:=G.new()
	tip.rod(Vector3.DOWN*.107,Vector3.UP*.141,.006,.002,REED,5)
	seed=tip.finish(root,spots[1])
	root.hide()

func seal() -> void:
	var roll:=G.new()
	var j:=clampi(int(w.chosen.get("thread",0)),0,2)
	var color:Color=[Color("ab3843"),Color("356965"),Color("805171")][j]
	var a:=Vector3(.281,.0,.0)
	var b:=Vector3(.0,.0,.213)
	roll.section(-a-b,-a+b,a+b,a-b,color,color.lightened(.163))
	for side:float in [-1.,1.]:
		roll.rod(a*side-b,a*side+b,.008,.008,GILT,5)
		for n in 5:roll.oval(a*.901*side+b*.38*(n-2),Vector3(.011,.004,.016),GILT,5)
	cloth=roll.finish(root)
	cloth.position=MARK+Vector3.UP*.014
	var knots:=G.new()
	for i in 6:
		var a1:=i*TAU/6.
		knots.oval(Vector3(.043*sin(a1),.0,.043*cos(a1)),Vector3(.032,.013,.038),Color("ffe6ba"),6)
	knots.oval(Vector3.UP*.006,Vector3(.022,.02,.022),GILT,6)
	flower=knots.finish(root)
	spots=[cloth.position+Vector3(.118,.026,.062),cloth.position+Vector3(.0,.027,-.082),cloth.position+Vector3(-.193,.03,.077)]
	flower.position=spots[1]
	var thread:=G.new()
	for i in 21:
		var u:=TAU*i/21.
		var v:=TAU*(i+1)/21.
		thread.rod(Vector3(.061*sin(u),.0,.042*cos(u)),Vector3(.061*sin(v),.0,.042*cos(v)),.007,.007,Color("de2932"),5)
	thread.finish(root,spots[0])

func question(i:int) -> Array:
	match i:
		0:
			var answer:="Lakshmana always watches the path. I saw him turn twice to see where his brother was."
			if w.chosen.get("bow_lowered",false):answer="Rama told me how he stood on the hill with his bow. He watches over his brother still."
			return [["Sita","And Lakshmana? He must be blaming himself."],["Hanuman",answer],["Sita","Tell him I remember his kindness. Every morning he brought us water before we asked."]]
		1:
			var sight:="Smoke above the houses and one wall with a garden behind it."
			var clues:Array=w.chosen.get("vii_grove_witness",[])
			if "water" in clues:sight="I followed two sets of footprints from the lotus pool. Both ended at this tree."
			elif "soil" in clues:sight="There was a patch of bare earth where the flowers had been cleared beneath your tree."
			elif "fruit" in clues:sight="Someone carried one plate of fruit past the guards. I followed it to the trees."
			return [["Sita","How did you find me in all those houses?"],["Hanuman",sight],["Hanuman","Then I saw you. It took me longer to find a way to speak."]]
		2:
			var answer:="Angada and Jambavan are waiting on the other shore. I gave them my word that I would come back."
			if w.chosen.has("vi_shore"):answer="Sampati gave us the direction from the shore. He is Jatayu’s brother."
			return [["Sita","Who else knows where to look?"],["Hanuman",answer],["Hanuman","As soon as they see me they will carry word to Sugriva."]]
	return []

func flash(i:int) -> Array:
	match i:
		0:return [["Sita","He had been awake all night. I would not move and wake him."]]
		1:return [["Sita","There was only grass beside the mat. He needed nothing else."]]
		_:return [["Sita","I remember the bird folding its wings at his feet." if history else "Even a frightened bird knew where to ask for mercy."]]

func depart(i:int) -> Array:
	match i:
		0:return [["Sita","I can tie it with this thread."],["Hanuman","I know that knot. I saw it on the cloth you dropped from the sky."]]
		1:return [["Sita","There was jasmine at our wedding too."],["Hanuman","If the flowers fall away I will still tell him."]]
		_:return [["Sita","The edge of this cloth has frayed. I can spare a little for the jewel."],["Hanuman","I have seen Rama hold a piece of your cloth as carefully as a child."]]

func start_words(list:Array) -> void:
	words=list
	reading=0
	phase="speak"
	reset_line()

func reset_line() -> void:
	time=.0
	duration=w.director.audio.event_span(words[reading],maxf(2.42,.41+float(words[reading][1].length())/15.7))

func advance() -> void:
	w.director.audio.finish_line()
	reading+=1
	if reading<words.size():
		reset_line()
		return
	root.visible=mode=="bind"
	if mode=="remember":
		hero.show()
		rama.hide()
		ring.show()
		garden.base.show()
	if mode=="bind" or mode=="remember" and heard.size()==3:
		complete()
		return
	phase="choose"
	choice=choices.size()-1
	for i in choices.size():
		if i not in heard:
			choice=i
			break
	time=.0
	garden.cut=true

func select(i:int) -> void:
	choice=posmod(i,choices.size())

func act() -> void:
	if phase=="speak":
		if time>.19:advance()
		return
	if phase!="choose":return
	if mode=="ask" and choice==3:
		complete()
		return
	if not choice in heard:heard.append(choice)
	if mode=="ask":start_words(question(choice))
	elif mode=="remember":
		root.show()
		garden.base.hide()
		hero.hide()
		rama.show()
		ring.hide()
		start_words(flash(choice))
	else:
		phase="reach"
		time=.0

func complete() -> void:
	if mode=="ask":w.chosen.vii_questions=heard.duplicate()
	elif mode=="remember":w.chosen.vii_private_memory=heard.duplicate()
	else:w.chosen.vii_wrap=["thread","jasmine","hem"][choice]
	w.tasks.complete()

func alternate() -> void:
	if phase=="choose" and mode!="bind":complete()
	elif phase=="speak":advance()

func card(size:Vector2,i:int) -> Rect2:
	var span:=minf(688.,size.x*.611)
	var width:=span/choices.size()
	var height:=minf(62.,size.y*.094)
	var center:=Vector2(size.x*.5+(i-(choices.size()-1)*.5)*width,size.y*.827)
	return Rect2(center-Vector2(width*.479,height*.5),Vector2(width*.958,height))

func point(p:Vector2) -> void:
	if phase=="choose":
		for i in choices.size():
			if card(w.size,i).has_point(p):
				select(i)
				act()
				return
		return
	act()

func remember(dt:float) -> void:
	var u:=clampf(time/duration,.0,1.)
	var p:=S+Vector3(.204,.0,.573)
	var descent:=smoothstep(.0,.611,u) if choice==2 else .0
	w.props.family.restore()
	sita.rotation.y=.54
	sita.acting(sita.rest_clip,dt,age,age,{},.0,"loss",spots[choice],true)
	w.props.family.body(sita).lower(.763,.213,true,true)
	rama.acting(rama.rest_clip,dt,age,age,{},.0,"resolve",spots[choice],true)
	w.props.family.body(rama).lower(.794,.341,true,true)
	var pos:Vector3=spots[2]
	if choice==0:pos+=Vector3(.917*u,1.756-.707*sin(PI*u),-.891)
	elif choice==1:pos+=Vector3(.539*cos(u*5.93),1.216+.329*sin(u*6.28),-.71)
	else:pos+=Vector3(.287,1.317,-.719)*(1.-descent)
	bird.root.position=pos
	bird.root.rotation.y=atan2(p.x-pos.x,p.z-pos.z)
	bird.pose(dt,1.-descent,descent*u)
	seed.visible=choice==1
	if choice==1:
		var palm:Vector3=rama.palm(true,true)
		seed.position=spots[1].lerp(palm,smoothstep(.0,.67,u))
		hands.touch(rama,true,seed.position,Vector3.RIGHT,Vector3.UP,1.-smoothstep(.437,.67,u),.147)
	var mark:Vector3=spots[choice]
	if choice==0:mark=sita.eye_position().lerp(rama.eye_position(),.504)
	if choice==1:mark=mark.lerp(seed.position,smoothstep(.16,.89,u))
	if choice==2:mark=pos+Vector3.UP*.122
	var offset:Vector3=[Vector3(1.861,.418,2.172),Vector3(1.024,.592,.91),Vector3(1.16,.321,.705)][choice]
	w.view.frame(mark+offset,mark,37.,dt,time<=dt)

func tick(dt:float,axis:Vector2) -> void:
	time+=dt
	age+=dt
	hands.restore()
	if phase=="choose":
		if absf(axis.x)<.24:held=false
		elif not held and absf(axis.x)>.4:
			held=true
			select(choice+(1 if axis.x>.0 else -1))
	if phase=="speak":
		if time>duration:
			advance()
			if w.tasks.done:return
		if mode=="remember" and phase=="speak":
			remember(dt)
			return
	var actor:String=words[reading][0] if phase=="speak" else ""
	garden.reunion(dt,age,actor)
	if ring.visible:
		var p:=S+Vector3(.246,.942,.227)
		ring.rest_on(sita)
		hands.touch(sita,true,p-Vector3.UP*.061,Vector3.UP,Vector3.BACK,.847,.187)
	if mode=="bind":
		if phase=="reach":
			var tip:Vector3=spots[choice]
			var grasp:=smoothstep(.0,.692,time)
			if choice==1:flower.position=tip.lerp(S+Vector3(.313,.776,.257),smoothstep(.737,1.536,time))
			hands.touch(sita,false,tip+Vector3.UP*.059,Vector3.UP,Vector3.FORWARD,grasp*(1.-smoothstep(.819,1.358,time)),.238)
			if time>1.499:start_words(depart(choice))
		if phase!="speak":
			var mark:Vector3=cloth.position+Vector3.UP*.056
			w.view.frame(mark+Vector3(.764,.577,.396),mark,39.,dt,true)

func prompt() -> String:
	if phase=="reach":return ""
	if phase=="speak":return "Next"
	if mode=="ask":return "See ring" if choice==3 else "Ask"
	return "Remember" if mode=="remember" else "Take"

func secondary() -> String:
	if phase!="choose" or mode=="bind":return ""
	return "See the ring" if mode=="ask" else "Tell Hanuman"

func advice() -> String:
	if phase!="choose":return ""
	return {"ask":"Choose what Sita asks, or let Hanuman show his proof.","remember":"Look back at Chitrakuta. Tell Hanuman when you are ready.","bind":"Choose what Sita uses to protect the jewel on the flight."}[mode]

func draw(g) -> void:
	if phase=="speak":
		g.speech(words[reading][0],words[reading][1])
		return
	if phase!="choose":return
	for i in choices.size():
		var r:=card(g.size,i)
		var p:=r.get_center()
		var width:=r.size.x
		g.strip(r)
		if choice==i:g.draw_rect(r,g.GOLD,false,2.8,true)
		g.text_ink(choices[i],p+Vector2.DOWN*5.,19,g.MINT if i in heard else g.CREAM,width*.91,true,true)

func in_play() -> bool:return phase!="speak"

func sample(data:Dictionary) -> void:
	data.message={"state":phase,"subject":mode,"picked":choice,"heard":heard,"row":reading}

func end() -> void:
	hands.restore()
	garden.end()
