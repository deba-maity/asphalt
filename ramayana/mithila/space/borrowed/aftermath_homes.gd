extends "res://mithila/space/borrowed/aftermath_stage.gd"
# The same signs Hanuman read from the roof now point to households.
# A survivor follows his path, including the bend around the broken step.
const WELL:=Vector3(.0,.0,-4.831)
const STUDS:=Vector3(7.233,.0,-20.417)
const CLOTH:=Vector3(-7.233,.0,-20.417)
const BEAM:=Vector3(.0,.0,-13.412)
const ALLEY:=Rect2(-9.1,-21.856,18.2,19.317)
var post:Node3D
var rope:Node3D
var lamp:Node3D
var homes:=[]
var survivors:=[]
var first:=""
var person:=""
var sibling:=""
var side:=1.
var count:=0
var company_route:=[]
var corners:=[]
var delay:=.0
var present:=false
var last_known:=Vector3.ZERO
var pulse:=.0
var return_mark:=Vector3.ZERO
var gate_mark:=Vector3.ZERO
var raised:=.0

func setup() -> void:
	line_prefix="after_"
	wall=SET.rampart(stage)
	make_street()
	actor("carrier","pilot",WELL+Vector3(-1.113,.0,-.382),-2.876)
	actor("guard","ferryman",WELL+Vector3(1.216,.0,-.353),2.974)
	actor("dyer","potter",CLOTH,.481)
	actor("mother","dipika",STUDS,-.471)
	actors.mother.studio_fit.assign(actors.mother,"lankamother")
	actors.dyer.studio_fit.assign(actors.dyer,"islanddyer")
	lead.position=WELL+Vector3.FORWARD*2.477
	lead.rotation.y=.0
	listener="hanuman"
	first=w.chosen.get("x_house","copper" if w.chosen.get("garden_route","dyer")=="copper" else "dye")
	if mode=="aftermath_names":
		tell("lost","house")
		return
	if mode=="aftermath_doors":
		actors.dyer.position=Vector3(-2.761,.0,-11.44)
		actors.mother.position=Vector3(2.613,.0,-11.018)
		actors.guard.position=Vector3(3.617,.0,-13.741)
		actors.carrier.position=Vector3(-3.617,.0,-13.741)
		lead.position=Vector3(.0,.0,-10.126)
		tell("clear","reach")
		return
	if mode=="aftermath_second":
		if first=="copper":actors.mother.position=actors.guard.position+Vector3.RIGHT*1.035
		else:actors.dyer.position=actors.carrier.position+Vector3.LEFT*1.037
		first="dye" if first=="copper" else "copper"
	person="dyer" if first=="dye" else "mother"
	sibling="carrier" if first=="dye" else "guard"
	side=-1. if first=="dye" else 1.
	return_mark=WELL+Vector3(side*2.197,.0,-1.511)
	gate_mark=actors[person].position+Vector3(.0,.0,1.843)
	if mode=="aftermath_second":tell(first,"avenue")
	else:enter("avenue")

func make_street() -> void:
	var g:=G.new()
	for s:float in [-1.,1.]:
		for j in 3:
			var p:=Vector3(12.641*s,.0,-7.-j*6.381)
			SET.box(g,p+Vector3.UP*2.968,Vector3(5.027,5.942,6.114),SET.ROCK if j%2 else Color("8c604d"))
			SET.pavilion_roof(g,p+Vector3.UP*6.061,3.412,SET.PLUM)
			var door:=p+Vector3(-2.549*s,1.146,.0)
			SET.box(g,door,Vector3(.118,2.296,1.354),SET.TIMBER)
			SET.box(g,door+Vector3.UP*1.217,Vector3(.301,.171,1.645),SET.BRASS)
		var shrine:=STUDS if s>.0 else CLOTH
		SET.box(g,shrine+Vector3(.0,2.14,-2.17),Vector3(6.,4.31,2.211),Color("b58d6b"))
		var awning:=shrine+Vector3(.0,3.112,-.131)
		var tone:=Color("ae623b") if s>.0 else Color("127074")
		SET.box(g,awning,Vector3(4.78,.161,2.851),tone)
		SET.box(g,awning+Vector3(.0,-.284,1.281),Vector3(4.756,.531,.096),tone)
		var count_marks:=8 if s>.0 else 3
		for j in count_marks:
			var x:=.388*(float(j)-.5*(count_marks-1))
			var at:=awning+Vector3(x,-.289,1.358)
			g.oval(at,Vector3(.082,.081 if s>.0 else .181,.046),GOLD,8)
		for x:float in [-2.115,2.115]:
			var p:=shrine+Vector3(x,.0,.973)
			g.rod(p,p+Vector3.UP*3.161,.104,.082,SET.TIMBER,8)
		for i in 3:
			var p:=shrine+Vector3(s*(.774+.417*i),.29,-.23*i)
			g.oval(p,Vector3(.29,.314,.258),SET.TIMBER if s>.0 else Color("91462e"),8)
			g.rod(p+Vector3.UP*.211,p+Vector3.UP*.253,.219,.223,GOLD if s>.0 else Color("38429f"),8)
		for i in 5:
			var q:=BEAM+Vector3(s*(5.549+.722*i),.17+.112*(i%2),.681*sin(i*2.13))
			SET.box(g,q,Vector3(.713,.514,1.217),SET.SHADE)
	var wood:=G.new()
	wood.rod(Vector3.LEFT*3.914,Vector3.RIGHT*3.914,.293,.296,SET.TIMBER,10)
	for i in 5:wood.rod(Vector3.RIGHT*(i*1.472-3.055),Vector3.RIGHT*(i*1.472-2.937),.319,.32,SET.BRASS,9)
	post=wood.finish(stage,BEAM+Vector3.UP*.256)
	g.rod(WELL,WELL+Vector3.UP*.783,.879,.854,SET.ROCK,16)
	g.rod(WELL+Vector3.UP*.729,WELL+Vector3.UP*.871,.903,.942,SET.BRASS,16)
	g.rod(WELL+Vector3.UP*.866,WELL+Vector3.UP*.876,.826,.826,Color("307780"),16)
	g.finish(stage)

func arrive(phase:String) -> void:
	match phase:
		"house":
			options=["Three gold drops","Copper awning"]
			selected=1 if first=="copper" else 0
		"avenue":
			corners=[Vector3(side*4.586,.0,-10.71),Vector3(side*4.676,.0,-15.816),gate_mark]
			go("hanuman",corners[number],"Find the workshop")
		"follow":
			number=0
			corners=[Vector3(side*4.551,.0,-15.86),Vector3(side*4.521,.0,-10.636),return_mark]
			company_route=[actors[person].position,lead.position]
			enter("home",false)
		"home":go("hanuman",corners[number],"Keep together")
		"reach":go("hanuman",BEAM+Vector3.BACK*.728,"Approach")
		"lift":origin=post.position
		"free":
			lamp=kit.bead(stage,BEAM+Vector3(2.917,1.213,.0),Vector3(.117,.228,.125),"ffdc8d")
			lead.position=BEAM+Vector3.BACK*.832

func alley(dt:float,axis:Vector2) -> void:
	var following:=state=="home"
	var family=actors[person]
	var gap:float=family.position.distance_to(lead.position)
	var reached:=walk_to(dt,axis,.894,2.31 if following and gap>2.817 else 4.417,ALLEY)
	if following:
		if company_route.back().distance_to(lead.position)>.491:company_route.append(lead.position)
		if company_route.size()>2 and family.position.distance_to(company_route.front())<.554:company_route.pop_front()
		var towards:Vector3=company_route.front() if company_route.size()>2 else lead.position
		if family.position.distance_to(towards)>.21 and gap>1.194:
			travel(person,towards,3.641,dt,.16)
		else:face(person,lead.eye_position(),dt)
		if reached and number==corners.size()-1 and gap>2.381:reached=false
	if reached:
		number+=1
		if number==corners.size():
			if following:
				w.chosen["x_found_"+person]=true
				listener=sibling
				tell("golds" if person=="dyer" else "coppers","finish")
			else:
				listener="hanuman"
				tell("sister" if person=="dyer" else "mother","follow")
			return
		enter("home" if following else "avenue",false)
	var p:Vector3=lead.position
	lens(p+Vector3(.0,4.082,5.355),p+Vector3(.0,.941,-1.334),54.,dt)

func remove_beam(dt:float) -> void:
	var u:=smoothstep(.0,1.634,time)
	lead.play(age,dt,"crouch",post.position,1.-u)
	post.position=origin+Vector3(.0,1.619*u,-2.714*pow(u,3.))
	post.rotation.x=u*2.612
	var a:=post.position+Vector3.RIGHT*3.367
	var b:Vector3=actors.guard.to_global(Vector3(-.171,1.273,.452))
	if rope:rope.queue_free()
	rope=kit.bar(stage,a,b,.026,"daaf7f")
	if u<.71:lead.hands.carry(lead,post.position+Vector3.BACK*.217,.438,.913,.921)
	face("guard",lead.eye_position(),dt,"strike",u)
	face("carrier",lead.eye_position(),dt,"strike",u)
	lens(BEAM+Vector3(-3.347,3.632,4.732),BEAM+Vector3.UP*1.093,51.,dt)
	if u>=1.:
		rope.hide()
		post.position=BEAM+Vector3(5.127,.297,-1.388)
		post.rotation.y=1.498
		w.chosen.x_open_households=true
		enter("free",false)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"house":
			face("hanuman",eye("carrier" if selected==0 else "guard"),dt)
			face("carrier",lead.eye_position(),dt)
			face("guard",lead.eye_position(),dt)
			lens(WELL+Vector3(.0,3.371,3.62),WELL+Vector3(.0,1.314,-1.38),48.,dt)
		"avenue","home":alley(dt,axis)
		"reach":
			if walk_to(dt,axis,.567,3.214):enter("lift")
			pace_camera(dt)
		"lift":remove_beam(dt)
		"free":
			travel("mother",BEAM+Vector3(1.12,.0,-.116),1.49,dt)
			travel("dyer",BEAM+Vector3(-1.12,.0,-.116),1.49,dt)
			if time>1.238:
				listener="mother"
				tell("doors","finish")

func press() -> void:
	if state=="house":
		w.chosen.x_house="dye" if selected==0 else "copper"
		tell(w.chosen.x_house,"finish")
	else:super.press()

func verb() -> String:
	match state:
		"house":return "Ask"
		"avenue":return "Find"
		"home":return "Guide"
		"reach":return "Lift"
	return ""

func hint() -> String:
	match state:
		"house":return "Which neighbour will you help first?"
		"avenue":return "Follow the three gold drops." if first=="dye" else "Look for a single row of studs."
		"home":return "Guide the %s around the broken stairs to the well." % ("dyer" if first=="dye" else "guard’s mother")
		"reach":return "Lift the fallen beam with both families."
	return ""

func overlay(g) -> void:
	if state in ["avenue","home"]:
		var p:Vector3=actors[person].position
		light(g,p+Vector3.UP*2.14,"Dyer" if person=="dyer" else "Mother")
