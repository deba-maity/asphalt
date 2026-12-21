extends RefCounted
# A single draw for the pitch of metal, a shattered arrow or a splintering
# haft. Ray trajectories follow the point of impact in world space.
var node:MultiMeshInstance3D
var light:MultiMesh
var lifetime:=.543
var age:=-1.
var radius:=1.
var weight:=1.

func build(stage:Node3D,n:=34) -> void:
	node=MultiMeshInstance3D.new()
	stage.add_child(node)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tint:=ShaderMaterial.new()
	tint.shader=preload("res://mithila/space/dandaka/ash.gdshader")
	node.material_override=tint
	light=MultiMesh.new()
	light.transform_format=MultiMesh.TRANSFORM_3D
	light.use_custom_data=true
	light.mesh=QuadMesh.new()
	light.instance_count=n
	node.multimesh=light
	node.custom_aabb=AABB(Vector3(-4.,-4.,-4.),Vector3(8.,8.,8.))
	reset()

func reset() -> void:
	age=-1.
	node.hide()

func strike(spot:Vector3,tone:Vector3,size:=1.,duration:=.542,gravity:=1.) -> void:
	node.global_position=spot
	node.material_override.set_shader_parameter("ember",tone)
	node.show()
	age=.0
	lifetime=duration
	radius=size
	weight=gravity
	tick(.0)

func tick(dt:float) -> void:
	if age<.0:return
	age+=dt
	var p:=clampf(age/lifetime,.0,1.)
	for i in light.instance_count:
		var speed:=radius*(.31+.61*fposmod(.3721*i,.974))
		var d:=Vector3(cos(2.412*i),sin(2.412*i)+.46,.76*sin(i*2.79))
		var ray:=d*speed*(1.-pow(1.-p,1.83))-Vector3.UP*.417*p*p*weight
		light.set_instance_transform(i,Transform3D(Basis.IDENTITY,ray))
		var span:=radius*(.087+.126*pow(i%5*.25,2.))
		var opacity:=1.-smoothstep(.29,1.,p)
		light.set_instance_custom_data(i,Color(span,i*1.618,opacity,.0))
	light.set_instance_custom_data(0,Color(.61*radius,.0,pow(1.-p,2.),.0))
	if p>=1.:reset()
