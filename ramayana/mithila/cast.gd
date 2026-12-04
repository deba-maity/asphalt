extends Node2D

const ART:=preload("res://mithila/catalog.gd")
const SHEET:=preload("res://mithila/painted_mesh.gd")
const HEIGHT:=380.
# Neck, pelvis, shoulder, elbow, wrist and fingertip of the speaking hand,
# measured in each original drawing. The figures face in their painted direction.
const MARKS:={
	"vishvamitra":[[.475,.196],[.445,.475],[.69,.245],[.718,.381],[.852,.385],[.914,.405]],
	"janaka":[[.552,.208],[.552,.446],[.442,.248],[.279,.344],[.154,.286],[.031,.223]],
	"groom":[[.475,.176],[.447,.466],[.568,.219],[.681,.349],[.805,.384],[.970,.401]],
	"bride":[[.549,.164],[.597,.471],[.406,.210],[.356,.313],[.178,.367],[.018,.397]],
	"court-rama":[[.409,.173],[.397,.453],[.539,.218],[.544,.373],[.741,.354],[.970,.328]],
	"sita":[[.566,.171],[.65,.449],[.424,.207],[.368,.339],[.180,.369],[.035,.391]]
}
var identity:=""
var sheet
var expression: ShaderMaterial
var size_units:=Vector2.ZERO
var marks:=PackedVector2Array()
var staff: Sprite2D
var socket:=Vector2.ZERO
var eyes:=Vector2.ZERO
var seconds:=0.
var mouth:=0.
var phase:=0.

func make(name_: String) -> void:
	identity=name_
	phase={"vishvamitra":3.19,"janaka":2.05,"sita":.14,"groom":.61,"bride":2.64,"court-rama":1.79}[identity]
	var tex:=ART.texture(identity)
	size_units=tex.get_size()*(HEIGHT/tex.get_height())
	for pair: Array in MARKS[identity]:
		marks.append(local_uv(Vector2(pair[0],pair[1])))
	sheet=SHEET.new()
	add_child(sheet)
	var cage:=PackedVector2Array()
	for row in 29:
		for column in 12: cage.append(Vector2(column/11.,row/28.))
	# Add vertices around the anatomical contours where a uniform grid cuts across a wrist.
	for mark in marks:
		for step in 8:
			var offset:=Vector2.from_angle(step*TAU/8.)*8.
			var point: Vector2=(mark+offset)/size_units+Vector2(.5,.991)
			if point.x>0. and point.x<1. and point.y>0. and point.y<1.: cage.append(point)
	sheet.cage(tex,cage)
	for i in sheet.uv.size(): sheet.posed[i]=local_uv(sheet.uv[i])
	sheet.queue_redraw()
	expression=ShaderMaterial.new()
	expression.shader=preload("res://mithila/expressions.gdshader")
	var face: Dictionary=preload("res://mithila/face_regions.gd").REGIONS[identity]
	expression.set_shader_parameter("expression",ART.texture(identity+"-expression"))
	expression.set_shader_parameter("face_region",Vector4(face.x,face.y,face.w,face.h))
	expression.set_shader_parameter("eye_level",float(face.split))
	sheet.material=expression
	var sockets:=["neck_rest","pelvis","shoulder_rest","elbow_rest","wrist_rest","finger_rest"]
	for i in sockets.size(): expression.set_shader_parameter(sockets[i],marks[i])
	expression.set_shader_parameter("sleeve",14. if identity=="janaka" else 10.5)
	if identity=="vishvamitra":
		staff=Sprite2D.new()
		staff.texture=ART.texture("staff")
		staff.centered=false
		staff.offset=-staff.texture.get_size()*Vector2(.49,.989)
		staff.z_index=-1
		staff.scale=Vector2.ONE*(365./staff.texture.get_height())
		add_child(staff)
	act(0.,0.,0.,0.)

static func elbow_joint(root: Vector2, end: Vector2, upper: float, lower: float, side: float) -> Vector2:
	var ray:=end-root
	var length:=clampf(ray.length(),absf(upper-lower)+.001,upper+lower-.001)
	var unit:=ray.normalized() if ray.length_squared()>.0001 else Vector2.DOWN
	var along:=(upper*upper-lower*lower+length*length)/(2.*length)
	var across:=sqrt(maxf(0.,upper*upper-along*along))
	return root+unit*along+Vector2(unit.y,-unit.x)*side*across


func local_uv(uv: Vector2) -> Vector2:
	return (uv-Vector2(.5,.991))*size_units

func act(delta: float, gaze: float, gesture: float, speech: float, target: Vector2=Vector2.INF, reach: float=0.) -> void:
	seconds+=delta
	var breath:=sin(2.02*seconds+phase)
	var lean:=sin(seconds*.93+phase)*.006+.025*gesture
	var shift:=Vector2(sin(seconds*.72+phase)*.7+1.6*gesture,-.95*breath)
	var neck: Vector2=marks[1]+(marks[0]-marks[1]).rotated(lean)+shift
	var shoulder: Vector2=marks[1]+(marks[2]-marks[1]).rotated(lean)+shift
	var elbow: Vector2=marks[3]
	var wrist: Vector2=marks[4]
	var fingers: Vector2=marks[5]
	var direction:=1. if identity in ["vishvamitra","groom","court-rama"] else -1.
	var goal:=fingers+shift+Vector2(direction*gesture*12.,-gesture*20.+breath*.6)
	if identity=="vishvamitra": goal=fingers+Vector2(-gesture*2.,breath*.7-gesture*2.)
	if target.is_finite(): goal=goal.lerp(target,reach)
	var hand_angle:=lean-direction*gesture*.17
	var fingertip_vector:=(fingers-wrist).rotated(hand_angle)
	var w:=shoulder+(goal-fingertip_vector-shoulder).limit_length(marks[2].distance_to(elbow)+elbow.distance_to(wrist)-.01)
	var bind_ray: Vector2=(wrist-marks[2]).normalized()
	var side:=signf((elbow-marks[2]).dot(Vector2(bind_ray.y,-bind_ray.x)))
	var e:=elbow_joint(shoulder,w,marks[2].distance_to(elbow),elbow.distance_to(wrist),side)
	var a: float=(e-shoulder).angle()-(elbow-marks[2]).angle()
	var b: float=(w-e).angle()-(wrist-elbow).angle()
	socket=w+fingertip_vector
	var head_turn:=gaze+lean*.45+sin(seconds*1.32+phase)*.009
	eyes=neck+Vector2(direction*4.,-25.).rotated(head_turn)
	expression.set_shader_parameter("chest_shift",shift)
	expression.set_shader_parameter("lean",lean)
	expression.set_shader_parameter("neck",neck)
	expression.set_shader_parameter("nod",head_turn)
	expression.set_shader_parameter("elbow",e)
	expression.set_shader_parameter("wrist",w)
	# Select the short rotational arc even when a direction crosses minus pi.
	var forearm_angle:=a+angle_difference(a,b)
	expression.set_shader_parameter("turns",Vector3(a,forearm_angle,forearm_angle+angle_difference(forearm_angle,hand_angle)))
	expression.set_shader_parameter("cloth_time",seconds*1.55+phase)
	expression.set_shader_parameter("breath",breath)
	mouth=lerpf(mouth,smoothstep(.08,.62,speech),1.-exp(-delta*27.))
	var at:=fposmod(seconds+phase,3.7+phase*.19)
	var blink:=smoothstep(0.,.047,at)*(1.-smoothstep(.064,.16,at))
	expression.set_shader_parameter("blink_amount",blink)
	expression.set_shader_parameter("speech_amount",mouth)
	if staff:
		staff.position=Vector2(68.,-1.)
		staff.rotation=(socket-staff.position).angle()+PI*.5
