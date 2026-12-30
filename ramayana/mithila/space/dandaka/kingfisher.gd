extends RefCounted
# Venu's little passenger. The legs, eyes, beak and feathers are part of
# the scene, with independent head, shoulder and tail joints.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const CROWN:=Color("1c6d92")
const JADE:=Color("28bac8")
const MANTLE:=Color("185374")
const SKY:=Color("409daa")
const CREAM:=Color("f7e6bb")
const EYE:=Color("1c1921")
const LEG:=Color("c54d23")
const WHEAT:=Color("d37326")
var root:Node3D
var chest:MeshInstance3D
var face:Node3D
var avian:=preload("res://mithila/space/company/smallbird.gd").new()
var tail:MeshInstance3D
var feet:MeshInstance3D
var wings:Array[Node3D]=[]
var t:=.0

func build(w,parent:Node3D) -> void:
	root=w.props.bundle(parent,Vector3.ZERO)
	root.name="Kingfisher"
	if avian.fit(root,"Kingfisher"):
		root.scale=Vector3.ONE*2.147
		face=avian.gaze
		wings=avian.flight
		feet=avian.toes
		return
	var body:=FORM.new()
	body.oval(Vector3.ZERO,Vector3(.069,.084,.117),CROWN,12,-.431)
	body.oval(Vector3(.0,-.023,.022),Vector3(.058,.069,.103),WHEAT,10,-.367)
	body.oval(Vector3(.0,.028,.093),Vector3(.057,.049,.047),CREAM,10,-.451)
	for j in 5:
		var tip:=Vector3((j-2)*.012,.037,-.027)
		body.oval(tip,Vector3(.009,.023,.096),JADE if j%2 else SKY,6,-.43)
	chest=body.finish(root,Vector3(.0,.11,.0))
	var neck:=FORM.new()
	neck.oval(Vector3.ZERO,Vector3(.068,.062,.082),CROWN,14)
	neck.oval(Vector3(.0,-.024,.017),Vector3(.063,.041,.072),CREAM,11)
	neck.rod(Vector3(.0,-.003,.062),Vector3(.0,.0,.236),.019,.0014,EYE,9)
	neck.rod(Vector3(.0,-.014,.064),Vector3(.0,-.003,.221),.012,.001,Color("664122"),9)
	for s in [-1.,1.]:
		neck.oval(Vector3(.058*s,-.013,-.017),Vector3(.011,.021,.047),WHEAT,9,.07)
		neck.oval(Vector3(.054*s,-.007,.033),Vector3(.016,.016,.037),MANTLE,8)
		neck.oval(Vector3(.065*s,-.002,.033),Vector3(.007,.012,.012),EYE,9)
		neck.oval(Vector3(.072*s,.002,.035),Vector3(.0016,.003,.003),CREAM,6)
		for j in 6:
			var theta:=.321+j*.397
			var p:=Vector3(.061*s*sin(theta),.059*cos(theta*.73),-.027+j*.009)
			neck.oval(p,Vector3(.006,.004,.019),JADE if j%2 else SKY,6,-.211)
	face=neck.finish(chest,Vector3(.0,.078,.079))
	var rudder:=FORM.new()
	for j in 7:
		var angle:=(j-3)*.011
		var tip:=Vector3(angle,-.022,-.067+j*.003)
		rudder.oval(tip,Vector3(.009,.009,.071),CROWN if j%2 else JADE,7,-.32)
	tail=rudder.finish(chest,Vector3(.0,-.025,-.069))
	var toes:=FORM.new()
	for s in [-1.,1.]:
		var ankle:=Vector3(s*.023,.011,.016)
		toes.rod(Vector3(s*.02,.084,-.024),ankle,.006,.004,LEG,6)
		for k in 3:
			var p:=ankle+Vector3(.011*(k-1),-.009,.029 if k<2 else -.023)
			toes.rod(ankle,p,.003,.0012,LEG,6)
		var blade:=FORM.new()
		blade.oval(Vector3(.059*s,.0,.0),Vector3(.072,.028,.058),MANTLE,11)
		for k in 10:
			var length:float=.124+.069*sin((k+.41)*.312)
			var root_z:=.049-.011*k
			var base:=Vector3(s*.029,.0,root_z)
			var top:=Vector3(s*length,-.007,root_z-.025)
			var ink:=CROWN if k%2 else MANTLE
			blade.rod(base,top,.012,.002,ink,6)
			blade.rod(base+Vector3.UP*.011,top+Vector3.UP*.002,.003,.0007,SKY,5)
			blade.oval(Vector3(.071*s,.024,root_z-.016),Vector3(.014,.006,.004),JADE,5)
		wings.append(blade.finish(chest,Vector3(.054*s,.012,.017)))
	feet=toes.finish(root)
	preload("res://mithila/space/ensemble/companions.gd").bird("Kingfisher",chest,face,wings)
	root.scale=Vector3.ONE*1.28

func pose(dt:float,flight:float) -> void:
	t+=dt
	var listen:=smoothstep(.33,.582,sin(t*1.827))
	var tilt:=.317*pow(maxf(.0,cos(2.147*t)),9.)
	if avian.model:
		var look:=Vector3(.08+tilt,.32*sin(2.86*t)+.73*listen,-.159*listen)
		avian.sample(t,flight,29.4*t,look,.179*flight+tilt*.32)
		feet.visible=flight<.4
		return
	chest.position.y=.11+.004*sin(5.37*t)
	chest.rotation.x=flight*.179+tilt*.32
	face.rotation=Vector3(.08+tilt,.32*sin(2.86*t)+.73*listen,-.159*listen)
	tail.rotation.x=.216*sin(t*2.214)+.43*flight
	for j in 2:
		var side:=1. if j else -1.
		var p:=.573+.037*sin(t*3.347)
		wings[j].rotation=Vector3(-.061,side*lerpf(1.481,.18,flight),side*lerpf(-p,1.16*sin(t*29.4),flight))
	feet.visible=flight<.4
