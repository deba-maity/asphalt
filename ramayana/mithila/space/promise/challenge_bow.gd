extends "res://scripts/bow.gd"

# Vishnu's bow has longer limbs, strongly recurved tips and a twisted,
# enamelled stave. Use its own blend meshes without touching field_limbs.
const INLAY=preload("res://mithila/space/promise/sea_green.gdshader")
var skins:Array[ShaderMaterial]=[]

func _ready() -> void:
	ritual=true
	super._ready()
	ritual=false
	grip_wrap.mesh.top_radius=.022
	grip_wrap.mesh.bottom_radius=.021
	for i in 3:
		var skin:=ShaderMaterial.new()
		skin.shader=INLAY
		skin.set_shader_parameter("lacquer",preload("res://actors/bow-laminate.webp"))
		skin.set_shader_parameter("finish",i)
		skins.append(skin)
		for part in [wood,[grip_wrap],cord][i]:part.material_override=skin

func curve(t:float,side:float,flex:float) -> Vector3:
	var height:=.917*(t-.115*t*t*flex)
	var back:=-.327*t*t-.069*sin(PI*t)-.157*flex*pow(t,1.62)
	var hook:=.14*smoothstep(.63,.947,t)-.057*smoothstep(.922,1.,t)
	return Vector3(.018*sin(PI*t),side*height,back+hook)

func gleam(strength:float) -> void:
	for skin in skins:skin.set_shader_parameter("light",strength)

func slack(amount:float,carried:=Vector3.INF,hold:=.0) -> void:
	var top:Vector3=wood[0].transform*curve(1.,1.,.0)
	var loose_end:=top.lerp(top+Vector3(.0,-1.46,-.155),amount)
	if carried.is_finite():loose_end=loose_end.lerp(to_local(carried),hold)
	var foot:Vector3=wood[1].transform*curve(1.,-1.,.0)
	nock=foot.lerp(loose_end,.5)+Vector3(-.034,-.025,-.073)*amount
	link(cord[0],loose_end,nock)
	link(cord[1],foot,nock)
