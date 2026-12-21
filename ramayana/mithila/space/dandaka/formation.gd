extends "res://mithila/space/kosala/column.gd"
# Near ranks carry individual shields and launch all fourteen spears.
# The host farther back uses a lighter sculpt with the same grip and gait.
const HOST="res://mithila/space/dandaka/dandaka-host.glb"
const BRONZE=preload("res://mithila/space/dandaka/rank.gdshader")
const GRIP:=Vector3(-.383,1.228,.316)
const LIVERY:=[Vector3(.78,.94,1.12),Vector3(.43,1.32,1.55),Vector3(1.16,.882,.62)]
const SCALE:=[Vector3(.989,.83,.74),Vector3(.829,.93,1.),Vector3(1.19,.98,.71)]
var total:=0
var width:=0
var ranks:=0
var stations:Array[Vector3]=[]
var spacing:=1.63
var flags:Array[Node3D]=[]
var fallen:=.0
var throws:MultiMesh
var index:=0
var selected:=0
var pose:=.0
var stage_mark:=Vector3.ZERO
var group:=""

func form(journey,stage:Node3D,files:int,depth:int) -> void:
	w=journey
	width=files
	ranks=depth
	total=files*depth
	root=w.props.bundle(stage,Vector3.ZERO)
	root.name="KharaHost"
	var sculpt:PackedScene=load(HOST)
	var asset:Node3D=sculpt.instantiate()
	var shapes:Dictionary={}
	for part:MeshInstance3D in asset.find_children("*","MeshInstance3D"):shapes[String(part.name)]=part.mesh
	asset.free()
	for j in 3:
		var dye:=ShaderMaterial.new()
		dye.shader=BRONZE
		dye.set_shader_parameter("sash",LIVERY[j])
		dye.set_shader_parameter("copper",SCALE[j])
		batch(COATS[j],floori((total+2-j)/3.),shapes.Captain if total<20 else shapes.Rank,dye)
	var iron:=ShaderMaterial.new()
	iron.shader=BRONZE
	batch("guard_thigh",total*2,shapes.Thigh,iron)
	batch("guard_calf",total*2,shapes.Shin,iron)
	throws=batch("Lance",total,shapes.Lance,iron)
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	shade.set_shader_parameter("strength",.583)
	ground=batch("Shade",total+COUNT,plane,shade)
	for i in COUNT:ground.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*.001),Vector3.ZERO))
	for j in total:
		var row:=floori(j/float(width))
		var x:=(j%width-(width-1)*.5)*spacing+.18*sin(j*1.812)
		stations.append(Vector3(x,.0,-row*2.26+.34*cos(j*.68)))
		if j%width==1 and files>8:
			var flag:MeshInstance3D=w.props.part("dhvaja",root,stations[j]+Vector3(.0,2.87,0),.0,false)
			flags.append(flag)
	advance(.0,.0)

func division(j:int) -> int:
	var loc:=j%width
	var wing:=floori(width/3.)
	return 0 if loc<wing else 1 if loc>=width-wing else 2

func order(kind:String,step:int,attack:float,aim:float,dt:float) -> Vector3:
	group=kind
	index=step
	pose=attack
	var middle:=floori(width*.5)
	selected=[middle-2,middle+2,middle][step%3]
	advance(dt,.621 if distance<1.63 else .0)
	root.position.z-=12.9
	var pressure:=false
	for j in total:
		if total>20:break
		var body:Transform3D=batches[COATS[j%3]].get_instance_transform(floori(j/3.))
		var spear:Transform3D=body*turn(GRIP,.1,.0,-.066)
		var rank:=floori(j/float(width))
		var raise:=smoothstep(.057,.49,attack)
		var launch:=smoothstep(.39+.047*rank,.987,attack)
		var retired:=kind=="captains" and division(j)<step or kind=="fourteen" and step>0
		var fire:=kind=="fourteen" or division(j)==step
		if retired:
			var f:=smoothstep(.0,.226,attack) if kind=="fourteen" else 1.
			spear.origin=Vector3(stations[j].x*.68,.075+(1.-f)*1.31,-.23+2.63*cos(j*5.141)+4.1)
			spear.basis=Basis.from_euler(Vector3(PI*.5+2.32*(1.-f),j*1.483,.0))
		elif fire:
			var deflection:float=(j%width-3.)*.49+.154*sin(j*4.61)
			var mark:=Vector3(aim+deflection,.97+.17*sin(j*3.1),-root.position.z)
			var n:=(mark-spear.origin).normalized()
			var direction:=Basis(Quaternion(Vector3.UP,n))
			spear.basis=spear.basis.orthonormalized().slerp(direction,raise)
			spear.origin=spear.origin.lerp(mark,launch)+Vector3.UP*sin(PI*launch)*.697
			pressure=pressure or launch>.0
		throws.set_instance_transform(j,spear)
		if j==selected and not retired:stage_mark=spear.origin+spear.basis.y*.411
	if pressure or total<20 and (kind=="fourteen" and step==0 or kind=="captains"):
		return root.position+stage_mark
	return root.position+stations[selected]+Vector3.UP*1.43

func advance(dt:float,pace:float) -> void:
	time+=dt
	distance+=dt*pace
	root.position.z=distance
	for j in total:
		var pos:=stations[j]
		var rank:=floori(j/float(width))
		var retreat:=smoothstep(rank*.09,rank*.09+.33,fallen)
		if group=="captains" and division(j)<index:retreat=1.
		if group=="fourteen" and index>0:
			pos.z+=smoothstep(.0,.94,pose)*4.28
			pace=1.
		if group=="captains" and division(j)==index:pos.z+=1.67*pose
		var base:=turn(pos+Vector3(0,retreat*.11,.0),-retreat*1.466,.041*sin(time+j),.0)
		marcher(j,base,clampf(pace,0.,1.))
		if total>=20 or fallen>.0:
			var body:Transform3D=batches[COATS[j%3]].get_instance_transform(floori(j/3.))
			throws.set_instance_transform(j,body*turn(GRIP,.31+.14*sin(.78*time+j),.0,-.093))
	for i in flags.size():
		flags[i].rotation.z=.18*sin(time*1.4+i)-1.213*smoothstep(i*.09,i*.09+.36,fallen)
