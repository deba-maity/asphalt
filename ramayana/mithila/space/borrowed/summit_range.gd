extends RefCounted

# The high pass and its displaced summit are built from the same concentric
# strata. All traveller and landmark positions are local to the high stage.
const G=preload("res://mithila/space/dandaka/carving.gd")
const STONE=preload("res://mithila/space/borrowed/summit_stone.gdshader")
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const HIGH:=SEA.HIGH
const ROCK:=Color("665961")
const IRON:=Color("514c59")
const ICE:=Color("c4d9df")
const SNOW:=Color("f4f4ec")
const MOSS:=Color("55643e")
const EDGE:=Color("827855")
const BARK:=Color("6b4032")
const GREEN:=Color("3c574e")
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

# The ledge centre and the jump height remain the route's exact landing
# surface. Fracture only the rim and the rock below the snow or sod.
static func shelf(g,center:Vector3,radius:float,depth:float,colour:Color,seed:int,ice:=false) -> void:
	const N:=26
	var last:=PackedVector3Array()
	var rim_colour:=SNOW if ice else MOSS.lightened(.21)
	var strata:=[Vector2(.54,.0),Vector2(.91,.0),Vector2(.991,-.042),
		Vector2(1.01,-.115),Vector2(.978,-.157),Vector2(.92,-.213),
		Vector2(1.09,-.471),Vector2(.95,-.52),Vector2(1.06,-.645),
		Vector2(1.11,-1.12),Vector2(1.21,-1.37),Vector2(1.09,-1.441),
		Vector2(1.33,-2.051),Vector2(1.457,-3.18),Vector2(1.95,-depth/radius)]
	for j in strata.size():
		var layer:Vector2=strata[j]
		var ring:=PackedVector3Array()
		for i in N:
			var a:=TAU*i/N
			var crimp:=.063*cos(a*5.+seed)+.044*sin(a*11.-seed)+.038*sin(a*3.-.6*seed)
			var tilt:=.089*sin(2.*a+.81*seed)+.066*cos(3.*a+.21*seed)
			var r:=layer.x+crimp+(.048*sin(a*7.+.311*j) if j>=5 else .0)
			var y:=layer.y
			if j>=3:y+=tilt*minf(2.4,-y*2.31)+.12*crimp
			if j==strata.size()-1:y=-depth/radius
			elif j>=2:y*=minf(1.,depth/(3.78*radius))
			ring.append(center+radius*Vector3(cos(a)*r,y,sin(a)*r))
		for i in N:
			var k:=(i+1)%N
			if j==0:
				g.section(center,ring[i],ring[k],center,rim_colour,rim_colour)
				continue
			var top:=rim_colour if j<=3 else colour if j==4 else IRON
			var foot:=rim_colour if j<3 else colour if j==3 else ROCK
			if j>=5:
				var seam:=.18+.19*cos(i*1.72+seed)+.082*cos(j*4.59)
				top=top.darkened(seam)
				foot=foot.darkened(.46 if j in [5,7,11,14] else .08)
			g.section(last[k],last[i],ring[i],ring[k],top,foot)
			if j==3 and ice and cos(i*2.65+seed)>.34:
				var start:=ring[k].lerp(ring[i],.37)
				for h in 3:
					var p:=start.lerp(ring[i],h*.287)
					var length:=radius*(.16+.076*sin(seed+i*2.7+h*4.45))
					g.rod(p,p+Vector3.DOWN*length,radius*.022,.002,ICE,5)
			if j==2 and i%4==1:
				var p:=ring[i].lerp(center,.142)
				var size:=radius*(.028+.033*absf(cos(i+seed*.61)))
				g.rod(p-Vector3.UP*size*.28,p+Vector3.UP*size,size*1.36,size*.58,IRON,6)
				g.rod(p+Vector3.UP*size,p+Vector3.UP*size*1.24,size*.61,.005,rim_colour,6)
		last=ring

static func mountain(g,foot:Vector3,radius:float,height:float,seed:int,cap:=SNOW) -> void:
	# Eroded ridgelines follow the same spurs through the snow line.
	# Leave the three navigational summits exactly under their markers.
	var count:=24 if radius>5. else 12
	var profile:=[Vector2(1.12,.0),Vector2(.772,.241),Vector2(.724,.327),
		Vector2(.516,.47),Vector2(.481,.584),Vector2(.354,.641),
		Vector2(.277,.779),Vector2(.211,.821),Vector2(.077,.94),Vector2(.0,1.)]
	var last:=PackedVector3Array()
	var gold:=cap==GOLD
	var phase:=seed*1.911+foot.x*.147
	var shoulder:=.43+.37*sin(phase*3.441)
	var ridge_axis:=Vector3(.51*sin(phase*1.4),.0,.94*cos(phase*1.4)).normalized()
	for j in profile.size():
		var level:Vector2=profile[j]
		var ring:=PackedVector3Array()
		for i in count:
			var a:=TAU*i/count
			var flute:=.18*cos(5.*a+phase+.157*j)+.14*sin(a*9.+phase)+.12*cos(2.*a-phase)
			var angle:=a+.03*j*sin(phase)
			var shelf:=sin(a*3.+phase)*.082+.036*cos(a*7.-.2*j)
			var lift:=sin(level.y*PI)
			var ridge:=.68+.32*absf(cos(a+phase)) if j>=6 else 1.
			var r:=radius*level.x*(1.+flute+.12*cos(3.*a-phase))*ridge
			var rise:=height*(level.y+shelf*lift)
			var spur:=Vector3(.173*cos(phase),.0,.194*sin(phase))*lift*radius
			if seed<31 and radius>4.:
				spur+=Vector3(.46*sin(phase),.0,.35*cos(phase))*radius*level.y
				# Broader buttresses on one flank, a steep cirque opposite.
				var along:=Vector3(cos(a),.0,sin(a)).dot(ridge_axis)
				var bench:=smoothstep(.16,.58,level.y)*(1.-smoothstep(.6,.998,level.y))
				spur+=ridge_axis*along*radius*bench*shoulder*.759
				rise+=height*bench*(.066*sin(a*4.+phase)+.083*along)
			ring.append(foot+Vector3(cos(angle)*r,rise,sin(angle)*r)+spur)
		if j>0:
			for i in count:
				var k:=(i+1)%count
				var root:=Color("8c5533") if gold else IRON
				var slope:=Color("c78a46") if gold else Color("84777a")
				var base:=root.lerp(slope,level.y).darkened(.08+.14*cos(i*3.69+phase))
				var snow_line:=.659+.158*sin(i*3.69+phase)+.052*cos(i*1.24+seed)
				var tint:=base.lerp(cap,smoothstep(snow_line-.094,snow_line+.093,level.y))
				var low:=base.lerp(cap,smoothstep(snow_line,snow_line+.1,profile[j-1].y))
				if j in [3,5,7] and radius>4. and sin(i*4.71+phase)>.37:
					var rib:=last[i].lerp(ring[k],.45)
					rib+=(rib-foot).slide(Vector3.UP).normalized()*radius*.106
					rib.y+=height*.031
					g.section(last[i],rib,ring[i],ring[i],low.darkened(.14),tint)
					g.section(last[i],last[k],rib,rib,low,low.darkened(.19))
					g.section(rib,last[k],ring[k],ring[k],low,tint)
					g.section(ring[i],rib,ring[k],ring[k],tint,tint.lightened(.064))
				else:g.section(last[i],last[k],ring[k],ring[i],low,tint)
		last=ring

static func pine(g,p:Vector3,size:float,snow:=false) -> void:
	# Overlapping, drooping boughs leave gaps in the silhouette. Snow
	# lies on the ridges, with a dark underside to each whorl.
	var axis:=Vector3(.033*sin(p.z),1.,.029*cos(p.x))
	g.rod(p,p+axis*size,size*.037,size*.005,BARK,6)
	var phase:=p.x*.361+p.z*.149
	for i in 6:
		var h:=.2+i*.126
		var base:=p+axis*(h*size)
		for k in 6:
			var a:=k*TAU/6.+i*2.391+phase
			var d:=Vector3(cos(a),.0,sin(a))
			var reach:=size*(.273-.034*i)*(.88+.18*sin(a*4.17+i))
			var edge:=Vector3(-d.z,.0,d.x)*reach*.317
			var tip:=base+d*reach-Vector3.UP*reach*.288
			var mid:=base.lerp(tip,.631)
			var spine:=base+axis*size*.16
			var leaf:=GREEN.darkened(.23-.14*sin(a+i))
			var frost:=ICE.darkened(.074+.12*cos(a)) if snow and (k+i)%4!=0 else GREEN.lightened(.097)
			g.section(base,mid-edge,tip,mid+edge,leaf.darkened(.36),leaf)
			g.section(spine,mid+edge,tip,mid-edge,frost,leaf)
			if snow:
				var point:=tip.lerp(spine,.212)+Vector3.UP*size*.007
				g.section(spine+Vector3.UP*size*.007,mid+edge*.76,point,mid-edge*.76,SNOW,ICE)

static func herb(g,p:Vector3,size:float,id:int) -> void:
	var hue:Color=BLOOM[id]
	var stem:=p+Vector3.UP*.414*size
	g.rod(p,stem,.017*size,.009*size,MOSS,6)
	var n:=5+id
	for i in n:
		var a:=TAU*i/n
		var front:=Vector3(cos(a),.0,sin(a))
		var cross:=Vector3(-front.z,.0,front.x)
		var end:=p+(front*.224+Vector3.UP*(.146+.063*cos(a*2.374)))*size
		var mid:=p.lerp(end,.5)+Vector3.UP*.101*size
		g.section(p,mid+cross*.078*size,end,mid-cross*.078*size,GREEN,Color("9fb36b"))
		var tip:=stem+(front*(.078+.013*id)+Vector3.UP*(.094-.019*id))*size
		var side:=cross*.044*size
		var center:=stem.lerp(tip,.719)
		g.section(stem,center+side,tip,center-side,hue,hue.lightened(.211))
	g.oval(stem+Vector3.UP*.027*size,Vector3.ONE*.054*size,hue.lightened(.29),6)

# A carried peak needs an underside. The landlocked shelves run all
# the way down into terrain, but in flight the camera looks up at the
# fracture and its small point of contact with Hanuman's palm.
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

static func fracture(g) -> void:
	var prev:=PackedVector3Array()
	const TINT:=[Color("594239"),Color("84614d"),Color("594d4a"),Color("978270"),IRON,EDGE,MOSS]
	for k in 29:
		var i:=k%28
		var line:=ridge(i)
		var dir:=line[1].normalized()
		var grain:=cos(1.317*i)+.53*sin(3.167*i)
		if k:
			for band in 6:
				var tint:Color=TINT[band].lightened(.059*grain)
				g.section(prev[band],line[band],line[band+1],prev[band+1],tint,TINT[band+1])
			g.section(prev[6],line[6],Vector3.UP*1.424,Vector3.UP*1.424,MOSS,MOSS.lightened(.18))
			if i%3==0:
				var spur:=line[4]-dir*.341-Vector3.UP*(.349+.071*grain)
				g.rod(line[4],spur,.26,.044,ROCK.darkened(.16),6)
		prev=line

static func peak(parent:Node3D) -> Node3D:
	var group:=Node3D.new()
	parent.add_child(group)
	var g:=G.new()
	fracture(g)
	mountain(g,Vector3(.061,1.271,.312),1.551,1.232,5)
	mountain(g,Vector3(-.938,1.258,-.064),1.023,.948,8)
	mountain(g,Vector3(.92,1.26,.47),1.01,.846,9,GOLD)
	for k in 18:
		var a:=TAU*k/18.
		var at:=Vector3(sin(a)*1.818,1.422,cos(a)*1.818)
		if k%3==0:pine(g,at,.673+.131*sin(8.44*k),true)
		elif k%3==1:herb(g,at,.64,k%4)
		else:g.oval(at,Vector3(.209,.171,.146),MOSS,5)
	var peak_stone:=ShaderMaterial.new()
	mineral(peak_stone,.59)
	g.finish(group).material_override=peak_stone
	var support=preload("res://mithila/space/company/peak_mount.gd")
	support.mount(group,support)
	return group

func carry(_dt:float,roll:float,amount:=1.) -> void:
	if not fragment:fragment=peak(root)
	var palm:Vector3=hero.to_global(Vector3(-.264,2.079,.156))
	hands.touch(hero,false,palm,Vector3.UP,hero.global_basis.z.normalized(),amount,.081)
	fragment.lift(hero,Vector3.ZERO,1.)
	fragment.rotation=Vector3(.0,.173+.067*sin(1.776*age),roll)
	fragment.scale=Vector3.ONE*(.862+.138*amount)

func skyline(viewing:=false) -> void:
	var g:=G.new()
	for k in 18:
		var a:=k*TAU/18.
		var place:=Vector3(cos(a)*49.,-21.829,sin(a)*49.)
		mountain(g,place,17.817,26.645+6.156*cos(k*17.436),k)
	for i in 3:
		var foot:Vector3=ANCIENT[i]
		mountain(g,foot,13.861 if i<2 else 8.53,24.512 if i==0 else 29.412 if i==1 else 15.215,31+i,GOLD if i==0 else SNOW)
	if viewing:
		for j in 4:
			var at:Vector3=ANCIENT[2]+Vector3(-2.242+1.41*j,12.631+cos(j*2.281),2.77)
			g.oval(at,Vector3(.264,.464,.268),BLOOM[j],6)
	finish(g,root)

func elevation(x:float,z:float) -> float:
	var fall:=.0064*x*x+.0047*z*z
	var angle:=.118*sin(.575*x+.873*z)+.078*cos(x*.777-z*.491)
	var height:=3.716+.771*cos(x*.247)*cos(z*.208)+angle-fall
	if frost:height-=.214*clampf(-z*.174+.217*x,-.523,1.)
	return height

func floor_at(p:Vector2) -> Vector3:
	return Vector3(p.x,elevation(p.x,p.y),p.y)

func meadow_color(v:Vector3) -> Color:
	var d:=Vector2(v.x,v.z).length()
	var cover:=.68*sin(v.x*.657-v.z*.225)+.54*cos(v.x*.331+v.z*.534)+.263*sin(v.x*1.2+v.z)
	var heath:=MOSS.lerp(EDGE,smoothstep(5.,11.,d+cover*1.88))
	var snow:=smoothstep(10.,15.,d+cover*1.96)
	if frost:snow=maxf(snow,smoothstep(-.08,.926,cover))
	return heath.lerp(ICE,snow)

func plateau(winter:=false,flowers:=true) -> void:
	frost=winter
	var ground:=G.new()
	var greens:=G.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=617013
	for x in range(-16,16):
		for z in range(-16,16):
			var p:=floor_at(Vector2(x,z))
			var a:=floor_at(Vector2(x+1,z))
			var b:=floor_at(Vector2(x+1,z+1))
			var c:=floor_at(Vector2(x,z+1))
			# Share the same tint at adjacent corners. Jitter only dressing,
			# so the physical height and all herb coordinates still agree.
			for point:Vector3 in [p,a,b,b,c,p]:
				ground.surface.set_color(meadow_color(point))
				ground.surface.add_vertex(point)
			var v:=rng.randf_range(-1.,1.)
			var d:=Vector2(x,z).length()
			p=floor_at(Vector2(x+rng.randf_range(-.434,.434),z+rng.randf_range(-.434,.434)))
			if absf(x)>10. and absf(z)<14. and v>.453:pine(greens,p,2.684+v*2.77,true)
			if d>10.642 and v<-.67:
				var size:=rng.randf_range(.23,.711)
				greens.oval(p,Vector3(size,.62*size,.85*size),ROCK,5,v)
			if d<11.317 and v>.7:
				for j in 4:
					var top:=p+Vector3(.062*cos(j*1.771),.197+.054*j,.063*sin(j*3.113))
					greens.rod(p,top,.028,.004,Color("889555"),4)
	finish(ground,root)
	finish(greens,root)
	if not flowers:return
	for i in 4:
		var patch:=G.new()
		var bed:Vector2=BEDS[i]
		if winter:bed=bed.rotated(.449)*.882+Vector2(.11,.06)
		var pos:=floor_at(bed)
		for j in 8:
			var a:=j*2.399
			var rise:=Vector3(sin(a),.0,cos(a))*(.177+.078*j)
			herb(patch,rise,.674+.361*sin(j*2.032),i)
		herb(patch,Vector3.ZERO,1.226,i)
		var plant:MeshInstance3D=patch.finish(root,pos)
		var ink:=plant.material_override as StandardMaterial3D
		ink.emission=Color(.918,.871,.617)
		blooms.append(plant)
		flora.append(pos)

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
