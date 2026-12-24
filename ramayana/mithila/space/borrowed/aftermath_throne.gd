extends "res://mithila/space/borrowed/aftermath_stage.gd"
const LAND:=Vector3(.0,.917,6.113)
const THRONE:=COURT.SEAT+Vector3.FORWARD*1.164
const TABLE:=Vector3(1.16,.0,-21.71)
const GOLDEN:=Color("f1d073")
var brother
var heir
var servant
var from:=Vector3.ZERO
var drift:=.0
var flow:Node3D
var token:Node3D
var royal:MeshInstance3D
var seated:=false
var spray:=[]
var blade:Node3D
var plate:Node3D
var travelled:=false

func setup() -> void:
	line_prefix="after_"
	listener="rama"
	if mode=="aftermath_sea":
		sea_bank()
		lead.position=SEA.HIGH+LAND
		friend_king=friend("sugriva",lead.position+Vector3(1.816,.0,.0),-1.651)
		offering=vessel()
		offering.position=lead.position+Vector3(.0,1.143,-.412)
		listener="hanuman"
		tell("shore","shore")
		return
	if mode=="aftermath_crown":
		courtyard=COURT.hall(stage)
		seated=true
		heir=actor("vibhishana","pilot",THRONE,.0)
		brother=actor("lakshmana","lakshmana",Vector3(.0,.0,-7.627),PI)
		lead.position=Vector3(-2.741,.0,-14.067)
		friend_king=friend("sugriva",Vector3(2.741,.0,-14.067),PI)
		offering=vessel()
		flow=Node3D.new()
		stage.add_child(flow)
		for i in 13:spray.append(kit.bead(flow,Vector3.ZERO,Vector3(.019,.049,.018),"99d5df"))
		flow.hide()
		listener="vibhishana"
		enter("throne")
		return
	open_field()
	brother=actors.lakshmana
	lead.position=Vector3(.0,.0,-10.474)
	heir=actor("vibhishana","pilot",Vector3(2.756,.0,-11.612),-2.543)
	match mode:
		"aftermath_farewell":
			chariot()
			enter("charioteer")
		"aftermath_vessel":
			offering=vessel()
			brother.rotation.y=-.517
			offering.position=brother.to_global(Vector3(.0,1.143,.412))
			tell("orders","receive")
		"aftermath_request":
			kingsband()
			citizens_gifts()
			tell("gifts","news")

func kingsband() -> void:
	if royal:return
	var g:=G.new()
	for j in 6:
		var p:=Vector3(.0,.204+.026*j,-.017)
		var r:=.093-.011*j
		g.rod(p,p+Vector3.UP*.029,r,r-.011,GOLDEN if j%2==0 else Color("25816f"),15)
	g.oval(Vector3(.0,.369,-.017),Vector3(.026,.037,.026),GOLDEN,8)
	royal=g.finish(heir.portrait)
	royal.name="CrownOfLanka"

func citizens_gifts() -> void:
	plate=kit.bowl(stage,heir.position,false)
	for i in 9:
		var u:=TAU*i/9.
		kit.bead(plate,Vector3(.133*cos(u),.174,.133*sin(u)),Vector3(.101,.088,.112),"db8b35" if i%2 else "b14731")
	for i in 3:kit.blossom(plate,Vector3(.071*(i-1),.221,.0))

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	super.face(id,focus,dt,gesture,weight,mood)
	if id=="vibhishana":
		if seated:w.props.family.body(heir).lower(1.,.071,false,true)
		if plate:
			plate.position=heir.to_global(Vector3(.0,1.077,.443))
			hands.carry(heir,plate.position,.219,.962,.301)
	if id=="lakshmana" and mode=="aftermath_vessel" and state=="dialogue":
		cup(brother,brother.to_global(Vector3(.0,1.128,.447)))

func arrive(phase:String) -> void:
	match phase:
		"charioteer":go("rama",MATALI+Vector3(1.263,.0,-.276),"Approach")
		"ride":origin=rider.position
		"receive":go("hanuman",brother.position+Vector3(-.611,.0,1.092),"Receive")
		"exchange":origin=offering.position
		"shore":go("hanuman",SEA.HIGH+Vector3(.0,.917,1.728),"To the sea")
		"fill":origin=offering.position
		"back":go("hanuman",SEA.HIGH+LAND,"Return")
		"throne":go("lakshmana",TABLE+Vector3.UP*.724,"Approach")
		"pour":
			flow.show()
			origin=offering.position
		"news":go("hanuman",RAMA+Vector3(.0,.0,1.321),"Hear Rama")

func farewell(dt:float,axis:Vector2) -> void:
	if state=="charioteer":
		var done:=walk_to(dt,axis,.421,2.166)
		face("matali",eye("rama"),dt)
		lens(MATALI+Vector3(3.153,2.249,3.697),MATALI+Vector3(.712,1.147,.0),47.,dt)
		if done:tell("car","ride")
		return
	var u:=smoothstep(.0,1.012,time)
	var v:=smoothstep(.971,5.163,time)
	var path:=CHARIOT+Vector3(-7.613*v,23.*v*v+1.92*v,18.491*v)
	car.run_to(path,-v*.51,age,dt)
	rider.position=origin.lerp(path+Vector3.UP*.04,u)+Vector3.UP*1.013*u*(1.-u)
	face("matali",path+Vector3.BACK*6.,dt)
	face("rama",eye("matali"),dt)
	var p:=CHARIOT.lerp(path,.82)
	lens(CHARIOT+Vector3(-4.317,2.731,-3.681),p+Vector3.UP,51.,dt)
	if time>=5.222:
		w.chosen.x_chariot_returned=true
		w.tasks.complete()

func exchange(dt:float,axis:Vector2) -> void:
	face("lakshmana",lead.eye_position(),dt)
	if state=="receive":
		var done:=walk_to(dt,axis,.612,3.283)
		cup(brother,brother.to_global(Vector3(.0,1.113,.437)))
		if done:enter("exchange")
	else:
		var u:=smoothstep(.0,1.313,time)
		lead.play(time,dt,"bow",eye("lakshmana"),.361)
		var p:Vector3=origin.lerp(lead.to_global(Vector3(.0,1.113,.442)),u)
		cup(brother,p,1.-smoothstep(.594,.943,u))
		cup(lead,p,smoothstep(.081,.71,u))
		if u>=1.:w.tasks.complete()
	lens(brother.position+Vector3(-3.336,2.486,3.514),brother.position+Vector3(.0,1.241,.423),48.,dt)

func bank(dt:float,axis:Vector2) -> void:
	sea.move(age,.0,lead.position-SEA.HIGH,.86)
	if state=="fill":
		var u:=sin(PI*minf(1.,time/2.344))
		lead.play(age,dt,"crouch",SEA.HIGH,.576+.424*u)
		offering.rotation.x=-1.315*u
		var point:Vector3=lead.position+Vector3(.0,.945-u*1.11,-.481-.441*u)
		cup(lead,point)
		if time>=2.351:
			w.chosen.x_seawater=true
			enter("back",false)
	else:
		var done:=walk_to(dt,axis,.429,3.131,Rect2(-4.716,1.347,9.432,6.242))
		cup(lead,lead.to_global(Vector3(.0,1.066,.481)))
		if done:
			if state=="back":w.tasks.complete()
			else:enter("fill")
	face("sugriva",lead.eye_position(),dt)
	var p:Vector3=lead.position
	lens(p+Vector3(-3.274,2.231,3.447),p+Vector3.UP*.746,49.,dt)

func court(dt:float,axis:Vector2) -> void:
	face("vibhishana",eye("lakshmana"),dt)
	face("hanuman",eye("vibhishana"),dt,"bow",.261)
	face("sugriva",eye("vibhishana"),dt)
	if state=="throne":
		var done:=walk_to(dt,axis,.537,2.902,Rect2(-4.1,-23.14,8.2,19.696))
		brother.position.y=.724*smoothstep(18.36,19.664,-brother.position.z)
		cup(brother,brother.to_global(Vector3(.0,1.125,.374)))
		lens(brother.position+Vector3(1.683,2.274,4.064),brother.position.lerp(THRONE,.512)+Vector3.UP*1.221,42.,dt)
		if done:
			brother.position=TABLE+Vector3.UP*.724
			enter("pour")
		return
	face("lakshmana",eye("vibhishana"),dt)
	var u:=smoothstep(.0,1.24,time)
	var v:=smoothstep(2.224,3.559,time)
	var lifted:=u-v
	var high:Vector3=heir.position+Vector3(.457,1.94,.147)
	var p:=origin.lerp(high,lifted)
	offering.rotation.z=1.842*lifted
	cup(brother,p)
	for i in spray.size():
		var f:=fposmod(time*2.163+.187*i,1.)
		spray[i].position=p+Vector3(-.147-.314*f,-.053-.437*f*f,.021*cos(i*5.214))
		spray[i].visible=lifted>.829
	lens(THRONE+Vector3(1.416,1.924,3.814),THRONE+Vector3(.261,1.287,.0),39.,dt)
	if v>=1.:
		flow.hide()
		offering.position=TABLE+Vector3(.442,.883,.0)
		offering.rotation.z=.0
		kingsband()
		w.chosen.x_installed=true
		tell("crown","finish")

func step(dt:float,axis:Vector2) -> void:
	match state:
		"charioteer","ride":farewell(dt,axis)
		"receive","exchange":exchange(dt,axis)
		"shore","fill","back":bank(dt,axis)
		"throne","pour":court(dt,axis)
		"news":
			var done:=walk_to(dt,axis,.516,2.931)
			face("rama",lead.eye_position(),dt)
			face("vibhishana",lead.eye_position(),dt)
			pace_camera(dt)
			if done:
				listener="hanuman"
				w.chosen.x_grove_leave=true
				tell("news","finish")

func verb() -> String:return step_name if mark.is_finite() else ""

func hint() -> String:
	match state:
		"charioteer":return "Walk with Rama to Matali’s chariot."
		"receive":return "Take the golden vessel from Lakshmana."
		"shore":return "Bring the pot to the water’s edge."
		"back":return "Return to Sugriva with the water."
		"throne":return "As Lakshmana, carry the water to the throne."
		"news":return "Approach Rama for word of Sita."
	return ""

func leave() -> void:
	if royal:royal.queue_free()
	super.leave()
