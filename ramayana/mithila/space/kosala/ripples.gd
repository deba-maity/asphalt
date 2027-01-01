extends RefCounted

# The rivers occupy different bands of ground. Reflection and shallows
# use the bank coordinates for this particular stretch of water.
const COUNT:=256
const SURFACE:=-.18
var w
var waves:ShaderMaterial
var spray:=MultiMesh.new()
var foam:=ShaderMaterial.new()
var breakers:ShaderMaterial
var last:=0
var fired:=0
var clock:=.0
var shot:=[0,0]
var since:=.0
var edge:=Vector2.ZERO
var following:=false
var rng:=RandomNumberGenerator.new()

func setup(journey) -> void:
	w=journey
	var river:Array=w.layout.water[0]
	edge=Vector2(river[0],river[1])
	rng.seed=3231
	w.district.ground.set_shader_parameter("banks",edge)
	w.district.ground.set_shader_parameter("dusk",w.view.pigments.sunset)
	waves=w.district.water
	if w.layout.get("sea_drop",false):
		waves.shader=preload("res://mithila/space/scenery/overlook.gdshader")
		waves.set_shader_parameter("foam_map",w.district.ground.get_shader_parameter("courtyard"))
		waves.set_shader_parameter("evening",clampf(w.view.pigments.sunset*1.256,.0,1.))
		return
	if w.layout.get("open_coast",false):
		w.district.ground.set_shader_parameter("open_coast",true)
		waves.shader=preload("res://mithila/space/scenery/inlet.gdshader")
		waves.set_shader_parameter("foam_map",w.district.ground.get_shader_parameter("courtyard"))
		waves.set_shader_parameter("evening",clampf(w.view.pigments.sunset*1.256,.0,1.))
		return
	waves.shader=preload("res://mithila/space/kosala/river.gdshader")
	waves.set_shader_parameter("banks",edge)
	waves.set_shader_parameter("wilderness",w.segment.map!="sarayu")
	waves.set_shader_parameter("confluence",w.area=="vatsa")
	waves.set_shader_parameter("cover_map",w.district.ground.get_shader_parameter("shade"))
	waves.set_shader_parameter("hills",w.district.HILLS)
	waves.set_shader_parameter("heavens",w.district.heavens)
	waves.set_shader_parameter("cloud_depth",w.district.cloud_depth)
	waves.set_shader_parameter("swell",preload("res://mithila/space/art/kosala-water-normal.webp"))
	waves.set_shader_parameter("dusk",w.view.pigments.sunset)
	waves.set_shader_parameter("flow",-.71 if w.area in ["ganga","ingudi","paduka","nandigrama"] else 1.)
	if w.district.scenery.meshes.has("RiverReachBanks"):
		preload("res://mithila/space/scenery/riparian.gd").install(w,edge)
	if w.area=="ganga":
		var rock:Vector3=w.props.LOOKOUT.ganga[0][2]
		w.layout.shoals.append([rock.x,rock.z,1.42])
	if not w.layout.shoals.is_empty():white_water(w.area=="prayaga")
	if w.area not in ["ganga","tamasa","prayaga","ingudi","paduka","nandigrama","hermitage","monsoon"]:return
	var draw:=MultiMeshInstance3D.new()
	spray.transform_format=MultiMesh.TRANSFORM_3D
	spray.use_custom_data=true
	spray.instance_count=COUNT
	spray.visible_instance_count=0
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	spray.mesh=quad
	spray.custom_aabb=AABB(Vector3(-55.,-1.,edge.x-5.),Vector3(110.,3.,edge.y-edge.x+10.))
	draw.multimesh=spray
	draw.name="Spray"
	foam.shader=preload("res://mithila/space/kosala/spray.gdshader")
	draw.material_override=foam
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.district.root.add_child(draw)

# One batch for all the rocks in the channel. Read from the same list
# as boat collision and the navigation inset so a white crest is a warning.
func white_water(east:bool) -> void:
	var bed:=PlaneMesh.new()
	bed.size=Vector2(5.,3.89)
	bed.subdivide_width=10
	bed.subdivide_depth=8
	var set_of:=MultiMesh.new()
	set_of.transform_format=MultiMesh.TRANSFORM_3D
	set_of.instance_count=w.layout.shoals.size()
	set_of.mesh=bed
	var direction:=Basis.IDENTITY if east else Basis(Vector3.UP,PI)
	var outcrops:Array=[]
	for i in w.layout.shoals.size():
		var mark:Array=w.layout.shoals[i]
		var size:float=mark[2]
		var at:=Vector3(mark[0],SURFACE+.034,mark[1])
		set_of.set_instance_transform(i,Transform3D(direction.scaled(Vector3(size,1.,size)),at))
		var base:=Basis(Vector3.UP,2.471*i).scaled(Vector3(size,.93+.32*cos(2.39*i),size))
		outcrops.append(Transform3D(base,Vector3(mark[0],SURFACE,mark[1])))
	if w.district.scenery.meshes.has("RippleCrag"):
		var reef:MultiMeshInstance3D=w.district.scenery.group(w.district.root,"RippleCrag",outcrops)
		reef.layers |= 4
	var group:=MultiMeshInstance3D.new()
	group.multimesh=set_of
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.name="WhiteWater"
	breakers=ShaderMaterial.new()
	breakers.shader=preload("res://mithila/space/kosala/breakers.gdshader")
	breakers.set_shader_parameter("swell",preload("res://mithila/space/art/kosala-water-normal.webp"))
	breakers.set_shader_parameter("dusk",w.view.pigments.sunset)
	group.material_override=breakers
	w.district.root.add_child(group)

func splash(point:Vector3,velocity:Vector3,strength:float,count:int) -> void:
	if point.z<edge.x+.39 or point.z>edge.y-.39:return
	for i in count:
		var wiggle:=Vector3(rng.randf_range(-.104,.104),.0,rng.randf_range(-.104,.104))
		var place:=Vector3(point.x,SURFACE+.015,point.z)+wiggle
		var speed:=velocity*rng.randf_range(.38,1.18)+wiggle*(strength*8.5)
		speed.y=rng.randf_range(.41,1.97)*strength
		var draw:=Transform3D(Basis.IDENTITY,place)
		spray.set_instance_transform(last,draw)
		spray.set_instance_custom_data(last,Color(speed.x,speed.y,speed.z,clock))
		fired+=1
		last=(last+1)%COUNT
	spray.visible_instance_count=mini(fired,COUNT)

func undertow(boat:Node3D,speed:float,scale:Vector2) -> void:
	var pos:=boat.position
	var fore:=boat.basis.z
	waves.set_shader_parameter("vessel",Vector4(pos.x,pos.z,fore.x,fore.z))
	waves.set_shader_parameter("extent",Vector4(scale.x,scale.y,smoothstep(.12,2.86,absf(speed)),.0))
	following=true

func tick(dt:float) -> void:
	clock+=dt
	since+=dt
	waves.set_shader_parameter("clock",clock)
	if breakers:breakers.set_shader_parameter("clock",clock)
	if spray.instance_count<=.0:return
	if fired>0:foam.set_shader_parameter("clock",clock)
	var moving:bool=w.phase=="activity" and not w.tasks.preparing
	var mode:String=w.tasks.mode if moving else ""
	if w.props.boat and w.props.boat.visible:
		var raft:bool=w.area=="prayaga"
		var speed:float=w.tasks.ride.speed if mode in ["boat","raft","barge"] else .0
		var boat:Node3D=w.props.boat
		undertow(boat,speed,Vector2(1.35,2.21) if raft else Vector2(1.05,3.82))
		if absf(speed)>.52 and since>.073:
			since=.0
			for side in [-1.,1.]:
				var p:=boat.to_global(Vector3(side*(1.27 if raft else .69),.0,1.91 if raft else 2.58))
				splash(p,boat.basis.x*(.59*side)-boat.basis.z*(.42*speed),absf(speed)*.164,4)
	elif mode=="ford":
		var coach=w.props.coach
		var cart:Node3D=coach.cart
		var speed:float=w.tasks.ride.speed
		undertow(cart,speed,Vector2(1.41,1.116))
		for j in 2:
			var team=coach.horses[j]
			if shot[j]!=team.strikes:
				shot[j]=team.strikes
				var p:Vector3=team.soles[team.footfall].global_position
				splash(p,-cart.basis.z*speed*.42,1.13,14)
			if since>.052 and absf(speed)>.04:
				var rim:Vector3=coach.wheels[j].global_position
				splash(rim,-cart.basis.z*speed*.393,.89,6)
		if since>.052:since=.0
	elif following:
		waves.set_shader_parameter("extent",Vector4.ZERO)
		following=false
