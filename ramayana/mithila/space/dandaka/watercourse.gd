extends RefCounted
# The ford at the apron of the cottage is also where Rama takes his
# first stand against the fourteen. Place it in world space in both.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const EAST:="Shingle"
const WEST:="Banyan stair"
const ROOT:=Color("86502c")
const CANE:=Color("bd8b4d")
const TIE:=Color("e0b561")
const BRASS:=Color("e3b256")
const WATER:=Color("52827e")
const MUD:=Color("5e4228")
const LIP:=Color("b1683d")
const BANK:=Color("776d5c")
var parent:Node3D
var drain:Array[Node3D]=[]
var way:Array[Node3D]=[]
var posts:Array[Node3D]=[]
var beam:Node3D
var start:=Vector3.ZERO
var end:=Vector3.ZERO
var strike:=Vector3.ZERO
var mouth:=Vector3.ZERO
var leader:Node3D
var waves:MultiMesh
var jug:Node3D
var surface:Node3D
var stream:Node3D
var level:=1.

static func flank(choice:Dictionary) -> float:
	return float(choice.get("dry_side",1 if choice.get("water",WEST)==EAST else -1))

static func marker(side:float) -> Vector2:return Vector2(2.723*side,3.)
static func shelf(side:float) -> Vector3:return Vector3(2.713*side,.974,1.774)
static func gully(side:float) -> Vector3:return Vector3(4.677*side,.111,-.193)
static func name(side:float) -> String:return EAST if side>.0 else WEST

static func dry_path(side:float) -> PackedVector2Array:
	return PackedVector2Array([marker(side),Vector2(2.69*side,-2.43),Vector2(-2.961,-6.73),Vector2(-6.804,-10.214)])

func make(p,raining:bool,side:float) -> void:
	parent=p.bundle(p.root,Vector3.ZERO)
	parent.name="CottageFootpath"
	var clay:=FORM.new()
	for i in 37:
		var x:=-6.7+.37*i
		var bend:=sin(x*.911)*.461
		var high:=.05+.024*sin(1.17*i)
		var pos:=Vector3(x,.0,1.451+bend)
		clay.oval(pos-Vector3.UP*.027,Vector3(.671,.057,1.533),MUD.lightened(.057*cos(float(i))),8)
		for k in [-1.,1.]:
			clay.oval(pos+Vector3(.0,.0,1.317*k),Vector3(.41,high,.21),BANK,6)
	clay.finish(parent)
	for s:float in [-1.,1.]:
		var stone:=s>.0
		var road:=FORM.new()
		var haze:=FORM.new()
		var guide:=FORM.new()
		var line:=dry_path(s)
		for j in 21:
			var t:=j/20.
			var pair:=mini(2,int(t*3.))
			var p2:=line[pair].lerp(line[pair+1],t*3.-pair)
			var p3:=Vector3(p2.x,.0,p2.y)
			var length:=line[pair+1]-line[pair]
			var across:=Vector3(length.y,.0,-length.x).normalized()
			if stone:
				for k in [-1.,1.]:
					road.oval(p3+across*k*.317,Vector3(.45+.041*sin(j*4.31),.087,.489),Color("b9a583") if j%3 else Color("987e60"),7)
			else:
				road.rod(p3-across*.637,p3+across*.637,.084,.105,ROOT if j%2 else CANE,8)
				for k in [-1.,1.]:road.oval(p3+across*(k*.416),Vector3(.061,.123,.056),TIE,5)
		for i in 11:
			var x:=s*(.319+i*.63)
			haze.oval(Vector3(x,.014,1.451+.461*sin(x*.91)),Vector3(.615,.114,1.141+.117*cos(i*1.31)),WATER.lightened(.066*sin(i*1.27)),10)
		var socket:=shelf(s)+Vector3(.615*s,.0,.0)
		guide.rod(Vector3(socket.x,.0,socket.z),socket,.056,.069,ROOT)
		for k in 4:guide.oval(socket-Vector3.UP*(.086+.039*k),Vector3(.084,.023,.087),TIE,6)
		if s<.0:
			guide.rod(socket,socket+Vector3(-.481,.197,.056),.046,.037,ROOT)
			for j in 6:
				var tip:=socket+Vector3(-.481+sin(j*3.74)*.266,.197+.124*sin(j),.184*cos(j*3.31))
				guide.oval(tip,Vector3(.214,.038,.104),Color("979e43"),6,.311*sin(j))
		else:
			for j in 5:guide.oval(socket+Vector3(.261,.083*j,.0),Vector3(.193-.018*j,.074,.14),BANK.lightened(j*.076),7)
		way.append(road.finish(parent))
		posts.append(guide.finish(parent))
		drain.append(haze.finish(parent))
		var used:bool=s==side
		way.back().visible=raining or used
		posts.back().visible=raining or used
		drain.back().visible=raining
	if raining:
		construct()
		water_jar()

func construct() -> void:
	var chute:=FORM.new()
	for j in [-1.,1.]:
		chute.rod(Vector3(.0,.057*j,.0),Vector3(.0,.057*j,1.),.055,.052,CANE,7)
		chute.rod(Vector3(.0,.103*j,.0),Vector3(.0,.103*j,1.),.031,.034,TIE,6)
	var wood:=Color("775331")
	for j in 5:
		var p:=Vector3(.0,.0,.143+.191*j)
		chute.rod(p-Vector3(.0,.144,.0),p+Vector3(.0,.144,.0),.019,.019,wood,6)
	beam=chute.finish(parent)
	beam.hide()
	var water:=FORM.new()
	water.oval(Vector3.ZERO,Vector3(.041,.039,.064),Color("91bbb0"),5)
	var drop:=water.finish(parent)
	var batch:=MultiMeshInstance3D.new()
	waves=MultiMesh.new()
	waves.transform_format=MultiMesh.TRANSFORM_3D
	waves.mesh=drop.mesh
	waves.instance_count=29
	batch.material_override=drop.material_override
	batch.multimesh=waves
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)
	leader=batch
	drop.queue_free()
	leader.hide()

func channel(side:float,aim:Vector2,t:float,wet:float) -> void:
	start=shelf(side)
	mouth=gully(side)
	# The open end points downhill. The stream leaves it with a horizontal
	# component and falls into the stone lip below.
	var horizontal:=Vector3(side*1.963+aim.x*1.237,.0,-1.967+aim.y*1.373)
	end=start+horizontal*.781-Vector3.UP*.349
	strike=end+horizontal*.219-Vector3.UP*.514
	var forward:=end-start
	var right:=forward.normalized().cross(Vector3.UP).normalized()
	beam.transform=Transform3D(Basis(right.cross(forward.normalized()),right,forward),start)
	beam.show()
	leader.show()
	for i in waves.instance_count:
		var amount:=fposmod(i*.03448+t*.76,1.)
		var place:=start.lerp(end,minf(1.,amount/.64))+Vector3.UP*.084
		var u:=clampf((amount-.64)/.36,.0,1.)
		if u>.0:
			place=end+horizontal*.219*u+Vector3.UP*(.084-.117*u-.481*u*u)
		place+=right*.097*sin(t*3.854+i*3.427)
		waves.set_instance_transform(i,Transform3D(Basis.IDENTITY,place))
	level=wet
	drain[1 if side>.0 else 0].position.y=-.166*(1.-wet)

func water_jar() -> void:
	var vessel:=FORM.new()
	var levels:=[Vector2(.071,-.183),Vector2(.171,-.107),Vector2(.191,.017),Vector2(.116,.127),Vector2(.103,.149),Vector2(.126,.177)]
	for k in levels.size()-1:
		for j in 18:
			var v:=Vector3(cos(j*TAU/18.),.0,sin(j*TAU/18.))
			var u:=Vector3(cos((j+1)*TAU/18.),.0,sin((j+1)*TAU/18.))
			var lo:Vector2=levels[k]
			var hi:Vector2=levels[k+1]
			vessel.section(v*lo.x+Vector3.UP*lo.y,u*lo.x+Vector3.UP*lo.y,u*hi.x+Vector3.UP*hi.y,v*hi.x+Vector3.UP*hi.y,LIP if k!=3 else BRASS,Color("c37a48"))
			if k==1 or k==4:vessel.rod(v*hi.x+Vector3.UP*hi.y,u*hi.x+Vector3.UP*hi.y,.009,.009,BRASS,5)
	jug=vessel.finish(parent)
	jug.position=Vector3(-.771,.192,5.118)
	var liquid:=FORM.new()
	liquid.oval(Vector3.ZERO,Vector3(.107,.014,.107),Color("789f98"),11)
	surface=liquid.finish(jug,Vector3.UP*.162)
	var flow:=FORM.new()
	flow.rod(Vector3.ZERO,Vector3.UP,.014,.023,Color("9fc3ba"),6)
	stream=flow.finish(parent)
	stream.hide()

func pour(tip:Vector3,palm:Vector3) -> void:
	var ray:=palm-tip
	var x:=ray.normalized().cross(Vector3.FORWARD if absf(ray.normalized().z)<.76 else Vector3.RIGHT).normalized()
	stream.transform=Transform3D(Basis(x,ray,x.cross(ray.normalized())),tip)
	stream.show()

func settle(side:float) -> void:
	for i in 2:
		drain[i].hide()
		posts[i].visible=i==(1 if side>.0 else 0)
		way[i].visible=posts[i].visible
	if leader:
		leader.hide()
		beam.hide()
		jug.hide()
		stream.hide()
