extends RefCounted

# The outbound route follows a river or a spine of gold rock. Coming back,
# the mass over Hanuman's palm lags a turn. Keeping it level matters more
# than touching a point in the air. A missed saddle circles only that saddle.
const RANGE=preload("res://mithila/space/borrowed/summit_range.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const LEG:=28.
const FLIGHTS:=["water","upland","balance","gale","descent","storm","voices","cloud","landing"]
const BURDEN:=["balance","gale","descent","voices","cloud","landing"]
const CALLS:=[
	["Angada","I can see you. Our torches stand in pairs."],
	["Jambavan","Find the single light above the trees."],
	["Sushena","Bring the mountain to the three lights."],
	["Nila","Follow the pair on the bank. The path is clear."],
	["Sushena","One light by the camp. Over here!"]]
const SIGNALS:=[2,1,3,2,1]
const LEVEL:={
	"water":[[.0,6.],[-2.2,7.],[.74,9.],[3.6,9.2],[1.4,7.1],[-1.1,7.7],[-2.5,10.4],[.39,12.4]],
	"upland":[[-1.6,8.1],[-5.6,9.28],[-3.8,10.],[.62,8.83],[3.41,6.33],[5.85,8.86],[3.94,10.71],[1.87,9.91],[-1.913,8.46],[-5.16,6.57],[-3.4,8.71],[-.31,11.93]],
	"balance":[[.76,11.4],[-2.11,9.71],[-4.31,8.84],[-1.8,7.6],[1.74,6.44],[3.82,8.76],[1.1,10.6],[-1.24,10.2]],
	"gale":[[1.0,9.3],[3.94,11.1],[4.2,10.3],[1.32,8.52],[-2.62,7.38],[-4.5,9.14],[-1.13,10.11],[2.29,8.76],[3.54,6.99],[1.22,8.49]],
	"descent":[[-2.41,9.22],[-3.3,7.38],[.32,5.91],[2.16,5.29],[.0,3.67]],
	"storm":[[2.61,8.23],[5.35,10.77],[2.32,12.49],[-1.21,10.07],[-4.43,9.18],[-6.,7.86],[-2.99,6.13],[1.38,8.73],[4.87,10.93],[1.68,11.39],[-2.61,12.89],[-.29,13.718]],
	"voices":[[-2.89,11.43],[1.39,10.53],[3.27,9.77],[-1.12,8.77],[-4.68,7.94],[-2.39,8.44],[.52,10.07],[3.74,11.32],[1.93,9.36],[-2.13,8.46]],
	"cloud":[[1.16,8.41],[4.4,10.52],[2.23,11.88],[-1.16,12.16],[-4.91,10.91],[-3.651,8.12],[-.146,6.23],[3.046,7.227],[.1,8.49]],
	"landing":[[-1.461,8.44],[1.08,7.32],[3.27,6.171],[.361,5.05],[-1.329,4.372],[.0,3.67]]}
var w
var stage:=RANGE.new()
var key:=""
var hero
var state:=""
var age:=.0
var t:=.0
var previous:=""
var below:=false
var sea:=false
var laden:=false
var mist:=false
var route:Array=[]
var track:Array[Vector2]=[]
var index:=0
var calls:=0
var missed:=0
var retries:=0
var guidance:=false
var held:=false
var choices:=0
var answer:=0
var actual:=0
var west:=false
var speed:=.0
var position:=Vector2(.0,8.99)
var target:=Vector2.ZERO
var drive:=Vector2.ZERO
var tap:=Vector2.ZERO
var hold:=.0
var lean:=.0
var angular:=.0
var danger:=.0
var gust:=.0
var run:=.0
var offset:=.0
var extent:=.0
var cover:=.0
var message:=.0
var peaks:Array[Node3D]=[]
var banks:Array[Node3D]=[]
var grounds:Array[Node3D]=[]
var beacons:Array[Node3D]=[]
var shore:Node3D
var land:=Vector3.ZERO
var contact:=Vector3.ZERO
var pulse:=.0
var gap:=.0
var steering:=.0

func begin(journey,which:String,second:bool) -> void:
	w=journey
	key=which
	laden=key in BURDEN
	sea=key in ["water","descent","cloud","landing"]
	mist=key in ["storm","cloud"]
	below=w.chosen.get("ix_ascent","river")=="river"
	west=w.chosen.get("x_pass","east")=="west"
	stage.setup(w,.713 if second else .924,sea)
	hero=stage.hero
	hero.rotation.y=PI
	route=LEVEL[key]
	for i in route.size():
		var spot:=Vector2(route[i][0],route[i][1])
		if key=="upland" and not below:spot=Vector2(-spot.x,spot.y+2.916)
		if key=="storm" and west:spot.x=-spot.x
		track.append(spot)
	track.append(track[-1])
	track.append(track[-1])
	position=track[0]+Vector2(.918,.437)
	target=track[0]
	build_path()
	if key in ["descent","landing"]:
		stage.sky.ridges()
		stage.sky.peak.rotation.y=PI
	if key in ["voices","cloud","landing"]:create_beacons()
	enter("begin")
	frame(.0)

func build_path() -> void:
	for index_strip in 4:
		var group:=Node3D.new()
		stage.root.add_child(group)
		var landform:=G.new()
		for s:float in [-1.,1.]:
			for j in 3:
				var h:=7.32+(j%2)*5.317+2.179*cos(index_strip*2.163+j*1.147)
				var at:=Vector3(s*(18.473+2.22*sin(index_strip*1.317+j*3.171)),-6.271,-14.+j*11.293)
				if sea:
					if j==2 and (index_strip%2==1)==(s>.0):stage.sky.island(landform,at,8.33,h*.719)
					continue
				var cap:=RANGE.SNOW if key in ["balance","storm","voices"] else RANGE.MOSS if below else RANGE.GOLD
				var spine:=at+Vector3(s*13.3,-3.,3.31*cos(j*3.64+index_strip))
				RANGE.mountain(landform,spine,15.83,22.7+9.22*cos(5.33*j+index_strip*1.9+s),(index_strip*7+j+13)%30,cap)
				RANGE.mountain(landform,at,9.85,h+8.297+2.1*sin(s*1.79+2.41*j),(index_strip*3+j)%30,cap)
				if j==0:
					for k in 4:
						var spot:=at+Vector3(-s*5.472,5.86,1.847*k)
						RANGE.pine(landform,spot,2.937+.317*k,mist)
		if not sea:
			var a:=Vector3(-24.,-1.169,-17.583)
			var b:=Vector3(24.,-1.169,-17.583)
			var width:=Vector3.BACK*36.112
			var pigment:=RANGE.MOSS if key=="upland" else RANGE.ROCK
			landform.section(a,b,b+width,a+width,pigment.darkened(.43),pigment)
			if below and key=="upland":
				var bank:=Vector3(-2.638,-.68,-17.618)
				var across:=Vector3(2.638,-.68,-17.618)
				landform.section(bank,across,across+width,bank+width,Color("479791"),Color("a3bfbb"))
		elif key=="water":
			for j in 11:
				var base:=Vector3(.0,-.312,-14.1+j*2.76)
				landform.rod(base-Vector3.RIGHT*2.17,base+Vector3.RIGHT*2.17,1.263,1.199,RANGE.ROCK,6)
				for s:float in [-1.,1.]:
					var peg:=base+Vector3(s*1.81,1.06,.0)
					landform.rod(peg,peg+Vector3.UP*.842,.063,.071,RANGE.GOLD,6)
					if j%2==1:
						var flag:=peg+Vector3.UP*.832
						landform.section(flag,flag+Vector3.RIGHT*.47,flag+Vector3(.47,-.24,.0),flag-Vector3.UP*.31,Color("b95035"),RANGE.GOLD)
		stage.finish(landform,group)
		grounds.append(group)
		var pass_wall:=G.new()
		for side:float in [-1.,1.]:
			var foot:=Vector3(side*9.33,-11.392,.0)
			if not sea:RANGE.mountain(pass_wall,foot,5.91,13.42+sin(index_strip*1.9),index_strip,RANGE.SNOW)
			for n in 5:
				var direction:=Vector3(.13*side,.267*n-.72,-1.)
				var p:=Vector3(side*(3.393+n*.318),n*.49-.77,1.14*n-2.7)
				pass_wall.rod(p,p+direction*1.43,.043,.008,RANGE.ICE if not mist else RANGE.GOLD,4)
		peaks.append(stage.finish(pass_wall,stage.root))
		if mist:
			var cloud:=G.new()
			for j in 7:
				var p:=Vector3(sin(1.74*j)*2.24,j*.861-2.822,cos(2.731*j)*3.22)
				cloud.oval(p,Vector3(3.67,2.31,2.39),Color("607084") if j%2 else Color("8290a2"),7)
			banks.append(stage.finish(cloud,stage.root))

func create_beacons() -> void:
	for side in 2:
		for n in 3:
			var g:=G.new()
			var foot:=Vector3(.0,-1.,.0)
			g.rod(foot,Vector3.ZERO,.059,.049,RANGE.BARK,6)
			g.rod(Vector3.ZERO,Vector3.UP*.127,.094,.166,RANGE.GOLD,7)
			g.oval(Vector3.UP*.273,Vector3(.147,.256,.147),Color("ffc364"),7)
			g.oval(Vector3.UP*.291+Vector3.BACK*.103,Vector3(.088,.174,.092),Color("fffbd7"),7)
			beacons.append(g.finish(stage.root))

func enter(next:String) -> void:
	state=next
	t=.0
	hold=.0
	held=false
	if state=="signal":
		speed=.0
		choices=0
		answer=(calls+index+int(west))%2
		actual=SIGNALS[call_id()]
		w.director.audio.event_span(CALLS[call_id()],.0)
	if state=="fly":speed=8.64
	if state=="done":
		w.chosen[("x_" if key in ["voices","cloud","landing","storm"] else "ix_")+key]=true
		w.tasks.complete()

func has_call() -> bool:
	if key=="voices":return index%3==0 and index<8
	if key=="cloud":return index==2 or index==5
	if key=="landing":return index==2
	return false

func prompt() -> String:
	match state:
		"begin":return "Fly"
		"fly":return "Steady" if not guidance else "Release"
		"signal":return "Follow"
		"approach":return "Land"
	return ""

func advice() -> String:
	match state:
		"begin":
			if key=="water":return "Find the bridge below the waves and fly north."
			if key=="upland":return "Follow the river north." if below else "Keep the gold peaks in sight."
			if mist:return "Slip between the banks of cloud."
			if laden:return "Keep your palm level when you turn."
		"signal":return "Choose the lights that match the call."
		"approach":return "Descend into the clear ground."
		"fly":
			if message>.0:return "Take this opening again. Steady can help."
			if laden and absf(lean)>.24:return "Roll against the load or use Steady."
			if mist:return "Follow the gold streaks through the opening."
			if absf(gust)>1.51:return "Crosswind from the left." if gust>.0 else "Crosswind from the right."
			return ("Stick" if w.touch else w.move_keys())+" to steer. Steady helps with one pass."
	return ""

func act() -> void:
	match state:
		"begin":
			enter("signal" if has_call() else "fly")
		"signal":
			if choices==answer:
				calls+=1
				guidance=false
				enter("fly")
			else:
				missed+=1
				message=1.16
		"fly":
			guidance=not guidance
			hold=.0
		"approach":
			contact=hero.position
			enter("alight")

func point(p:Vector2) -> void:
	if state=="fly":
		var pos:Vector2=w.guide.projected(RANGE.HIGH+hero.position+Vector3.UP*.784)
		tap=((p-pos)/156.).limit_length()
		guidance=false
		hold=.681
		return
	if state=="signal":choices=0 if p.x<w.guide.size.x*.5 else 1
	act()

func travel(dt:float,axis:Vector2) -> void:
	var control:=Vector2(axis.x,-axis.y)
	if axis.length()>.125:
		hold=.0
		guidance=false
	elif hold>.0:
		hold-=dt
		control=Vector2(tap.x,-tap.y)
	var cross:=2.31 if key in ["gale","storm","cloud"] else 1.32 if laden else .75
	gust=sin(1.39*age+.813*index)*cross
	var wind:=Vector2(gust,.564*cos(age*.923+index))
	var gap_now:=target-position
	if guidance:control=((gap_now*3.24-wind)/5.846).limit_length()
	var acceleration:=control*5.846+wind
	var rate:=4.936 if laden else 7.524
	drive=drive.lerp(acceleration,1.-exp(-dt*rate))
	position=(position+drive*dt).clamp(Vector2(-8.42,2.63),Vector2(8.42,16.471))
	if laden:
		var gravity:=0.11*wind.x-.071*drive.x
		angular+=dt*(gravity*6.42-lean*9.42-angular*3.795)
		lean=clampf(lean+angular*dt,-.521,.521)
		if guidance:lean=move_toward(lean,.0,dt*.412)
		danger=maxf(.0,danger+dt*(1.27 if absf(lean)>.287 else -.814))
	var pace:=13.43 if key=="storm" else 10.64 if laden else 11.43
	speed=move_toward(speed,pace,dt*6.43)
	offset+=speed*dt
	run+=speed*dt
	gap=gap_now.length()
	if offset<LEG and danger<1.:return
	var allowance:=2.15+minf(1.21,.391*retries)
	if gap>allowance or danger>=1.:
		missed+=1
		retries+=1
		message=2.113
		offset=.0
		speed=5.61
		danger=.0
		lean=.0
		angular=.0
		w.impact("swing",-22.,.791)
		return
	w.impact("wings",-26.,.826+.092*(index%4))
	offset=.0
	retries=0
	index+=1
	guidance=false
	if index>=route.size():
		enter("approach" if key in ["landing","descent"] else "done")
		return
	if has_call():enter("signal")

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	t+=dt
	message=maxf(.0,message-dt)
	match state:
		"fly":travel(dt,axis)
		"signal":
			if absf(axis.x)>.361:choices=1 if axis.x>.0 else 0
		"alight":
			if t>1.846:enter("done")
	if state!="done":
		stage.tick(dt,run)
		frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func call_id() -> int:
	if key=="landing":return 4
	return (calls+(3 if key=="cloud" else 0))%CALLS.size()

func terrain() -> void:
	for j in 4:
		var spot:=track[mini(track.size()-1,index+j)]
		var z:=offset-j*LEG
		grounds[j].position=Vector3(spot.x*.682,.0,z-LEG*.38)
		peaks[j].position=Vector3(spot.x,spot.y,z-LEG)
		peaks[j].visible=j<3 and index+j<route.size() and state!="signal"
		if mist:
			var side:float=-1. if (j+index)%2 else 1.
			banks[j].position=Vector3(spot.x+side*(8.276+1.264*sin(age*1.716+j)),spot.y+2.241,z-LEG)
			banks[j].visible=index+j<route.size() and state!="signal"
	if not beacons.is_empty():
		for i in 2:
			var count:=actual if i==answer else (actual%3)+1
			for n in 3:
				var node:=beacons[i*3+n]
				node.visible=state=="signal" and n<count
				node.position=hero.position+Vector3((-1. if i==0 else 1.)*3.082+(n-(count-1)*.5)*.689,.887,-3.571)
	if stage.sky.peak:
		var movement:=(index+offset/LEG)/route.size()
		stage.sky.peak.position.z=-13.32+movement*31.
		stage.sky.peak.position.y=-8.561*(1.-movement)

func frame(dt:float) -> void:
	var raw:=track[index]
	var haze:=sin(age*1.128)*.791 if mist else .0
	target=raw+Vector2(haze,.39*cos(age*1.276) if mist else .0)
	hero.position=Vector3(position.x,position.y,.0)
	hero.rotation=Vector3(.271 if laden else .839,PI-.049*drive.x,-.066*drive.x if not laden else lean*.561)
	hero.play(.574+.032*sin(age*2.17),dt,"leap",RANGE.HIGH+Vector3(target.x,target.y,-14.))
	terrain()
	var eye:=Vector3(position.x*.778,position.y+3.917,10.39)
	var look:=Vector3(position.x*.628,position.y+1.176,-6.23)
	var fov:=53.
	if laden:
		# Look under the shelf so the player can see Hanuman steer.
		eye=Vector3(position.x*.844-1.413,position.y+.253,8.72)
		look=Vector3(position.x*.709,position.y+2.134,-3.52)
	if state=="signal":
		eye=hero.position+Vector3(.0,2.143,6.437)
		look=hero.position+Vector3(.0,1.191,-3.15)
		fov=42.
	if state=="alight":
		var u:=smoothstep(.0,1.83,t)
		hero.position=contact.lerp(Vector3(.0,2.271,-9.297),u)
		hero.rotation.x=.413*(1.-u)
		eye=hero.position+Vector3(5.137,2.141,4.177)
		look=hero.position+Vector3.UP*2.039
		fov=47.
	if laden:stage.carry(dt,lean)
	stage.frame(dt,eye,look,fov)

func in_play() -> bool:return state=="fly"

func draw(g) -> void:
	if state=="signal":
		var who:Array=CALLS[call_id()]
		g.speech(who[0],who[1])
		for i in 2:
			var spot:Vector3=hero.position+Vector3((-1. if i==0 else 1.)*3.08,1.909,-3.571)
			stage.marker(g,spot,i==choices)
	elif state=="fly":
		var position_3d:=Vector3(target.x,target.y+.779,-maxf(.2,LEG-offset))
		stage.marker(g,position_3d,gap<2.15,.957)
		if laden:
			var center:=Vector2(g.size.x*.5,g.size.y-143.)
			g.strip(Rect2(center-Vector2(121.,24.),Vector2(242.,48.)))
			g.draw_line(center-Vector2(101.,.0),center+Vector2(101.,.0),g.GOLD,3.)
			var arm:=Vector2(88.,.0).rotated(-lean)
			g.draw_line(center-arm,center+arm,g.MINT if absf(lean)<.231 else Color("ff9c6d"),6.,true)
			g.diamond(center,8.,g.CREAM,true)
		var width:=minf(332.,g.size.x*.38)
		for i in route.size():
			var x:=Vector2((g.size.x-width)*.5+width*i/(route.size()-1.),143.)
			g.diamond(x,9. if index==i else 5.1,g.MINT if i<index else g.GOLD,i<=index)

func sample(data:Dictionary) -> void:
	data.summit={"state":state,"point":index,"length":route.size(),"called":calls,"choice":choices,"answer":answer,
		"assisted":guidance,"x":position.x,"y":position.y,"target":[target.x,target.y],"distance":run,
		"missed":missed,"lean":lean,"load":laden,"storm":mist,"accum":danger,"state_time":t}

func end() -> void:stage.end()
