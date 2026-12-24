extends RefCounted

# A single grove for Hanuman's arrival, the broken garden and his return.
# The tree beside Sita is always separate from the breakable orchard.
const G=preload("res://mithila/space/dandaka/carving.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const TREE:=Vector3(-1.,.0,-13.)
const SPOT:=Vector3(0.,.0,-11.5)
const LAND:=Vector3(1.,.0,-10.)
const ORCHARD:=[Vector3(-8,0,-15),Vector3(-6.5,0,-6),Vector3(6,0,-15),Vector3(7,0,-8),Vector3(-5,0,-21),Vector3(9,0,-19),Vector3(7,0,-2),Vector3(-9,0,-3),Vector3(-.5,0,-23),Vector3(2.5,0,-5)]
const GOLD:=Color("d29951")
const BRICK:=Color("764637")
const SHADE:=Color("513834")
const BLOOM:=Color("dd692c")
var w
var stage:Node3D
var sita
var messenger
var hero_scale:=Vector3.ONE
var base:Node3D
var cut:=true
var last:=""

static func courtyard(journey,parent:Node3D,orchard:=true,ruined:=false) -> Node3D:
	var root:Node3D=journey.props.bundle(parent,Vector3.ZERO)
	root.name="Ashoka"
	var tree:Node3D=journey.props.part("shyama",root,TREE,.41,false)
	tree.name="SitasTree"
	tree.scale=Vector3.ONE*1.24
	if orchard:
		for i in ORCHARD.size():
			var t:Node3D=journey.props.part("flowering_sal",root,ORCHARD[i],1.743*i,false)
			t.name="Sal"+str(i)
			t.scale=Vector3.ONE*(.729+.026*(i%5))
			if ruined and i%3!=1:t.rotation.z=(1.29 if i%2 else -1.437)
	var gate:=G.new()
	# The far wall, gate and three rows of niches remain visible through
	# the trees even after the guard has cut off the nearer path.
	for face in 4:
		var out:=Vector3(sin(face*PI*.5),.0,cos(face*PI*.5))
		var right:=Vector3(out.z,.0,-out.x)
		var c:=Vector3(0,0,-12)+out*13.
		for i in range(-5,6):
			var p:=c+right*2.47*i
			if i==0 and face==0:continue
			var a:=p-1.253*right
			var b:=p+1.253*right
			var y:=Vector3.UP*(4.82 if face!=0 else 3.27)
			gate.section(a,b,b+y,a+y,SHADE,BRICK)
			gate.rod(a+y,b+y,.148,.146,GOLD,6)
			gate.rod(a-.197*out,a+y-.193*out,.271,.233,BRICK.lightened(.061),8)
			gate.rod(a+y*.79-out*.283,a+y*.84-out*.283,.284,.311,GOLD,8)
			gate.rod(a+y,a+y+Vector3.UP*.645,.36,.042,GOLD,7)
			if face==2 and abs(i)<=3:
				var top:=p+y+Vector3.UP*(3.74-float(abs(i))*.612)
				gate.rod(p,top,1.713,.746,BRICK,8)
				gate.rod(top-Vector3.UP*.43,top,.84,.892,GOLD,8)
				gate.rod(top,top+Vector3.UP*1.381,.841,.035,GOLD,8)
			if (i+face)%2==0:
				var lamp:=p+y*.49-out*.223
				gate.rod(lamp,lamp+Vector3.UP*.151,.092,.246,GOLD,8)
				gate.oval(lamp+Vector3.UP*.243,Vector3(.079,.157,.077),Color("ffdb7b"),5)
	gate.finish(root)
	var plants:=G.new()
	for j in 81:
		var angle:=.81*j
		var pos:=SPOT+Vector3(sin(angle),.0,cos(angle))*(.462+fposmod(1.927*j,3.122))
		plants.oval(pos+Vector3.UP*.017,Vector3(.043,.014,.051),BLOOM if j%3 else GOLD,4)
	for j in 23:
		var a:=j*1.723
		var at:=TREE+Vector3(1.43*sin(a),2.242+1.076*absf(cos(j*3.42)),1.418*cos(a))
		plants.rod(TREE+Vector3.UP*(at.y+.464),at,.044,.016,SHADE,5)
		for i in 6:
			var p:=at+Vector3(sin(i*1.947)*.093,.114*cos(i*.921),.033*cos(j*i))
			plants.oval(p,Vector3(.103,.094,.097),BLOOM if i%3 else GOLD,5)
	plants.finish(root)
	return root

func build(journey,ruined:=true) -> void:
	w=journey
	stage=w.tasks.stage
	base=courtyard(w,stage,true,ruined)
	for id in w.view.actors:
		var who=w.view.actors[id]
		who.visible=id=="sita"
		who.walk_clearance=null
	sita=w.view.actors.sita
	sita.position=SPOT
	sita.rotation.y=.59
	messenger=VANARA.spawn(stage,"hanuman")
	hero_scale=messenger.scale
	messenger.scale*=.714
	messenger.position=LAND
	messenger.rotation.y=-2.479

func performance(dt:float,elapsed:float,speaker:String,low:=.49,posing:="idle") -> void:
	w.props.family.restore()
	var eye:Vector3=messenger.eye_position()
	var aim:Vector3=eye-sita.position
	sita.rotation.y=lerp_angle(sita.rotation.y,atan2(aim.x,aim.z),1.-exp(-7.14*dt))
	sita.acting(sita.rest_clip,dt,elapsed,w.clock,{},.0,"tender" if speaker=="Sita" else "resolve",eye,true)
	if low>.0:w.props.family.body(sita).lower(low,.216,true,true)
	var face:Vector3=sita.position+Vector3.UP*(1.509-.604*low)
	messenger.play(elapsed,dt,"talk" if speaker=="Hanuman" else posing,face)

func reunion(dt:float,elapsed:float,speaker:String) -> void:
	performance(dt,elapsed,speaker)
	var near:=speaker=="Sita"
	var aim:Vector3=sita.position+Vector3.UP*1.138 if near else messenger.eye_position()
	var offset:=Vector3(1.814,.342,.806) if near else Vector3(1.783,.156,-1.452)
	if speaker.is_empty() or elapsed<.69:
		aim=SPOT+Vector3(.452,1.031,.574)
		offset=Vector3(3.176,.661,-.081)
	w.view.frame(aim+offset,aim,42.,dt,cut or last!=speaker)
	last=speaker
	cut=false

func end() -> void:
	w.props.family.restore()
