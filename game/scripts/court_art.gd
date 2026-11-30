class_name CourtArt
extends RefCounted

static var materials: Dictionary={}
static var bevels: Dictionary={}
static var coursed_brick: StandardMaterial3D

static func tidal_paving() -> ShaderMaterial:
	var floor_material := ShaderMaterial.new()
	floor_material.shader = preload("res://assets/court/tidal_paving.gdshader")
	floor_material.set_shader_parameter("stone_color", load("res://assets/court/cobblestone_floor_08/Diffuse.jpg"))
	floor_material.set_shader_parameter("stone_normals", load("res://assets/court/cobblestone_floor_08/nor_gl.jpg"))
	floor_material.set_shader_parameter("stone_arm", load("res://assets/court/cobblestone_floor_08/arm.jpg"))
	return floor_material

static func material(id: String, scale: float) -> StandardMaterial3D:
	var key=id+str(scale)
	if materials.has(key): return materials[key]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color("a5adb2") if id=="castle_brick_07" else (Color("838c8e") if id=="cobblestone_floor_08" else Color("b6b9ac"))
	m.albedo_texture=load("res://assets/court/"+id+"/Diffuse.jpg")
	m.normal_enabled=true
	m.normal_texture=load("res://assets/court/"+id+"/nor_gl.jpg")
	m.roughness_texture=load("res://assets/court/"+id+"/arm.jpg")
	m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.ao_enabled=true; m.ao_texture=m.roughness_texture
	m.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness=1
	m.uv1_triplanar=true; m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE*scale
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	materials[key]=m
	return m

static func polygon(st: SurfaceTool, points: Array[Vector3], normal: Vector3) -> void:
	var tangent=normal.cross(Vector3.UP if absf(normal.y)<.9 else Vector3.FORWARD).normalized()
	var bitangent=normal.cross(tangent).normalized()
	for index in range(1,points.size()-1):
		var tri=[points[0],points[index],points[index+1]]
		if (tri[1]-tri[0]).cross(tri[2]-tri[0]).dot(normal)>0: tri.reverse()
		for point in tri:
			st.set_normal(normal)
			st.set_uv(Vector2(point.dot(tangent),point.dot(bitangent)))
			st.add_vertex(point)

static func beveled_box(size: Vector3) -> ArrayMesh:
	var key=str(size)
	if bevels.has(key): return bevels[key]
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half=size*.5
	var bevel=minf(.055,minf(size.x,minf(size.y,size.z))*.13)
	var inner=half-Vector3.ONE*bevel
	for axis in 3:
		var u=(axis+1)%3; var v=(axis+2)%3
		for sign in [-1,1]:
			var points: Array[Vector3]=[]
			for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				var point=Vector3.ZERO; point[axis]=half[axis]*sign
				point[u]=inner[u]*corner.x; point[v]=inner[v]*corner.y
				points.append(point)
			var normal=Vector3.ZERO; normal[axis]=sign
			polygon(st,points,normal)
		for su in [-1,1]:
			for sv in [-1,1]:
				var points: Array[Vector3]=[]
				for corner in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1)]:
					var point=Vector3.ZERO; point[axis]=inner[axis]*corner.x
					point[u]=(half[u] if corner.y==0 else inner[u])*su
					point[v]=(inner[v] if corner.y==0 else half[v])*sv
					points.append(point)
				var normal=Vector3.ZERO; normal[u]=su; normal[v]=sv
				polygon(st,points,normal.normalized())
	for x in [-1,1]:
		for y in [-1,1]:
			for z in [-1,1]:
				var signs=Vector3(x,y,z); var points: Array[Vector3]=[]
				for axis in 3:
					var point=inner*signs; point[axis]=half[axis]*signs[axis]; points.append(point)
				polygon(st,points,signs.normalized())
	st.generate_tangents()
	var mesh=st.commit(); bevels[key]=mesh
	return mesh

static func dress(world: Node3D) -> void:
	var paving := tidal_paving()
	for instance in world.find_children("*","MeshInstance3D",true,false):
		if instance.mesh is BoxMesh:
			var size: Vector3=instance.mesh.size
			instance.material_override = paving if size.y < .1 or size.x > 20 else material("castle_brick_07", .5)
			if size.x<10 and size.y>.1: instance.mesh=beveled_box(size)
	set_mosaic(world)
	var moss=load("res://assets/court/rock_moss_set_01/shore_rocks.glb") as PackedScene
	var source=moss.instantiate()
	var variants=source.find_children("*","MeshInstance3D",true,false)
	for i in 24:
		var rocks=variants[i%variants.size()].duplicate() as MeshInstance3D
		var angle=i*TAU/24
		rocks.position=Vector3(sin(angle)*16,-.1,cos(angle)*16)
		rocks.rotation.y=angle+.4
		rocks.scale=Vector3.ONE*(.8+(i%3)*.3)
		world.add_child(rocks)
	source.free()

# Bake the repeated walls and piers into compact azimuth sectors. A hidden
# half of the court can leave both the color and shadow passes. The original
# StaticBody3D and its collision shapes remain in their authored positions.
static func gather_masonry(world: Node3D) -> void:
	var cloister := world.get_node("RuinedCloister") as Node3D
	var cut: Dictionary = {}
	var brick_map := material("castle_brick_07",.5).albedo_texture
	var rock_material: Material
	for part: MeshInstance3D in world.find_children("*","MeshInstance3D",true,false):
		if part.mesh == null or part.mesh.get_surface_count() != 1: continue
		var stone := part.material_override as StandardMaterial3D
		var rock := String(part.name).begins_with("rock_moss_set_01_rock")
		var wall := stone != null and stone.albedo_texture==brick_map and stone.uv1_triplanar
		if not wall and not rock: continue
		var point := world.to_local(part.global_position)
		if Vector2(point.x,point.z).length() < 8.0: continue
		if rock: rock_material = part.get_active_material(0)
		var sector := posmod(roundi(atan2(point.x,point.z)*8.0/TAU),8)
		var key := Vector2i(sector,2 if rock else (1 if cloister.is_ancestor_of(part) else 0))
		if not cut.has(key): cut[key] = []
		cut[key].append(part)
	if coursed_brick == null:
		coursed_brick = material("castle_brick_07",.5).duplicate()
		coursed_brick.uv1_triplanar = false
		coursed_brick.uv1_world_triplanar = false
		coursed_brick.uv1_scale = Vector3.ONE
	for key: Vector2i in cut:
		var angle := key.x * TAU / 8.0
		var origin := Vector3(sin(angle),0,cos(angle)) * 13.0
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: MeshInstance3D in cut[key]:
			var local := world.global_transform.affine_inverse()*part.global_transform
			if key.y==2:
				local.origin -= origin
				tool.append_from(part.mesh,0,local)
			else:
				append_course(tool,part,local,origin)
			part.free()
		if key.y != 2:
			tool.index()
			tool.generate_tangents()
		var masonry := MeshInstance3D.new()
		masonry.name = ["CourtStones","CloisterStones","ForeshoreRocks"][key.y]+str(key.x)
		masonry.mesh = tool.commit()
		masonry.material_override = rock_material if key.y == 2 else coursed_brick
		(cloister if key.y == 1 else world).add_child(masonry)
		masonry.position = origin

static func append_course(tool: SurfaceTool, part: MeshInstance3D, local: Transform3D, origin: Vector3) -> void:
	var data := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var indices = data[Mesh.ARRAY_INDEX]
	var count: int = points.size() if indices==null else indices.size()
	var normal_basis := local.basis.inverse().transposed()
	var map_scale := (part.material_override as StandardMaterial3D).uv1_scale.x
	for i in count:
		var j: int = i if indices==null else indices[i]
		var point := local*points[j]
		var normal := (normal_basis*normals[j]).normalized()
		var tangent := Vector3.RIGHT if absf(normal.y)>.98 else Vector3.UP.cross(normal).normalized()
		var vertical := tangent.cross(normal).normalized()
		tool.set_normal(normal)
		tool.set_uv(Vector2(point.dot(tangent),point.dot(vertical))*map_scale)
		tool.add_vertex(point-origin)

static func set_mosaic(world: Node3D) -> void:
	var floor := SurfaceTool.new()
	floor.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 80:
		var a := TAU * index / 80.0
		var b := TAU * (index + 1) / 80.0
		for direction in [Vector2.ZERO, Vector2(cos(a), sin(a)), Vector2(cos(b), sin(b))]:
			floor.set_normal(Vector3.UP)
			floor.set_tangent(Plane(1, 0, 0, 1))
			floor.set_uv(Vector2(.5, .5) + direction * .491)
			floor.add_vertex(Vector3(direction.x * 3.45, .026, direction.y * 3.45))
	var mosaic := MeshInstance3D.new()
	mosaic.name = "MosaicOfTheShore"
	mosaic.mesh = floor.commit()
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load("res://assets/court/shore_mosaic.webp")
	stone.albedo_color = Color("c0c5bf")
	stone.normal_enabled = true
	stone.normal_texture = load("res://assets/court/shore_mosaic_normal.webp")
	stone.normal_scale = .77
	stone.roughness = .91
	stone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mosaic.material_override = stone
	world.add_child(mosaic)
