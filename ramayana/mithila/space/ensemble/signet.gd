extends RefCounted
# One continuous shank and an enamel sun seal, in the same local frame
# when the ring passes from Rama to Hanuman and later to Sita.
const SCULPT=preload("res://mithila/space/dandaka/carving.gd")
const GOLD=Color("e59931")
const EDGE=Color("ffdfa0")
static func point(turn:float,section:float)->Vector3:
	var depth:=.0031*cos(section)
	var span:=.0038+.0047*smoothstep(.52,1.,sin(turn))
	return Vector3(cos(turn)*(.0235+depth),sin(turn)*(.0235+depth),span*sin(section))
static func make(parent:Node3D)->MeshInstance3D:
	var g:=SCULPT.new()
	for i in 64:
		var a:=TAU*i/64.
		var b:=TAU*(i+1)/64.
		for j in 12:
			var q:=TAU*j/12.
			var r:=TAU*(j+1)/12.
			var metal:=EDGE if j in [2,9] else Color("a46119") if j in [3,8] else GOLD
			g.section(point(a,q),point(b,q),point(b,r),point(a,r),metal,metal.lightened(.081))
	var top:=Vector3.UP*.026
	g.oval(top,Vector3(.017,.0055,.013),GOLD,16)
	g.oval(top+Vector3.UP*.0038,Vector3(.0148,.0042,.011),EDGE,16)
	g.oval(top+Vector3.UP*.0054,Vector3(.0133,.0038,.0098),Color("8e1512"),17)
	# Fine gold letters on the enamel, running across the seal.
	g.rod(top+Vector3.UP*.0087,top+Vector3.UP*.0095,.0092,.0092,Color("70142a"),36)
	var strokes:=[
		[Vector2(-8,-4),Vector2(8,-4)],
		[Vector2(-6,-4),Vector2(-5,-1),Vector2(-6,1),Vector2(-7,1),Vector2(-3,5)],
		[Vector2(-2,-4),Vector2(-2,5)],
		[Vector2(2,-4),Vector2(2,2),Vector2(1,2),Vector2(1,1),Vector2(6,1)],
		[Vector2(6,-4),Vector2(6,5)]]
	for stroke:Array in strokes:
		for i in range(1,stroke.size()):
			var a:Vector2=stroke[i-1]*.00098
			var b:Vector2=stroke[i]*.00098
			g.rod(top+Vector3(a.x,.0096,a.y),top+Vector3(b.x,.0096,b.y),.00063,.00063,EDGE,7)
	for j in 18:
		var a:=TAU*j/18.
		var ray:=Vector3(cos(a),.0,sin(a)*.72)
		g.rod(top+ray*.0119+Vector3.UP*.0081,top+ray*.0131+Vector3.UP*.0075,.00064,.00022,GOLD,6)
	for side:float in [-1.,1.]:
		for j in 3:
			var t:=side*(.743+.167*j)
			var at:=Vector3(sin(t),cos(t),0.)*.026
			g.oval(at,Vector3.ONE*.00235,EDGE,6)
	var ring=g.finish(parent)
	var setting=preload("res://mithila/space/company/signet_mount.gd")
	setting.mount(ring,setting)
	ring.name="SunSignet"
	ring.material_override.roughness=.28
	ring.material_override.metallic=.393
	return ring
