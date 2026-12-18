extends RefCounted
# The same street, household and offering the player knew as Rama. One
# surviving light leads the two younger brothers through a changed city.
const BOYS:=["bharata","shatrughna"]
const AT:=Vector3(164.,.0,.0)
const TABLE:=AT+Vector3(.0,.0,.681)
const CHARIOT:=Vector3(.0,.0,67.)
var w
var lamp:MeshInstance3D
var dais:MeshInstance3D
var vessels:Array[MeshInstance3D]=[]
var waiting:Vector3
var table:Node3D
var spots:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var loaded:=false
var contact:=.0
var age:=.0

func build(journey) -> void:
	w=journey
	var p=w.props
	lamp=p.part("dipika",p.root)
	var light:=MeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE*.741
	light.mesh=mesh
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position=Vector3(.0,.136,.186)
	var halo:=ShaderMaterial.new()
	halo.shader=preload("res://mithila/space/kosala/wick.gdshader")
	halo.set_shader_parameter("strength",1.51)
	light.material_override=halo
	lamp.add_child(light)
	lamp.hide()
	table=p.bundle(p.root,TABLE)
	dais=p.part("water_table",table)
	for side in [-1.,1.]:
		var jar:MeshInstance3D=p.part("kalasha",p.root,TABLE+Vector3(.451*side,.653,.0))
		vessels.append(jar)
	table.hide()

func update_leg() -> void:
	var n:int=w.leg
	var cart:Node3D=w.props.coach.cart
	cart.visible=n>=5
	cart.position=CHARIOT
	cart.rotation.y=.0
	lamp.visible=n in [1,2]
	for jar in vessels:jar.visible=n==6
	if n==1:light(w.view.actors.dipika)
	if n==2:light(w.hero)
	if n==6:carry()

func ready(person,ahead:float,height:float) -> Vector3:
	return w.props.family.bind_point(person,"spine_03",Vector3(.0,height,ahead))

func light(person) -> void:
	lamp.show()
	var focus:=ready(person,.396,-.152)
	var place:Vector3=w.props.hands.balance(person,focus,.108)
	lamp.position=place-Vector3.UP*.037
	lamp.rotation.y=person.rotation.y
	w.props.hands.carry(person,place,.108,1.,.231)
	person.bends.sample()

func carry() -> void:
	for j in 2:
		var person=w.view.actors[BOYS[j]]
		var focus:=ready(person,.359,-.167)
		var place:Vector3=w.props.hands.balance(person,focus,.137)
		vessels[j].position=place-Vector3.UP*.124
		vessels[j].rotation.y=person.rotation.y
		w.props.hands.carry(person,place,.137,1.,.23)
		person.bends.sample()

func follow() -> void:
	if w.phase!="roam":return
	if w.leg==1:light(w.view.actors.dipika)
	if w.leg==2:light(w.hero)
	if w.leg==6:carry()

func stage(scene:String,p:Vector3) -> void:
	if scene=="waiting":
		waiting=p
		lamp.show()
	if scene=="ashes":
		lamp.show()
		lamp.position=AT+Vector3(-1.05,.043,.628)
		lamp.rotation.y=.0
	if scene=="council":
		table.show()
		for j in 2:
			vessels[j].show()
			vessels[j].position=TABLE+Vector3(-.449 if j==0 else .449,.653,.0)

func leave(scene:String) -> void:
	if scene=="council":table.hide()
	if scene=="ashes":lamp.hide()
	if scene=="silent":w.district.grade.set_shader_parameter("cut",.0)

func exchange(f:float) -> void:
	var hostess=w.view.actors.dipika
	var prince=w.hero
	var hands=w.props.hands
	var gift:=smoothstep(.173,.751,f)
	var reach:=smoothstep(.026,.394,f)
	var let_go:=smoothstep(.581,.935,f)
	hostess.position=waiting+Vector3(-.414,.0,-.074)
	prince.position=waiting+Vector3(.412,.0,.074)
	hostess.rotation.y=1.383
	prince.rotation.y=-1.763
	w.props.family.body(prince).bow(.056+.12*sin(PI*gift))
	w.props.family.body(hostess).bow(.064+.09*sin(PI*gift))
	var event:Vector3=ready(hostess,.366,-.139).lerp(ready(prince,.339,-.143),gift)
	var pos:Vector3=hands.balance(hostess,event,.101).lerp(hands.balance(prince,event,.125),gift)
	if reach>.99 and let_go<.01:
		pos=hands.balance(prince,pos-Vector3.UP*.031,.126)+Vector3.UP*.031
		pos=hands.balance(hostess,pos+Vector3.UP*.011,.102)-Vector3.UP*.011
	lamp.position=pos-Vector3.UP*.041
	lamp.rotation.y=1.391
	hands.carry(hostess,pos+Vector3.UP*.011,.102,1.-let_go,.23)
	hands.carry(prince,pos-Vector3.UP*.031,.126,reach,.187)
	hostess.bends.sample()
	prince.bends.sample()

func mother(line:int,f:float) -> void:
	var b=w.props.family
	var son=w.hero
	var queen=w.view.actors.kausalya
	var kneel:=smoothstep(.0,.52,f) if line==1 else 1. if line>1 else .0
	var forgive:=smoothstep(.047,.743,f) if line==3 else .0
	var grief:=smoothstep(.0,.491,f) if line==2 else 1.-forgive if line==3 else .0
	var gap:=.793-.119*kneel-.332*forgive
	queen.position=AT+Vector3(-gap*.5,.0,-.043)
	queen.rotation.y=1.432
	son.position=AT+Vector3(gap*.5,.0,.073)
	son.rotation.y=-1.811
	b.body(son).lower(kneel,.326+.531*grief,true,false)
	b.body(queen).bow(.176+.511*forgive)
	var head:=b.bind_point(son,"Head",Vector3(.0,.037,.0)) as Vector3
	var closeness:float=forgive
	b.raise_hand(queen,false,head+Vector3(-.016,-.063,.097),closeness,.092)
	b.raise_hand(queen,true,head+Vector3(.025,.081,-.074),closeness,.069)
	if kneel>.0:
		var low:=b.bind_point(son,"pelvis",Vector3(.0,.117,.319)) as Vector3
		w.props.hands.carry(son,low,.158,kneel,.213)
		son.bends.sample()
	queen.bends.sample()

func protect(line:int,f:float) -> void:
	var maid=w.view.actors.manthara
	var brother=w.view.actors.shatrughna
	var captain=w.view.actors.warden
	var prince=w.hero
	var b=w.props.family
	var p:Vector3=w.acting.take.anchor
	var close:=smoothstep(.09,.6,f) if line==1 else 1. if line>1 else .0
	var stop:=smoothstep(.017,.519,f) if line==2 else 1. if line>2 else .0
	var release:=smoothstep(.08,.974,f) if line==3 else .0
	brother.position=p+Vector3(-1.247+.611*close-.319*stop,.0,-.036+.167*close)
	maid.position=p+Vector3(.344+.276*close,.0,-.144-.168*close)
	captain.position=p+Vector3(1.054,.0,-.961)
	captain.rotation.y=-.894
	prince.position=p+Vector3(-1.291+.901*stop,.0,-1.439+1.431*stop)
	brother.rotation.y=1.446+.253*stop-.21*release
	prince.rotation.y=lerp_angle(.654,-1.425,stop)
	maid.rotation.y=-1.267
	b.body(maid).bow(.081+.139*close)
	var mark:=b.bind_point(brother,"upperarm_l",Vector3(.035,-.053,.073)) as Vector3
	b.raise_hand(prince,false,mark,stop*(1.-release),.21)
	b.body(brother).bow(.103*close+.171*release)

func council(line:int,f:float) -> void:
	var travel:=smoothstep(.0,.462,f) if line==2 else 1. if line>2 else .0
	var grip:=smoothstep(.367,.609,f) if line==2 else 1. if line>2 else .0
	var up:=smoothstep(.596,.984,f) if line==2 else 1. if line>2 else .0
	for j in 2:
		var boy=w.view.actors[BOYS[j]]
		var s:float=-1. if j==0 else 1.
		var near:=TABLE+Vector3(.451*s,.0,-.514)
		boy.position=near+Vector3(.099*s,.0,-.527)*(1.-travel)
		boy.rotation.y=lerp_angle(-s*1.127,.0,travel)
		w.props.family.body(boy).bow(.776*travel*(1.-up))
		var jar:=vessels[j]
		var spot:=TABLE+Vector3(.45*s,.777,.0)
		var destination:=ready(boy,.359,-.168)
		spot=spot.lerp(destination,up)
		spot=spot.lerp(w.props.hands.balance(boy,spot,.137),grip)
		jar.position=spot-Vector3.UP*.124
		w.props.hands.carry(boy,spot,.137,grip,.27)
		boy.bends.sample()

func pose(scene:String,line:int,f:float) -> void:
	var b=w.props.family
	match scene:
		"silent":
			if line==0:w.district.grade.set_shader_parameter("cut",1.-smoothstep(.0,.26,f))
			else:w.district.grade.set_shader_parameter("cut",.0)
		"waiting":exchange(f if line==0 else 1.)
		"ashes":
			var collapse:=smoothstep(.047,.67,f) if line==2 else 1. if line>2 else .0
			var queen=w.view.actors.kaikeyi
			var approach:=smoothstep(.015,.87,f) if line==3 else 1. if line==4 else .0
			w.hero.position=AT+Vector3(-.604,.0,.0)
			queen.position=AT+Vector3(.883-.954*approach,.0,-.247+.104*approach)
			queen.rotation.y=-1.316
			var tilt:=.531-.32*smoothstep(.17,.562,f) if line==4 else .542
			b.body(w.hero).lower(collapse,tilt,false,false)
			b.body(queen).bow(.572*approach)
			var hold:Vector3=b.bind_point(w.hero,"upperarm_l",Vector3(.079,.0,.019))
			b.raise_hand(queen,false,hold,approach*(1.-smoothstep(.04,.677,f) if line==4 else 1.),.123)
		"innocence":mother(line,f)
		"mercy":protect(line,f)
		"council":council(line,f)
	for id in w.acting.take.names:w.view.sync_shadow(id)

func lens(scene:String,line:int,f:float) -> Array:
	if scene=="silent":
		if line==0:
			var centre:=Vector3(.0,1.17,73.91)
			return [Vector3(-3.145+2.67*f,5.84-3.37*f,63.14+f*5.38),centre,42.2,1]
		var eye:=Vector3(.44+.79*f,1.4,71.26)
		return [eye,Vector3(.0,1.347,75.),34.6,2]
	if scene=="waiting" and line==0:
		var focus:=lamp.position+Vector3.UP*(.071+.311*f)
		return [waiting+Vector3(-.08,.95+.532*f,1.571+.817*f),focus,33.7,3]
	if scene=="ashes":
		if line==0:return [AT+Vector3(-1.509,1.345,3.97),AT+Vector3(.0,1.183,-.23),34.,3]
		if line==2:return [AT+Vector3(.14,1.358,3.171),AT+Vector3(-.133,1.37-.313*smoothstep(.047,.67,f),.0),36.6,4]
		if line==3:return [AT+Vector3(-1.04,1.239,2.58),AT+Vector3(-.051,1.176,.0),39.,5]
		if line==4:
			var face:Vector3=w.hero.eye_position()
			return [face+Vector3(1.25-.41*f,-.098+.157*f,1.134),face-Vector3.UP*.069,27.,4]
	if scene=="innocence":
		var at:=AT+Vector3(.0,1.12,.0)
		if line==1:return [at+Vector3(-1.341,.073,2.46),at+Vector3(.143,.189-f*.283,.0),31.,6]
		if line==3:return [at+Vector3(.907,.123,2.64-.325*f),at+Vector3(.0,-.024,.0),34.,7]
	if scene=="mercy":
		var at:Vector3=w.acting.take.anchor+Vector3(.0,1.226,-.174)
		if line==0:return [at+Vector3(-.66+f*.5,1.652-.747*f,4.77),at,37.4,2]
		if line==1:return [at+Vector3(.131,.156,3.654-.476*f),at,31.7,3]
		if line==2:return [at+Vector3(-1.372,.143,3.134-.462*f),at,31.4,3]
	if scene=="council":
		var at:=AT+Vector3(.0,1.174,.0)
		if line==0:return [at+Vector3(-.714+f*.893,.681,5.244),at,32.3,1]
		if line==2:return [at+Vector3(1.148-.729*f,.46,3.26),at-Vector3.UP*.133,31.6,3]
	return []

func boarding() -> void:
	age=.0
	loaded=false
	contact=.0
	for j in 2:
		var who=w.view.actors[BOYS[j]]
		spots[j]=who.transform
		who.stop()
		who.travelling=false
	w.view.has_shown=false

func deliver(dt:float,f:float) -> void:
	age+=dt
	var arrive:=smoothstep(.0,.506,f)
	var handle:=smoothstep(.442,.749,f)
	var free:=smoothstep(.766,.928,f)
	for j in 2:
		var side:float=-1. if j==0 else 1.
		var who=w.view.actors[BOYS[j]]
		who.position=CHARIOT+Vector3(.474*side,.0,-4.149+2.163*arrive)
		who.rotation.y=.0
		var moving:=arrive<.979
		var clip:String=who.pace_clip if moving else who.rest_clip
		var t:float=(arrive*1.391+.071*j)*who.player.get_animation(clip).length if moving else age
		var finish:=CHARIOT+Vector3(.478*side,1.164,-1.459)
		who.acting(clip,dt,t,w.clock,{},.0,"resolve",finish,true)
		w.props.family.body(who).bow(.301*handle*(1.-free))
		var point:=ready(who,.379,-.153).lerp(finish,handle)
		var fit:Vector3=w.props.hands.balance(who,point,.136)
		point=fit.lerp(point,smoothstep(.671,.752,f))
		if handle>=.999 and free<.01:contact=maxf(contact,point.distance_to(fit))
		vessels[j].position=point-Vector3.UP*.124
		w.props.hands.carry(who,point,.136,1.-free,.239)
		who.bends.sample()
		w.view.sync_shadow(BOYS[j])
	if f>.751 and not loaded:
		loaded=true
		w.foley.play("timber",-16.)
	var focus:=CHARIOT+Vector3(.0,1.13,-3.811+2.079*arrive)
	var eye:=focus+Vector3(2.76+.518*f,.881,-.757-f*1.79)
	w.view.frame(eye,focus,36.1,dt,false)
	if f>=1.:
		for j in 2:w.view.actors[BOYS[j]].transform=spots[j]
