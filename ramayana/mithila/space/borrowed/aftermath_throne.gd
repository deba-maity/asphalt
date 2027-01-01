extends "res://mithila/space/borrowed/aftermath_stage.gd"
const LAND:=Vector3(.0,.917,6.113)
const THRONE:=COURT.SEAT+Vector3.FORWARD*.786
const TABLE:=THRONE+Vector3(.783,.0,.524)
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
		lead.position=on_sand(SEA.HIGH+LAND)
		friend_king=friend("sugriva",on_sand(lead.position+Vector3(1.816,.0,.0)),-1.651)
		offering=vessel()
		offering.position=lead.position+Vector3(.0,1.143,-.412)
		listener="hanuman"
		tell("shore","shore")
		return
	if mode=="aftermath_crown":
		courtyard=COURT.hall(stage,w.district.scenery,true)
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
	# Vibhishana already wears a worked circlet. Fit the royal lotus
	# into that circlet, with fine gold ribs over the dark green enamel.
	var base:=Vector3(.0,.194,-.017)
	var jade:=Color("145451")
	var light:=Color("ffd68a")
	g.oval(base,Vector3(.091,.083,.09),jade,16)
	for j in 16:
		var angle:=TAU*j/16.
		var edge:=Vector3(sin(angle),.0,cos(angle))
		var leaf:=base+edge*.089
		var inner:=base+edge*.063+Vector3.UP*.06
		g.rod(leaf,inner,.006,.004,GOLDEN,6)
		g.rod(inner,base+Vector3.UP*.092,.004,.003,light,6)
		if j%2==0:
			var bead:=base+edge*.084+Vector3.UP*.038
			g.oval(bead,Vector3(.01,.017,.01),GOLDEN,6)
			g.oval(bead+edge*.005,Vector3(.007,.012,.007),Color("31a59b"),6)
	g.rod(base+Vector3.UP*.071,base+Vector3.UP*.103,.035,.018,GOLDEN,16)
	g.oval(base+Vector3.UP*.106,Vector3(.013,.019,.013),light,8)
	royal=g.finish(heir.portrait)
	royal.name="CrownOfLanka"

func citizens_gifts() -> void:
	plate=kit.bowl(stage,heir.position,false)
	for i in 9:
		var u:=TAU*i/9.
		kit.bead(plate,Vector3(.133*cos(u),.174,.133*sin(u)),Vector3(.101,.088,.112),"db8b35" if i%2 else "b14731")
	for i in 3:kit.blossom(plate,Vector3(.071*(i-1),.221,.0))

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if seated and id=="vibhishana":focus=eye("lakshmana")
	if seated and id=="lakshmana":focus=eye("vibhishana")
	super.face(id,focus,dt,gesture,weight,mood)
	if id=="vibhishana":
		if seated:
			heir.rotation.y=clampf(wrapf(heir.rotation.y,-PI,PI),-.21,.236)
			var seated_body=w.props.family.body(heir)
			seated_body.lower(1.,.071,false,true)
			# Lift his gaze as the water stops. The usual standing eyeline
			# is too low after the pelvis has settled onto the cushion.
			var listen:=1. if state=="dialogue" else smoothstep(2.226,3.551,time) if state=="pour" else .0
			if listen>.0:
				var local:Vector3=heir.global_basis.inverse()*(focus-eye(id))
				var yaw:=clampf(atan2(local.x,local.z),-.63,.63)
				var pitch:=clampf(-atan2(local.y,Vector2(local.x,local.z).length()),-.324,.19)
				for joint in ["neck_01","Head"]:
					var turn:=.46 if joint=="neck_01" else 1.
					var aim:=Basis(Vector3.UP,yaw*turn)*Basis(Vector3.RIGHT,pitch*turn)
					seated_body.rotation(joint,aim*seated_body.rest[joint].basis,listen*.859)
			var reach:Basis=heir.global_basis.orthonormalized()
			for side:float in [-1.,1.]:
				var palm:Vector3=heir.to_global(Vector3(side*.181,.646,.316))
				var pole:=reach*Vector3(side*.713,-.691,-.531)
				hands.slot(heir,side>.0).target(palm,-reach.y,reach.z-reach.y*.278,1.,.19,pole)
		if plate:
			plate.position=heir.to_global(Vector3(.0,1.077,.443))
			hands.carry(heir,plate.position,.219,.962,.301)
	if id=="lakshmana" and state=="dialogue":
		if mode=="aftermath_vessel":cup(brother,brother.to_global(Vector3(.0,1.128,.447)))
		elif seated:anoint(.0)

func shot(role:String,_other:String,dt:float) -> bool:
	if not seated:return false
	# Keep both reverses on the open side of the throne. A camera
	# behind the seated listener would pass straight through its finial.
	var near_king:=role=="vibhishana"
	var from:=Vector3(.324,1.561,2.262) if near_king else Vector3(-1.176,1.521,1.912)
	var focus:=Vector3(.187,1.207,.088) if near_king else Vector3(.582,1.371,.328)
	lens(THRONE+from,THRONE+focus,34.,dt)
	return true

func arrive(phase:String) -> void:
	match phase:
		"charioteer":go("rama",MATALI+Vector3(1.263,.0,-.276),"Approach")
		"ride":origin=rider.position
		"receive":go("hanuman",brother.position+Vector3(-.611,.0,1.092),"Receive")
		"exchange":origin=offering.position
		"shore":go("hanuman",SEA.HIGH+Vector3(.0,.917,1.728),"To the sea")
		"fill":origin=offering.position
		"back":go("hanuman",SEA.HIGH+LAND,"Return")
		"throne":go("lakshmana",TABLE,"Approach")
		"pour":
			flow.show()
			origin=brother.position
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

# Turn and lift in Lakshmana's own frame. Tilt the vessel around the
# line between his hands, then start the water at the moving lip.
func anoint(lifted:float) -> void:
	var up:=Vector3.UP
	var forward:Vector3=brother.global_basis.z.normalized()
	var low:Vector3=brother.to_global(Vector3(.0,1.125,.418))
	var high:Vector3=heir.position+Vector3(.031,1.661,.117)-forward*.35
	var centre:Vector3=hands.balance(brother,low.lerp(high,lifted),.153)
	var tilt:=smoothstep(.39,.99,lifted)*1.897
	offering.basis=Basis(brother.global_basis.x.normalized(),tilt)
	offering.position=centre
	hands.carry(brother,centre,.153,1.,.593)
	var lip:=centre+offering.basis*(up*.18+forward*.067)
	var drop:Vector3=heir.position+Vector3(.018,1.419,.091)
	for i in spray.size():
		var f:=fposmod(time*2.163+.187*i,1.)
		spray[i].position=lip.lerp(drop,f)+up*(.163*f*(1.-f))
		spray[i].visible=lifted>.922

func court(dt:float,axis:Vector2) -> void:
	face("vibhishana",eye("lakshmana"),dt)
	face("hanuman",eye("vibhishana"),dt,"bow",.261)
	face("sugriva",eye("vibhishana"),dt)
	if state=="throne":
		var done:=walk_to(dt,axis,.537,2.902,Rect2(-4.1,-23.14,8.2,19.696))
		brother.position.y=.724*smoothstep(18.36,19.664,-brother.position.z)
		anoint(.0)
		lens(brother.position+Vector3(1.683,2.274,4.064),brother.position.lerp(THRONE,.512)+Vector3.UP*1.221,42.,dt)
		if done:enter("pour")
		return
	brother.position=origin.lerp(TABLE,smoothstep(.0,.471,time))
	face("lakshmana",eye("vibhishana"),dt)
	var u:=smoothstep(.404,1.434,time)
	var v:=smoothstep(2.224,3.559,time)
	anoint(u-v)
	lens(THRONE+Vector3(-.713,1.812,3.452),THRONE+Vector3(.38,1.202,.141),37.,dt)
	if v>=1.:
		flow.hide()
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
