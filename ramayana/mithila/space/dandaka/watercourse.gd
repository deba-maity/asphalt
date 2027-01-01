extends RefCounted
# The ford at the apron of the cottage is also where Rama takes his
# first stand against the fourteen. Place it in world space in both.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const EAST:="Shingle"
const WEST:="Banyan stair"
const BRASS:=Color("e3b256")
const LIP:=Color("b1683d")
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
var waves:ShaderMaterial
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
	var scenery=p.w.district.scenery
	scenery.prop(parent,"SpringGully",Vector3.ZERO)
	var flow:=preload("res://mithila/space/scenery/brook.gd").water(p.w.view.pigments.sunset)
	for s:float in [-1.,1.]:
		var road:String="SpringShingle" if s>.0 else "BanyanStair"
		var water:String="EastRun" if s>.0 else "WestRun"
		var guide:String="ShingleSign" if s>.0 else "BanyanSign"
		way.append(scenery.prop(parent,road,Vector3.ZERO))
		posts.append(scenery.prop(parent,guide,Vector3.ZERO))
		var stream_mesh:MeshInstance3D=scenery.prop(parent,water,Vector3.ZERO)
		stream_mesh.material_override=flow
		drain.append(stream_mesh)
		var used:bool=s==side
		way.back().visible=raining or used
		posts.back().visible=raining or used
		drain.back().visible=raining
	if raining:
		construct(scenery,flow)
		water_jar()

func construct(scenery,flow:ShaderMaterial) -> void:
	beam=scenery.prop(parent,"CaneTrough",Vector3.ZERO)
	beam.hide()
	waves=flow.duplicate() as ShaderMaterial
	waves.set_shader_parameter("sluice",true)
	var jet:MeshInstance3D=scenery.prop(parent,"SpringJet",Vector3.ZERO)
	jet.material_override=waves
	leader=jet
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
	# A single continuous spout follows the tilt. Its local vertical
	# coordinate is in metres, so aiming never stretches the drop.
	leader.transform=Transform3D(Basis(-right,Vector3.UP,horizontal),start)
	waves.set_shader_parameter("flow_time",t)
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
