extends RefCounted
# The eye and the voice belong to the trunk. Each elbow folds in the
# plane through the shoulder and hand, leaving a clear gap on one side.
const G=preload("res://mithila/space/dandaka/carving.gd")
const SKIN:=Color("613b36")
const RIDGE:=Color("956143")
const SHADE:=Color("321d25")
const BRONZE:=Color("d8903b")
const LIGHT:=Color("ffe39a")
var trunk:Node3D
var iris:Node3D
var mouth:Node3D
var limbs:=[]
var palms:=[]
var shoulders:=[]
var grips:=[]
var body:Node3D
var ground:=Vector3.ZERO

func create(stage:Node3D,p:Vector3) -> void:
	ground=p
	trunk=Node3D.new()
	stage.add_child(trunk)
	trunk.position=p
	var shape:=G.new()
	shape.oval(Vector3(0,1.83,0),Vector3(1.97,1.97,1.26),SKIN,23)
	shape.oval(Vector3(0,2.86,.101),Vector3(2.261,1.063,1.08),RIDGE.darkened(.25),19)
	for i in 29:
		var angle:=TAU*i/29.
		var height:=3.29+.454*cos(angle)
		var point:=Vector3(1.917*sin(angle),height,.36*cos(angle))
		shape.rod(point,point+Vector3(.328*sin(angle),.38+.22*cos(7.*angle),-.27),.281,.024,SHADE,7)
	for side:float in [-1.,1.]:
		shape.oval(Vector3(1.032*side,.378,.21),Vector3(.88,.504,.933),SKIN,12)
		for i in 4:
			var u:=float(i)*.37
			var a:=Vector3(.23*side,1.89+.184*i,1.208)
			shape.rod(a,Vector3((1.621-.116*u)*side,2.11+.181*i,.678),.104,.17,RIDGE.darkened(.27),9)
		shape.rod(Vector3(.04*side,3.218,1.21),Vector3(1.028*side,3.511,.938),.14,.097,SHADE,11)
		shape.rod(Vector3(.891*side,1.239,1.092),Vector3(.731*side,1.892,1.438),.125,.013,LIGHT,9)
	shape.oval(Vector3(0,2.871,1.135),Vector3(.681,.46,.273),SHADE,16)
	shape.oval(Vector3(0,2.861,1.223),Vector3(.555,.333,.248),LIGHT,16)
	shape.oval(Vector3(0,1.357,1.093),Vector3(.89,.416,.227),Color("250e13"),14)
	for i in 8:
		var x:=(i-3.5)*.162
		shape.rod(Vector3(x,1.617,1.24),Vector3(x,1.469-.033*cos(i),1.292),.081,.044,Color("e6bd85"),7)
	body=shape.finish(trunk)
	var pupil:=G.new()
	pupil.oval(Vector3.ZERO,Vector3(.223,.302,.13),Color("d98e2e"))
	pupil.oval(Vector3(0,0,.089),Vector3(.115,.219,.076),Color("210f16"))
	pupil.oval(Vector3(.061,.103,.172),Vector3.ONE*.032,LIGHT)
	iris=pupil.finish(body,Vector3(.0,2.866,1.396))
	var chin:=G.new()
	chin.oval(Vector3.ZERO,Vector3(.871,.211,.274),Color("784037"))
	mouth=chin.finish(body,Vector3(0,1.103,1.196))
	for side:float in [-1.,1.]:
		shoulders.append(Vector3(side*1.736,2.641,.015))
		var pair:=[]
		for j in 2:
			var arm:=G.new()
			arm.rod(Vector3.ZERO,Vector3.UP,.417 if j==0 else .369,.374 if j==0 else .301,SKIN,14)
			arm.oval(Vector3.UP*.36,Vector3(.431,.395,.447),RIDGE.darkened(.25),12)
			arm.oval(Vector3.UP,Vector3(.38,.073,.38),SKIN,10)
			if j==1:
				for h:float in [.783,.818,.902]:
					arm.rod(Vector3.UP*h,Vector3.UP*(h+.03),.37,.376,BRONZE,14)
			pair.append(arm.finish(trunk))
		limbs.append(pair)
		var claw:=G.new()
		claw.oval(Vector3.ZERO,Vector3(.59,.351,.535),RIDGE.darkened(.23))
		var root:=claw.finish(trunk)
		palms.append(root)
		var fingers:=[]
		for j in 5:
			var digit:=G.new()
			var a:=Vector3.ZERO
			var b:=Vector3(.111*side,-.482,.248)
			var c:=b+Vector3(.262*side,-.092,.041)
			digit.rod(a,b,.123,.109,SKIN)
			digit.rod(b,c,.111,.081,RIDGE)
			digit.rod(c,c+Vector3(.117*side,.103,-.048),.074,.01,LIGHT)
			fingers.append(digit.finish(root,Vector3((-.25 if j<4 else .197)*side,.0,(j-2)*.197)))
		grips.append(fingers)
	preload("res://mithila/space/ensemble/companions.gd").kabandha(self)

func link(mesh:Node3D,start:Vector3,to:Vector3) -> void:
	var delta:=to-start
	mesh.position=start
	mesh.quaternion=Quaternion(Vector3.UP,delta.normalized())
	mesh.scale=Vector3(1.,delta.length(),1.)

func grasp(i:int,at:Vector3,closed:float,angle:float) -> void:
	var side:=(-1. if i==0 else 1.)
	var start:Vector3=shoulders[i]+body.position
	var to:=at-ground
	var delta:=to-start
	var gap:=sqrt(maxf(.24,25.-delta.length_squared()*.25))
	var off:=Vector3(side,angle,-.05)
	var elbow:Vector3=start.lerp(to,.5)+off.slide(delta.normalized()).normalized()*gap
	elbow.y=maxf(elbow.y,.508)
	link(limbs[i][0],start,elbow)
	link(limbs[i][1],elbow,to)
	var hand:Node3D=palms[i]
	hand.position=to
	hand.rotation=Vector3(.062*angle,side*(.052+.347*closed),side*(-.16+.32*closed))
	for j in 5:
		grips[i][j].rotation.z=side*((-1.04+closed*1.142) if j<4 else .811-.623*closed)

func recoil(t:float,focus:Vector3,hit:float,voice:bool) -> void:
	var look:=focus-ground
	body.position=Vector3(.117*sin(t*1.378),.048*sin(t*2.312)-hit*.331,-hit*.45)
	body.rotation.x=-hit*.154
	iris.position=Vector3(.263*clampf(look.x*.31,-1.,1.),2.854-.093*hit,1.394)
	iris.scale.y=1.-.426*hit
	mouth.position.y=1.11-(.077+.063*sin(t*18.2) if voice else .081*hit)

func withdraw(i:int) -> void:
	palms[i].hide()
	for mesh in limbs[i]:mesh.hide()
