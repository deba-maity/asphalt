extends Node3D

const RAIL_Y:=1.02

static func passenger_mark(id: String) -> Transform3D:
	var sita:=id=="sita"
	var size_scale:=.934 if sita else 1.
	var standing:=Basis(Vector3.UP,.70 if sita else .18).scaled_local(Vector3.ONE*size_scale)
	return Transform3D(standing,Vector3(.36 if sita else -.24,.004,-.18 if sita else .32))

static func rail_grip(id: String) -> Vector3:
	var local:=Vector3(.61,RAIL_Y,-.30) if id=="sita" else Vector3(-.61,RAIL_Y,.40)
	return passenger_mark(id).affine_inverse()*local

var wheels: Array[Node3D]=[]
var silk: Array[Node3D]=[]
var streamers: Array[Node3D]=[]
var hubs: Array[Vector3]=[]
var canopy: Array[Vector3]=[]
var pennants: Array[Vector3]=[]
var hit:=0.

func assemble(model: PackedScene) -> void:
	var shape:=model.instantiate()
	add_child(shape)
	for part: MeshInstance3D in shape.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var pigment:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if pigment: pigment.vertex_color_use_as_albedo=true
	for suffix in ["L","R"]:
		var wheel:=shape.find_child("Wheel"+suffix,true,false) as Node3D
		var roof:=shape.find_child("Canopy"+suffix,true,false) as Node3D
		var flag:=shape.find_child("Pennant"+suffix,true,false) as Node3D
		wheels.append(wheel)
		hubs.append(wheel.position)
		silk.append(roof)
		canopy.append(roof.position)
		streamers.append(flag)
		pennants.append(flag.position)

func animate(t: float,shot: String) -> void:
	var scene_t:=t+(5.08 if shot=="survey" else (10.12 if shot=="dive" else 0.))
	hit=maxf(0.,t-1.84) if shot=="dive" else 0.
	var shear:=smoothstep(.0,.39,hit)
	var fall:=minf(2.0,hit)
	var jolt:=sin(hit*16.)*exp(-hit*6.0)*smoothstep(0.,.075,hit)
	position=Vector3(.024*sin(scene_t*1.3),.063*sin(scene_t*1.71)-.26*fall*fall,-.29*fall)
	rotation=Vector3(.026*sin(scene_t*1.28)-.079*fall,.024*sin(scene_t*.73)+.075*fall,.032*sin(scene_t*1.62)+.107*jolt-.17*fall)
	for i in 2:
		var side: float=-1. if i==0 else 1.
		var wheel:=wheels[i]
		wheel.position=hubs[i]+(Vector3(-.48*fall,-.47*fall*fall,-.12*fall) if i==0 else Vector3.ZERO)
		wheel.rotation=Vector3(-scene_t*2.69,PI if i==0 else 0.,-.66*fall if i==0 else 0.)
		var fabric:=silk[i]
		var flutter:=sin(scene_t*4.60-side*.43)
		fabric.position=canopy[i]+Vector3(side*.36*fall,shear*.34+.31*fall-.29*fall*fall,-.91*fall)
		fabric.rotation=Vector3(.017*flutter+.42*fall,side*.032*fall,side*(.010*sin(scene_t*3.54)+.48*shear+.60*fall))
		streamers[i].position=pennants[i]+fabric.position-canopy[i]
		streamers[i].rotation=Vector3(.14*sin(scene_t*4.21+side)-.18+.27*fall,.17*flutter,.19*sin(scene_t*3.7+side))

func place(actor: Node3D,id: String) -> void:
	actor.transform=transform*passenger_mark(id)

func fly(bird: Node3D,t: float,shot: String) -> void:
	var p: Vector3
	var tangent: Vector3
	var banking: float
	if shot=="call":
		var u:=smoothstep(.0,4.55,t)
		p=Vector3(2.72,1.18,-3.93).lerp(Vector3(2.47,2.19,-1.58),u)
		tangent=Vector3(-.18,.27,1.)
		banking=-.17+.075*sin(t*1.31)
	elif shot=="survey":
		var u:=smoothstep(.0,4.83,t)
		p=Vector3(2.47,2.19,-1.58).lerp(Vector3(2.29,2.93,.39),u)
		p.x+=.30*sin(PI*u)
		tangent=Vector3(-.31+.30*cos(u*PI),.18,1.)
		banking=-.10-.15*u
	else:
		var u:=clampf(t/1.84,0.,1.)
		if u<1.:
			var a:=Vector3(2.29,2.93,.39)
			var b:=Vector3(2.37,3.07,1.16)
			var c:=Vector3(1.10,2.70,.76)
			var d:=Vector3(.21,2.24,.095)
			p=a.bezier_interpolate(b,c,d,u)
			tangent=a.bezier_derivative(b,c,d,u)
		else:
			var v:=clampf((t-1.84)/2.08,0.,1.)
			var a:=Vector3(.21,2.24,.095)
			var b:=Vector3(-1.12,1.75,-.85)
			var c:=Vector3(-1.69,.28,-.42)
			var d:=Vector3(-1.91,-2.04,.62)
			p=a.bezier_interpolate(b,c,d,v)
			tangent=a.bezier_derivative(b,c,d,v)
		banking=-.31+.69*smoothstep(.93,1.83,t)+.46*smoothstep(1.93,3.13,t)
	bird.position=p
	bird.basis=Basis.looking_at(tangent.normalized(),Vector3.UP,true)*Basis(Vector3.BACK,banking)

func frame(camera: Camera3D,bird: Node3D,t: float,shot: String) -> void:
	if shot=="call":
		var seen:=smoothstep(.37,4.71,t)
		camera.fov=41.+3.5*seen
		camera.position=Vector3(3.20,1.64,2.35).lerp(Vector3(4.05,1.99,2.76),seen)
		camera.look_at(position+Vector3(.22+.39*seen,1.25+.17*seen,-.23-.16*seen))
	elif shot=="survey":
		var closing:=smoothstep(.23,4.65,t)
		camera.fov=40.-2.*closing
		camera.position=Vector3(4.70,2.36,3.68).lerp(Vector3(4.12,2.81,3.07),closing)
		camera.look_at(bird.position.lerp(position+Vector3(0,1.30,.07),.27-.10*closing))
	else:
		var sweep:=smoothstep(.14,2.39,t)
		var feather:=smoothstep(1.89,3.70,t)
		camera.fov=43.+5.*sweep
		camera.position=Vector3(3.77,3.26,3.90).lerp(Vector3(1.78,2.58,4.18),sweep)
		camera.position+=Vector3(-.89,-.93,-.05)*feather
		camera.look_at(bird.position.lerp(position+Vector3(.0,1.26,.0),.40-.23*feather))
