extends RefCounted

# Only the main structures and the crowns are on this layer. Keep the
# water itself, the floor, shadows, screen effects and particles out of
# the reflected image. Each region uses a single, small view for every
# stretch of water at the same level.
const LAYER:=4
const LEVEL:=-.18
var bands:Array
var ink:ShaderMaterial
var frame:SubViewport
var lens:Camera3D
var enabled:=false
var since:=.0
var previous:=Vector3.ZERO
var direction:=Vector3.FORWARD

func bind(water:ShaderMaterial,channels:Array)->void:
	ink=water
	bands=channels

func attach(view)->void:
	frame=SubViewport.new()
	frame.name="Banks"
	frame.world_3d=view.viewport.find_world_3d()
	frame.size=Vector2i(448,252)
	frame.handle_input_locally=false
	frame.gui_disable_input=true
	frame.audio_listener_enable_3d=false
	frame.transparent_bg=true
	frame.render_target_update_mode=SubViewport.UPDATE_DISABLED
	frame.mesh_lod_threshold=4.35
	frame.positional_shadow_atlas_size=0
	view.add_child(frame)
	lens=Camera3D.new()
	frame.add_child(lens)
	lens.current=true
	lens.cull_mask=LAYER
	lens.near=.17
	lens.far=87.
	lens.environment=Environment.new()
	lens.environment.background_mode=Environment.BG_COLOR
	lens.environment.background_color=Color.TRANSPARENT
	ink.set_shader_parameter("bank_colour",frame.get_texture())

func close_enough(eye:Vector3,facing:Vector3)->bool:
	if eye.y<LEVEL+.05 or eye.y>18.:return false
	for channel:Array in bands:
		var dz:=clampf(eye.z,channel[0],channel[1])-eye.z
		if absf(dz)<32. and signf(dz)*facing.z>-.85:return true
	return false

func update(view,dt:float)->void:
	var source:Camera3D=view.camera
	var eye:=source.position
	var face:Vector3=-source.basis.z
	var visible:bool=view.has_shown and view.quality>0 and view.scale_factor>.77 and close_enough(eye,face)
	if not visible:
		if enabled:ink.set_shader_parameter("mirror_weight",.0)
		enabled=false
		return
	since+=dt
	# Reproject through the last *rendered* lens between updates. A pan
	# changing the bearing substantially asks for a new view immediately.
	var steady:=eye.distance_squared_to(previous)<.19 and direction.dot(face)>.982
	if enabled and steady and since<(.118 if view.quality==2 else .204):return
	if not frame:attach(view)
	var width:=448 if view.quality==2 else 288
	var aspect:float=view.viewport.size.aspect()
	var height:=clampi(roundi(width/maxf(.5,aspect)),156,384)
	var pixels:=Vector2i(width,height)
	if frame.size!=pixels:frame.size=pixels
	lens.position=eye
	lens.position.y=2.*LEVEL-eye.y
	var down:=Vector3(face.x,-face.y,face.z)
	lens.look_at(lens.position+down,Vector3.UP)
	lens.fov=minf(113.,source.fov+13.)
	lens.keep_aspect=source.keep_aspect
	var matrix:=lens.get_camera_projection()*Projection(lens.global_transform.affine_inverse())
	ink.set_shader_parameter("bank_view",matrix)
	ink.set_shader_parameter("mirror_weight",.953 if view.quality==2 else .82)
	frame.render_target_update_mode=SubViewport.UPDATE_ONCE
	direction=face
	previous=eye
	enabled=true
	since=.0
