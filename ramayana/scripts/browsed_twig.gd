extends MeshInstance3D

var bark:=Color("725436")
var spring:=ShaderMaterial.new()
var shift:=Vector3.ZERO
var velocity:=Vector3.ZERO
var crown:=Vector3.ZERO

func vertex(surface: SurfaceTool,point: Vector3,pull: float,pigment: Color) -> void:
	surface.set_color(pigment)
	surface.set_uv2(Vector2(pull,.0))
	surface.add_vertex(point)

func shoot(surface: SurfaceTool,a: Vector3,b: Vector3,r: float,base: float,end: float) -> void:
	var tangent:=(b-a).normalized()
	var x:=tangent.cross(Vector3.BACK).normalized()*r
	var z:=tangent.cross(x).normalized()*r
	for i in 5:
		var s:=TAU*i/5.
		var t:=TAU*(i+1)/5.
		var n:=x*cos(s)+z*sin(s)
		var m:=x*cos(t)+z*sin(t)
		for v in [[a+n,base],[b+n*.71,end],[a+m,base],[a+m,base],[b+n*.71,end],[b+m*.71,end]]:
			vertex(surface,v[0],v[1],bark)

func blade(surface: SurfaceTool,stem: Vector3,end: Vector3,width: float,weight: float,tint: Color) -> void:
	var spine:=end-stem
	var lateral:=spine.cross(Vector3(.33,.91,.21)).normalized()*width
	var mid:=stem+spine*.52+Vector3.UP*.019
	for v in [[stem,1.],[mid+lateral,.91],[mid,1.18],[mid,1.18],[mid+lateral,.91],[end,1.02],
			[stem,.93],[mid,1.18],[mid-lateral,.80],[mid-lateral,.80],[mid,1.18],[end,.96]]:
		vertex(surface,v[0],weight,Color(tint.r*v[1],tint.g*v[1],tint.b*v[1]))

func grow(tip: Vector3) -> void:
	crown=tip
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk:=Vector3(-.77,-tip.y+.015,.20)
	var shoulder:=Vector3(-.39,-.23,.025)
	shoot(surface,trunk,shoulder,.018,.0,.36)
	shoot(surface,shoulder,Vector3.ZERO,.009,.36,1.)
	for i in 6:
		var u:=(i+1.)/7.
		var start:=shoulder.lerp(Vector3.ZERO,u)
		var sign_:=1. if i%2==0 else -1.
		var end:=start+Vector3(-.15-.06*cos(i*2.7),.032+.089*sin(i*1.78),sign_*(.14+.044*cos(i*2.31)))
		shoot(surface,start,end,.004,.36+.64*u,.43+.52*u)
		for j in 4:
			var f:=(j+1.)/4.
			var petiole:=start.lerp(end,f)
			var v:=Vector3(-.058-.024*f,-.015+sin(i+j)*.023,(.086 if j%2==0 else -.070)+sign_*.032)
			var pigment:=Color("a2bb50").lerp(Color("718843"),.5+.48*sin(i*1.91+j*.92))
			blade(surface,petiole,petiole+v,.024+.008*f,.45+.53*u,pigment)
	blade(surface,Vector3(-.055,-.043,.0),Vector3(.023,.011,.018),.022,1.,Color("adc25b"))
	mesh=surface.commit()
	spring.shader=preload("res://sets/browsed-twig.gdshader")
	material_override=spring
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position=tip

func respond(target: Vector3,t: float,dt: float) -> void:
	var grazing:=1.-smoothstep(1.47,1.86,t)
	var desired:=(target-crown).limit_length(.15)*grazing
	desired+=Vector3(.008*sin(1.88*t),.014*sin(t*10.4)*grazing,.007*sin(t*2.3))
	var step:=minf(dt,.06)
	velocity+=(desired-shift)*108.*step
	velocity*=exp(-7.9*step)
	shift+=velocity*step
	spring.set_shader_parameter("tip_shift",shift)
