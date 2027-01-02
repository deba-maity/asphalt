extends RefCounted

# A single grove for Hanuman's arrival, the broken garden and his return.
# The tree beside Sita is always separate from the breakable orchard.
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const TREE:=Vector3(-1.,.0,-13.)
const SPOT:=Vector3(0.,.0,-11.5)
const LAND:=Vector3(1.,.0,-10.)
const ORCHARD:=[Vector3(-8,0,-15),Vector3(-6.5,0,-6),Vector3(6,0,-15),Vector3(7,0,-8),Vector3(-5,0,-21),Vector3(9,0,-19),Vector3(7,0,-2),Vector3(-9,0,-3),Vector3(-.5,0,-23),Vector3(2.5,0,-5)]
const BRICK:=Color("764637")
var w
var stage:Node3D
var sita
var messenger
var hero_scale:=Vector3.ONE
var base:Node3D
var cut:=true
var last:=""

static func plant(journey,parent:Node3D,kind:String,at:Vector3,yaw:float) -> MeshInstance3D:
	var kit=journey.district.scenery
	var trunk:MeshInstance3D=kit.prop(parent,kind+"Wood",at,yaw)
	if not journey.view.stage_branches:
		journey.view.stage_branches=journey.props.material.duplicate()
	journey.view.stage_branches.set_shader_parameter("garden_wood",true)
	trunk.material_override=journey.view.stage_branches
	# Both surfaces follow the original trunk pivot through the orchard fall.
	# The two materials share the portrait camera's sightline in World.
	var leaves:MeshInstance3D=kit.prop(trunk,kind+"Crown",Vector3.ZERO)
	leaves.material_override=journey.props.leaves_in_view()
	return trunk


static func courtyard(journey,parent:Node3D,orchard:=true,ruined:=false) -> Node3D:
	var root:Node3D=journey.props.bundle(parent,Vector3.ZERO)
	root.name="Ashoka"
	# The simsapa has no hanging stems in the sector facing local +X.
	# Turn that gap towards Sita, keeping the support for the upper boughs.
	var tree:Node3D=plant(journey,root,"Simsapa",TREE,-.983)
	tree.name="SitasTree"
	tree.scale=Vector3(1.091,1.24,1.091)
	if orchard:
		for i in ORCHARD.size():
			var damaged:bool=ruined and i%3!=1
			var t:Node3D=plant(journey,root,"Broken" if damaged else "Sal",ORCHARD[i],1.743*i)
			t.name="Sal"+str(i)
			t.scale=Vector3.ONE*(.729+.026*(i%5))
			if damaged:t.rotation.z=(1.29 if i%2 else -1.437)
	var scenery=journey.district.scenery
	var light_map:="ashoka-fallen" if ruined else "ashoka-garden"
	if scenery.site_maps.has(light_map):
		journey.district.ground.set_shader_parameter("site_light",scenery.site_maps[light_map])
		journey.district.ground.set_shader_parameter("garden",true)
	var panels:={"GardenWall":[],"ForecourtWall":[],"GardenPavilion":[],
		"GardenLattice":[],"ForecourtLattice":[],"GardenVine":[],"GardenWindow":[],
		"FernBed":[],"PetalDrift":[]}
	for face in 4:
		var basis:=Basis(Vector3.UP,PI*.5*face)
		var c:=Vector3(0,0,-12)+basis.z*13.
		for i in range(-5,6):
			if i==0 and face==0:continue
			var p:=c+basis.x*2.47*i
			var kind:="Forecourt" if face==0 else "Garden"
			var shuttered:=posmod(i+face*3,4) in [1,2]
			panels[kind+("Lattice" if shuttered else "Wall")].append(Transform3D(basis,p))
			var inner:=basis.rotated(Vector3.UP,PI)
			if posmod(i*2+face,5) in [1,3]:
				var height:=3.26 if face==0 else 4.81
				var angle:=.06*sin(float(i+face))
				panels.GardenVine.append(Transform3D(inner.rotated(Vector3.UP,angle),p+inner.z*.564+Vector3.UP*height))
			if face!=0 and abs(i)!=5 and posmod(i*7+face,4)==0:
				panels.GardenWindow.append(Transform3D(inner,p))
			if abs(i)<5 and (face!=0 or abs(i)>1):
				var scale_bed:=.696+.146*cos(float(face*7+i*2))
				var bed:=p+inner.z*(.927+.121*cos(float(i*3)))
				panels.FernBed.append(Transform3D(Basis(Vector3.UP,i*2.11).scaled(Vector3.ONE*scale_bed),bed))
			if face==2 and i%2==0:
				var size:=1.24-.092*absf(i)
				var tower:=Basis.IDENTITY.scaled(Vector3(1.,size,1.))
				panels.GardenPavilion.append(Transform3D(tower,p+basis.z*1.936))
	scenery.prop(root,"GardenGate",Vector3(.0,.0,.896))
	scenery.prop(root,"GateBrackets",Vector3(.0,.0,.896))
	# Plant at the feet of the trunks. Preserve the two clear routes across
	# the pond, the guard line and the speaker marks at the simsapa.
	if orchard:
		for i in ORCHARD.size():
			var yaw:=i*1.912
			var bed:Vector3=ORCHARD[i]
			var outward:=signf(bed.x)
			if i!=9:
				panels.FernBed.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*.818),bed+Vector3.RIGHT*outward*.534))
			panels.PetalDrift.append(Transform3D(Basis(Vector3.UP,yaw),bed))
	for i in 6:
		var a:=2.38+i*.797
		var at:=TREE+Vector3(cos(a),.0,sin(a))*1.624
		# Leave room for the long side of the fern fronds as well as the
		# root ball beside the speaker. Keep the petal drift in place.
		if at.distance_to(SPOT)>1.29:
			var patch:=at if at.distance_to(SPOT)>1.86 else SPOT+(at-SPOT).normalized()*1.91
			panels.FernBed.append(Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*.821),patch))
		panels.PetalDrift.append(Transform3D(Basis(Vector3.UP,a),at))
	for key:String in panels:scenery.group(root,key,panels[key])
	var sprays:Array=[]
	for j in 17:
		var a:=j*2.4
		var size:=.94+.172*cos(j*1.32)
		var at:=TREE+Vector3.UP*(3.062+1.147*absf(cos(j*3.42)))
		sprays.append(Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*size),at))
	scenery.group(root,"FloweringSprig",sprays)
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
	sita.set_meta("ashoka_grove",true)
	sita.position=SPOT
	sita.rotation.y=.59
	messenger=VANARA.spawn(stage,"hanuman")
	hero_scale=messenger.scale
	messenger.scale*=.714
	messenger.position=LAND
	messenger.rotation.y=-2.479

func performance(dt:float,elapsed:float,speaker:String,low:=.49,posing:="idle",expression:="") -> void:
	w.props.family.restore()
	var eye:Vector3=messenger.eye_position()
	var aim:Vector3=eye-sita.position
	sita.rotation.y=lerp_angle(sita.rotation.y,atan2(aim.x,aim.z),1.-exp(-7.14*dt))
	sita.acting(sita.rest_clip,dt,elapsed,w.clock,{},.0,expression if expression!="" else "tender" if speaker=="Sita" else "resolve",eye,true)
	if low>.0:w.props.family.body(sita).lower(low,.216,true,true)
	var face:Vector3=sita.position+Vector3.UP*(1.509-.604*low)
	messenger.play(elapsed,dt,"talk" if speaker=="Hanuman" else posing,face)

func reunion(dt:float,elapsed:float,speaker:String,mercy:=false,line:=0) -> void:
	var face:="tender" if mercy else "warm" if line>=1 else "resolve"
	performance(dt,elapsed,speaker,.49,"idle",face)
	var motion:=.058*sin(elapsed*1.782)-.079 if mercy else .052*cos(elapsed*1.386)
	w.props.family.body(sita).bend("Head",motion)
	var near:=speaker=="Sita"
	var aim:Vector3=sita.position+Vector3.UP*1.138 if near else messenger.eye_position()
	var offset:=Vector3(.883,.136,.923) if near else Vector3(-.084,.177,-1.516)
	if speaker.is_empty() or elapsed<.69:
		aim=SPOT+Vector3(.452,1.031,.574)
		offset=Vector3(3.176,.661,-.081)
	w.view.frame(aim+offset,aim,42.,dt,cut or last!=speaker)
	last=speaker
	cut=false

func end() -> void:
	if is_instance_valid(sita):sita.remove_meta("ashoka_grove")
	w.props.family.restore()
