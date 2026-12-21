extends RefCounted
# Small sculpted objects share a single vertex-painted surface per joint.
var surface:=SurfaceTool.new()

func _init() -> void:surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(parent:Node3D,at:=Vector3.ZERO) -> MeshInstance3D:
	var result:=MeshInstance3D.new()
	surface.generate_normals()
	surface.index()
	result.mesh=surface.commit()
	var pigment:=StandardMaterial3D.new()
	pigment.vertex_color_use_as_albedo=true
	pigment.vertex_color_is_srgb=true
	pigment.cull_mode=BaseMaterial3D.CULL_DISABLED
	pigment.roughness=.68
	pigment.emission_enabled=true
	pigment.emission=Color(.19,.16,.128)
	pigment.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	result.material_override=pigment
	result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	result.position=at
	return result

func section(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,light:Color) -> void:
	for p:Vector3 in [a,b,c,c,d,a]:
		surface.set_color(tint if p==a or p==b else light)
		surface.add_vertex(p)

func rod(a:Vector3,b:Vector3,r:float,end_r:float,ink:Color,sides:=10) -> void:
	var axis:=(b-a).normalized()
	var x:=axis.cross(Vector3.RIGHT if absf(axis.x)<.8 else Vector3.UP).normalized()
	var y:=x.cross(axis)
	for i in sides:
		var rot:=TAU*i/sides
		var d:=TAU/sides
		var p:=x*cos(rot)+y*sin(rot)
		var q:=x*cos(rot+d)+y*sin(rot+d)
		var tint:=ink.lightened(.091*maxf(.0,p.y))
		section(a+p*r,a+q*r,b+q*end_r,b+p*end_r,tint.darkened(.1),tint)

func oval(center:Vector3,r:Vector3,ink:Color,segments:=12,tilt:=.0) -> void:
	var xform:=Basis(Vector3.RIGHT,tilt)
	for i in segments:
		var lat:=PI*(float(i)/segments-.5)
		var lat2:=lat+PI/segments
		for j in segments*2:
			var polar:=PI*j/segments
			var x:=Vector3(sin(polar),0,cos(polar))
			var y:=Vector3(sin(polar+PI/segments),0,cos(polar+PI/segments))
			var a:=center+xform*((x*cos(lat)+Vector3.UP*sin(lat))*r)
			var b:=center+xform*((y*cos(lat)+Vector3.UP*sin(lat))*r)
			var c:=center+xform*((y*cos(lat2)+Vector3.UP*sin(lat2))*r)
			var d:=center+xform*((x*cos(lat2)+Vector3.UP*sin(lat2))*r)
			section(b,a,d,c,ink.darkened(.19-.18*sin(lat)),ink.lightened(.085*maxf(0.,sin(lat2))))
