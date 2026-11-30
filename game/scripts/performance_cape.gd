class_name PerformanceCape
extends MeshInstance3D

# A short, original shoulder mantle. Fixed-size XPBD cloth, four constraint
# passes, body capsule collisions and render interpolation. No loose scene nodes
# per particle; two fighters use 140 particles in total.
const COLUMNS=7
const ROWS=10
const COUNT=COLUMNS*ROWS
var figure: PerformanceFigure
var points := PackedVector3Array()
var history := PackedVector3Array()
var previous := PackedVector3Array()
var current := PackedVector3Array()
var rest := PackedVector3Array()
var links := PackedInt32Array()
var lengths := PackedFloat32Array()
var compliance := PackedFloat32Array()
var triangles := PackedInt32Array()
var clock: float=0
var initialized: bool=false
var previous_anchor := Vector3.INF
var surface := ArrayMesh.new()
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var packed_basis := PackedInt32Array()
var multipliers := PackedFloat32Array()
var rest_distance := PackedFloat32Array()
var alpha := PackedFloat32Array()
var inverse_weight := PackedFloat32Array()
var solver_delta := 0.0
var solver_size := 0.0
var starts := PackedVector3Array()
var axes := PackedVector3Array()
var inverse_lengths := PackedFloat32Array()
var bounds: Array[AABB] = []
var radii := PackedFloat32Array()
var collider_bones := PackedInt32Array()
var collider_offsets := PackedVector3Array()
var pin_local := PackedVector3Array()
var pin_socket := PackedInt32Array()
var pin_blend := PackedFloat32Array()
var pins := PackedVector3Array()
var torso: int
var pelvis: int
var neck: int


func _ready() -> void:
	top_level=true; global_transform=Transform3D.IDENTITY
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh=surface
	var material=ShaderMaterial.new()
	material.shader=preload("res://assets/performance/mantle.gdshader")
	var wayfarer := figure.role == "rayan"
	material.set_shader_parameter("mantle", preload("res://assets/performance/textures/wayfarer-mantle.webp") if wayfarer else preload("res://assets/performance/textures/warden-mantle.webp"))
	material.set_shader_parameter("cloth_normal",load("res://assets/surfaces/cloth_normal.png"))
	material_override=material
	var rig=figure.body_skeleton
	torso=rig.find_bone("spine_03"); pelvis=rig.find_bone("pelvis"); neck=rig.find_bone("neck_01")
	add_contact(pelvis,neck,.225)
	for side in ["l","r"]:
		var thigh: int = rig.find_bone("thigh_"+side)
		var upper: int = rig.find_bone("upperarm_"+side)
		add_contact(thigh,rig.find_bone("calf_"+side),.155)
		add_contact(upper,rig.find_bone("lowerarm_"+side),.135)
	# The actual rigid breastplate is deeper than the spine-to-neck capsule.
	# A transverse bumper on the rear shell prevents the embroidery being
	# swallowed by the knight's back while he draws or lifts an arm.
	var inverse: Transform3D = rig.get_bone_global_rest(torso).affine_inverse()
	add_contact(torso,torso,.130,inverse*Vector3(-.112,1.425,-.151),inverse*Vector3(.112,1.425,-.151))
	for side in [-1,1]:
		var socket: int = rig.find_bone("clavicle_r" if side<0 else "clavicle_l")
		var inv: Transform3D = rig.get_bone_global_rest(socket).affine_inverse()
		add_contact(socket,socket,.105,inv*Vector3(side*.145,1.485,-.169),inv*Vector3(side*.27,1.475,-.125))
	starts.resize(radii.size())
	axes.resize(radii.size())
	inverse_lengths.resize(radii.size())
	bounds.resize(radii.size())
	var bind_to_spine: Transform3D = rig.get_bone_global_rest(torso).affine_inverse()
	for row in ROWS:
		for column in COLUMNS:
			var u := float(column)/(COLUMNS-1)
			var v := float(row)/(ROWS-1)
			var hem :=(.025*sin(column*2.7)+.07*pow(1-absf(u-.5)*2,4))*pow(v,6)
			var length := .88
			var width := lerpf(.60, .76, v)
			if figure.role == "rayan":
				# A narrow sword-side hem, with two short tails clear of the elbows.
				length = .70 + .115 * sin(PI * u) - .19 * u
				hem += (.084 * exp(-pow((u - .51) * 8.0, 2)) + .028 * u) * pow(v, 4)
				width = lerpf(.62, .59, v) + .12 * sin(PI * v)
			# The collar follows the back of the neck and drops around both shoulders.
			# Gather the two edges of the vent so the lower tails almost meet at rest.
			var collar := pow(1.0-v, 2.0)
			var shoulder := pow(absf(u-.5)*2.0, 1.65)
			var tucked_u := u
			if column == 2: tucked_u += .071 * smoothstep(.62,.94,v)
			if column == 3: tucked_u -= .061 * smoothstep(.62,.94,v)
			var gather := (.013*cos(TAU*u*3.0)+.010*sin(TAU*u*2.0+.36*v)) * smoothstep(0.0,.25,v)
			# In bind space the upper back plate extends 27 cm behind the spine.
			# Cut the collar over its curved surface before binding it to the torso.
			var back := -.244 - .020*sin(PI*u) + .049*shoulder*collar
			back -= .03*v
			var y := 1.542 - .010*shoulder*collar - v*length + hem
			var at := Vector3((tucked_u-.5)*width+.022*v, y, back+gather)
			rest.append(bind_to_spine*at)
			if row == 0:
				var socket: int = rig.find_bone("clavicle_l" if u>.5 else "clavicle_r")
				pin_socket.append(socket)
				pin_local.append(rig.get_bone_global_rest(socket).affine_inverse()*at)
				pin_blend.append(smoothstep(.045,.22,absf(at.x))*.84)
	for row in ROWS:
		for column in COLUMNS:
			var i=row*COLUMNS+column
			var split := row >= (8 if figure.role == "rayan" else 7)
			if column<COLUMNS-1 and not (split and column==2): link(i,i+1,.000002)
			if row<ROWS-1: link(i,i+COLUMNS,.000002)
			if column<COLUMNS-1 and row<ROWS-1:
				if not (split and column==2):
					link(i,i+COLUMNS+1,.00002); link(i+1,i+COLUMNS,.00002)
				# Open the lower center seam without adding particles or tearing
				# constraints at runtime. Both tails remain physically bounded.
				if not (split and column == 2):
					triangles.append_array(PackedInt32Array([i,i+COLUMNS+1,i+1,i,i+COLUMNS,i+COLUMNS+1]))
			if column<COLUMNS-2 and not (split and column in [1,2]): link(i,i+2,.001)
			if row<ROWS-2: link(i,i+COLUMNS*2,.001)

	pins.resize(COLUMNS)
	multipliers.resize(lengths.size())
	build_surface()

func build_surface() -> void:
	vertices.resize(COUNT)
	normals.resize(COUNT)
	packed_basis.resize(COUNT * 2)
	var uv := PackedVector2Array()
	var tangents := PackedFloat32Array()
	for i in COUNT:
		uv.append(Vector2(float(i % COLUMNS) / (COLUMNS-1), floorf(float(i) / COLUMNS) / (ROWS-1)))
		normals[i] = Vector3.BACK
		tangents.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 1.0]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = rest
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = triangles
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	# The GPU buffer streams in actor-local space. This bound covers both hems
	# throughout the authored roll, fall and airborne poses.
	custom_aabb = AABB(Vector3(-2.2,-.6,-2.2), Vector3(4.4,4.2,4.4))

func link(a: int, b: int, softness: float) -> void:
	if a < COLUMNS and b < COLUMNS: return
	links.append(a); links.append(b)
	lengths.append(rest[a].distance_to(rest[b])); compliance.append(softness)

func anchor_transform() -> Transform3D:
	var rig=figure.body_skeleton
	return rig.global_transform*rig.get_bone_global_pose(torso)

func reset_cloth(anchor: Transform3D) -> void:
	points.resize(COUNT)
	update_pins(anchor)
	for i in COUNT: points[i] = pins[i] if i<COLUMNS else anchor*rest[i]
	history=points.duplicate(); previous=points.duplicate(); current=points.duplicate()
	initialized=true

func add_contact(a: int, b: int, radius: float, offset_a: Vector3=Vector3.ZERO, offset_b: Vector3=Vector3.ZERO) -> void:
	collider_bones.append(a)
	collider_bones.append(b)
	collider_offsets.append(offset_a)
	collider_offsets.append(offset_b)
	radii.append(radius)

func update_pins(anchor: Transform3D) -> void:
	var rig := figure.body_skeleton
	for i in COLUMNS:
		var shoulder := rig.to_global(rig.get_bone_global_pose(pin_socket[i])*pin_local[i])
		pins[i] = (anchor*rest[i]).lerp(shoulder,pin_blend[i])

func update_colliders(rig: Skeleton3D, size: float) -> void:
	for c in radii.size():
		var a := rig.to_global(rig.get_bone_global_pose(collider_bones[c*2])*collider_offsets[c*2])
		var b := rig.to_global(rig.get_bone_global_pose(collider_bones[c*2+1])*collider_offsets[c*2+1])
		starts[c] = a
		axes[c] = b - a
		inverse_lengths[c] = 1.0 / maxf(.0001, axes[c].length_squared())
		bounds[c] = AABB(a.min(b), (b-a).abs()).grow(radii[c] * size)

func constrain_body(anchor: Transform3D, size: float) -> void:
	for i in range(COLUMNS, COUNT):
		var p := points[i]
		for c in radii.size():
			if not bounds[c].has_point(p): continue
			var t := clampf((p-starts[c]).dot(axes[c]) * inverse_lengths[c], 0.0, 1.0)
			var nearest := starts[c] + t * axes[c]
			var offset := p - nearest
			var radius := radii[c] * size
			if p.y < nearest.y: radius = minf(radius, maxf(.01, nearest.y-.035))
			var squared := offset.length_squared()
			if squared < radius*radius:
				p = nearest + (offset / sqrt(squared) if squared > .00000001 else -anchor.basis.z.normalized()) * radius
		p.y = maxf(.035, p.y)
		points[i] = p

func prepare_constraints(delta: float, size: float) -> void:
	if is_equal_approx(delta,solver_delta) and is_equal_approx(size,solver_size): return
	solver_delta=delta
	solver_size=size
	var inverse_dt2 := 1.0 / (delta*delta)
	rest_distance.resize(lengths.size())
	alpha.resize(lengths.size())
	inverse_weight.resize(lengths.size())
	for c in lengths.size():
		rest_distance[c]=lengths[c]*size
		alpha[c]=compliance[c]*inverse_dt2
		var mass := 1.0 if links[c*2]<COLUMNS else 2.0
		inverse_weight[c]=1.0/(mass+alpha[c])

func step(delta: float, teleport: bool=false) -> void:
	var anchor := anchor_transform()
	if not initialized or teleport or anchor.origin.distance_squared_to(previous_anchor)>4: reset_cloth(anchor)
	previous_anchor = anchor.origin
	previous = current
	clock += delta
	var wind := Vector3(.25*sin(clock*.8),.08,.18*cos(clock*.65)) if not Preferences.reduced_effects else Vector3.ZERO
	var gravity := (Vector3(0,-14,0)+wind) * delta * delta
	var drag := exp(-delta*2.4)
	update_pins(anchor)
	for i in COUNT:
		var position := points[i]
		points[i] = pins[i] if i<COLUMNS else position + (position-history[i])*drag + gravity
		history[i] = points[i] if i<COLUMNS else position
	multipliers.fill(0.0)
	var size := figure.global_basis.get_scale().y
	update_colliders(figure.body_skeleton, size)
	prepare_constraints(delta, size)
	for iteration in 4:
		for constraint in lengths.size():
			var a := links[constraint*2]
			var b := links[constraint*2+1]
			var difference := points[a] - points[b]
			var distance := difference.length()
			if distance < .00001: continue
			var impulse := (rest_distance[constraint]-distance-alpha[constraint]*multipliers[constraint])*inverse_weight[constraint]
			multipliers[constraint] += impulse
			var correction := difference * (impulse / distance)
			if a>=COLUMNS: points[a] += correction
			points[b] -= correction
		constrain_body(anchor, size)
	current = points

func _process(_delta: float) -> void:
	var fraction=Engine.get_physics_interpolation_fraction() if get_tree().is_physics_interpolation_enabled() else 1.0
	present(fraction)

func present(fraction: float) -> void:
	if not initialized: return
	var origin := figure.global_position
	global_position = origin
	for i in COUNT:
		vertices[i] = previous[i].lerp(current[i], fraction) - origin
	normals.fill(Vector3.ZERO)
	for i in range(0, triangles.size(), 3):
		var a := triangles[i]
		var b := triangles[i+1]
		var c := triangles[i+2]
		var n := (vertices[c]-vertices[a]).cross(vertices[b]-vertices[a])
		normals[a] += n
		normals[b] += n
		normals[c] += n
	for i in COUNT:
		var column := i % COLUMNS
		var right := i+1 if column<COLUMNS-1 else i
		var left := i-1 if column>0 else i
		var n := normals[i].normalized().octahedron_encode()
		var t := (vertices[right]-vertices[left]).normalized().octahedron_encode()
		# Godot packs a positive tangent sign into the upper half of green.
		var ty := (maxf(t.y, 1.0/32767.0)*.5+.5) * 65535.0
		packed_basis[i*2] = int(n.x*65535.0) | (int(n.y*65535.0)<<16)
		var packed_tangent := int(t.x*65535.0) | (int(ty)<<16)
		packed_basis[i*2+1] = -1 if packed_tangent==0xffff0000 else packed_tangent
	var buffer := vertices.to_byte_array()
	buffer.append_array(packed_basis.to_byte_array())
	surface.surface_update_vertex_region(0, 0, buffer)
