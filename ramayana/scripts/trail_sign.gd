extends MultiMeshInstance3D

const IMPRESSION:=preload("res://sets/chital-print.webp")
var points: Array[Vector3]=[]
var trail_origin:=Vector3.ZERO

func lay(origin: Vector3,water: bool,heading: float) -> void:
	trail_origin=origin
	position=origin
	rotation.y=heading
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=IMPRESSION
	mat.albedo_color=Color(.62,.68,.68,.86) if water else Color(.76,.73,.67,.94)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var stamp:=PlaneMesh.new()
	stamp.size=Vector2(.155,.187)
	stamp.material=mat
	var mesh_batch:=MultiMesh.new()
	mesh_batch.transform_format=MultiMesh.TRANSFORM_3D
	mesh_batch.mesh=stamp
	mesh_batch.instance_count=11
	for i in 11:
		var side:=-1. if i%2==0 else 1.
		var local:=Vector3(.17*sin(i*.37)+side*.105,.020 if water else .006,-i*.242)
		var s:=.94+.10*sin(i*2.62)
		mesh_batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,-.23*sin(i*.41)+side*.065).scaled(Vector3.ONE*s),local))
		points.append(origin+local.rotated(Vector3.UP,heading))
	multimesh=mesh_batch

func closest(point: Vector3) -> Vector3:
	var result:=points[0]
	for p in points:
		if p.distance_squared_to(point)<result.distance_squared_to(point): result=p
	return result