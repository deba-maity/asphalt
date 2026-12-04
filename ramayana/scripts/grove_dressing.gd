extends Node3D

const MODELS := {
	"banyan":preload("res://sets/banyan.glb"),"sapling":preload("res://sets/sapling.glb"),
	"fern":preload("res://sets/fern.glb"),"shrub":preload("res://sets/shrub.glb"),
	"roots":preload("res://sets/roots.glb"),"fallen":preload("res://sets/fallen.glb")
}
const REEDS := preload("res://art/reed-clump.webp")
const FLOOR := preload("res://sets/grove-floor.gdshader")
const LITTER := preload("res://sets/humus.webp")
const CLAY := preload("res://sets/trail.webp")
const NORMAL := preload("res://sets/humus-normal.webp")
const CANOPY := preload("res://sets/grove-light.webp")
var extras: Array[Node3D]=[]
var scenery: Node3D
var stream:=ShaderMaterial.new()
var stream_time:=0.
var solids: Array[Vector3]=[]
var canopies: Array[Node3D]=[]
var canopy_quality:=0

func _ready() -> void:
	var material:=ShaderMaterial.new()
	material.shader=FLOOR
	material.set_shader_parameter("litter",LITTER)
	material.set_shader_parameter("clay",CLAY)
	material.set_shader_parameter("alluvium",preload("res://sets/river-pebbles.webp"))
	material.set_shader_parameter("surface_normal",NORMAL)
	material.set_shader_parameter("canopy_light",CANOPY)
	var terrain:=scenery.find_child("Earth",true,false) as MeshInstance3D
	terrain.material_override=material
	var water:=scenery.find_child("ShallowRun",true,false) as MeshInstance3D
	stream.shader=preload("res://sets/rill.gdshader")
	stream.set_shader_parameter("bed",preload("res://sets/river-pebbles.webp"))
	stream.set_shader_parameter("grove",preload("res://art/forest-distance.webp"))
	stream.set_shader_parameter("canopy",CANOPY)
	water.material_override=stream
	var placements: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/planting.json"))
	var framing: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/canopy-framing.json"))
	for id: String in placements:
		var meshes: Array[Mesh]=[]
		if id=="reed":
			var card:=QuadMesh.new()
			card.size=Vector2(1.3,.92)
			card.center_offset=Vector3(0,.45,0)
			var straw:=StandardMaterial3D.new()
			straw.albedo_texture=REEDS
			straw.albedo_color=Color("aaa675")
			straw.cull_mode=BaseMaterial3D.CULL_DISABLED
			straw.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			straw.alpha_scissor_threshold=.38
			card.material=straw
			meshes.append(card)
		else:
			var source: Node3D=MODELS[id].instantiate()
			for piece: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false): meshes.append(piece.mesh)
			source.free()
		var bases: Array[Transform3D]=[]
		var detail: Array[Transform3D]=[]
		for i in placements[id].size():
			var p: Array=placements[id][i]
			var t:=Transform3D(Basis(Vector3.UP,float(p[4])).scaled(Vector3.ONE*float(p[3])),Vector3(p[0],p[1],p[2]))
			if id in ["banyan","sapling"]:
				t.origin.y-=float(p[3])*.090
				if absf(t.origin.x)<7.4 and t.origin.z> -39. and t.origin.z<10.:
					solids.append(Vector3(t.origin.x,t.origin.z,(.23 if id=="banyan" else .12)*float(p[3])+.22))
			if id in ["fern","shrub","sapling","reed"] and i%4==3: detail.append(t)
			else: bases.append(t)
		if id in ["sapling","banyan"]:
			var canopy:=preload("res://scripts/canopy_lod.gd").new()
			add_child(canopy)
			bases.append_array(detail)
			canopy.build(id,meshes,bases,framing[id])
			canopies.append(canopy)
			continue
		for mesh in meshes:
			plant_bands(mesh,bases,false)
			plant_bands(mesh,detail,true)

func plant_bands(mesh: Mesh,placements: Array[Transform3D],extra: bool) -> void:
	if placements.size()<12:
		batch(mesh,placements,extra)
		return
	var near_bank: Array[Transform3D]=[]
	var far_bank: Array[Transform3D]=[]
	for transform_ in placements:
		if transform_.origin.z> -19.: near_bank.append(transform_)
		else: far_bank.append(transform_)
	batch(mesh,near_bank,extra)
	batch(mesh,far_bank,extra)

func batch(mesh: Mesh,placements: Array[Transform3D],extra: bool) -> void:
	if placements.is_empty(): return
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh
	multi.instance_count=placements.size()
	for i in placements.size(): multi.set_instance_transform(i,placements[i])
	var node:=MultiMeshInstance3D.new()
	node.name=str(mesh.resource_name).validate_node_name()+"Band"
	node.multimesh=multi
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	if extra: extras.append(node)

func water_step(delta: float) -> void:
	stream_time+=delta
	stream.set_shader_parameter("clock",stream_time)

func disturb(point: Vector3) -> void:
	stream.set_shader_parameter("last_touch",Vector3(point.x,point.z,stream_time))

func detail(value: int) -> void:
	canopy_quality=value
	stream.set_shader_parameter("ripple_detail",value>0)
	for node in extras: node.visible=value>=1

func view_from(eye: Vector3) -> void:
	for canopy in canopies: canopy.classify(eye,canopy_quality)
