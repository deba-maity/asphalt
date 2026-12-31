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
	# Shyama has no hanging stems in the sector facing local +X.
	# Turn that gap towards Sita, keeping the support for the upper boughs.
	var tree:Node3D=journey.props.part("shyama",root,TREE,-.983,false)
	tree.name="SitasTree"
	tree.scale=Vector3(1.091,1.24,1.091)
	if orchard:
		for i in ORCHARD.size():
			var t:Node3D=journey.props.part("flowering_sal",root,ORCHARD[i],1.743*i,false)
			t.name="Sal"+str(i)
			t.scale=Vector3.ONE*(.729+.026*(i%5))
			if ruined and i%3!=1:t.rotation.z=(1.29 if i%2 else -1.437)
	var scenery=journey.district.scenery
	var panels:={"GardenWall":[],"ForecourtWall":[],"GardenPavilion":[]}
	for face in 4:
		var basis:=Basis(Vector3.UP,PI*.5*face)
		var c:=Vector3(0,0,-12)+basis.z*13.
		for i in range(-5,6):
			if i==0 and face==0:continue
			var p:=c+basis.x*2.47*i
			panels["ForecourtWall" if face==0 else "GardenWall"].append(Transform3D(basis,p))
			if face==2 and i%2==0:
				var size:=1.24-.092*absf(i)
				var tower:=Basis.IDENTITY.scaled(Vector3(1.,size,1.))
				panels.GardenPavilion.append(Transform3D(tower,p+basis.z*1.936))
	scenery.prop(root,"GardenGate",Vector3(.0,.0,.896))
	for key:String in panels:scenery.group(root,key,panels[key])
	var plants:=G.new()
	for j in 81:
		var angle:=.81*j
		var pos:=SPOT+Vector3(sin(angle),.0,cos(angle))*(.462+fposmod(1.927*j,3.122))
		plants.oval(pos+Vector3.UP*.017,Vector3(.043,.014,.051),BLOOM if j%3 else GOLD,4)
	var sprays:Array=[]
	for j in 17:
		var a:=j*2.4
		var size:=.94+.172*cos(j*1.32)
		var at:=TREE+Vector3.UP*(3.062+1.147*absf(cos(j*3.42)))
		sprays.append(Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*size),at))
	scenery.group(root,"FloweringSprig",sprays)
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
	var offset:=Vector3(1.223,.192,.649) if near else Vector3(-.084,.177,-1.516)
	if speaker.is_empty() or elapsed<.69:
		aim=SPOT+Vector3(.452,1.031,.574)
		offset=Vector3(3.176,.661,-.081)
	w.view.frame(aim+offset,aim,42.,dt,cut or last!=speaker)
	last=speaker
	cut=false

func end() -> void:
	w.props.family.restore()
