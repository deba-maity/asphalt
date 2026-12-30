extends RefCounted
# Nearby doves and pigeons use individual rigs. Beyond the courtyard
# the same flight and pecking phases drive one instanced mesh.
const Bird=preload("res://mithila/space/company/smallbird.gd")
const BIRD:=preload("res://mithila/space/promise/doves.gdshader")
const CONTACT:=preload("res://mithila/space/promise/dove_shadow.gdshader")
const SQUARES:={
	"ford":[[-9,73],[-27,57],[6,17],[32,-25],[-22,-70]],
	"city":[[.3,71],[0,52],[-21,13],[33,-24],[1,-62]],
	"court":[[-.6,71],[20,47],[-12,0],[43,-31],[0,-41]],
	"vigil":[[-21,-73],[-.3,-35],[20,23],[-30,48]]
}
class Dove:
	var home: Vector3
	var position: Vector3
	var seed: float
	var yaw: float
	var elapsed:=-10.
	var length: float
	var loops:=1
	var scale: float
	var body:=.0

static var bird_mesh: ArrayMesh
var wings:=MultiMesh.new()
var contact:=MultiMesh.new()
var material:=ShaderMaterial.new()
var shadow:=ShaderMaterial.new()
var flock: Array[Dove]=[]
var time:=.0
var pen: SurfaceTool
var cream:=false
var roost:Node3D
var birds:=[[],[]]

func batch(root: Node3D,group: MultiMesh,mesh: Mesh,surface: Material,data: bool) -> void:
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=data
	group.use_colors=data
	group.mesh=mesh
	group.instance_count=flock.size()
	if data:
		for i in flock.size():group.set_instance_color(i,Color.WHITE)
	group.visible_instance_count=0
	var holder:=MultiMeshInstance3D.new()
	holder.multimesh=group
	holder.material_override=surface
	holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.extra_cull_margin=.7
	root.add_child(holder)

func near_targets(paths,rng:RandomNumberGenerator) -> void:
	# Feed outside the legs of the three stands. Loose arrows fly through
	# the centre of the lane and the startled flock banks away from it.
	for pos:Vector2 in [Vector2(-4.57,66.33),Vector2(-5.33,65.35),Vector2(-5.97,64.82),
			Vector2(5.24,65.27),Vector2(5.81,63.81),Vector2(6.31,65.22)]:
		if not paths.can_stand(pos):continue
		var dove:=Dove.new()
		dove.home=Vector3(pos.x,.013,pos.y)
		dove.seed=rng.randf()
		dove.yaw=signf(pos.x)*rng.randf_range(1.573,2.272)
		dove.scale=rng.randf_range(1.12,1.31)
		dove.body=.835+.15*rng.randf()
		dove.length=rng.randf_range(11.2,13.33)
		flock.append(dove)

func startle(source:Vector3) -> bool:
	var change:=false
	for d in flock:
		if d.elapsed>=-1.:continue
		var metres:=source.distance_to(d.home)
		if metres>16.3:continue
		# The first bird reacts to the snap of the string. The rest see
		# their neighbours lift. Another shot won't restart a climb.
		d.elapsed=-.038-metres/342.-.26*d.seed
		d.loops=1
		change=true
	return change

func arrive(root: Node3D,area: String,paths,range_side:=false) -> void:
	roost=root
	var rng:=RandomNumberGenerator.new()
	rng.seed=13914
	cream=area in ["ford","court"]
	for spot in SQUARES[area]:
		var places: Array[Vector3]=[]
		for i in 12:
			if places.size()>= (4 if area=="vigil" else 6):break
			var p:=Vector3(spot[0]+rng.randf_range(-2.3,2.3),.013,spot[1]+rng.randf_range(-1.15,1.15))
			if not paths.can_stand(Vector2(p.x,p.z)):continue
			var free:=true
			for other in places:
				if p.distance_squared_to(other)<.44:free=false
			if not free:continue
			var dove:=Dove.new()
			dove.seed=rng.randf()
			dove.yaw=rng.randf_range(-PI,PI)
			dove.home=p
			dove.scale=rng.randf_range(.97,1.22)
			dove.length=rng.randf_range(10.7,13.3)
			dove.body=.95 if (rng.randf()<(.80 if cream else .16)) else dove.seed*.42
			flock.append(dove)
			places.append(p)
	if range_side:near_targets(paths,rng)
	if flock.is_empty():return
	if not bird_mesh:bird_mesh=build()
	material.shader=BIRD
	material.set_shader_parameter("evening",area=="vigil")
	shadow.shader=CONTACT
	var plane:=PlaneMesh.new()
	plane.size=Vector2(.56,.76)
	batch(root,wings,bird_mesh,material,true)
	batch(root,contact,plane,shadow,false)

func tick(hero: Vector3,delta: float,quality: int) -> void:
	if flock.is_empty():return
	time+=delta
	var visible:=0
	var feet:=0
	var occupied:=[0,0]
	var limit:=4 if quality==0 else 9
	var threshold:=49. if quality==0 else 144.
	var range_sq:=894. if quality==0 else 1690.
	for d in flock:
		var seed:=d.seed
		var distance:=hero.distance_squared_to(d.home)
		if distance>range_sq:
			d.elapsed=-10.
			continue
		if d.elapsed< -1. and distance<pow(3.93+seed*1.35,2.):
			d.elapsed=-.055-.22*seed
			d.loops=1
		if d.elapsed>=-1.:d.elapsed+=delta
		var at:=d.home
		var facing:=d.yaw+.14*sin(time*1.51+seed*21.)
		var bank:=.0
		var pitch:=.0
		var flap:=.0
		var pace:=time*(3.16+seed*.31)+seed*64.
		var head:=pow(maxf(.0,sin(pace*.87)),4.)
		if d.elapsed>=.0:
			var launch:=d.elapsed
			var settle:=d.length*d.loops-launch
			if settle<2.74 and distance<100.:
				d.loops+=1
				settle+=d.length
			var takeoff:=smoothstep(.0,1.67,launch)
			var arrive_in:=smoothstep(.0,1.67,settle)
			var climbing:=minf(takeoff,arrive_in)
			var theta:=TAU*launch/d.length
			var spin: float=1. if cos(seed*111.)>0. else -1.
			var start:=d.yaw+spin*.36
			# A gradual turn returns to the same branch of the route with
			# the same heading. Keep the initial climb inside the clear square.
			var radius:=6.5+3.*seed
			var envelope:=smoothstep(.0,2.61,minf(launch,settle))
			var reach: float=radius*(.25+.75*envelope)
			at+=Basis(Vector3.UP,start)*Vector3(spin*reach*(1.-cos(theta)),.0,reach*sin(theta))
			var lift:=smoothstep(.0,.34,minf(launch,settle))
			at.y+=.53*lift+climbing*(7.69+seed*1.42+.43*sin(theta*2.))
			facing=start+spin*theta
			bank=-spin*.41*climbing
			pitch=(arrive_in-takeoff)*-.25
			flap=smoothstep(.0,.16,minf(launch,settle))
			head=.0
			pace=(5.72+seed*.81)*launch*TAU
			at.y+=.024*flap*cos(pace)
			if settle<=.0:d.elapsed=-10.
		d.position=at
		var orient:=Basis.from_euler(Vector3(pitch,facing,bank))
		var place:=Transform3D(orient.scaled(Vector3.ONE*d.scale),at)
		var close:=false
		if at.distance_squared_to(hero)<threshold and occupied[0]+occupied[1]<limit:
			var kind:=int(d.body>.75)
			var index:int=occupied[kind]
			if birds[kind].size()==index:
				var next:=Bird.new()
				if next.fit(roost,"MithilaDove" if kind else "CourtyardPigeon"):
					birds[kind].append(next)
				else:birds[kind].append(null)
			var actor:Bird=birds[kind][index]
			if actor:
				close=true
				actor.model.show()
				actor.model.transform=place
				var look:=Vector3(.71*head,.17*sin(time*3.+seed*42.),.0)
				actor.sample(time+6.*seed,flap,pace,look,.466*head+.19*flap,.076*head)
				occupied[kind]+=1
		if not close:
			wings.set_instance_transform(visible,place)
			wings.set_instance_custom_data(visible,Color(flap,fposmod(pace,TAU)/TAU,head,d.body))
			visible+=1
		if at.y<.96:
			var extent: float=d.scale*(1.-smoothstep(.065,.95,at.y))
			contact.set_instance_transform(feet,Transform3D(Basis(Vector3.UP,facing).scaled(Vector3.ONE*extent),Vector3(at.x,.023,at.z)))
			feet+=1
	for kind in 2:
		for i in range(occupied[kind],birds[kind].size()):
			if birds[kind][i]:birds[kind][i].model.hide()
	wings.visible_instance_count=visible
	contact.visible_instance_count=feet

func point(p: Vector3,n: Vector3,dye: Color,bone: float,side:=.0) -> void:
	pen.set_color(dye)
	pen.set_uv(Vector2(bone,side))
	pen.set_normal(n)
	pen.add_vertex(p)

func ellipsoid(center: Vector3,axes: Vector3,paint: Color,bone: float,tilt:=.0,cols:=10,rows:=6) -> void:
	var turn:=Basis(Vector3.RIGHT,tilt)
	for j in rows:
		for i in cols:
			for e: int in [0,1,2,2,1,3]:
				var u:=TAU*(i+e%2)/cols
				var v:=PI*((j+floori(e*.5))/float(rows)-.5)
				var p:=Vector3(sin(u)*cos(v),sin(v),cos(u)*cos(v))
				point(center+turn*(p*axes),turn*(p/axes).normalized(),paint,bone)

func vane(root: Vector3,length: Vector3,width: Vector3,dye: Color,bone: float,side: float) -> void:
	for k in 3:
		for e: int in [0,1,2,2,1,3]:
			var f: float=[.0,.42,.86,1.][k+(e>>1)]
			var w: float=[.63,1.,.71,.12][k+(e>>1)]
			var p:=root+length*f+width*w*(1. if e%2 else -1.)
			p.y+=.017*sin(f*PI)
			point(p,Vector3.UP,dye*(1.-f*.17),bone,side)

func build() -> ArrayMesh:
	pen=SurfaceTool.new()
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	ellipsoid(Vector3(0,.144,-.003),Vector3(.069,.083,.146),Color("aab1be"),.0,-.29)
	ellipsoid(Vector3(0,.172,.069),Vector3(.054,.082,.063),Color("68868d"),.0,-.45)
	ellipsoid(Vector3(0,.238,.112),Vector3(.047,.049,.054),Color("717d8f"),1.)
	ellipsoid(Vector3(0,.228,.17),Vector3(.012,.011,.036),Color("b57b52"),1.,.15,6,4)
	for side: float in [-1.,1.]:
		ellipsoid(Vector3(.042*side,.247,.127),Vector3(.006,.010,.010),Color("bd7836"),1.,.0,7,4)
		ellipsoid(Vector3(.045*side,.247,.127),Vector3(.006,.0078,.0078),Color("181316"),1.,.0,7,4)
		ellipsoid(Vector3(.0506*side,.2503,.128),Vector3(.00163,.00172,.00165),Color("fff9cd"),1.,.0,5,3)
		ellipsoid(Vector3(.055*side,.158,-.043),Vector3(.022,.049,.13),Color("757e90"),2.,-.32,8,5)
		ellipsoid(Vector3(.024*side,.043,.016),Vector3(.005,.046,.006),Color("b26b64"),3.,-.08,5,3)
		ellipsoid(Vector3(.024*side,.006,.037),Vector3(.012,.003,.034),Color("c76d61"),3.,.0,6,3)
		for i in 11:
			var t:=float(i)/10.
			var shade:=Color("56616f").lerp(Color("b4bcc3"),t)
			var arm:=Vector3(.04*side,.172-.012*t,.077-.161*t)
			var ray:=Vector3((.327-.196*pow(t,1.78))*side,.011-.028*t,.026-.178*t)
			vane(arm,ray,Vector3(.006*side,0.,.026),shade,4.,side)
		for i in 7:
			var t:=float(i)/6.
			var arm:=Vector3(.034*side,.182-.005*t,.08-.136*t)
			vane(arm,Vector3((.219-.06*t)*side,.021,.024-.121*t),Vector3(.0,.0,.028),Color("9faaba"),4.,side)
	for i in range(-3,4):
		var s:=i/3.
		vane(Vector3(s*.032,.135,-.083),Vector3(.024*s,-.038,-.154+.018*s*s),Vector3(.016,.0,.0),Color("67707e"),5.,s)
	pen.index()
	var mesh:=pen.commit()
	pen=null
	return mesh
