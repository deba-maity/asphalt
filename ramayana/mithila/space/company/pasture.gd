extends RefCounted

# The village keeps the route, steering, call and individual pace. Both
# representations follow the same transform when a calf leaves the herd.
const Library = preload("res://mithila/space/company/library.gd")
const Coat = preload("res://mithila/space/company/pasture.gdshader")
const HIDDEN := Transform3D(Basis.IDENTITY,Vector3(0., -4096., 0.))
var model: Node3D
var torso: Node3D
var poll: Node3D
var switch: Node3D
var rest: Vector3
var player: AnimationPlayer
var duration := 1.
var toes: Array[MeshInstance3D] = []
var limbs: Array[ShaderMaterial] = []
var shoes: Array[ShaderMaterial] = []
var hooves: Array[Vector3] = []

func fit(cow, colour: Color) -> bool:
	model = Library.create("Cow" if cow.adult else "Calf")
	if not model: return false
	cow.base.get_parent().add_child(model)
	model.add_to_group("campaign_creature")
	var body: Node3D = model.get_node("Body")
	body.transform = Transform3D.IDENTITY
	torso = body.get_node("Torso")
	poll = torso.get_node("Gaze")
	rest = poll.position
	switch = torso.get_node("Switch")
	player = model.get_node("AnimationPlayer")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Watch")
	player.advance(0.)
	duration = player.current_animation_length
	var tint := Vector3(colour.r,colour.g,colour.b)
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.get_surface_override_material_count():
			var mat := mesh.get_surface_override_material(i) as ShaderMaterial
			if mat and mat.shader == Coat:
				mat.set_shader_parameter("herd",Vector3.ONE.lerp(tint,.79))
	for foot in ["Split hoof","Split hoof3","Split hoof2","Split hoof4"]:
		var toe: MeshInstance3D = torso.get_node(foot)
		toes.append(toe)
		toe.extra_cull_margin = .77
		var shoe := toe.get_surface_override_material(0).duplicate() as ShaderMaterial
		shoe.set_shader_parameter("stepping",true)
		shoe.set_shader_parameter("hoof",true)
		toe.set_surface_override_material(0,shoe)
		shoes.append(shoe)
		var mark := toe.get_aabb().get_center()
		mark.y = 0.
		hooves.append(mark)
	for key in ["Knee","Knee2","Hock","Hock2"]:
		var leg: MeshInstance3D = torso.get_node(key)
		leg.extra_cull_margin = .67
		var mat := leg.get_surface_override_material(0).duplicate() as ShaderMaterial
		leg.set_surface_override_material(0,mat)
		mat.set_shader_parameter("stepping",true)
		limbs.append(mat)
	return true

func follow(cow, t: float, activity: float, cam: Camera3D) -> void:
	var bound := 24. if model.visible else 21.
	model.visible = not cam or cam.global_position.distance_squared_to(cow.base.global_position) < bound*bound
	if not model.visible: return
	model.transform = cow.base.transform
	player.seek(duration * (.5 - .496*cos(PI*t/duration)), true)
	torso.transform = cow.body.transform
	poll.rotation = cow.head.rotation
	poll.position = rest + Vector3(.0,-.105,-.058) * cow.neck
	# The imported switch already swings from the root. Limit the
	# added turn so the tail stays behind the animal on its return.
	var flick := switch.rotation
	flick.x = clampf(flick.x+cow.tail.rotation.x*.44,.236,.394)
	flick.z = clampf(flick.z+cow.tail.rotation.z*.49,-.495,.316)
	switch.rotation = flick
	var inverse := torso.transform.affine_inverse()
	# Hold the split hoof flat through stance. The pastern follows it as
	# the knee flexes forward and the hock flexes back on the return step.
	for k in 4:
		var phase := fposmod(cow.stride + (.5 if k%2 else .0) + (.72 if k>=2 else .0),1.)
		var u := clampf((phase-.58)/.42,.0,1.)
		var arc := sin(PI*u)*activity
		var sweep := (.29-phase+smoothstep(.0,1.,u))*1.449*activity
		var hinge := (.193 if k<2 else -.124)*arc
		var pivot := hooves[k]
		var foot := Transform3D(Basis(Vector3.RIGHT,.39*arc*(1.-u)),pivot+Vector3(.0,arc*.119,sweep))
		foot = inverse * foot.translated_local(-pivot)
		# The toe and fetlock share a single motion. Do not offset one
		# node on the CPU and interpolate the other on the GPU.
		for mat in [limbs[k],shoes[k]]:
			mat.set_shader_parameter("foot_turn",foot.basis)
			mat.set_shader_parameter("foot_shift",foot.origin)
		limbs[k].set_shader_parameter("hinge",hinge)
