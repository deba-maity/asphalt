extends Node3D

# All arrow poses use the nock as origin and the point as local +Z.
const LENGTH:=.79
static var shared: ArrayMesh

func _ready() -> void:
	if shared==null: shared=make_mesh()
	var m:=MeshInstance3D.new()
	m.mesh=shared
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

static func make_mesh() -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood:=Color("ae8050")
	var grey:=Color("514940")
	for k in 8:
		var a:=TAU*k/8.
		var b:=TAU*(k+1)/8.
		var e:=Vector3(cos(a),sin(a),0)*.0048
		var f:=Vector3(cos(b),sin(b),0)*.0048
		var tip:=Vector3.BACK*(LENGTH-.051)
		for p in [e,f,tip+e,f,tip+f,tip+e]:
			surface.set_color(wood)
			surface.add_vertex(p)
		for p in [e*2.0+tip,f*2.0+tip,Vector3.BACK*LENGTH]:
			surface.set_color(grey)
			surface.add_vertex(p)
	for k in 3:
		var a:=TAU*k/3.
		var ridge:=Vector3(cos(a),sin(a),0)*.025
		var s:=Vector3.BACK*.016
		var high:=Vector3.BACK*.039+ridge
		var shoulder:=Vector3.BACK*.107+ridge*.62
		var end:=Vector3.BACK*.143
		for p in [s,high,shoulder,s,shoulder,end]:
			surface.set_color(Color("b6a389") if p.z<.08 else Color("645742"))
			surface.add_vertex(p)
	surface.generate_normals()
	var material:=StandardMaterial3D.new()
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.80
	surface.set_material(material)
	return surface.commit()

func align_from(origin: Vector3,direction: Vector3) -> void:
	var d:=direction.normalized()
	if d.length_squared()<.1: return
	var up:=Vector3.UP if absf(d.dot(Vector3.UP))<.96 else Vector3.RIGHT
	transform=Transform3D(Basis.looking_at(d,up,true),origin)
