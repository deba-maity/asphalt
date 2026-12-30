extends RefCounted

# Hand over the loop itself. Hanuman receives the short strand in both
# palms while Sita is still holding the ends of the longer strand.
const G = preload("res://mithila/space/dandaka/carving.gd")
const GOLD := Color("dc9848")
const PEARL := Color("fff9df")
const CLASP := .166

static func point(angle: float, worn: bool, cupped: bool) -> Vector3:
	var s := sin(angle)
	var c := cos(angle)
	if worn:
		# Around the nape, across the two collarbones, then over the stole.
		var front := smoothstep(-.75,.59,c)
		return Vector3(.157*s, 1.48-.39*pow(maxf(.0,c),1.42), -.057+.314*front+.04*c)
	if cupped:
		if c>.0: return Vector3(.129*s,-.03-.386*c,.046-.05*c)
		return Vector3(.129*s,-.03+.081*c,.046-.062*c)
	if c > .0: return Vector3(CLASP*s,-.347*c,.011+.046*c)
	return Vector3(CLASP*s,.114*c,.011-.063*c)

static func weave(worn: bool, cupped: bool) -> G:
	var g := G.new()
	# Sample by arc length so the pearls stay the same size at the bends.
	var path := Curve3D.new()
	path.bake_interval = .006
	for i in 193: path.add_point(point(TAU*i/192.,worn,cupped))
	var prev := point(.0,worn,cupped)
	for j in range(1,57):
		var p := path.sample_baked(path.get_baked_length()*j/56.)
		var accent := j%7==0
		g.rod(prev,p,.0028,.0028,GOLD,6)
		g.oval(p,Vector3.ONE*(.014 if accent else .0106),GOLD if accent else PEARL,8)
		prev = p
	var centre := point(.0,worn,cupped)+Vector3(.0,-.038,.006)
	g.oval(centre,Vector3(.036,.048,.016),GOLD,10)
	for side:float in [-1.,1.]:
		g.oval(centre+Vector3(0,0,.014*side),Vector3(.024,.034,.009),Color("a93524"),10)
	return g

static func build(stage: Node3D, worn: bool) -> MeshInstance3D:
	var gift := weave(worn,false)
	if worn: return gift.finish(stage)
	# Each bead keeps its radius when the weight passes onto Hanuman's
	# palms. Match the raw vertices before indexing would weld the loops.
	var folded := weave(false,true)
	gift.surface.generate_normals()
	folded.surface.generate_normals()
	var mesh := ArrayMesh.new()
	mesh.add_blend_shape("Gather")
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shape := folded.surface.commit_to_arrays()
	shape[Mesh.ARRAY_COLOR] = null
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,gift.surface.commit_to_arrays(),[shape])
	var surface := StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo = true
	surface.vertex_color_is_srgb = true
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.metallic = .22
	surface.roughness = .27
	var strand := MeshInstance3D.new()
	strand.mesh = mesh
	strand.material_override = surface
	stage.add_child(strand)
	return strand

static func offer(h, strand: MeshInstance3D, presented: bool) -> void:
	var queen = h.cast.sita
	var hero = h.cast.hanuman
	if h.key=="reign":
		strand.global_position = hero.global_position
		strand.rotation.y = hero.rotation.y
		return
	var t:float = 2.55 if presented else h.t if h.state=="pearls" else .0
	var reach := smoothstep(.17,1.06,t)
	var release := smoothstep(1.21,1.78,t)
	var receive := smoothstep(1.58,2.46,t)
	strand.set_blend_shape_value(0,smoothstep(1.265,1.688,t))
	var lift:Vector3 = h.family.bind_point(queen,"spine_03",Vector3(.0,.062,.397))
	var join:Vector3 = queen.global_position.lerp(hero.global_position,.489)+Vector3.UP*1.251
	var rest:Vector3 = hero.to_global(Vector3(.0,1.368,.432))
	strand.global_position = lift.lerp(join,reach).lerp(rest,receive)
	strand.rotation.y = lerp_angle(queen.rotation.y,hero.rotation.y+PI,reach)
	if release<1.:
		h.hands.carry(queen,strand.global_position-Vector3.UP*.018,CLASP+.025,1.-release,.67-.57*release)
	var take := smoothstep(.16,1.049,t)
	if take>.0:
		var up := Vector3.UP
		var front: Vector3 = hero.global_basis.z.normalized()
		var axis: Vector3 = hero.global_basis.x.normalized()
		for side:float in [-1.,1.]:
			var at := strand.to_global(Vector3(-side*.126,-.112,.069))
			var support := (up*.93-axis*side*.32).normalized()
			h.hands.touch(hero,side>0.,at,support,front+up*.17,take,.355)
