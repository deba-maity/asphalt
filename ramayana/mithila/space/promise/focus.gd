extends RefCounted
# A lens fixed to the camera, taking no part in collision queries or shadows.
const FOCUS=preload("res://mithila/space/promise/focus.gdshader")
var plane: MeshInstance3D
var glass:=ShaderMaterial.new()

func fit(camera: Camera3D) -> void:
	plane=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	glass.shader=FOCUS
	glass.render_priority=-110
	plane.mesh=quad
	plane.position.z=-.2
	plane.material_override=glass
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.extra_cull_margin=3.
	camera.add_child(plane)
	plane.hide()

func rack(view,at: Vector3,width: float) -> void:
	plane.visible=width>0. and not view.manual_camera and view.quality>=1
	if plane.visible:
		var distance: float=view.camera.global_basis.z.dot(view.camera.global_position-at)
		glass.set_shader_parameter("distance_m",maxf(distance,.1))
		glass.set_shader_parameter("stop",width)
		glass.set_shader_parameter("detail",view.quality)
