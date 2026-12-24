extends RefCounted
# The seasonal channel stays in place after the family reaches Sutikshna.
# Both banks and the two shelters share one mesh. Only the lamp and the
# working end of the line need to move.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const ORIGIN:=Vector3(-31.,.0,-16.)
const NEAR:=Vector2(-4.7,9.54)
const FAR:=Vector2(-3.6,2.85)
const LAMP:=Vector2(4.4,9.51)
const EAST:=[Vector2(3.33,7.65),Vector2(5.02,6.19),Vector2(3.86,4.51)]
const ROPE:=Color("eabd72")
const POST:=Color("61351e")
const BIND:=Color("c34627")
const LIT:=Color("ffe286")
const STONE:=Color("9d917a")
var ground:Node3D
var light:Node3D
var strand:Node3D
var bright:Array[Node3D]=[]

static func v(p:Vector2,y:=.0) -> Vector3:return Vector3(p.x,y,p.y)

func stump(form,at:Vector2,height:float) -> void:
	var tip:=v(at,height)
	form.rod(v(at),tip,.116,.077,POST)
	form.rod(tip-Vector3.UP*.31,tip+Vector3(.2,-.116,.0),.083,.049,POST)
	for j in 4:
		form.oval(tip-Vector3.UP*(.192-.043*j),Vector3(.101,.032,.103),ROPE if j==1 else BIND,8)
	form.oval(tip,Vector3(.081,.014,.084),Color("ca9d70"),8)

func build(parent:Node3D) -> void:
	ground=Node3D.new()
	parent.add_child(ground)
	ground.position=ORIGIN
	var form:=FORM.new()
	var wave:=[Color("4d6c65"),Color("547267"),Color("527571")]
	for j in 41:
		var x:=-9.+.45*j
		var bend:=.39*sin(x*.54)
		var next:=.39*sin((x+.45)*.54)
		var top:=Vector3(x,.023,4.63+bend)
		var end:=Vector3(x+.45,.023,4.63+next)
		form.section(top,end,end+Vector3.BACK*3.22,top+Vector3.BACK*3.22,wave[j%3],wave[(j+1)%3])
		for bank in 2:
			var space:=Vector3(.0,-.009,3.25*bank)
			var base:=top+space
			var h:=.048+.035*sin(j*3.361)
			form.oval(base,Vector3(.423,h,.387+.097*cos(2.31*j)),STONE.darkened(.08+.08*sin(j*3.71)),6)
			if absf(x)>6.6 or absf(x)<1.63:
				for k in 4:
					var tip:=base+Vector3(.31*sin(3.421*j+k),.681+.328*sin(k+1.723*j),.174*cos(k+.819*j))
					form.rod(base,tip,.036,.007,Color("887c3a") if k%2 else Color("789346"),4)
					if k==2:form.rod(tip,tip+Vector3.UP*.14,.021,.011,ROPE,4)
		var p:=top.lerp(top+Vector3.BACK*3.2,.46+.394*sin(2.11*j))
		form.rod(p,p+Vector3(.434,.001,.06*cos(float(j))),.013,.017,Color("90b0a0"),4)
	stump(form,NEAR,1.23)
	stump(form,FAR,1.23)
	for n in 7:
		var p:=v(NEAR+Vector2(.29,.22),.043*n+.037)
		form.oval(p,Vector3(.212,.044,.19),ROPE.darkened(n*.049),9)
	stump(form,LAMP,1.02)
	light=Node3D.new()
	ground.add_child(light)
	light.position=v(LAMP,1.03)
	var clay:=FORM.new()
	clay.oval(Vector3.ZERO,Vector3(.274,.104,.28),Color("ad4d26"))
	for j in 14:
		var angle:=lerpf(-2.34,2.34,j/13.)
		var side:=Vector3(sin(angle),.0,cos(angle))*.241
		clay.rod(side,side+Vector3.UP*.456,.082,.057,Color("7e4126"),6)
	clay.oval(Vector3(.0,.224,-.044),Vector3(.065,.17,.064),LIT,7)
	clay.finish(light)
	for step:Vector2 in EAST:
		form.oval(v(step,.024),Vector3(.672,.129,.533),STONE.lightened(.22),11)
		var shine:=FORM.new()
		for side in [-1.,1.]:
			var heel:=Vector3(side*.13,.148,side*.091)
			shine.oval(heel,Vector3(.064,.012,.169),LIT,8)
		bright.append(shine.finish(ground,v(step)))
	form.finish(ground)
	var fiber:=FORM.new()
	fiber.rod(Vector3.ZERO,Vector3.UP,.023,.023,ROPE,6)
	fiber.rod(Vector3(.014,.0,.015),Vector3(.0,1.,.021),.014,.012,Color("966138"),5)
	strand=fiber.finish(ground)
	show_route("")

func near_end() -> Vector3:return v(NEAR,1.079)
func far_end() -> Vector3:return v(FAR,1.079)

func stretch(point:Vector3) -> void:
	var here:=near_end()
	var delta:=point-here
	strand.visible=delta.length()>.11
	if not strand.visible:return
	var line:=delta.normalized()
	var right:=line.cross(Vector3.UP if absf(line.y)<.95 else Vector3.FORWARD).normalized()
	strand.transform=Transform3D(Basis(right,delta,right.cross(line)),here)

func shine(sweep:float,lit:int) -> void:
	light.rotation.y=-sweep
	for j in bright.size():bright[j].visible=j<lit

func show_route(route:String) -> void:
	if route=="line":stretch(far_end())
	else:strand.hide()
	shine(.0,3 if route=="lamp" else 0)
