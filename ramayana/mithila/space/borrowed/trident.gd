extends "res://mithila/space/borrowed/rains.gd"

const TEAM=preload("res://mithila/space/borrowed/yoked.gd")
const KIT=preload("res://mithila/space/borrowed/signwork.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const CLOTHES=preload("res://mithila/space/borrowed/court_costume.gd")
const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
const COIL=preload("res://mithila/space/borrowed/night.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const WAR=preload("res://mithila/space/borrowed/warcourt.gd")
const ORDER:={"wings":[0,2,1,0,1,2],"iron":[1,0,2,1],"reins":[0,2,2,0,1,0],"wheel":[2,1,0,2,0,1],"storm":[0,1,2,1,2,0,2,0],"mace":[1,0,2,1,0,1]}
const MEANING:={
	"wings":"Sweep each coil clear as it enters the gold band.",
	"iron":"Turn aside the shafts. Cast Indra’s spear at the iron point.",
	"reins":"Protect the bridles. Block on the side named by Matali.",
	"wheel":"Meet the spinning weapons as they cross the rim.",
	"storm":"Guard against the first shaft of each flight.",
	"mace":"Keep iron away from the team. Deflect the falling mace."}
const CALLS:=["Left","Centre","Right"]
const AMBER:=Color("ffc247")
const RED:=Color("933f31")
const IRON:=Color("555061")
const EDGE:=Color("ded5b6")
var kit:=KIT.new()
var king:=KING.new()
var outfit:=CLOTHES.new()
var bird:=BIRD.new()
var ours:=TEAM.new()
var theirs:=TEAM.new()
var matali
var driver
var rama
var ravana
var wheel:Node3D
var glow:MeshInstance3D
var head:Node3D
var counter:Node3D
var loose:Node3D
var bolts:=[]
var visits:=[]
var labels:=[]
var durations:=[]
var lengths:=[]
var origins:=[]
var goals:=[]
var ribbons:=[]
var pieces:=[]
var lights:=[]
var order:=[]
var step:=0
var target:=1
var beam:=.0
var timing:=.0
var age:=.0
var rise:=.0
var charge:=.0
var flight:=.0
var span:=.0
var window:=.0
var cast_at:=.0
var shield:=Vector3.ZERO
var cast_origin:=Vector3.ZERO
var intersection:=Vector3.ZERO
var start:=Vector3.ZERO
var destination:=Vector3.ZERO
var path:=Vector3.ZERO
var new_shot:=true
var thrown:=false
var hit:=false
var good:=false
var ready:=false
var attempted:=false
var turning:=.0
var bow_time:=.0
var choice:=-1
var streak:=0
var faults:=0
var trials:=0
var cooldown:=.0
var tip:=""
var temp:=.0
var index_in:=-1
var final_spear:=false
var approach:=Vector3.ZERO
var fraction:=.0
var from_side:=.0
var incoming:Node3D
var physical:=false

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	order=ORDER[mode].duplicate()
	if w.chosen.get("x_racing")=="east":order.reverse()
	YARD.rampart(stage)
	WAR.lines(stage,WAR.Layout.TEAMS)
	ours.hitch(w,base+Vector3(.0,.215,.541),.0,true)
	theirs.hitch(w,base+Vector3(-.312,.198,-17.314),PI,false)
	if mode in ["storm","mace","wheel"]:theirs.damage("flag")
	gather("rama",Vector3(.271,.213,.514))
	gather("prince",Vector3(-.397,.211,.0))
	gather("warden",Vector3(.0,.221,-17.171))
	gather("sumantra",Vector3(.672,.211,-17.627))
	rama=standing.rama
	ravana=standing.warden
	driver=standing.sumantra
	matali=standing.prince
	king.build(ravana)
	outfit.fit(matali,"aksha")
	if mode=="wings":
		bird.build(stage,"")
		bird.root.scale=Vector3.ONE*.941
		var gold:=StandardMaterial3D.new()
		gold.albedo_color=Color("e6ac3a")
		gold.metallic=.31
		if not bird.plumage.fitted:
			for part in bird.wings:part.material_override=gold
		for i in 3:bolts.append(COIL.snake(stage,false))
	elif mode=="wheel" or mode=="mace":
		for j in 3:bolts.append(flying_iron(mode=="wheel"))
	else:
		for j in 3:bolts.append(make_dart(false,1.13 if mode=="storm" else .872))
	counter=make_dart(true,1.717 if mode=="iron" else 1.048)
	if mode=="iron":head=make_dart(false,2.168)
	glow=kit.bead(stage,base,Vector3(.126,.126,.126),"ffd877")
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("fff8be")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.material_override=mat
	for i in 19:
		var piece:=kit.bead(stage,base,Vector3(.041,.039,.137),"b07534" if i%2 else "e4c266")
		piece.hide()
		pieces.append(piece)
	for i in 3:
		var hoop:=G.new()
		for j in 16:
			var a:=j*PI/8.
			var b:=(j+1)*PI/8.
			var v:=Vector3(cos(a),sin(a),.0)
			var u:=Vector3(cos(b),sin(b),.0)
			hoop.rod(v,u,.029,.026,AMBER if j%2 else EDGE,4)
		lights.append(hoop.finish(stage))
	selection=1
	new_wave()

func make_dart(heaven:bool,scale_factor:float) -> Node3D:
	var g:=G.new()
	var wood:=AMBER if heaven else RED
	var blade:=Color("fff1ac") if heaven else Color("aa9a7c")
	g.rod(Vector3.FORWARD*1.24,Vector3.BACK*.346,.034,.029,wood,7)
	g.rod(Vector3.BACK*.231,Vector3.BACK*.872,.127,.014,blade,7)
	g.rod(Vector3.FORWARD*1.187,Vector3.FORWARD*.901,.061,.063,blade,6)
	if scale_factor>1.41:
		for k in 2:
			var x:=-.197 if not k else .197
			var p:=Vector3(x,.0,.311)
			g.rod(Vector3.BACK*.112,p,.054,.043,wood,6)
			g.rod(p,Vector3(x,.0,.681),.079,.011,blade,6)
	var item:=g.finish(stage)
	item.scale=Vector3.ONE*scale_factor
	return item

func flying_iron(disc:bool) -> Node3D:
	var form:=G.new()
	if disc:
		for i in 18:
			var a:=TAU/18.*i
			var b:=TAU/18.*(i+1)
			var p:=Vector3(sin(a),cos(a),.0)
			var q:=Vector3(sin(b),cos(b),.0)
			form.rod(p*.712,q*.712,.074,.089,IRON,6)
			form.rod((p+q)*.354,p*.872,.079,.014,EDGE,5)
			if i%3==0:form.rod(p*.716,Vector3.ZERO,.044,.068,AMBER,6)
	else:
		form.rod(Vector3.DOWN*1.181,Vector3.UP*.341,.063,.061,RED,8)
		form.oval(Vector3.UP*.318,Vector3(.461,.481,.46),IRON,10)
		for i in 10:
			var p:=Vector3(sin(TAU*i/10.),.0,cos(TAU*i/10.))
			form.rod(Vector3.UP*.34+p*.41,Vector3.UP*.34+p*.647,.069,.011,AMBER,5)
	return form.finish(stage)

func new_wave() -> void:
	timing=.0
	age=.0
	fraction=.0
	flight=.0
	attempted=false
	good=false
	new_shot=true
	thrown=false
	hit=false
	start=Vector3.ZERO
	ready=false
	target=order[step]
	tip=""
	temp=.0
	cooldown=.0
	counter.hide()
	glow.hide()
	if head:head.hide()
	final_spear=mode=="iron" and step==order.size()-1
	span=2.834-.097*step+.443*minf(trials,3)+(.86 if final_spear else .0)
	charge=1.071+.121*(step%2)
	cast_at=.351 if mode=="storm" else .437
	window=.782 if mode=="mace" else .817
	if trials>=2:
		cast_at=.224
		window=.961
	if trials>1:selection=target
	for piece in pieces:piece.hide()
	for v in bolts:v.hide()
	if mode=="wings":bird.root.hide()
	if mode in ["wheel","mace"] and step%2:from_side=-1.
	else:from_side=1.

func pose(dt:float,axis:Vector2) -> void:
	king.restore()
	hands.restore()
	temp=maxf(.0,temp-dt)
	cooldown=maxf(.0,cooldown-dt)
	turning=maxf(.0,turning-dt)
	age+=dt
	if absf(axis.x)<.27:swayed=false
	elif absf(axis.x)>.465 and not swayed:
		swayed=true
		selection=wrapi(selection+int(signf(axis.x)),0,3)
	var yaw:=sin(elapsed*.547)*.168
	ours.drive(base+Vector3(.0,.219,.541),yaw,elapsed,dt)
	theirs.drive(base+Vector3(4.191*sin(elapsed*.47),.193,-17.312),PI-.483*cos(elapsed*.47),elapsed,dt)
	rama.position=ours.mount_point(0)
	matali.position=ours.mount_point(1)
	ravana.position=theirs.mount_point(0)
	driver.position=theirs.mount_point(1)
	rama.rotation.y=PI-(selection-1)*.381
	matali.rotation.y=PI+yaw
	ravana.rotation.y=atan2(rama.position.x-ravana.position.x,rama.position.z-ravana.position.z)
	driver.rotation.y=theirs.node.rotation.y+PI
	var aim_point:=base+Vector3((selection-1)*2.881,1.986,-5.417)
	rama.acting("promise/Indicate" if attempted or ready else rama.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",aim_point,true)
	matali.acting(matali.rest_clip,dt,elapsed,w.clock,{},.0,"warn",ravana.position+Vector3.UP,true)
	ravana.acting("promise/Indicate" if age<charge+.461 else ravana.rest_clip,dt,elapsed,w.clock,{},.0,"warn",rama.position+Vector3.UP,true)
	driver.acting(driver.rest_clip,dt,elapsed,w.clock,{},.0,"warn",matali.position+Vector3.UP,true)
	king.pose(elapsed)
	ours.driver=matali.palm(false)
	theirs.driver=driver.palm(true)
	incoming=head if final_spear else bolts[target]
	if not thrown:
		incoming.show()
		incoming.position=ravana.palm(false)
		incoming.rotation.x=-1.167
		if age>=charge:
			thrown=true
			start=ravana.palm(false)
			destination=base+Vector3((target-1)*1.14,1.23,-3.973 if mode=="reins" else -.411)
			w.impact("swing",-9.,.841+step*.074)
	if thrown and not hit:approach_wave(dt)
	if attempted:send_back(dt)
	if end_of_story:return
	for i in 3:
		var hoop=lights[i]
		hoop.position=in_air(.627,i)
		hoop.visible=thrown and (selection==i or i==target) and not hit
		hoop.scale=Vector3.ONE*(1.136 if i==selection else .82)
	var focus:Vector3=base+Vector3((selection-1)*.837,2.416,-7.81)
	if hit:focus=focus.lerp(intersection,.273)
	frame(base+Vector3(.87,3.39,4.573),focus,57.,dt)

func in_air(u:float,i:int) -> Vector3:
	var row:float=i-1
	var p:=start.lerp(destination,u)
	var h:=1.883
	if mode=="wheel" or mode=="mace":h=3.241
	var side:float=2.971*row
	if i==target:side-=row*1.14
	var push:float=from_side*.532*sin(PI*u*2.) if mode in ["mace","wheel","wings"] else .0
	p.y+=h*sin(PI*u)
	p.x+=side*sin(PI*u)+push
	if i!=target:p.x+=u*((i-target)*1.14)
	return p

func approach_wave(dt:float) -> void:
	timing+=dt
	if trials>2 and not attempted:timing=minf(timing,span*.613)
	fraction=clampf(timing/span,.0,1.)
	ready=fraction>cast_at and fraction<window and not attempted
	for i in 3:
		var item:Node3D=incoming if i==target else bolts[i]
		if mode=="wings":COIL.sway(item,elapsed+.39*i)
		item.visible=i==target or mode in ["wings","storm","reins"]
		var k:=maxf(.0,fraction-(.14 if i!=target else .0))
		item.position=in_air(k,i)
		item.rotation=Vector3(-.28*cos(k*PI),.0,elapsed*1.73)
		if mode in ["wheel","mace"]:item.rotation.z=timing*7.857
		elif mode=="wings":item.rotation.y=.682*sin(k*7.439+i)
	glow.visible=true
	glow.position=incoming.position+Vector3.UP*.318
	if not attempted and fraction>=1.:
		trials+=1
		faults+=1
		w.impact("iron",-14.,.817)
		new_wave()
		tip="Wait for the weapon to reach the ring."
		temp=2.74

func send_back(dt:float) -> void:
	flight+=dt
	var t:=clampf(flight/.372,.0,1.)
	var p:=cast_origin.lerp(intersection,t)+Vector3.UP*.673*sin(PI*t)
	if mode=="wings":
		bird.root.show()
		bird.root.position=p
		bird.flight(flight,flight*9.461,.93,.074,intersection+Vector3.FORWARD*2.,.137)
	else:
		counter.show()
		counter.position=p
		var aim:Vector3=(intersection-cast_origin).normalized()
		counter.quaternion=Quaternion(Vector3.BACK,aim)
	if t<1.:return
	if not hit:
		hit=true
		incoming.hide()
		glow.hide()
		counter.hide()
		w.impact("wings" if mode=="wings" else "splinter",-9.,1.146)
		for j in 3:
			if j!=target:bolts[j].hide()
	var after:=flight-.372
	if mode=="wings":
		bird.root.position=intersection+Vector3((target-1)*1.967,3.72,-3.273)*after
		bird.flight(flight,flight*9.47,.917,(target-1)*.316,ravana.position,.113)
	else:counter.hide()
	for i in pieces.size():
		var debris=pieces[i]
		debris.visible=true
		debris.position=intersection+Vector3(sin(i*3.1417+1.184)*3.81,2.791+.321*(i%7),cos(i*7.128)*4.911)*after+Vector3.DOWN*7.456*after*after
		debris.rotation=Vector3(i*after*1.39,-after*4.617,i*7.181)
	if after>(1.116 if final_spear else .843):
		step+=1
		trials=0
		if step>=order.size():
			w.chosen["x_cast_"+mode]=faults
			finish()
		else:new_wave()

func decide() -> void:
	if attempted or cooldown>.0:return
	if selection!=target or not ready:
		cooldown=.256
		temp=1.618
		tip="Turn to the "+CALLS[target].to_lower()+"." if selection!=target else "Wait for the gold band."
		return
	attempted=true
	ready=false
	temp=.0
	flight=.0
	cast_origin=rama.palm(false)
	intersection=in_air(minf(.947,fraction+.372/span),target)
	w.impact("wings" if mode=="wings" else "swing",-11.,1.058)

func point(p:Vector2) -> void:
	if not attempted:selection=clampi(int(3.*p.x/w.size.x),0,2)
	act()

func alternate() -> void:
	if not attempted:selection=(selection+1)%3

func secondary() -> String:return "Turn" if not attempted else ""

func advice() -> String:return MEANING[mode]

func prompt() -> String:
	if attempted:return ""
	if not ready:return "Wait"
	if mode=="wings":return "Sweep"
	if final_spear:return "Cast spear"
	return "Deflect"

func draw(g) -> void:
	if step>=order.size():return
	var mid:Vector2=g.size*.5
	for i in 3:
		var p:=Vector2(g.size.x*(i+.5)/3.,g.size.y*.641)
		var rect:=Rect2(p-Vector2(84.,24.),Vector2(168.,48.))
		g.draw_rect(rect,Color("754222e5") if i==target else Color("161b19ce"))
		if selection==i:g.draw_rect(rect,g.GOLD,false,2.)
		g.text_ink(CALLS[i],p+Vector2(.0,7.),22,g.GOLD if i==selection else g.CREAM,148.,true)
	var at:=Vector2(mid.x-191.,g.size.y*.724)
	g.draw_rect(Rect2(at,Vector2(382.,9.)),Color("151915d4"))
	g.draw_rect(Rect2(at+Vector2(382.*cast_at,.0),Vector2(382.*(window-cast_at),9.)),Color("d39849"))
	g.draw_rect(Rect2(at+Vector2(375.*fraction,-6.),Vector2(7.,21.)),g.CREAM)
	for i in order.size():g.diamond(at+Vector2(191.+22.*(i-(order.size()-1)*.5),53.),6.,g.GOLD if i<step or attempted and i==step else g.CREAM)
	if ready and not attempted:g.text_ink(prompt()+" now",at+Vector2(191.,-23.),22,g.GOLD,311.,true)
	elif temp>.0:g.text_ink(tip,at+Vector2(191.,-22.),21,g.CREAM,627.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.step=step
	data.thrown=thrown
	data.ready=ready
	data.attempted=attempted
	data.target=target
	data.selection=selection
	data.fraction=fraction
	data.faults=faults

func in_play() -> bool:return attempted or trials<2

func end() -> void:
	king.end()
	outfit.end()
	if mode=="wings":bird.end()
	super.end()
