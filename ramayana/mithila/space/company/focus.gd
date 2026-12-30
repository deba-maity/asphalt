extends RefCounted

# Fill in close shots that have no focus pull of their own. Pick a
# performer in the camera's plane of interest, never a foreground prop,
# a shoulder in a reverse shot, or the closest member of the crowd.
const Lens = preload("res://mithila/space/promise/focus.gd")
var lens := Lens.new()
var previous := 0
var depth := .0
var last_at := Vector3.INF

func pause() -> void:
	if lens.plane: lens.plane.hide()
	previous = 0

func update(view, dt: float) -> void:
	if view.quality < 2 or not view.directed_frame or view.manual_camera:
		pause()
		return
	var camera: Camera3D = view.camera
	var origin := camera.global_position
	var inv := camera.global_basis.transposed()
	var distance: float = (inv * (origin - view.focus_point)).z
	var tangent := tan(deg_to_rad(camera.fov * .5))
	var height := distance * tangent
	if height > 1.84 or height < .16 or distance > 6.25 or camera.fov > 51.:
		pause()
		return
	for child in camera.get_children():
		if child == lens.plane or not child is MeshInstance3D or not child.visible: continue
		var material := child.material_override as ShaderMaterial
		if material and material.shader == Lens.FOCUS:
			pause()
			return
	var score := .87
	var subject := 0
	var at := .0
	for cast in view.get_tree().get_nodes_in_group(&"campaign_cast"):
		if not cast.motion or not cast.is_visible_in_tree() or cast.get_viewport() != view.viewport: continue
		var face: Vector3 = inv * (cast.actor.eye_position() - origin)
		var z := -face.z
		if z < .37 or z > 7.4: continue
		var y := z*tangent
		if absf(face.x) > y*1.47 or absf(face.y) > y*.93: continue
		var candidate: int = cast.get_instance_id()
		var rank := absf(z-distance)/height + Vector2(face.x*.48,face.y-y*.23).length()*.56/y
		if candidate == previous: rank -= .205
		if rank >= score: continue
		score = rank
		at = z
		subject = candidate
	if not subject:
		pause()
		return
	if not lens.plane:
		lens.fit(camera)
		lens.glass.set_shader_parameter("palace_portrait",true)
	if previous == 0 or origin.distance_squared_to(last_at) > .36 or absf(depth-at) > 1.1:
		depth = at
	else:
		depth = lerpf(depth, at, 1.-exp(-dt*21.))
	last_at = origin
	previous = subject
	var width := 1.-smoothstep(.56,1.84,height)
	lens.rack(view,origin-camera.global_basis.z*depth,width)
