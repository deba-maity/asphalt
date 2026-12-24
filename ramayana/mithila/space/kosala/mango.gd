extends RefCounted
# A fork of polished wood on Dasharatha's low writing stand. Two cords
# meet at the same knot. The camera can leave this memory at any instant.
const CARVE:=preload("res://mithila/space/dandaka/carving.gd")
const PLACE:=Vector3(-1.272,.764,-.433)
const BRANCH:=1
const FATHER:=2
const GOLD:=Color("efb761")
const WOOD:=Color("814029")
var piece:MeshInstance3D
var choice:=0

func show_in(hall:Node3D) -> void:
	choice=0
	if not piece:piece=build(hall)
	piece.show()

func clear() -> void:
	choice=0
	if piece:piece.hide()

func skirting(g,a:Vector3,b:Vector3,r:float) -> void:
	g.rod(a,b,r,r*.77,WOOD)
	for i in 6:
		var u:=(b-a).normalized()
		var v:=u.cross(Vector3.UP).normalized()
		var n:=v.cross(u)
		var d:=v*cos(i*TAU/6.)+n*sin(i*TAU/6.)
		var p:=a+d*r
		var q:=b+d*r*.77
		g.rod(p.lerp(q,.047+i*.042),p.lerp(q,.738+.034*i),.00131,.00056,WOOD.lightened(.21),4)
	g.oval(a,Vector3.ONE*r,WOOD,5)
	g.oval(b,Vector3.ONE*r*.77,WOOD,5)

func strand(g,a:Vector3,b:Vector3,r:float,ink:Color) -> void:
	var u:=(b-a).normalized()
	var v:=u.cross(Vector3.UP).normalized()
	var n:=v.cross(u)
	var p:=a+v*r
	for j in range(1,61):
		var f:=j/60.
		var q:=a.lerp(b,f)+(v*cos(f*TAU*5.)+n*sin(f*TAU*5.))*r
		g.rod(p,q,.00291,.00291,ink if j<48 else GOLD,5)
		p=q

func build(hall:Node3D) -> MeshInstance3D:
	var g:=CARVE.new()
	var teak:=Color("53201b")
	var down:=Vector3.DOWN
	for x in [-.293,.293]:
		for z in [-.12,.12]:
			var p:=Vector3(x,-PLACE.y,z)
			g.rod(p,p+Vector3.UP*.684,.031,.064,teak)
			for h in [.036,.51,.573,.657]:
				g.oval(p+Vector3.UP*h,Vector3(.062,.022,.062),GOLD.darkened(.21),6)
	# Lacquered pedestal and a folded crimson mat under the wood.
	for row in [[.079,.121,teak],[.071,.079,GOLD],[.062,.071,teak],[.057,.062,GOLD],[.043,.057,Color("a0242f")]]:
		var top:float=-row[0]
		var bottom:float=-row[1]
		var tint:Color=row[2]
		var x:=Vector3.RIGHT*(.468 if top<-.056 else .432)
		var z:=Vector3.BACK*(.192 if top<-.056 else .174)
		for side in [-1.,1.]:
			var a:Vector3=(x+z)*side
			var b:Vector3=(x-z)*side
			for edge in [[a,b],[b,-a]]:
				g.section(edge[0]-down*bottom,edge[1]-down*bottom,edge[1]-down*top,edge[0]-down*top,tint.darkened(.32),tint)
		g.section(-x-z-down*top,-x+z-down*top,x+z-down*top,x-z-down*top,tint.darkened(.22),tint)
	for x in [-.38,.38]:
		for dx in [-.012,.0,.012]:
			g.rod(Vector3(x+dx,-.042,-.171),Vector3(x+dx,-.042,.171),.0017,.0017,GOLD,5)
		for j in range(-6,7):
			g.oval(Vector3(x,-.041,j*.026),Vector3(.008,.0015,.007),GOLD,4)
	var stem:=Vector3(-.349,-.007,.067)
	var neck:=Vector3(-.184,.013,.018)
	var fork:=Vector3(-.017,.022,.0)
	var first:=Vector3(.092,.011,-.08)
	var second:=Vector3(.144,.018,.095)
	skirting(g,stem,neck,.033)
	skirting(g,neck,fork,.026)
	skirting(g,fork,first,.021)
	skirting(g,fork,second,.018)
	skirting(g,first,Vector3(.279,-.031,-.127),.015)
	skirting(g,first,Vector3(.241,.064,-.039),.009)
	skirting(g,second,Vector3(.327,.039,.043),.014)
	skirting(g,second,Vector3(.218,-.037,.128),.009)
	var cord1:=Color("fe562b")
	var cord2:=Color("36c0bc")
	strand(g,first.lerp(fork,.72),first.lerp(fork,.44),.0209,cord1)
	strand(g,second.lerp(fork,.72),second.lerp(fork,.48),.018,cord2)
	var knot:=fork+Vector3(.061,.025,.009)
	g.rod(first.lerp(fork,.44)+Vector3.UP*.019,knot,.0031,.0031,cord1)
	g.rod(second.lerp(fork,.48)+Vector3.UP*.018,knot,.0031,.0031,cord2)
	g.oval(knot,Vector3.ONE*.008,GOLD,6)
	for i in range(1,4):
		var v:=knot+Vector3(.031,.003,i*.009)
		g.rod(knot,v,.0013,.0013,cord2,5)
		g.rod(v,v+Vector3(.023,-.006,.002),.002,.004,cord1,5)
	return g.finish(hall,PLACE)

func frame(king,dt:float) -> Array:
	if choice==BRANCH:
		var focus:=piece.global_position+Vector3(.0,-.007,.0)
		return [focus+Vector3(.095,.658,.599),focus,32.2,32]
	if choice==FATHER:
		var face:Vector3=king.eye_position()
		var focus:=face+Vector3(.073,-.117,.019)
		return [focus+Vector3(.963,.119,1.216-.039*dt),focus,28.9,33]
	return []

func handle(e:InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_A,KEY_LEFT]:return look(BRANCH)
		if e.keycode in [KEY_D,KEY_RIGHT]:return look(FATHER)
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_DPAD_LEFT:return look(BRANCH)
		if e.button_index==JOY_BUTTON_DPAD_RIGHT:return look(FATHER)
	return false

func look(part:int) -> bool:
	choice=0 if part==choice else part
	return true
