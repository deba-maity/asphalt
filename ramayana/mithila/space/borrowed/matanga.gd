extends "res://mithila/space/borrowed/sequence.gd"
# Two paths through Matanga's grove open different memories of the people
# who lived here. On the shore the player leads as Lakshmana.
const G=preload("res://mithila/space/dandaka/carving.gd")
const GRIP=preload("res://mithila/space/kosala/grip.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const FIRE=preload("res://mithila/space/kosala/riverside.gd")
const BLUE:=Color("a6bbea")
const LOTUS:=Color("e48b9d")
const PINK:=Color("ffce9d")
const HONEY:=Color("df9549")
const STEP:=[Vector2(-26,35),Vector2(-27.4,36.4),Vector2(-28.1,38.9),Vector2(-29.6,40.4),Vector2(-32.3,40.3),Vector2(-33.4,37.6),Vector2(-35.4,36.9)]
const HIGH:=[Vector2(-26,35),Vector2(-27.4,36.4),Vector2(-29.2,34.16),Vector2(-31.8,34.25),Vector2(-33.6,34.7),Vector2(-33.4,37.6),Vector2(-35.4,36.9)]
const WATCH:=[Vector3(-14.1,.0,44.39),Vector3(-9.311,.0,45.48),Vector3(-4.391,.0,43.723)]
var host
var rama
var brother
var grip:=GRIP.new()
var signwork:=SIGN.new()
var plate:Node3D
var offering:Node3D
var selected:=0
var latch:=false
var gift:=0.
var ordered:=false
var fire:Node3D
var unfolded:=[]
var lamps:=[]
var veil:=[]
var focus:=Vector3.ZERO
var birds:=[]
var egrets:=[]
var following:=-1
var flight:=.0
var leading:=0
var turn:=false
var picked:=false
var lake:=false
var barrier:=0
var next_path:=[]
var staged:=false
var note:=""
var wait:=.0

static func garden(props) -> void:
	var pad:=G.new()
	for j in 61:
		var x:=-5.6-fposmod(1.87*j,15.)
		var z:=42.57+1.281*(j%5)+.18*cos(j*.31)
		var p:=Vector3(x,.021,z)
		pad.oval(p,Vector3(.214,.017,.168),Color("628b48") if j%3 else Color("73965a"),6)
		if j%3==0:continue
		var stem:=p+Vector3(.126,.112,.147)
		pad.rod(p,stem,.018,.012,Color("678943"),5)
		pad.oval(stem+Vector3.UP*.046,Vector3(.068,.042,.062),HONEY,6)
		for i in 7:
			var a:=TAU*i/7.
			pad.oval(stem+Vector3(.064*sin(a),.031,.064*cos(a)),Vector3(.062,.06,.04),PINK if j%4 else LOTUS,5,.35)
	pad.finish(props.root)

func bird() -> Node3D:
	var egret:=preload("res://mithila/space/company/smallbird.gd").new()
	egrets.append(egret)
	var pivot:=Node3D.new()
	stage.add_child(pivot)
	if egret.fit(pivot,"Waterbird"):return pivot
	pivot.free()
	var shape:=G.new()
	shape.oval(Vector3(.0,.139,.0),Vector3(.217,.167,.391),Color("e1d9bf"))
	shape.rod(Vector3(.0,.161,.228),Vector3(.0,.51,.306),.099,.068,Color("f3ead5"))
	shape.oval(Vector3(0,.508,.349),Vector3(.083,.089,.111),Color("fff7d7"))
	shape.rod(Vector3(.0,.501,.417),Vector3(.0,.461,.583),.053,.022,HONEY)
	for i:float in [-1.,1.]:shape.oval(Vector3(i*.074,.526,.378),Vector3.ONE*.015,Color("241c21"),5)
	var body:=shape.finish(stage)
	for i:float in [-1.,1.]:
		var wing:=G.new()
		wing.oval(Vector3(i*.311,.0,-.111),Vector3(.418,.045,.193),Color("f4eace"),8)
		for j in 5:
			var lift:=float(j)*.086
			wing.oval(Vector3(i*(.412+lift),-.016,-.289+.03*j),Vector3(.081,.022,.211),Color("e5dcc1"),5)
		wing.finish(body,Vector3(.151*i,.17,.0))
	preload("res://mithila/space/ensemble/companions.gd").bird("Waterbird",body,null,body.get_children())
	return body

func setup() -> void:
	rama=w.view.actors.rama
	brother=w.view.actors.lakshmana
	for id in w.view.actors:w.view.actors[id].walk_clearance=null
	if "mother" in w.view.actors:
		host=w.view.actors.mother
		host.studio_fit.assign(host,"shabari")
		host.show()
		host.position=base+Vector3(.0,.0,-.796)
		host.rotation.y=.0
		rama.position=base+Vector3(-.426,.0,.715)
		rama.rotation.y=2.851
		brother.position=base+Vector3(.716,.0,.746)
		brother.rotation.y=-2.691
	match mode:
		"fruit":
			plate=w.props.part("small_tray",stage,base+Vector3.UP*.85,.0,false)
			offering=signwork.bowl(stage,base+Vector3(1.531,.01,.438))
			for i in 8:
				var p:=Vector3(.144*sin(i*PI*.25),.072,.147*cos(i*PI*.25))
				signwork.bead(plate,p,Vector3(.11,.126,.096),"935e2e" if i%2 else "dd9037")
			selected=0 if w.chosen.get("grove_path","orchard")=="orchard" else 1
		"altars","release":
			var root:Node3D=w.props.bundle(stage,base+Vector3(0.,.0,-2.36))
			var altar:Node3D=w.props.part("altar",root,Vector3.ZERO,.0,false)
			altar.scale=Vector3(.67,.589,.67)
			for i in 7:
				var ang:=i*TAU/7.
				var p:=base+Vector3(1.601*sin(ang),.0,-2.281+1.266*cos(ang))
				lamps.append(signwork.bowl(stage,p))
			if mode=="altars":
				selected=1
				for i in 3:
					var flowers:=G.new()
					for j in 27:
						var a:=j*.253
						flowers.oval(Vector3(.452*sin(a),.052+.035*sin(3.*a),.261*cos(a)),Vector3(.085,.046,.067),HONEY if j%3 else PINK,5)
					var flower:=flowers.finish(stage,base+Vector3((i-1)*1.1,.022,-1.83))
					flower.scale=Vector3.ONE*.078
					veil.append(flower)
			else:
				fire=w.props.bundle(stage,root.position+Vector3.UP*.12)
				FIRE.campfire(w,fire,Vector3.ZERO)
				for i in 24:
					var spark:=signwork.bead(stage,root.position,Vector3(.046,.088,.046),"f5cf79")
					veil.append(spark)
		"lake":
			for i in 6:
				var f:=bird()
				f.position=WATCH[i%3]
				birds.append(f)
			selected=1
			rama.position=base+Vector3(1.,.0,.073)
			brother.position=base+Vector3(-1.,.0,.24)
		"shore":
			brother.position=base
			rama.position=base+Vector3(1.427,0,.43)
			w.tasks.keep_position=true
			var terrain:=G.new()
			for p:Vector2 in STEP:
				terrain.oval(Vector3(p.x,-.161,p.y),Vector3(.915,.234,.687),Color("756754"),8)
			for p:Vector2 in HIGH:
				signwork.blossom(stage,Vector3(p.x,.082,p.y))
			for i in 9:
				var x:=-28.819-.458*i
				terrain.oval(Vector3(x,.128,36.873+.31*sin(i)),Vector3(.711,.938+.124*cos(i),.818),Color("70573e"),8)
			terrain.finish(stage)

func entered() -> void:cut=index in [0,2,3,4]

func face(who,aim:Vector3,dt:float,lower:=.0,mood:="tender") -> void:
	var toward:Vector3=aim-who.position
	who.rotation.y=atan2(toward.x,toward.z)
	who.acting(who.rest_clip,dt,w.clock,w.clock,{},.0,mood,aim,true)
	if lower>.0:w.props.family.body(who).lower(lower,.346,true,false)

func pose(dt:float,axis:Vector2) -> void:
	grip.restore()
	w.props.family.restore()
	if wait>.0:
		wait-=dt
		if wait<=.0:words=""
	if absf(axis.x)<.234:latch=false
	elif absf(axis.x)>.461 and not latch and not directed:
		latch=true
		choose(1 if axis.x>.0 else -1)
	match mode:
		"fruit":fruit(dt)
		"altars":altars(dt)
		"release":farewell(dt)
		"lake":waterbirds(dt)
		"shore":guide(dt,axis)

func choose(dir:int) -> void:
	if picked or ordered or following>=0:return
	var span:=2 if mode in ["fruit","shore"] else 3
	selected=wrapi(selected+dir,0,span)
	note=""

func fruit(dt:float) -> void:
	var accepting:=smoothstep(.0,1.92,gift)
	var to:Vector3=brother.position if selected==0 else rama.position
	var give:=to+Vector3.UP*.883+Vector3.FORWARD*.339
	plate.position=(host.position+Vector3(.0,.956,.37)).lerp(give,accepting)+Vector3.UP*.118*sin(accepting*PI)
	var aim:=plate.position
	face(rama,aim,dt,.599)
	face(brother,aim,dt,.672)
	face(host,to+Vector3.UP*1.029,dt,.33)
	grip.carry(host,aim,.163,1.-smoothstep(.19,.61,accepting),.399)
	grip.carry(brother if selected==0 else rama,aim,.124,smoothstep(.32,.73,accepting),.45)
	frame(base+Vector3(1.466,1.642,2.714),base+Vector3(.0,.844,.0),41.,dt)
	if ordered:
		gift+=dt
		if gift>2.14:finish()

func altars(dt:float) -> void:
	# Leave a sightline from the offering bowls to all three garlands.
	host.position=base+Vector3(1.901,.0,-.536)
	focus=veil[selected].position
	face(host,focus,dt)
	face(rama,focus,dt,.33)
	face(brother,focus,dt)
	var blooms:=0
	for i in 3:
		var scale:float=1. if i in unfolded else .579 if selected==i else .186
		veil[i].scale=Vector3.ONE*lerpf(veil[i].scale.x,scale,1.-exp(-4.*dt))
		if i in unfolded:blooms+=1
	if blooms==3:
		note="The three garlands are fresh. Go back to Shabari."
		if picked:finish()
	var middle:Vector3=veil[1].position.lerp(focus,.216)
	var eye:=middle+Vector3(.138,2.072,1.644)
	frame(eye,middle+Vector3.UP*.062,47.,dt)

func farewell(dt:float) -> void:
	var place:=fire.position
	var departure:=smoothstep(.0,duration,line_age) if index==3 else 1. if index>3 else .0
	var tilt:=smoothstep(.03,.77,departure)
	var up:=1.263 if index==4 else .0
	host.position=base.lerp(place,departure*.624)+Vector3.UP*up
	host.visible=index<4
	face(rama,host.position+Vector3.UP*1.389,dt,.18*tilt)
	face(brother,host.position+Vector3.UP*1.22,dt)
	if host.visible:face(host,rama.position+Vector3.UP*1.314,dt)
	for i in veil.size():
		var u:=fposmod(elapsed*.29+i*.119,1.)
		veil[i].position=place+Vector3(.442*cos(i*2.4+u),.261+u*(1.021+up*3.1),.383*sin(i*2.4+u))
		veil[i].scale=Vector3(.033,.091,.039)*sin(u*PI)
	if index<2:frame(host.position+Vector3(-1.126,1.509,.472),host.position+Vector3.UP*1.404,34.,dt)
	elif index==2:frame(rama.position+Vector3(-.871,1.509,-1.162),rama.position+Vector3.UP*1.435,39.,dt)
	elif index==3:frame(base+Vector3(-2.144,1.681,2.914),host.position+Vector3.UP*1.28,42.,dt)
	else:frame(place+Vector3(1.686,1.316,1.986),place+Vector3.UP*(1.19+line_age*.752),47.,dt)

func waterbirds(dt:float) -> void:
	if following>=0:flight+=dt
	for n in birds.size():
		var i:=n%3
		var moving:=i==following
		var mate:=n>=3
		var age:=maxf(.0,flight-(.19 if mate else .0))
		var k:=smoothstep(.0,3.56,age) if moving else .0
		var fly:Vector3=[Vector3(-9.61,4.51,-4.08),Vector3(-.462,4.26,8.13),Vector3(9.141,4.01,2.688)][i]
		var bob:=sin(elapsed*2.28+n)
		var axis:=fly.slide(Vector3.UP).normalized()
		var flank:=Vector3.UP.cross(axis)*(1.072+.73*smoothstep(.0,.22,k))-axis*.602
		birds[n].position=WATCH[i]+flank*(.5 if mate else -.5)+Vector3(.145*bob,.077+.029*bob,.182*cos(n+elapsed))+fly*k
		birds[n].rotation.y=atan2(fly.x,fly.z)+.136*bob*(1.-k)
		var egret=egrets[n]
		if egret.model:
			var air:=smoothstep(.0,.317,age) if moving else .0
			egret.model.position.y=lerpf(-.282,-.174,air)
			egret.sample(elapsed+n,air,age*12.77,Vector3(.086*bob,.145*sin(elapsed+2.*n),.0),.248*air)
			continue
		for j in 2:
			birds[n].get_child(j).rotation.z=(1. if j==1 else -1.)*(.699*sin(age*12.77) if moving else .146+.096*bob)
	focus=birds[selected].position.lerp(birds[selected+3].position,.5)
	face(rama,focus,dt,.08)
	face(brother,focus,dt)
	var eye:=base+Vector3(.136,1.687,-1.217)
	frame(eye,focus+Vector3.UP*.19,46.,dt)
	if flight>2.846:
		if following==0:
			w.chosen.v_flight="ridge"
			finish()
		else:
			note="That pair went out over the water. Try the western reeds."
			following=-1
			flight=.0
			lock=.31

func guide(dt:float,axis:Vector2) -> void:
	if not picked:
		face(rama,base+Vector3.LEFT*7.,dt)
		face(brother,base+Vector3.LEFT*7.,dt)
		var pre:Vector3=w.place((HIGH if selected==0 else STEP)[3])
		frame(base+Vector3(4.6,5.28,.581),pre,54.,dt)
		return
	if wait>.0 and barrier==1:
		frame(brother.position+Vector3(3.,2.601,-1.86),rama.position+Vector3.UP*.961,51.,dt)
		return
	var aim:Vector3=w.place(next_path[leading])
	var forward:Vector3=(aim-brother.position).normalized()
	var pace:=2.91 if lake else 3.35
	var control:bool=axis.length()>.18 or staged
	var gap:float=rama.position.distance_to(brother.position)
	var open:bool=leading!=3 or turn
	var ready:bool=control and open and gap<3.531
	var bounds:=Rect2(-41.,30.,18.,12.)
	if ready:brother.walk(forward*minf(pace,brother.position.distance_to(aim)/maxf(.001,dt)),dt,bounds,w.clock)
	else:face(brother,rama.position+Vector3.UP*1.531,dt)
	var rear:Vector3=w.place(next_path[maxi(leading-1,0)])
	if not open:rear+=Vector3(.471,0.,.0)
	if rama.position.distance_to(rear)>.279:
		rama.walk((rear-rama.position).normalized()*minf(2.418,rama.position.distance_to(rear)/maxf(dt,.001)),dt,bounds,w.clock)
	else:face(rama,brother.position+Vector3.UP*1.531,dt)
	if brother.position.distance_to(aim)<.25:
		if leading>=next_path.size()-1:
			w.chosen.v_shore="stones" if lake else "bank"
			finish()
			return
		leading+=1
		if leading==3:
			barrier=1
			staged=false
			actor="Rama"
			words="The stones are under water." if lake else "These thorns catch at my bow."
			wait=2.93
	frame(brother.position+Vector3(3.428,3.613,-2.1),brother.position.lerp(rama.position,.381)+Vector3.UP*.772,44.,dt)

func decide() -> void:
	match mode:
		"fruit":ordered=true
		"altars":
			if unfolded.size()==3:
				picked=true
				return
			if selected not in unfolded:
				unfolded.append(selected)
				actor="Shabari"
				words=["For the ones who gathered the wood.","For the ones who kept the fire.","For the ones who showed me the path."][selected]
				wait=2.53
			for i in 3:
				if i not in unfolded:
					selected=i
					break
		"lake":
			if following<0:
				following=selected
				flight=.0
		"shore":
			if not picked:
				picked=true
				lake=selected==1
				next_path=STEP if lake else HIGH
				leading=1
				staged=true
			elif barrier==1:
				if wait>.0:return
				barrier=2
				actor="Lakshmana"
				words="Put your foot where the water breaks. Here." if lake else "Give me the bow until we are through."
				turn=true
				wait=2.743
			else:staged=true

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	if not picked and not ordered and following<0:
		var count:=2 if mode in ["fruit","shore"] else 3
		selected=clampi(int(p.x/w.size.x*count),0,count-1)
	act()

func result() -> void:
	if mode=="fruit":
		w.chosen.v_fruit="brother" if selected==0 else "shared"
		w.target.after=["shabarisal" if w.chosen.get("grove_path","orchard")=="orchard" else "shabarisprings"]

func advice() -> String:
	if directed:return ""
	if not note.is_empty():return note
	match mode:
		"fruit":return "Offer Lakshmana the first fruit or share the tray."
		"altars":return "Lay the flowers below the altar."
		"lake":return "Follow the pair flying inland towards Rishyamuka."
		"shore":
			if not picked:return "Choose the high bank or the low stepping stones."
			if barrier==1:return "Stop and reach back for Rama."
			return "Lead the way along the bank."
	return ""

func prompt() -> String:
	if directed:return super.prompt()
	match mode:
		"fruit":return "" if ordered else "Serve brother" if selected==0 else "Share"
		"altars":return "Go back" if unfolded.size()==3 else "Place flowers"
		"lake":return "Follow" if following<0 else ""
		"shore":
			if not picked:return "High bank" if selected==0 else "Low stones"
			if barrier==1:return "Help Rama" if wait<=.0 else ""
			return "Lead on" if not staged else ""
	return ""

func draw(g) -> void:
	super.draw(g)
	if directed or picked or ordered or following>=0:return
	var labels:Array=["West","Open water","East"] if mode=="lake" else ["High bank","Low stones"] if mode=="shore" else ["Lakshmana","Together"] if mode=="fruit" else []
	for i in labels.size():
		var x:float=(float(i)+.5)*g.size.x/labels.size()
		g.text_ink(labels[i],Vector2(x,g.size.y*.711),23,g.GOLD if i==selected else g.CREAM,228.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.choice=selected
	data.picked=picked
	data.follow=following
	data.crossing=leading
	data.crossing_stop=barrier

func end() -> void:
	grip.restore()
	w.props.family.restore()
