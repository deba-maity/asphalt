extends RefCounted
# The lip and the landing share the same top. Cliff faces run all the way
# down to the underlying route and can also be climbed from below.
const G=preload("res://mithila/space/dandaka/carving.gd")
const STONE:=Color("805440")
const PALE:=Color("dcbd8b")
const GRASS:=Color("989055")
const DARK:=Color("392d27")
var world
var stage:Node3D
var g:=G.new()

func begin(w,site:Node3D) -> void:
	world=w
	stage=site

func shelf(p:Vector3,width:float,depth:float,tint:=STONE) -> void:
	var lower:=p.y+.17
	var shade:=tint.darkened(.33)
	var edge:=tint.lightened(.271)
	var pts:Array[Vector3]=[]
	var planes:=16
	for j in planes:
		var a:=TAU*j/planes
		var push:=1.+.043*sin(j*16.367+p.z)
		var ring:=Vector3(signf(cos(a))*pow(absf(cos(a)),.61)*width,.0,signf(sin(a))*pow(absf(sin(a)),.61)*depth)
		pts.append(p+ring*push)
	for j in planes:
		var a:=pts[j]
		var b:=pts[(j+1)%planes]
		var h:=.16+.081*sin(float(j)*4.251)
		var lip:=(a-p).normalized()*.116-Vector3.UP*h
		g.section(a,b,p,p,edge,tint.lightened(.149))
		g.section(a,b,b+lip,a+lip,edge,tint)
		var foot:=Vector3.DOWN*lower
		var buttress:=(a-p)*.237
		g.section(a+lip,b+lip,b+foot+buttress,a+foot+buttress,tint,shade)
		if lower>1.3 and j%2==1:
			var ridge:=(a+b)*.5+foot*.64+buttress*1.3
			g.section(a+lip,b+lip,ridge,ridge,tint,shade)

func span(a:Vector3,b:Vector3,width:float,tint:=STONE) -> void:
	var side:Vector3=(b-a).cross(Vector3.UP).normalized()*width
	var deep:=Vector3.DOWN*.38
	g.section(a-side,b-side,b+side,a+side,tint.lightened(.18),tint.lightened(.07))
	for sign_x:float in [-1.,1.]:
		var edge:=side*sign_x
		g.section(a+edge,b+edge,b+edge+deep,a+edge+deep,tint,tint.darkened(.21))

func stone_pair(p:Vector3) -> void:
	for s:float in [-1.,1.]:
		var offset:=Vector3.RIGHT*.338*s
		var height:=1.046+.219*s
		g.oval(p+offset+Vector3.UP*.47*height,Vector3(.291,height*.686,.324),Color("ddd1b2"),6,.244*s)
		g.rod(p+offset+Vector3.UP*.754,p+offset+Vector3.UP*.839,.287,.278,Color("8e6a54"),9)

func tree(p:Vector3,gold:=false) -> void:
	var trunk:=Color("90562c") if gold else Color("58382a")
	var top:=p+Vector3(.0,1.81,.0)
	g.rod(p,top,.142,.094,trunk,8)
	for i in 7:
		var branch:=Vector3(cos(i*2.4),.42+.32*sin(i*1.12),sin(i*2.4))
		var end:=top+branch
		g.rod(top-Vector3.UP*.165,end,.084,.022,trunk,6)
		var leaves:=Color("deb33b") if gold else Color("546331")
		g.oval(end,Vector3(.729,.354,.628),leaves.lightened(.044*(i%3)),5,.34*sin(i*3.582))
		for j in 4:
			var fruit:=end+Vector3(.213*sin(j*2.51),-.344,.237*cos(j*2.51))
			g.oval(fruit,Vector3(.088,.117,.088),Color("ffdb85") if gold else Color("c63f21"),4)

func blade(p:Vector3,green:=false) -> void:
	var tint:=Color("478147") if green else GRASS
	for j in 7:
		var angle:=float(j)*2.39
		var ray:=Vector3(cos(angle),.0,sin(angle))
		var z:=p+ray*.241
		g.section(p,p+ray.cross(Vector3.UP)*.117,z+Vector3.UP*(.541+.246*cos(angle)),z+Vector3.UP*.36,tint.darkened(.31),tint.lightened(.319))

func gate(p:Vector3,wet:=false) -> void:
	for s:float in [-1.,1.]:
		for i in 4:
			var point:=p+Vector3((2.11-.17*i)*s,i*.781,.156*sin(i*2.4))
			g.oval(point,Vector3(.963,1.28,1.162),STONE.lightened(.049*i),7,.273*i)
		if wet:
			for i in 3:blade(p+Vector3(s*(.73+.19*i),.0,.47+.115*i),true)
		else:blade(p+Vector3(s,.0,.68))
	g.oval(p+Vector3.UP*3.36,Vector3(2.312,.78,1.283),STONE.lightened(.052),8)
	g.oval(p-Vector3.BACK*.517+Vector3.UP*1.373,Vector3(1.772,1.986,.227),Color("161820"),8)

func finish()->MeshInstance3D:
	var mesh:=g.finish(stage)
	g=G.new()
	return mesh
