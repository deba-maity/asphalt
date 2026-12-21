extends RefCounted
# A first press draws the weapon. The second releases at full tension.
# The player can move or roll out of an unsafe draw, losing the charge.
const GLOW=preload("res://mithila/space/dandaka/ash.gdshader")
const LIGHT:={"gandharva":Vector3(.517,.834,1.),"storm":Vector3(.973,.47,.137),"last":Vector3(1.,.81,.353)}
const FULL:=.862
var age:=-1.
var running:=.0
var node:MultiMeshInstance3D
var light:MultiMesh
var loose:=false
var origin:Vector3
var strike:Vector3

func build(w,stage:Node3D,mode:String) -> void:
	node=MultiMeshInstance3D.new()
	stage.add_child(node)
	var surface:=ShaderMaterial.new()
	surface.shader=GLOW
	surface.set_shader_parameter("ember",LIGHT[mode])
	node.material_override=surface
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light=MultiMesh.new()
	light.transform_format=MultiMesh.TRANSFORM_3D
	light.use_custom_data=true
	light.mesh=QuadMesh.new()
	light.instance_count=39 if w.view.quality==0 else 69
	node.multimesh=light
	node.custom_aabb=AABB(Vector3(-15.,-2.,-39.),Vector3(30.,19.,46.))
	disarm()

func disarm() -> void:
	age=-1.
	loose=false
	if node:node.hide()

func active() -> bool:return age>=.0
func drawn() -> bool:return age>=FULL
func amount() -> float:return smoothstep(.0,FULL,age)

func draw(w) -> void:
	age=.0
	w.director.audio.effect("bow-creak",-8.,.894)

func motes(i:int,p:Vector3,width:float,glint:float) -> void:
	light.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
	light.set_instance_custom_data(i,Color(width,i*2.37+running*1.73,glint,.0))

func charge(w,dt:float,held_bow=null) -> void:
	if age<.0:return
	age+=dt
	running+=dt
	var bow=held_bow if held_bow else w.archery.bow
	var head:Vector3=bow.to_global(bow.nock)
	node.show()
	origin=node.to_local(head)
	var power:=amount()
	for i in light.instance_count:
		var t:=fposmod(i*.681+running*.97,1.)
		var r:=.026+(1.-t)*(1.-t)*1.029
		var a:=i*1.353+running*4.36
		var p:=origin+Vector3(cos(a)*r,sin(a)*r,(1.-t)*-.573)
		motes(i,p,.056+.156*t,power*(.798-.121*t))
	motes(0,origin,.716,.79*power)

func flight(t:float,end:Vector3) -> void:
	loose=true
	strike=node.to_local(end)
	for i in light.instance_count:
		var f:=float(i)/light.instance_count
		var u:=maxf(.0,t-f*.549)
		var theta:=i*2.27+running*3.223
		var r:float=f*(.032+.20*f)
		var p:=origin.lerp(strike,u)+Vector3(cos(theta),sin(theta),.0)*r
		motes(i,p,.171+.229*(1.-f),1.-f)
	motes(0,origin.lerp(strike,t),.91,.921)

func burst(f:float) -> void:
	if not loose:return
	var t:=1.-pow(1.-f,2.)
	for i in light.instance_count:
		var h:=fposmod(i*.31516,.91)
		var a:=i*2.398
		var ray:=Vector3(cos(a),sin(a)*.873+.156,h-.522)
		var p:Vector3=strike+ray*t*(1.727+3.139*h)-Vector3.UP*t*t*.317
		motes(i,p,.437-.228*t,.971*(1.-f))
	motes(0,strike,4.89*t,pow(1.-f,3.))
