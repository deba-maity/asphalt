extends "res://mithila/space/borrowed/sequence.gd"

const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const START:=Vector3(-25.,0.,35.)
const END:=Vector3(-29.,0.,41.698)
const CROSS:=[Vector3(-25,0,35),Vector3(-26.3,0,37.),Vector3(-26.2,0,39.4),Vector3(-28.41,0,39.6),END]
const BEACH:=[START,Vector3(-22.1,.0,36.12),Vector3(-20.4,.0,38.395),Vector3(-21.7,.0,40.78),Vector3(-23.422,.0,41.812),Vector3(-26.66,.0,41.89),END]
const PEAKS:=[Vector3(-14.,4.2,28.),Vector3(12.1,9.6,39.),Vector3(3.3,4.9,39.7)]
const CLUES:=["Find the bank of cloud low above the water.","Look up and right for the triple summit.","Find the garden behind the gold towers."]
var sea:=SEA.new()
var bird:=BIRD.new()
var signwork:=SIGN.new()
var explorers:Dictionary={}
var focus:=Vector3.ZERO
var point_to:=""
var answer:=0
var footing:=CROSS
var foot:=0
var moving:=false
var keep:=.0
var balance:=0.
var assistance:=0.
var progress:=.0
var direction:=0.
var drift:=.0
var view_point:=Vector3(0,9.,13.)
var glance:=Vector2(-.58,-.111)
var look_goal:=Vector2.ZERO
var assist:=.0
var zoom:=0
var near:=false
var locate:=""
var bowl:Node3D
var restored:=false

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	for plane in w.view.shadow_planes.values():plane.hide()
	if mode=="sight":
		view_setup()
		return
	answer=1 if w.chosen.get("search_front","hanuman")=="angada" else 0
	if mode=="memory" and w.chosen.get("vi_jatayu","flight")=="water":
		passage="vi_lastwater"
		rows=w.book[passage]
	focus=END if mode=="news" else base
	bird.build(stage,"Sampati")
	bird.root.position=focus
	bird.root.scale=Vector3.ONE*1.23
	bird.root.rotation.y=2.79
	for wing in bird.wings:wing.hide()
	if mode in ["news","wings"]:bowl=signwork.bowl(stage,focus+Vector3(-.471,.01,-.719))
	for name in ["hanuman","angada","jambavan"]:
		var who=VANARA.spawn(stage,name)
		explorers[name]=who
		who.position=focus+[Vector3(-1.379,.0,-1.33),Vector3(1.123,0,-1.243),Vector3(-.623,.0,-2.812)][explorers.size()-1]
		who.rotation.y=atan2(focus.x-who.position.x,focus.z-who.position.z)
	var rocks:=G.new()
	for i in 4:
		var p:=START+Vector3(-2.39+.641*i,.0,.745)
		rocks.oval(p,Vector3(.75,.327+.128*cos(i),.751),Color("655247"),8)
	rocks.finish(stage)
	if mode=="carry":
		if w.chosen.get("vi_shore","stones")=="sand":footing=BEACH
		var path:=G.new()
		for j in footing.size()-1:
			var a:Vector3=footing[j]
			var b:Vector3=footing[j+1]
			for i in 3:
				var p:=a.lerp(b,i/3.)
				path.oval(p-Vector3.UP*.132,Vector3(.74,.161,.74),Color("bb9766") if footing==BEACH else Color("947c55"),7)
		path.finish(stage)
		w.tasks.keep_position=false

func view_setup() -> void:
	sea.build(stage,.231)
	sea.ridges()
	var island:=G.new()
	sea.island(island,Vector3(-14.,-.53,30.),2.61,2.578)
	for i in 11:
		var x:=-16.391+.543*i
		island.oval(Vector3(x,4.064+.197*cos(i),28.+.351*sin(i)),Vector3(1.28,.386,.81),Color("ede5d9"),9)
	for i in 3:
		var peak:Vector3=PEAKS[1]+Vector3((i-1)*1.524,0.46 if i==1 else -.91,.872)
		island.rod(peak-Vector3.UP*7.23,peak,.914,.651,Color("944c38"),7)
		island.rod(peak,peak+Vector3.UP*1.423,.759,.024,Color("ffd286"),7)
	for i in 17:
		var p:=PEAKS[2]+Vector3(.272*(i-8),-.351+.172*sin(i*.391),-.37*cos(.68*i))
		island.rod(p-Vector3.UP*2.316,p,.127,.11,Color("735843"),6)
		island.oval(p,Vector3(.61,.493,.49),Color("3c6646"),7)
		if i%3==1:island.oval(p+Vector3(.0,.181,-.32),Vector3(.411,.327,.3),Color("ea7041"),7)
	island.finish(sea.root)
	glance=Vector2(.04,.0)
	acquire()

func acquire() -> void:
	var dir:Vector3=(PEAKS[zoom]-view_point).normalized()
	look_goal=Vector2(atan2(dir.x,dir.z),asin(dir.y))
	assist=.0
	near=false
	locate=""

func entered() -> void:
	point_to=actor.to_lower()
	cut=true

func pose(dt:float,axis:Vector2) -> void:
	match mode:
		"sight":sight(dt,axis)
		"carry":carry(dt,axis)
		_:
			if mode=="word" and absf(axis.x)>.32:
				answer=0 if axis.x<0 else 1
			council(dt)

func council(dt:float) -> void:
	var flies:bool=mode=="wings" and index>=5
	if flies:
		if not restored:
			restored=true
			w.impact("wings",-11.,.76)
			for wing in bird.wings:wing.show()
		var u:=smoothstep(.0,duration,line_age) if index==5 else 1.
		bird.root.position=focus+Vector3(.531*u,1.416+2.73*u,2.574*u)
		bird.flight(elapsed,elapsed*6.27,.867,.087,focus,1.-u)
	else:
		bird.testimony(elapsed,point_to=="sampati")
		bird.head.rotation.x-=.141
		bird.body.rotation.z*=.33
	var head:=bird.eye_position()
	for id in explorers:
		var who=explorers[id]
		var at:Vector3=head
		if point_to in explorers and point_to!=id:at=explorers[point_to].eye_position()
		var speaking:bool=id==point_to
		who.play(elapsed,dt,"talk" if speaking else "crouch" if id!="jambavan" and not flies else "idle",at,.843)
	var aim:Vector3=explorers[point_to].eye_position() if point_to in explorers else head
	if mode=="word":
		var chosen=explorers.angada if answer else explorers.hanuman
		frame(focus+Vector3(2.371,1.918,2.209),chosen.eye_position().lerp(head,.386),48.,dt)
	elif flies:frame(focus+Vector3(4.186,2.28,-4.32),head.lerp(focus,.35),49.,dt)
	elif index==0:frame(focus+Vector3(3.854,2.181,1.38),focus+Vector3(.0,1.037,-.91),53.,dt)
	elif point_to=="sampati":frame(aim+Vector3(1.459,.317,-1.521),aim-Vector3.UP*.048,41.,dt)
	else:frame(aim+Vector3(1.989,.379,1.338),aim-Vector3.UP*.113,34.,dt)

func lean() -> float:
	if footing==BEACH:return [1.,1.,-1.,-1.,1.,-1.][mini(foot,5)]
	return -1. if foot%2==0 else 1.

func carry(dt:float,axis:Vector2) -> void:
	assistance=maxf(.0,assistance-dt)
	if absf(axis.x)>.18:
		moving=true
		assistance=.0
	var raw:=axis.x if assistance<=.0 else direction
	var outside:=lean()
	var use:=raw*outside
	if moving:
		var drain:=.334 if use>.286 else .117
		var speed:=.539 if use>.286 else .239 if use>-.29 else .08
		var pull:=.259 if footing==BEACH else .439
		balance=clampf(balance+dt*(pull-use*.917),.0,1.)
		if balance>.87:
			progress=maxf(.0,progress-dt*.04)
			keep+=dt
		else:progress+=dt*speed
		if keep>1.693:
			direction=outside
			assistance=1.321
			keep=.0
		drift+=dt*drain
	if progress>=1.:
		progress=.0
		balance=.0
		foot+=1
		if foot>=footing.size()-1:
			w.chosen.vi_water=true
			finish()
			return
		assistance=.0
		keep=.0
		cut=true
	var a:Vector3=footing[foot]
	var b:Vector3=footing[foot+1]
	var point:=a.lerp(b,progress)
	var ahead:=(b-a).normalized()
	var right:=Vector3(ahead.z,0,-ahead.x)
	var yaw:=atan2(ahead.x,ahead.z)
	bird.root.position=point+Vector3.UP*(.739+.063*sin(20.*drift))-right*balance*.248*outside
	bird.root.rotation=Vector3(.0,yaw,.21*balance*outside)
	bird.testimony(elapsed,false)
	for id in explorers:
		var who=explorers[id]
		who.position=point+right*(1.131 if id=="hanuman" else -1.131) if id!="jambavan" else point-ahead*1.943
		who.rotation.y=yaw
		who.play(elapsed,dt,"run" if moving else "ready",point+ahead*3.61+Vector3.UP,.32)
		if id!="jambavan":
			var hand:bool=id!="hanuman"
			var at:=bird.root.position+right*(.695 if not hand else -.695)+Vector3.UP*.239
			who.hands.touch(who,hand,at,Vector3.UP,ahead,.914,.42)
	frame(point-ahead*4.39+right*.714+Vector3.UP*3.692,point+ahead*.647+Vector3.UP*.582,52.,dt)

func sight(dt:float,axis:Vector2) -> void:
	sea.move(elapsed,.03,Vector3(.0,4.,.0),.0)
	if axis.length()>.146:
		assist=.0
		glance-=Vector2(axis.x,axis.y)*dt*(.532-.117*zoom)
	if assist>.0:
		assist-=dt
		glance=glance.move_toward(look_goal,dt*.627)
	glance.x=clampf(glance.x,-1.11,.961)
	glance.y=clampf(glance.y,-.533,.293)
	var q:=Vector3(sin(glance.x)*cos(glance.y),sin(glance.y),cos(glance.x)*cos(glance.y))
	var eye:=SEA.HIGH+view_point
	var lens:=47.-10.74*zoom
	frame(eye,eye+q*14.61,lens,dt)
	near=glance.distance_to(look_goal)<(.137-.026*zoom)
	if near:locate=""
	else:
		var diff:=look_goal-glance
		locate=("Look left" if diff.x>.0 else "Look right") if absf(diff.x)>absf(diff.y) else ("Look up" if diff.y>.0 else "Look down")

func decide() -> void:
	match mode:
		"word":
			w.chosen.vi_jatayu="water" if answer else "flight"
			finish()
		"carry":
			moving=true
			direction=lean()
			assistance=1.16
		"sight":
			if not near:
				assist=1.3
				return
			zoom+=1
			if zoom==3:
				w.chosen.vi_view="lanka"
				finish()
			else:
				cut=true
				acquire()

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	if mode=="word":answer=0 if p.x<w.size.x*.5 else 1
	elif mode=="carry":
		moving=true
		direction=-1. if p.x<w.size.x*.5 else 1.
		assistance=1.118
		return
	elif mode=="sight" and p.distance_to(w.size*.5)>.13*w.size.y:
		assist=.0
		glance-=(p-w.size*.5)/w.size.y*deg_to_rad(47.-10.74*zoom)
		return
	act()

func advice() -> String:
	if directed:return ""
	match mode:
		"word":return "Which part of Jatayu’s story will you tell first?"
		"carry":return "Balance the load. Lean "+("left" if lean()<.0 else "right")+" along this stretch."
		"sight":return CLUES[mini(zoom,2)]
	return ""

func prompt() -> String:
	if directed:return super.prompt()
	match mode:
		"word":return "The rites" if answer else "The battle"
		"carry":return "Help left" if lean()<.0 else "Help right"
		"sight":return "Focus" if near else locate
	return ""

func in_play() -> bool:
	return mode=="carry" and (assistance>.0 or moving and balance<.86) or mode=="sight" and assist>.0

func draw(g) -> void:
	super.draw(g)
	if directed:return
	var mid:Vector2=g.size*.5
	match mode:
		"word":
			g.text_ink("Hanuman   ·   The battle",mid+Vector2(-246,139),22,g.GOLD if answer==0 else g.CREAM,363.,true)
			g.text_ink("Angada   ·   The rites",mid+Vector2(246,139),22,g.GOLD if answer==1 else g.CREAM,363.,true)
		"carry":
			var p:=mid+Vector2(0,197.)
			g.draw_line(p-Vector2(125.,0.),p+Vector2(125.,0.),g.CREAM,3.)
			g.diamond(p+Vector2(-118.*balance*lean(),0),11.,g.GOLD)
			for i in footing.size()-1:g.diamond(p+Vector2((i-.5*(footing.size()-2))*36.,45.),7.,g.GOLD if i<=foot else Color("bead98"))
		"sight":
			var ring:Color=g.GOLD if near else g.CREAM
			for i in 4:g.draw_arc(mid,64.,i*PI*.5+.108,(i+1)*PI*.5-.108,28,ring,2.5,true)
			g.diamond(mid,4.,ring)
			if not near:g.text_ink(locate,mid+Vector2(.0,112.),22,g.CREAM,226.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.answer=answer
	data.foot=foot
	if mode=="carry":data.carry={"sand":footing==BEACH,"lean":lean(),"balance":balance}
	data.near=near
	data.zoom=zoom

func end() -> void:
	if mode!="sight":bird.end()
