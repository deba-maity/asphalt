extends RefCounted
# A house crow, with an articulated neck, separated primary feathers,
# grasping toes and a fan tail. Local forward is +Z.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const INK:=Color("191524")
const ONYX:=Color("242536")
const VIOLET:=Color("383352")
const BLUE:=Color("384a62")
const GREY:=Color("747379")
const SAND:=Color("ebd6b1")
var root:Node3D
var chest:Node3D
var avian:=preload("res://mithila/space/company/smallbird.gd").new()
var eyelid:MeshInstance3D
var neck:MeshInstance3D
var wings:=[]
var tips:=[]
var toes:MeshInstance3D
var tail:MeshInstance3D
var eye:MeshInstance3D
var t:=.0
var ground:MeshInstance3D

# Share adjacent latitude colours. The sheen follows the curve of the
# neck instead of drawing a hard light band on each row of feathers.
static func plumage(form,center:Vector3,r:Vector3,ink:Color,steps:int,tilt:=.0) -> void:
	var matrix:=Basis(Vector3.RIGHT,tilt)
	for i in steps:
		var u:=PI*(float(i)/steps-.5)
		var v:=u+PI/steps
		var lower:=ink.lerp(BLUE,.172*maxf(.0,sin(u))).darkened(.083-.076*sin(u))
		var upper:=ink.lerp(BLUE,.172*maxf(.0,sin(v))).darkened(.083-.076*sin(v))
		for j in steps*2:
			var a:=PI*j/steps
			var b:=a+PI/steps
			var x:=Vector3(sin(a),.0,cos(a))
			var y:=Vector3(sin(b),.0,cos(b))
			var p:=center+matrix*((x*cos(u)+Vector3.UP*sin(u))*r)
			var q:=center+matrix*((y*cos(u)+Vector3.UP*sin(u))*r)
			var s:=center+matrix*((x*cos(v)+Vector3.UP*sin(v))*r)
			var t2:=center+matrix*((y*cos(v)+Vector3.UP*sin(v))*r)
			form.section(q,p,s,t2,lower,upper)


func build(w,parent:Node3D) -> void:
	root=w.props.bundle(parent,Vector3.ZERO)
	root.name="House crow"
	ground=MeshInstance3D.new()
	var patch:=PlaneMesh.new()
	patch.size=Vector2(.33,.537)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	ground.mesh=patch
	ground.material_override=shade
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ground)
	if avian.fit(root,"Crow"):
		chest=avian.back
		eye=avian.gaze.get_node("Right eye")
		eyelid=avian.gaze.get_node("Right eyelid")
		wings=avian.flight
		toes=avian.toes
		return
	var mantle:=FORM.new()
	plumage(mantle,Vector3(.0,.0,-.015),Vector3(.089,.083,.153),ONYX,13,-.024)
	plumage(mantle,Vector3(.0,.011,.063),Vector3(.088,.083,.082),GREY,12,.08)
	plumage(mantle,Vector3(.0,.053,.109),Vector3(.064,.073,.077),GREY,11)
	for i in 7:
		plumage(mantle,Vector3((i-3)*.017,.074,-.037),Vector3(.014,.017,.107),VIOLET if i%2 else ONYX,7,-.083)
	chest=mantle.finish(root,Vector3(.0,.147,.0))
	var head:=FORM.new()
	plumage(head,Vector3.ZERO,Vector3(.064,.068,.082),INK,16)
	plumage(head,Vector3(.0,.021,.029),Vector3(.063,.054,.058),ONYX,13)
	head.rod(Vector3(.0,.009,.049),Vector3(.0,.003,.142),.032,.014,ONYX,11)
	head.rod(Vector3(.0,.003,.139),Vector3(.0,-.011,.172),.014,.0017,INK,9)
	head.rod(Vector3(.0,-.016,.053),Vector3(.0,-.018,.154),.023,.002,INK,9)
	neck=head.finish(chest,Vector3(.0,.098,.122))
	var feet:=FORM.new()
	for side in [-1.,1.]:
		var iris:=FORM.new()
		var mark:=Vector3(.057*side,.014,.042)
		plumage(iris,mark,Vector3(.009,.0126,.013),Color("765d41"),9)
		plumage(iris,mark+Vector3(.003*side,.0,.0),Vector3(.007,.011,.011),INK,9)
		plumage(iris,mark+Vector3(.009*side,.004,.003),Vector3(.002,.003,.003),SAND,6)
		var organ:=iris.finish(neck)
		if side<.0:eye=organ
		var knee:=Vector3(.035*side,.057,-.028)
		var foot:=Vector3(.039*side,.008,.017)
		feet.rod(Vector3(.037*side,.157,.016),knee,.012,.005,ONYX,8)
		feet.rod(knee,foot,.006,.004,INK,7)
		for j in 4:
			var p:=foot+Vector3((j-1)*.018,-.006,.051 if j!=3 else -.049)
			feet.rod(foot,p,.004,.001,INK,6)
		var coverts:=FORM.new()
		plumage(coverts,Vector3(.078*side,.0,.01),Vector3(.097,.014,.071),VIOLET,12)
		for j in 8:
			var pt:=Vector3(side*(.034+.019*j),.0,.039)
			coverts.rod(pt,pt+Vector3(.051*side,-.002,-.139),.026,.007,BLUE if j%3 else ONYX,6)
		var wing:=coverts.finish(chest,Vector3(.063,.024,.047)*Vector3(side,1.,1.))
		wings.append(wing)
		var primaries:=FORM.new()
		for j in 11:
			var origin:=Vector3(.0,.0,.063-.011*j)
			var end:=Vector3(side*(.222-.0018*(j-4)*(j-4)),.012-.002*j,.093-.024*j)
			var width:=Vector3.BACK*(.021-.0007*j)
			primaries.section(origin+width,origin-width,end-width*.3,end+width*.3,VIOLET if j%2 else BLUE,INK)
			primaries.rod(origin,end,.003,.0015,ONYX,5)
		tips.append(primaries.finish(wing,Vector3(.163*side,.0,.0)))
	toes=feet.finish(root)
	var fan:=FORM.new()
	for k in 7:
		var p:=Vector3((k-3)*.012,.0,.0)
		fan.rod(p,p+Vector3(p.x*.62,-.01,-.167+.006*absf(k-3)),.017,.009,ONYX if k%2 else VIOLET,7)
	tail=fan.finish(chest,Vector3(.0,-.017,-.123))
	preload("res://mithila/space/ensemble/companions.gd").bird("Crow",chest,neck,wings)

func pose(dt:float,air:float,bow:float) -> void:
	t+=dt
	ground.position=Vector3(root.position.x,.009,root.position.z)
	ground.rotation.y=root.rotation.y
	ground.visible=root.position.y<1.127
	ground.material_override.set_shader_parameter("strength",.773*(1.-smoothstep(.038,1.127,root.position.y)))
	if avian.model:
		var look:=Vector3(.036+.376*bow+.107*cos(4.37*t),.223*sin(t*3.72),.0)
		avian.sample(t,air,19.53*t,look,.24*air+.491*bow,.083*bow)
		toes.visible=air<.46
		eyelid.set_blend_shape_value(0,avian.lids.get_blend_shape_value(0) if eye.visible else 1.)
		return
	chest.position.y=.147+.004*sin(t*5.14)-.047*bow
	chest.rotation.x=-.31+.287*air+.373*bow
	neck.rotation.x=.261+.486*bow+.107*cos(4.37*t)
	neck.rotation.y=.223*sin(t*3.72)
	tail.rotation.x=-.181+.141*sin(t*4.78)
	toes.visible=air<.46
	for j in 2:
		var side:=1. if j else -1.
		wings[j].rotation=Vector3(.0,side*lerpf(1.47,.047,air),side*lerpf(-.231,.904*sin(19.53*t),air))
		tips[j].rotation=Vector3(.0,side*lerpf(2.62,.107,air),side*lerpf(.0,.361*sin(19.53*t-1.26),air))
