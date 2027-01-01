extends RefCounted

# The origin of each GLB panel is the actor's footfall. Keep the work
# coordinate system in metres, relative to the ocean stage.
const SURFACE=preload("res://mithila/space/scenery/setu.gdshader")
const WATER=preload("res://mithila/space/scenery/setu_water.gdshader")
const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const GATE_RISE:=3.104
const LANDING_LENGTH:=11.05
const MAP_SIZE:=Vector2i(128,512)
const MAP_STEP:=.3125
const LANE:=2.042
const SPAN:=2.729
const HEIGHT:=1.248
const SHOAL:=.613
const RED:=Color("ae3922")
const AQUA:=Color("459b8b")
const FORMS:={"T":"SetuLog","B":"SetuReed","L":"SetuLow"}
var kit
var parent:Node3D
var ink:=ShaderMaterial.new()
var water:ShaderMaterial
var mask:=Image.create_empty(MAP_SIZE.x,MAP_SIZE.y,false,Image.FORMAT_R8)
var foundation:ImageTexture
var changed:=false
var floats:Array[MeshInstance3D]=[]

func setup(scenery,root:Node3D,sea:ShaderMaterial) -> void:
	kit=scenery
	parent=root
	water=sea
	water.set_shader_parameter("map_scale",Vector2.ONE/Vector2(MAP_SIZE)/MAP_STEP)
	ink=finish(kit,parent,water)

static func finish(scenery,root:Node3D,sea:ShaderMaterial) -> ShaderMaterial:
	var surface:=ShaderMaterial.new()
	surface.shader=SURFACE
	for key in ["stone","timber","weave","mineral"]:
		surface.set_shader_parameter(key,scenery.material.get_shader_parameter(key))
	for key in ["foam_map","evening"]:
		surface.set_shader_parameter(key,sea.get_shader_parameter(key))
	surface.set_shader_parameter("sea_level",root.global_position.y)
	return surface

static func point(k:Vector2i,last:int,low:bool) -> Vector3:
	return Vector3((k.x-2)*LANE,SHOAL if low else HEIGHT,(last*.5-k.y)*SPAN)

static func form(kind:String,seed:int) -> String:
	return "SetuStone"+str(seed%3) if kind=="R" else FORMS[kind]

func prop(key:String,at:=Vector3.ZERO,yaw:=.0,scale:=1.) -> MeshInstance3D:
	var piece:MeshInstance3D=kit.prop(parent,key,at,yaw,scale)
	piece.material_override=ink
	return piece

func group(key:String,poses:Array) -> void:
	if poses.is_empty():return
	var part:Mesh=kit.meshes[key]
	# Keep each run along the channel independently cullable, including
	# the long hauling route with over a hundred walkable panels.
	var count:=maxi(1,floori(54000./part.surface_get_array_index_len(0)))
	for i in range(0,poses.size(),count):
		var batch:MultiMeshInstance3D=kit.group(parent,key,poses.slice(i,mini(poses.size(),i+count)))
		batch.material_override=ink

func fixed_floor(states:Dictionary,last:int) -> void:
	var panels:={}
	for k:Vector2i in states:
		var kind:String=states[k]
		stamp(k,last,kind)
		var id:=form(kind,k.x+2*k.y)
		if id not in panels:panels[id]=[]
		var rad:=PI if posmod(2*k.x+3*k.y,7)<3 else .0
		panels[id].append(Transform3D(Basis(Vector3.UP,rad),point(k,last,kind=="L")))
	for key:String in panels:group(key,panels[key])

func flag(at:Vector3,paint:Color,size:float) -> MeshInstance3D:
	var id:=0 if paint==RED else 1 if paint==AQUA else 2
	var peg:=prop("SetuFlag"+str(id),at,.0,size)
	peg.extra_cull_margin=.21*size
	return peg

func approach(at:Vector3,side:float,limit:=71.23) -> void:
	# Run the approach out into haze. On the fourth evening stop against
	# the reef, short of the southern rampart. Never rail a playable lane.
	var start:=absf(at.z)+.5*SPAN
	var extent:=limit-start
	var count:=clampi(roundi(extent/(3.*SPAN)),1,7)
	var length:=extent/count
	var basis:=Basis(Vector3.UP,PI if side<.0 else .0).scaled(Vector3(1.,1.,length/(3.*SPAN)))
	var spans:=[]
	for i in count:
		var centre:=Vector3(.0,at.y,side*(start+length*(i+.5)))
		spans.append(Transform3D(basis,centre))
	group("SetuSpan",spans)
	shadow(Vector3(.0,.0,side*(start+.5*extent)),Vector2(5.*LANE,extent),.95)

func landing(gate_z:float) -> void:
	var inkstone:=FORT.finish(kit,Color("a93838"),true)
	for key in ["SetuStair","SetuSill"]:
		var model:MeshInstance3D=kit.prop(parent,key,Vector3(.0,.0,gate_z))
		model.material_override=inkstone
	shadow(Vector3(.0,.0,gate_z+6.),Vector2(5.77,10.),1.)

func offshore(day:int) -> void:
	if day not in [2,3]:return
	# The east side of the broken reach is the rescue channel. Keep its
	# seven moving islands and both return cameras entirely clear.
	var yards:=[]
	var stakes:=[]
	for s:float in [-1.,1.]:
		var fore:=day==3 and s>.0
		var stations:Array=[-23.,25.57] if fore else [-28.,-9.,14.,31.]
		for i in stations.size():
			var z:float=stations[i]+1.7*sin(i*1.947+day*2.6+s)
			var angle:=-s*1.397+.11*sin(z*1.841)
			var x:float=s*((17.84 if s<.0 else 15.701)+1.124*cos(day*1.73+i+s))
			var large:=(i+day+(1 if s>.0 else 0))%2==0
			if large:
				yards.append(Transform3D(Basis(Vector3.UP,angle),Vector3(x,.0,z)))
				shadow(Vector3(x,.0,z),Vector2(4.12,3.62),.89)
			else:
				var id:="SetuFloat" if (i<2)==(s<.0) else "SetuCargo"
				floats.append(prop(id,Vector3(x*.846,.0,z),angle*1.864,.91+.071*sin(z)))
				shadow(Vector3(x*.846,.0,z),Vector2(3.18,5.481),.79)
			for k:float in [-1.,1.]:
				var marker:=Vector3((-11.897 if s<.0 else 9.585)+.36*sin(z),.0,z+k*(4.671+.41*cos(z)))
				stakes.append(Transform3D(Basis(Vector3.UP,angle*.348),marker))
				shadow(marker,Vector2(.842,.842),.91)
	group("SetuYard",yards)
	group("SetuMarker",stakes)

func shadow(point_at:Vector3,size:Vector2,value:float) -> void:
	var p:=Vector2(point_at.x,point_at.z)
	var centre:=Vector2(MAP_SIZE)*.5
	var lower:=Vector2i(((p-size*.5)/MAP_STEP+centre).round())
	var upper:=Vector2i(((p+size*.5)/MAP_STEP+centre).round())
	var area:=Rect2i(lower,upper-lower).intersection(Rect2i(Vector2i.ZERO,MAP_SIZE))
	mask.fill_rect(area,Color(value,.0,.0))
	changed=true

func stamp(k:Vector2i,last:int,kind:String) -> void:
	var weight:=.0 if kind=="." else .61 if kind=="L" else 1. if kind=="R" else .794
	shadow(point(k,last,false),Vector2(LANE,SPAN),weight)

func wash(tide:float,age:float) -> void:
	if changed:
		if not foundation:
			foundation=ImageTexture.create_from_image(mask)
			water.set_shader_parameter("foundations",foundation)
		else:foundation.update(mask)
		changed=false
	water.set_shader_parameter("tide",tide)
	ink.set_shader_parameter("clock",age)
	ink.set_shader_parameter("tide",tide)
	for raft in floats:
		# The swell uses the same phases and amplitude as sea.gdshaderinc.
		var p:=raft.position
		var a:=p.z*.633+p.x*.253+age*1.074
		var b:=p.x*.76-p.z*.48+age*1.31
		var c:=(p.x+p.z)*.994-age*.854
		raft.position.y=tide+.615*(.31*sin(a)+.179*sin(b)+.074*sin(c))
		raft.rotation.x=.031*cos(a)-.024*cos(c)
		raft.rotation.z=.043*cos(b)
