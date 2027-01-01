extends RefCounted

# The high pass and its displaced summit are built from the same concentric
# strata. All traveller and landmark positions are local to the high stage.
const G=preload("res://mithila/space/dandaka/carving.gd")
const ALPINE=preload("res://mithila/space/scenery/alpine.gd")
const STONE=preload("res://mithila/space/borrowed/summit_stone.gdshader")
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const HIGH:=SEA.HIGH
const IRON:=Color("514c59")
const ICE:=Color("c4d9df")
const BARK:=Color("6b4032")
const GOLD:=Color("efbe62")
const BLOOM:=[Color("f4d26e"),Color("f9f4d5"),Color("ef845b"),Color("78cbba")]
const BEDS:=[Vector2(-6.21,5.34),Vector2(7.61,-4.91),Vector2(6.77,6.13),Vector2(-7.48,-6.286)]
const ANCIENT:=[Vector3(-20.,-9.56,-25.),Vector3(18.1,-11.55,-30.),Vector3(-1.4,-8.,-18.)]
var w
var sky:=SEA.new()
var root:Node3D
var hero
var stone:=ShaderMaterial.new()
var hands:=HANDS.new()
var age:=.0
var dawn:=.0
var first:=true
var blooms:Array[Node3D]=[]
var flora:Array[Vector3]=[]
var frost:=false
var fragment:Node3D
var shadow:MeshInstance3D

static func mineral(material:ShaderMaterial,daylight:float) -> void:
	material.shader=STONE
	material.set_shader_parameter("grain",preload("res://mithila/space/art/mango-bark.webp"))
	material.set_shader_parameter("scree",preload("res://mithila/space/art/earth.webp"))
	material.set_shader_parameter("dawn",daylight)

func setup(journey,evening:float,sea:=false) -> void:
	w=journey
	dawn=1.-evening
	for plane in w.view.shadow_planes.values():plane.hide()
	for actor in w.view.actors.values():actor.hide()
	root=sky.build(w.tasks.stage,evening,sea)
	root.get_child(0).visible=sea
	mineral(stone,dawn)
	if not sea:valley()
	hero=VANARA.spawn(root,"hanuman")
	shadow=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.04,1.04)
	shadow.mesh=plane
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://sets/contact.gdshader")
	ink.set_shader_parameter("density",.573)
	shadow.material_override=ink
	root.add_child(shadow)
	shadow.hide()

func finish(g,parent:Node3D,at:=Vector3.ZERO) -> MeshInstance3D:
	var mesh:MeshInstance3D=g.finish(parent,at)
	mesh.material_override=stone
	return mesh

func valley() -> void:
	# Build the glacier below the hand-authored jump arc. The stream and
	# two irregular moraines share edge vertices, including at the bends.
	var g:=G.new()
	var previous:=PackedVector3Array()
	const DIST:=[-48.,-31.,-19.,-12.,-7.,-3.76,-1.44,1.44,3.76,7.,12.,19.,31.,48.]
	for row in 49:
		var z:=54.-row*2.25
		var bend:=2.64*sin(z*.214)+1.461*sin(z*.33)
		var line:=PackedVector3Array()
		for i in DIST.size():
			var u:float=DIST[i]
			var bank:=smoothstep(1.441,4.65,absf(u))
			var angle:=i*5.368+row*.832
			var y:=-18.56+.647*cos(.114*z)+bank*(1.512+.241*absf(u)+1.36*cos(angle))
			line.append(Vector3(bend+u*(1.+.122*cos(angle)),y,z))
			if i==0 or row==0:continue
			var tint:=Color("317184") if i==7 else Color("92b2bf") if i in [6,8] else Color("4a5265")
			g.section(previous[i-1],previous[i],line[i],line[i-1],tint,tint.lightened(.127))
		previous=line
	finish(g,root)

# The scripted palm follows ray 2 on HerbCrest's underside when it lifts.
# The same profile is used in tools/mithila/scenery/herbpeak.py.
static func ridge(i:int) -> PackedVector3Array:
	var a:=TAU*i/28.
	var dir:=Vector3(cos(a),.0,sin(a))
	var grain:=cos(1.317*i)+.53*sin(3.167*i)
	var ledge:=sin(2.*a)+.56*sin(5.*a)+.43*grain
	var rim:=2.379+.155*ledge
	return PackedVector3Array([
		Vector3.ZERO,dir*.091,dir*(.413+.051*grain)+Vector3.UP*(.183+.044*ledge),
		dir*(1.234+.154*ledge)+Vector3.UP*(.463+.101*grain),
		dir*(rim-.246+.073*grain)+Vector3.UP*(.864+.157*ledge),
		dir*(rim+.039*grain)+Vector3.UP*(1.187+.091*grain),
		dir*rim+Vector3.UP*1.424])

static func peak(parent:Node3D,scenery) -> Node3D:
	var group:=Node3D.new()
	parent.add_child(group)
	ALPINE.carried_peak(scenery,group)
	var support=preload("res://mithila/space/company/peak_mount.gd")
	support.mount(group,support)
	return group

func carry(_dt:float,roll:float,amount:=1.) -> void:
	if not fragment:fragment=peak(root,w.district.scenery)
	var palm:Vector3=hero.to_global(Vector3(-.264,2.079,.156))
	hands.touch(hero,false,palm,Vector3.UP,hero.global_basis.z.normalized(),amount,.081)
	fragment.lift(hero,Vector3.ZERO,1.)
	fragment.rotation=Vector3(.0,.173+.067*sin(1.776*age),roll)
	fragment.scale=Vector3.ONE*(.862+.138*amount)

func skyline(viewing:=false) -> void:
	ALPINE.skyline(w.district.scenery,self,viewing)

func floor_at(p:Vector2) -> Vector3:
	return Vector3(p.x,ALPINE.meadow_height(p.x,p.y,frost),p.y)

func plateau(winter:=false,flowers:=true) -> void:
	frost=winter
	ALPINE.meadow(w.district.scenery,self,BEDS,flowers)

func marker(g,at:Vector3,ready:bool,size:=1.) -> void:
	var p:Vector2=g.projected(HIGH+at)
	p=p.clamp(Vector2(82.,142.),g.size-Vector2(96.,149.))
	var color:Color=g.MINT if ready else g.GOLD
	g.draw_arc(p,19.*size,.0,TAU,32,g.INK,6.42,true)
	g.draw_arc(p,19.*size,.0,TAU,32,color,2.74,true)
	g.diamond(p,10.*size,color,ready)

func tick(dt:float,run:=.0) -> void:
	hands.restore()
	age+=dt
	sky.move(age,run,hero.position,.784)

func frame(dt:float,eye:Vector3,look:Vector3,lens:float,ground:=INF) -> void:
	shadow.visible=is_finite(ground)
	if shadow.visible:shadow.position=Vector3(hero.position.x,ground+.074,hero.position.z)
	w.view.frame(HIGH+eye,HIGH+look,lens,dt,first)
	first=false

func end() -> void:
	hands.restore()
	for plane in w.view.shadow_planes.values():plane.visible=w.view.quality==0
