extends RefCounted

# Objects made in the street belong to the procession too. Reuse the same
# lamps or bolt of fabric at dusk, even after coming back from a checkpoint.
const C=preload("res://mithila/space/dandaka/carving.gd")
const BROWN:=Color("753922")
const TEAK:=Color("a95126")
const CLAY:=Color("c86332")
const GOLD:=Color("f5bc5e")
const BLUE:=Color("145383")
const PALE:=Color("98ded9")
const RIM:=Color("47312c")
const AXLE:=.388
const BAR:=1.055
const GAP:=1.34
const LOOM_Y:=.132
const ROLL:=1.325
const LAMPS:="potters"
const SILK:="weavers"
var wheel:Node3D
var cart:Node3D
var bundle:Node3D
var street:Node3D
var carts:Node3D
var silks:Node3D

func group(parent:Node3D) -> Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	return node

func band(g,centre:Vector3,y:float,r:float,s:float,col:Color) -> void:
	var p:=centre+Vector3.UP*y
	g.rod(p,p+Vector3.UP*.014,r,s,col,12)

func lamp(g,p:Vector3,lit:=false) -> void:
	g.rod(p,p+Vector3.UP*.05,.051,.10,CLAY,10)
	band(g,p,.05,.10,.107,TEAK)
	band(g,p,.06,.104,.099,GOLD)
	band(g,p,.064,.09,.088,BROWN)
	g.rod(p+Vector3(.073,.077,.0),p+Vector3(.111,.097,.0),.009,.005,Color("fbe5c7"),5)
	if lit:g.oval(p+Vector3(.103,.133,.0),Vector3(.014,.046,.014),Color("ffd072"),6)

func urn(g,p:Vector3,h:float,base:Color) -> void:
	g.rod(p,p+Vector3.UP*(.41*h),.211*h,.389*h,base,12)
	g.rod(p+Vector3.UP*(.409*h),p+Vector3.UP*(.84*h),.389*h,.181*h,base.lightened(.06),12)
	g.rod(p+Vector3.UP*(.84*h),p+Vector3.UP*h,.181*h,.194*h,base,12)
	for y:float in [.363,.429,.701,.947]:
		var size:float=(.383 if y<.5 else .263 if y<.81 else .208)*h
		band(g,p,h*y,size,size+.002,GOLD)
	band(g,p,h,.162*h,.162*h,RIM)

func handcart(parent:Node3D,lit:=false) -> Node3D:
	var frame:=group(parent)
	var g=C.new()
	var rim=C.new()
	g.rod(Vector3(-.65,AXLE,.0),Vector3(.65,AXLE,.0),.049,.049,BROWN,10)
	for s:float in [-1.,1.]:
		var centre:=Vector3.RIGHT*s*.532
		for i in 24:
			var a:=Vector3(.0,AXLE,.0).rotated(Vector3.RIGHT,i*TAU/24.)
			var b:=Vector3(.0,AXLE,.0).rotated(Vector3.RIGHT,(i+1)*TAU/24.)
			rim.rod(centre+a*.945,centre+b*.945,.027,.027,RIM,6)
			rim.rod(centre+a*.862,centre+b*.862,.021,.021,TEAK,6)
			if i%2==0:rim.rod(centre,centre+a*.864,.022,.013,BROWN,5)
		rim.rod(centre-Vector3.RIGHT*.05,centre+Vector3.RIGHT*.05,.076,.076,GOLD)
		g.rod(Vector3(.339*s,.45,-.54),Vector3(.339*s,.574,.52),.049,.049,TEAK,6)
		g.rod(Vector3(.339*s,.574,.48),Vector3(.339*s,1.026,BAR),.039,.029,TEAK,7)
		g.rod(Vector3(.443*s,.66,-.548),Vector3(.443*s,.66,.548),.04,.04,BROWN,6)
		for z:float in [-.517,.0,.517]:
			g.rod(Vector3(.443*s,.489,z),Vector3(.443*s,.691,z),.034,.03,TEAK)
	g.rod(Vector3(-.42,1.026,BAR),Vector3(.42,1.026,BAR),.03,.03,BROWN)
	for i in 10:
		var a:=Vector3(-.452,.591,-.55+.11*i)
		g.section(a,a+Vector3.RIGHT*.904,a+Vector3(.904,.0,.108),a+Vector3.BACK*.108,BROWN,TEAK)
	for i in 4:
		for j in 5:
			var p:=Vector3((i-1.5)*.215,.593,(j-2.)*.212)
			var n:=1 if lit else 1+((13*i+5*j)%4)
			for k in n:lamp(g,p+Vector3.UP*.042*k,lit)
	wheel=rim.finish(frame,Vector3.UP*AXLE)
	g.finish(frame)
	return frame

func weave(parent:Node3D) -> Node3D:
	var g=C.new()
	g.rod(Vector3(-1.628,0,0),Vector3(1.628,0,0),.041,.041,BROWN)
	g.rod(Vector3(-1.498,0,0),Vector3(1.498,0,0),.09,.09,BLUE,16)
	for i in 40:
		var x:float=-1.5+.075*i
		var border:bool=i in [0,2,37,39]
		var trim:=GOLD if border else BLUE.lightened(.076*(i%3))
		var pale:=GOLD.lightened(.16) if border else PALE.lerp(trim,.8)
		var a:=Vector3(x,.036,-.072)
		var b:=Vector3(x,-.177-.038*cos(i*.91),-.20)
		var c:=Vector3(x,-.341-.023*cos(1.378*i),-.124)
		var step:=Vector3.RIGHT*.076
		g.section(a,b,b+step,a+step,trim,pale)
		g.section(b,c,c+step,b+step,pale,trim)
		g.rod(c,c+step,.014,.014,GOLD,5)
		if i%2==1:
			g.rod(c,c+Vector3.DOWN*.101,.005,.013,GOLD,5)
			g.oval(c+Vector3.DOWN*.119,Vector3(.013,.027,.013),GOLD,5)
	for s:float in [-1.,1.]:
		g.oval(Vector3.RIGHT*s*1.632,Vector3(.06,.058,.058),GOLD,8)
		for x:float in [.59,1.01,1.322,1.47]:
			g.rod(Vector3.RIGHT*x*s,Vector3.RIGHT*(x+.026)*s,.099,.099,GOLD)
	return g.finish(parent)

func side_table(g,where:Vector3,s:float) -> void:
	# A rack of partly dried skeins. One end of the new roll must clear it.
	var spine:=where+Vector3.RIGHT*(s*1.599)
	for sign_z:float in [-1.,1.]:
		var foot:=spine+Vector3.BACK*sign_z*.18
		g.rod(foot,foot+Vector3.UP*1.33,.038,.046,BROWN)
		g.rod(foot+Vector3.UP*1.07,foot+Vector3(-s*.482,1.07,.0),.031,.031,BROWN)
	for i in 8:
		var p:=spine+Vector3(-s*(.106+i*.047),1.094,.0)
		var col:=Color("ae3054") if i%3 else GOLD
		g.rod(p+Vector3.FORWARD*.215,p+Vector3.BACK*.242,.024,.023,col,6)
		for z:float in [-.205,.23]:
			g.rod(p+Vector3.BACK*z,p+Vector3(.03*s,-.45-.081*sin(i*.921),z),.024,.021,col,6)

func obstacle(g,p:Vector3) -> void:
	urn(g,p+Vector3(-.102,.0,-.083),.69,CLAY)
	urn(g,p+Vector3(.211,.0,.134),.486,TEAK)
	urn(g,p+Vector3(.236,.0,-.214),.316,Color("bd6952"))
	g.rod(p+Vector3(-.347,.0,.254),p+Vector3(-.347,.744,.254),.018,.018,TEAK,6)
	g.rod(p+Vector3(.367,.0,.254),p+Vector3(.367,.744,.254),.018,.018,TEAK,6)
	g.rod(p+Vector3(-.347,.658,.254),p+Vector3(.367,.658,.254),.013,.013,GOLD,5)

func build(root:Node3D,positions:Array,driving:Array,carrying:Array) -> void:
	street=group(root)
	carts=group(street)
	silks=group(street)
	var c=C.new()
	var b=C.new()
	for i in positions.size():
		var z:float=positions[i]
		for lane in [-1,0,1]:
			if lane not in driving[i]:obstacle(c,Vector3(float(lane)*GAP,.0,z))
		var p:=Vector3(-22.,LOOM_Y,z)
		var end:float=carrying[i]
		if end==2.:continue
		if end==.0:
			# A display rack with piled fabric on both sides. Pass it level.
			for side:float in [-1.,1.]:
				var foot:=p+Vector3.RIGHT*side*1.77
				b.rod(foot,foot+Vector3.UP*2.139,.038,.041,TEAK)
				b.rod(foot+Vector3.UP*1.26,foot+Vector3(-side*.534,1.26,0),.032,.033,GOLD)
				for k in 5:
					var u:=foot+Vector3(-side*.429,1.35+.107*k,.0)
					b.rod(u,u+Vector3.RIGHT*side*.457,.057,.057,BLUE if k%2 else CLAY,8)
		else:
			side_table(b,p,end)
	c.finish(carts)
	b.finish(silks)
	cart=handcart(carts)
	cart.position=Vector3(.0,.0,44.4)
	bundle=weave(silks)
	bundle.position=Vector3(-22.,LOOM_Y+1.104,44.4)
	var rack=C.new()
	for s:float in [-1.,1.]:
		rack.rod(Vector3(-22.+s*1.273,LOOM_Y,44.4),Vector3(-22.+s*1.273,LOOM_Y+1.02,44.4),.046,.048,TEAK)
	rack.finish(silks)

func at_dusk(root:Node3D,way:String) -> void:
	if way==LAMPS:
		var parked:=handcart(root,true)
		parked.position=Vector3(-1.987,.0,50.9)
		parked.rotation.y=PI*.714
	elif way==SILK:
		var frame=C.new()
		for s:float in [-1.,1.]:
			var foot:=Vector3(-22.+2.341*s,.0,51.9)
			frame.rod(foot,foot+Vector3.UP*3.38,.045,.047,BROWN)
			frame.rod(foot+Vector3.UP*3.18,foot+Vector3(-s*.888,3.18,.0),.04,.04,GOLD)
		frame.finish(root)
		var cloth:=weave(root)
		cloth.position=Vector3(-22.,3.18,51.9)
		cloth.scale=Vector3(1.621,2.04,1.)
