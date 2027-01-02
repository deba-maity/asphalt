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
const PEAKS:=SEA.TRIKUTA.PEAKS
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
var view_point:=SEA.TRIKUTA.LOOKOUT
var glance:=Vector2(-.58,-.111)
var look_goal:=Vector2.ZERO
var assist:=.0
var zoom:=0
var near:=false
var locate:=""
var bowl:Node3D
var restored:=false
var company:Node3D

# Keep the beach cast with its district while the camera follows the two
# brothers or scouts Lanka. The temporary props still belong to each task.
func assemble() -> void:
	company=w.district.root.get_node_or_null("ShoreParty")
	if not company:
		company=Node3D.new()
		company.name="ShoreParty"
		w.district.root.add_child(company)
		bird.build(company,"Sampati")
		company.set_meta("elder",bird)
		for id in ["hanuman","angada","jambavan"]:
			explorers[id]=VANARA.spawn(company,id)
		company.set_meta("searchers",explorers)
	else:
		bird=company.get_meta("elder")
		explorers=company.get_meta("searchers")
		company.process_mode=Node.PROCESS_MODE_INHERIT
		company.show()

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
	assemble()
	bird.root.position=focus
	bird.root.scale=Vector3.ONE*1.23
	bird.root.rotation=Vector3(0.,2.79,0.)
	for wing in bird.wings:wing.hide()
	if mode in ["news","wings"]:bowl=signwork.bowl(stage,focus+Vector3(-.471,.01,-.719))
	var cast:=explorers.values()
	for i in cast.size():
		var who=cast[i]
		who.talk=.0
		who.position=focus+[Vector3(-1.379,.0,-1.33),Vector3(1.619,0,-1.307),Vector3(-.623,.0,-2.812)][i]
		who.rotation.y=atan2(focus.x-who.position.x,focus.z-who.position.z)
	var rocks:=G.new()
	for i in 4:
		var p:=START+Vector3(-2.39+.641*i,.0,.745)
		var r:=.722+.156*cos(1.61*i)
		var tone:=Color("806454").lerp(Color("503c36"),.5+.44*sin(1.321*i))
		rocks.oval(p,Vector3(r,.338+.164*cos(i),.611+.191*sin(i)),tone,7+i,.154*sin(i))
		rocks.oval(p+Vector3(.119,.123,.311),Vector3(.412,.178+.086*sin(i),.353),tone.lightened(.039),6)
	rocks.finish(stage)
	if mode=="carry":
		if w.chosen.get("vi_shore","stones")=="sand":footing=BEACH
		crossing_marks(footing,3)
		w.tasks.keep_position=false

func crossing_marks(path:Array,count:int) -> void:
	var stones:Array[Transform3D]=[]
	var sand:=path==BEACH
	for j in path.size()-1:
		var a:Vector3=path[j]
		var b:Vector3=path[j+1]
		for i in count:
			# The two choices share their first mark. During the carry
			# only the chosen path is present.
			if j==0 and i==0 and count==5 and sand:continue
			var p:=a.lerp(b,float(i)/count)
			var size:=.798+.177*sin(i*4.13+j*2.2)
			p.y-=.012*(1.+sin(i*2.54+j))
			var pose:=Basis(Vector3.UP,1.714*i+j*.531).scaled(Vector3(size,.74+.22*cos(i+j*2.71),size*(.926+.157*cos(i*3.12+j))))
			if count==3:
				p.y-=.022
				pose=pose.scaled(Vector3(1.19,1.,1.117))
			stones.append(Transform3D(pose,p))
	w.district.scenery.group(stage,"ShellStep" if sand else "BasaltStep",stones)

func view_setup() -> void:
	sea.build(stage,.231)
	sea.ridges(w.district.scenery)
	var scenery=w.district.scenery
	preload("res://mithila/space/borrowed/strait.gd").lone(scenery,sea,Vector3(-14.,.0,30.),Vector3(.527,.411,.534))
	sea.cloud(scenery,sea.root,Vector3(-14.,4.11,28.),Vector3(4.16,.837,1.81),.0,SEA.Bank.LOOKOUT)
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
	elif point_to=="sampati":
		var side:float=1. if index%3 else -1.
		frame(aim+Vector3(side*.493,.489,-1.271),aim-Vector3.UP*.121,39.,dt)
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
	if is_instance_valid(company):
		company.hide()
		company.process_mode=Node.PROCESS_MODE_DISABLED
