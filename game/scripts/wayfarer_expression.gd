class_name WayfarerExpression
extends RefCounted

var face: MeshInstance3D
var skeleton: Skeleton3D
var head := -1
var face_basis := Basis.IDENTITY
var vow_bones := PackedInt32Array()
var keeper_vow: Animation
var glance := Vector2.ZERO
var blink := 0.0
var until_blink := 2.8
var blinks := 0
var focus := 0.0
var breath := 0.0
var flinch := 0.0
var last := PackedFloat32Array([-1.,-1.,-1.,-1.,-1.,-1.,-1.,-1.])

func fit(rig: Skeleton3D) -> void:
	skeleton = rig
	head = rig.find_bone("Head")
	face_basis = rig.get_bone_global_rest(head).basis.inverse()
	var socket := BoneAttachment3D.new()
	socket.bone_name = "Head"
	rig.add_child(socket)
	var portrait := preload("res://assets/performance/wayfarer_face.glb").instantiate() as Node3D
	socket.add_child(portrait)
	portrait.basis = face_basis
	face = portrait.find_child("WayfarerFace",true,false) as MeshInstance3D
	var hair := portrait.find_child("WayfarerCurls",true,false) as MeshInstance3D
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://assets/performance/wayfarer_skin.gdshader")
	skin.set_shader_parameter("portrait",load("res://assets/performance/textures/wayfarer-skin.webp"))
	skin.set_shader_parameter("skin_normal",load("res://assets/performance/textures/wayfarer-skin-normal.webp"))
	skin.set_shader_parameter("surface_map",load("res://assets/performance/textures/wayfarer-surface.webp"))
	face.material_override = skin
	var curls := ShaderMaterial.new()
	curls.shader = preload("res://assets/performance/wayfarer_curls.gdshader")
	curls.set_shader_parameter("locks",load("res://assets/performance/textures/wayfarer-hair.webp"))
	hair.material_override = curls
	hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func remember(time: float, rotations: Array[Quaternion]) -> void:
	if keeper_vow == null:
		keeper_vow = load("res://assets/performance/wayfarer_vow.res")
		for track in keeper_vow.get_track_count():
			vow_bones.append(skeleton.find_bone(keeper_vow.track_get_path(track).get_subname(0)))
	if time > keeper_vow.length: return
	for track in vow_bones.size():
		rotations[vow_bones[track]] = keeper_vow.rotation_track_interpolate(track,time)

func rest() -> void:
	blink = 0.0
	until_blink = 2.8
	focus = 0.0
	breath = 0.0
	flinch = 0.0
	glance = Vector2.ZERO
	set_weights(0.0)

func advance(delta: float, model: CombatModel, clock: float, target: Fighter=null, listening: bool=false) -> void:
	until_blink -= delta
	if until_blink <= 0.0:
		blink = .17
		blinks += 1
		until_blink = 2.75 + 1.9 * fposmod(blinks*.618,1.0)
	blink = maxf(0.0,blink-delta)
	var lid := sin(PI * clampf(blink/.17,0.0,1.0))
	var guard := .57 if model.state == "guard" else (.72 if model.state == "attack" else .12)
	var effort := 1.0 - clampf(model.stamina / 100.0,0.0,1.0)
	focus = lerpf(focus,guard,1.0-exp(-delta*7.0))
	breath = lerpf(breath,(.05+.24*effort)*(.5+.5*sin(clock*(2.4+1.8*effort))),1.0-exp(-delta*8.0))
	flinch = move_toward(flinch, .83 if model.state == "hit" else 0.0, delta*(12.0 if model.state=="hit" else 3.3))
	# Resting lids cover the top of the iris. A focused gaze moves ahead of
	# the slower neck turn, with tiny paired glances during the quiet story.
	lid = lerpf(.09+.06*focus,1.0,lid)
	var aim := Vector2.ZERO
	if is_instance_valid(target) and target.model.state != "dead" and model.state in ["idle","guard"]:
		var transform := skeleton.global_transform * skeleton.get_bone_global_pose(head)
		var local := (transform.basis * face_basis).inverse()*(target.global_position+Vector3.UP*(1.48*target.scale.y)-transform.origin)
		if local.z > .2:
			aim = Vector2(atan2(local.x,local.z)*1.55,atan2(local.y,local.z)*1.35).clamp(Vector2(-.58,-.42),Vector2(.58,.42))
	elif listening:
		var beat := smoothstep(.0,.20,fposmod(clock,5.5))-smoothstep(1.7,2.05,fposmod(clock,5.5))
		var seal := smoothstep(.22,1.12,clock)*(1.0-smoothstep(2.18,2.92,clock))
		aim = Vector2(-.13+.28*beat,.055-.13*beat).lerp(Vector2(-.24,-.38),seal)
	glance = glance.lerp(aim,1.0-exp(-delta*19.0))
	if model.state == "dead": lid = smoothstep(.18,.83,model.elapsed)
	set_weights(lid)

func set_weights(lid: float) -> void:
	set_weight(0,lid)
	set_weight(1,focus)
	set_weight(2,breath)
	set_weight(3,flinch)
	set_weight(4,maxf(0.,glance.x))
	set_weight(5,maxf(0.,-glance.x))
	set_weight(6,maxf(0.,glance.y))
	set_weight(7,maxf(0.,-glance.y))

func set_weight(index: int, value: float) -> void:
	if absf(value-last[index]) <= .012: return
	face.set_blend_shape_value(index,value)
	last[index] = value
