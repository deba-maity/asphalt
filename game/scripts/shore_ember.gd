class_name ShoreEmber
extends Node3D

static var shared_flame: ArrayMesh
static var shared_coals: ArrayMesh
static var glowing_coal: StandardMaterial3D
var fire := ShaderMaterial.new()
var cinders := ShaderMaterial.new()
var glow := OmniLight3D.new()
var clock := 0.0

func _ready() -> void:
	var plinth := Figure.cylinder(self, .68, .58, .24, Vector3.UP * .14, Color.WHITE, 12)
	plinth.material_override = CourtArt.material("castle_brick_07", 1.4)
	var basin := Figure.cylinder(self, .28, .43, .19, Vector3.UP * .36, Color.WHITE, 24)
	basin.material_override = SurfaceLibrary.material("steel", Color("67523b"), 1.1)
	if glowing_coal == null:
		glowing_coal = StandardMaterial3D.new()
		glowing_coal.albedo_texture = load("res://assets/court/brazier_coals.webp")
		glowing_coal.roughness = .96
		glowing_coal.emission_enabled = true
		glowing_coal.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		glowing_coal.emission = Color.WHITE
		glowing_coal.emission_texture = load("res://assets/court/brazier_heat.webp")
		glowing_coal.emission_energy_multiplier = .82
	var coals := MeshInstance3D.new()
	coals.mesh = coal_bed()
	coals.material_override = glowing_coal
	coals.position.y = .459
	add_child(coals)
	var flame := MeshInstance3D.new()
	flame.mesh = flame_mesh()
	fire.shader = preload("res://assets/court/ember_flame.gdshader")
	fire.set_shader_parameter("plume",load("res://assets/court/brazier_fire.webp"))
	flame.material_override = fire
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position.y = .5
	flame.extra_cull_margin = .1
	add_child(flame)
	cinders.shader = preload("res://assets/court/ember_cinder.gdshader")
	var sparks := MultiMeshInstance3D.new()
	var mote := PrismMesh.new()
	mote.size = Vector3(.013, .032, .013)
	sparks.multimesh = MultiMesh.new()
	sparks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	sparks.multimesh.use_custom_data = true
	sparks.multimesh.mesh = mote
	sparks.multimesh.instance_count = 11
	for index in sparks.multimesh.instance_count:
		sparks.multimesh.set_instance_transform(index, Transform3D.IDENTITY)
		sparks.multimesh.set_instance_custom_data(index, Color(float(index) / 11, 0, 0))
	sparks.custom_aabb = AABB(Vector3(-.35, 0, -.35), Vector3(.8, 1, .7))
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.material_override = cinders
	sparks.position.y = .68
	add_child(sparks)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = .91
	torus.outer_radius = .95
	torus.rings = 32
	torus.ring_segments = 6
	ring.mesh = torus
	var ring_ink := StandardMaterial3D.new()
	ring_ink.albedo_color = Color("bf995b")
	ring_ink.metallic = .5
	ring.material_override = ring_ink
	ring.position.y = .05
	add_child(ring)
	glow.light_color = Color("ffbb68")
	glow.light_energy = 1.7
	glow.light_cull_mask = 1
	glow.omni_range = 4
	glow.position.y = .85
	add_child(glow)

# Each atlas frame integrates the same gas volume from four azimuths. The
# GPU interpolates view and time on a two-triangle mesh above the fuel bed.
static func flame_mesh() -> ArrayMesh:
	if shared_flame != null: return shared_flame
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for uv: Vector2 in [Vector2(0,1),Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
		tool.set_uv(uv)
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(Vector3((uv.x-.5)*1.02,(1.0-uv.y)*.71,0.0))
	shared_flame = tool.commit()
	shared_flame.custom_aabb = AABB(Vector3(-.55,-.02,-.55),Vector3(1.1,.84,1.1))
	return shared_flame

static func coal_bed() -> ArrayMesh:
	if shared_coals != null: return shared_coals
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 5:
		for side in 32:
			for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var radial := (row+corner.x)/5.0
				var angle := TAU*(side+corner.y)/32.0
				var edge := Vector2(cos(angle),sin(angle))*radial
				var height := .042*(1.0-radial*radial)+.009*sin(edge.x*12.0)*cos(edge.y*13.0)*radial
				tool.set_uv(edge*.499+Vector2(.5,.5))
				tool.set_normal(Vector3(edge.x*.16,1,edge.y*.16).normalized())
				tool.add_vertex(Vector3(edge.x*.365,height,edge.y*.365))
	tool.index()
	shared_coals = tool.commit()
	return shared_coals

func _physics_process(delta: float) -> void:
	if not is_visible_in_tree() or Preferences.reduced_effects or get_tree().paused: return
	advance_fire(delta)

func advance_fire(delta: float) -> void:
	clock += delta
	fire.set_shader_parameter("fire_time", clock)
	cinders.set_shader_parameter("fire_time", clock)
	glow.light_energy = 1.68 + sin(clock * 3.7) * .11 + sin(clock * 5.9 + .7) * .065

static func bearing(hero: Fighter, point: Vector3) -> String:
	var offset := point - hero.global_position
	offset.y = 0
	var forward := -hero.camera.global_basis.z
	forward.y = 0
	var angle := forward.signed_angle_to(offset, Vector3.UP)
	var bearing := "ahead" if absf(angle) < .5 else ("behind" if absf(angle) > 2.6 else ("left" if angle > 0 else "right"))
	return "%d m %s" % [ceili(offset.length()), bearing]
