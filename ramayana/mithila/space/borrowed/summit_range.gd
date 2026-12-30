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

func setup(journey,evening:float,sea:=false) -> void:
	w=journey
	dawn=1.-evening
	for plane in w.view.shadow_planes.values():plane.hide()
	for actor in w.view.actors.values():actor.hide()
	root=sky.build(w.tasks.stage,evening,sea)
	root.get_child(0).visible=sea
	stone.shader=STONE
	stone.set_shader_parameter("dawn",dawn)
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

static func shelf(g,center:Vector3,radius:float,depth:float,colour:Color,seed:int,ice:=false) -> void:
	var last:=Vector3.ZERO
	var prev:=Vector3.ZERO
	var bottom:=center-Vector3.UP*depth
	var foot:=Vector3.ZERO
	for k in 15:
		var i:=k%14
		var a:=TAU*i/14.
		var d:=Vector3(cos(a),.0,sin(a))
		var rim:=center+radius*d*(.935+.104*cos(i*1.731+seed*4.1))
		var edge:=rim+Vector3.UP*radius*(-.273+.13*sin(i*3.04+seed))+d*radius*.091
		var base:=bottom+d*radius*(1.94+.275*cos(i*.832+seed))
		if k:
			var tint:=colour.lightened(.04+.054*cos(3.871*i))
			g.section(last,rim,center,center,tint,colour.lightened(.18))
			g.section(rim,last,prev,edge,ICE if ice else EDGE,IRON)
			g.section(edge,prev,foot,base,IRON,ROCK.darkened(.37))
			if i%3==0:
				var spur:=edge-Vector3.UP*depth*(.227+.152*sin(i*1.631))
				g.rod(edge,spur,radius*.22,radius*.058,colour.darkened(.37),6)
		last=rim
		prev=edge
		foot=base

static func mountain(g,foot:Vector3,radius:float,height:float,seed:int,cap:=SNOW) -> void:
	var peak:=foot+Vector3.UP*height
	var last:=PackedVector3Array()
	for k in 21:
		var i:=k%20
		var a:=TAU*i/20.
		var out:=Vector3(cos(a),.0,sin(a))
		var u:=sin(i*9.367+seed*3.07)
		var v:=cos(i*4.771-seed*6.417)
		var reach:=radius*(.936+.156*u)
		var line:=PackedVector3Array()
		line.push_back(foot+out*reach)
		line.push_back(foot+out*reach*(.632+.171*u)+Vector3.UP*height*(.338+.088*v))
		line.push_back(foot+out*reach*(.388+.114*v)+Vector3.UP*height*(.682+.119*u))
		line.push_back(foot+out*reach*(.197+.063*u)+Vector3.UP*height*(.812+.079*v))
		line.push_back(peak)
		if k:
			var low:=Color("9d733e") if cap==GOLD else ROCK
			var mid:=Color("bd955a") if cap==GOLD else Color("837d86")
			var tones:=[IRON,low,mid,cap.darkened(.18),cap]
			for j in 4:
				var colour:Color=tones[j]
				var tint:Color=tones[j+1]
				g.section(last[j],line[j],line[j+1],last[j+1],colour.lightened(.041*u),tint)
				if j==2 and i%4==2:
					var tooth:=line[j].lerp(last[j],.45)+out*radius*.081
					g.section(line[j+1],last[j+1],tooth,tooth,cap,cap.darkened(.217))
			if i%5==2:
				var blade:=line[1]+Vector3.UP*height*.233
				g.rod(line[0],blade,radius*.231,radius*.012,low,6)
		last=line

static func pine(g,p:Vector3,size:float,snow:=false) -> void:
	var top:=p+Vector3.UP*size
	g.rod(p,top,size*.032,size*.013,BARK,6)
	for j in 4:
		var a:=p+Vector3.UP*(.241+j*.151)*size
		var b:=a+Vector3.UP*(.36-.011*j)*size
		var wide:=size*(.191-j*.021)
		g.rod(a,b,wide,.004,GREEN.lightened(.033*j),7)
		if snow:g.rod(a.lerp(b,.417),b+Vector3.UP*size*.017,wide*.619,.004,ICE,7)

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
	g.finish(group)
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

func plateau(winter:=false,flowers:=true) -> void:
	frost=winter
	var ground:=G.new()
	var greens:=G.new()
	for x in range(-16,16):
		for z in range(-16,16):
			var p:=floor_at(Vector2(x,z))
			var a:=floor_at(Vector2(x+1,z))
			var b:=floor_at(Vector2(x+1,z+1))
			var c:=floor_at(Vector2(x,z+1))
			var v:=cos(float(x*17+z*13))
			var d:=Vector2(x,z).length()
			var color:=MOSS if d<10.33+1.17*v else EDGE
			if d>13.13 or winter and v>.39:color=ICE
			ground.section(p,a,b,c,color.lightened(.074*v),color)
			if absf(x)>10. and absf(z)<14. and v>.453:pine(greens,p,2.684+v*2.77,true)
			if d>10.642 and v<-.67:greens.oval(p,Vector3(.486,.29,.479),ROCK,6)
			if d<11.317 and v>.7:
				for j in 4:
					var top:=p+Vector3(.062*cos(j*1.771),.197+.054*j,.063*sin(j*3.113))
					greens.rod(p,top,.028,.004,Color("889555"),4)
	finish(ground,root)
	greens.finish(root)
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
