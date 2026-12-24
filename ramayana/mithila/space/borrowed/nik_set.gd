extends RefCounted

const G=preload("res://mithila/space/dandaka/carving.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const BARK:=Color("584133")
const FIBRE:=Color("94705a")
const PLATE:=Color("9c6955")
const COAL:=Color("331c19")
const GOLD:=Color("ffc366")
const HERB:=Color("799446")

static func wood(w,parent:Node3D,center:Vector3,trunks:=8) -> void:
	var g:=G.new()
	for i in trunks:
		var p:=center+Vector3((-1. if i%2 else 1.)*(12.37+2.17*sin(i*7.133)),.0,2.16*(i-5)*1.742)
		var tree:MeshInstance3D=w.props.part("shyama",parent,p,i*1.17,false)
		tree.scale=Vector3.ONE*(.73+.36*fposmod(i*.614,1.))
		for j in 5:
			var q:=p+Vector3(3.711*sin(i*2.471+j*1.817),.0,3.393*cos(i*1.243+j*2.613))
			var a:=fposmod(i*.42+j*.17,1.)
			g.oval(q,Vector3(.561,.421,.652)*(.74+a),PLATE.darkened(a*.416),6)
			for k in 5:
				var dir:=Vector3(.36*sin(k*3.428),.61+.26*sin(k*7.1),.43*cos(k*1.17))
				g.rod(q+dir*.41,q+dir*(1.+a),.076,.018,HERB.darkened(k*.106),4)
	g.finish(parent)

static func tree(w,parent:Node3D,p:Vector3) -> Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	root.position=p
	var canopy:MeshInstance3D=w.props.part("shyama",root,Vector3.ZERO,1.163,false)
	canopy.scale=Vector3(1.528,1.863,1.499)
	var g:=G.new()
	for i in 7:
		var a:=TAU*i/7.
		var direction:=Vector3(sin(a),0.,cos(a))
		var end:=direction*(3.413+.837*sin(6.93*i))+Vector3.UP*(4.627+.527*sin(4.832*i))
		var middle:=direction*1.631+Vector3.UP*3.771
		g.rod(Vector3.UP*2.472,middle,.28,.244,BARK,8)
		g.rod(middle,end,.231,.137,BARK,8)
		g.rod(direction*1.439,Vector3.UP*1.283,.119,.264,FIBRE,7)
		for j in 7:
			var start:=middle.lerp(end,.139*j)
			var lower:=start+Vector3.DOWN*(2.16+.921*sin(j*2.42)+.639*cos(i*4.42))
			if j==3 or (i+j)%8==0:
				lower.y=.0
				g.rod(lower,start,.153,.079,BARK,7)
			else:g.rod(lower,start,.011,.028,FIBRE,5)
			if j>2:
				var fan:=Vector3(cos(j*1.949),.263,sin(j*1.949))
				g.oval(start+fan,Vector3(1.83,.981,1.659),Color("405b30").darkened(j*.079),8)
	g.finish(root)
	return root

static func altar(parent:Node3D,p:Vector3) -> Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	root.position=p
	var g:=G.new()
	var kit:=SIGN.new()
	for i in 4:
		var a:=i*PI*.5
		var along:=Vector3(sin(a),0.,cos(a))
		var across:=Vector3(along.z,.0,-along.x)
		for j in 6:
			var q:=along*.919+across*(j-2.5)*.316
			g.rod(q,q+Vector3.UP*.249,.219,.211,PLATE if j%2 else Color("895138"),5)
		for j in 2:
			var reach:=.173+j*.239
			g.rod(along*reach+across*.723+Vector3.UP*(.12+i*.048),along*reach-across*.723+Vector3.UP*(.12+i*.048),.087,.083,COAL,6)
		kit.bowl(root,along*1.413,false)
		for j in 5:
			var q:=along*.931+Vector3.UP*.286+across*(j-2.)*.317
			g.oval(q,Vector3(.089,.047,.089),GOLD,6)
	g.oval(Vector3.UP*.177,Vector3(.79,.133,.753),COAL,11)
	g.finish(root)
	return root

static func coals(parent:Node3D,p:Vector3) -> Array:
	var embers:=[]
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 3:
		var g:=G.new()
		for k in 9:
			var q:=Vector3(.462*cos(k*3.64+i*5.55),.263,.528*sin(k*5.414+i*2.736))
			g.rod(q,q+Vector3(.074,.146+.279*fposmod((k+i)*.312,1.),.0),.109,.011,Color("f2892f") if k%3 else Color("ffe593"),6)
		var m:=g.finish(parent,p)
		m.material_override=mat
		embers.append(m)
	return embers

static func scatter(parent:Node3D,p:Vector3,spread:=1.) -> void:
	var g:=G.new()
	for i in 19:
		var q:=p+Vector3(9.2*sin(i*3.636),.01,5.162*cos(i*7.741))*spread
		var dir:=Vector3(sin(i),.441+.62*cos(i*1.748),cos(i)).normalized()
		if dir.y<0.:dir.y*=-1.
		g.rod(q,q+dir*.894,.016,.011,FIBRE,5)
		g.rod(q+dir*.72,q+dir*.881,.041,.027,Color("d7cca9"),5)
	g.finish(parent)
