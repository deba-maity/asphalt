extends "res://mithila/space/borrowed/sequence.gd"

# The scouts from the dry riverbed are watching for Hanuman. The beach
# chosen for Sampati's offering sets the first bearing of the flight.
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const SEA_EYE:=Vector3(.0,6.372,1.13)
const SKY_EYE:=Vector3(-6.839,11.342,2.718)
var sea:=SEA.new()
var lookout
var second
var messenger
var birds:=[]
var passes:=[]
var state:=""
var first:="nila"
var high:=false
var route:=-1.
var reader:=0
var age:=.0
var bearing:=Vector2.ZERO
var target:=Vector2.ZERO
var tap:=Vector2.INF
var follow:=false
var active:=false
var lock_on:=.0
var acquired:=false

func setup() -> void:
	for actor in w.view.actors.values():actor.hide()
	for pad in w.view.shadow_planes.values():pad.hide()
	first="mainda" if w.chosen.get("vi_scout_first","nila")=="mainda" else "nila"
	route=1. if w.chosen.get("vi_shore","stones")=="sand" else -1.
	high=w.chosen.get("vi_air","foam")=="high"
	sea.build(stage,.138)
	lookout=VANARA.spawn(sea.root,first)
	second=VANARA.spawn(sea.root,"nila" if first=="mainda" else "mainda")
	messenger=VANARA.spawn(sea.root,"hanuman")
	for i in 2:
		var visitor:=BIRD.new()
		visitor.build(sea.root)
		visitor.root.scale=Vector3.ONE*.421
		birds.append(visitor)
	var cliffs:=G.new()
	for p:Vector3 in [SEA_EYE,SKY_EYE]:
		var lip:=p-Vector3.UP*1.302
		sea.island(cliffs,Vector3(lip.x,.0,lip.z),3.66,lip.y-.07)
		cliffs.rod(lip-Vector3.UP*.579,lip,1.641,1.984,Color("90705a"),9)
	for i in 7:
		var a:=Vector3(-18.+i*7.55,1.,35.+3.241*cos(i*1.3))
		if absf(a.x)<5.:continue
		sea.island(cliffs,a,3.34,3.744+.474*sin(i*2.37))
	cliffs.finish(sea.root)
	lookout.position=SEA_EYE-Vector3.UP*1.302
	second.position=SKY_EYE-Vector3.UP*1.302
	for j in 6:
		var g:=G.new()
		for i in 4:
			var p:=Vector3(-1.13+i,.271*sin(2.31*i),.631*cos(i*1.37))
			g.oval(p,Vector3(2.362,.624,1.243),Color("d9cebc"),7,.177*j)
		passes.append(g.finish(sea.root))
	actor=first.capitalize()
	words="He took the higher wind on his way out. Watch above the cloud." if high else "He flew low across the waves. Look under the cloud."
	if route>0.:words+=" Start above the beach."
	else:words+=" Start by the rocks."
	begin_watch("station")

func eyes() -> Vector3:return SEA_EYE if reader==0 else SKY_EYE

func begin_watch(next:String) -> void:
	state=next
	active=false
	age=.0
	cut=true
	tap=Vector2.INF
	follow=false
	lock_on=.0
	acquired=false
	match next:
		"watch":
			lookout.visible=reader!=0
			second.visible=reader!=1
			words=""
		"change":
			lookout.show()
			second.show()
			actor="Mainda" if first=="nila" else "Nila"
			words="He has passed the headland. Wait. I can see him from here."
		"signal":
			lookout.show()
			second.show()
			actor=first.capitalize()
			words="There! His arm is out and his tail streams behind him. Call the prince."

func pose(dt:float,axis:Vector2) -> void:
	age+=dt
	sea.move(elapsed,.08,Vector3(.0,3.,.0),.0)
	var t:=elapsed*.539
	for i in passes.size():
		var cloud=passes[i]
		var x:=-29.+fposmod(12.146*i+t,64.)
		cloud.position=Vector3(x,14.38+1.521*cos(i*1.636),47.+sin(i*4.381)*4.1)
	var high_lane:=6.982 if not high else 18.358
	var sway:=-1. if reader else 1.
	var x:=route*sway*(9.75 if reader else 11.613)+3.*sin(t*.853)
	var p:=Vector3(x,high_lane+1.234*sin(t*1.13),25.145 if reader else 36.339)
	messenger.position=p
	messenger.rotation=Vector3(.641,PI,.134*sin(1.341*t))
	messenger.play(.54+.056*sin(t*2.19),dt,"leap",SEA.HIGH+eyes())
	for i in 2:
		var bird=birds[i]
		var at:=Vector3(13.471*cos(t*1.13+2.743*i),9.871+3.047*cos(t+1.473*i),21.734+5.436*sin(t*.574+i))
		bird.root.position=at
		bird.root.rotation.y=atan2(-at.x,-at.z)
		bird.flight(elapsed,elapsed*(3.7+i),.617,.263,SEA.HIGH+eyes())
	for member in [lookout,second]:
		if not member.visible:continue
		member.face_direction(p-member.position,dt,4.871)
		member.play(elapsed,dt,"talk" if state=="signal" else "idle",p+SEA.HIGH)
	if state!="watch":
		var at:Vector3=lookout.position if state!="change" else second.position
		frame(SEA.HIGH+at+Vector3(2.921,1.776,-2.933),SEA.HIGH+at+Vector3(-.286,1.096,.751),53.,dt)
		return
	var rays:=eyes().direction_to(p)
	target=Vector2(atan2(rays.x,rays.z),asin(rays.y))
	if axis.length()>.12:
		tap=Vector2.INF
		follow=false
		bearing-=axis*dt*.611
	elif follow:bearing=bearing.move_toward(target,dt*.473)
	elif tap.is_finite():bearing=bearing.move_toward(tap,dt*.624)
	bearing=bearing.clamp(Vector2(-.911,-.372),Vector2(.94,.724))
	var direction:=Vector3(sin(bearing.x)*cos(bearing.y),sin(bearing.y),cos(bearing.x)*cos(bearing.y))
	var gap:=bearing.distance_to(target)
	lock_on=clampf(lock_on+dt*(1.142 if gap<.131 else -.677),.0,1.)
	acquired=gap<.164 and lock_on>=.957
	active=follow or tap.is_finite() and tap.distance_to(bearing)>.01 or gap<.141
	var view:=eyes()+SEA.HIGH
	frame(view,view+direction*25.,42.51-9.42*lock_on,dt)

func decide() -> void:
	match state:
		"station":begin_watch("watch")
		"watch":
			if acquired:begin_watch("change" if reader==0 else "signal")
			else:follow=true
		"change":
			reader=1
			begin_watch("watch")
		"signal":
			w.chosen.vii_watcher=first
			finish()

func point(p:Vector2) -> void:
	if state!="watch" or acquired:act()
	else:
		tap=bearing-(p-w.size*.5)*.677/w.size.y
		tap=tap.clamp(Vector2(-.911,-.372),Vector2(.94,.724))
		follow=false

func prompt() -> String:
	match state:
		"station":return "Look"
		"watch":return "There!" if acquired else "Focus"
		"change":return "Look higher"
		"signal":return "Call Angada"
	return ""

func advice() -> String:
	if state!="watch":return ""
	if acquired:return "You can see his tail against the sky."
	var delta:=target-bearing
	if delta.length()<.144:return "Keep the returning messenger in view."
	return "Look "+("left" if delta.x>.0 else "right")+". Find the one without wings." if absf(delta.x)>absf(delta.y) else "Look "+("up" if delta.y>.0 else "down")+". Watch for his outstretched arm."

func draw(g) -> void:
	super.draw(g)
	if state=="watch":
		var at:Vector2=g.size*.5
		g.draw_arc(at,59.,.0,TAU,64,g.INK,6.,true)
		g.draw_arc(at,59.,.0,TAU,64,g.CREAM,2.13,true)
		g.draw_arc(at,59.,-PI*.5,-PI*.5+maxf(.013,lock_on)*TAU,64,g.GOLD,4.431,true)

func in_play() -> bool:return active

func sample(data:Dictionary) -> void:
	data.state=state
	var delta:=bearing-target
	data.lookout={"who":first,"site":reader,"turn":[delta.x,delta.y],"signal":acquired,"lock":lock_on}
