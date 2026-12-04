extends ShaderMaterial

func _init() -> void:
	shader=preload("res://sets/chapter-plate.gdshader")

func mount(screen: TextureRect,plate: Texture2D) -> void:
	screen.texture=plate
	screen.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	screen.stretch_mode=TextureRect.STRETCH_SCALE
	screen.material=self

func photograph(camera: Camera3D,aspect: float) -> void:
	var half_height:=tan(deg_to_rad(camera.fov)*.5)
	set_shader_parameter("aperture",Vector2(half_height*aspect,half_height))
	set_shader_parameter("camera_x",camera.basis.x)
	set_shader_parameter("camera_y",camera.basis.y)
	set_shader_parameter("camera_back",camera.basis.z)
	set_shader_parameter("eye",camera.position)
