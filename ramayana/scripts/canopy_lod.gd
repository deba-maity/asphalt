extends Node3D

const CARD:=preload("res://sets/canopy-card.gdshader")
const VIEWS:={"banyan":preload("res://sets/banyan-views.webp"),"sapling":preload("res://sets/sapling-views.webp")}
var positions: Array[Transform3D]=[]
var near_meshes: Array[MultiMesh]=[]
var far_cards: MultiMesh
var nearby:=PackedByteArray()
var last_eye:=Vector3.INF
var preset:=-1
var species:=""

func build(kind: String,geometry: Array[Mesh],placements: Array[Transform3D],framing: Dictionary) -> void:
	species=kind
	positions=placements
	nearby.resize(positions.size())
	for mesh in geometry: near_meshes.append(group(mesh))
	var quad:=QuadMesh.new()
	quad.size=Vector2(framing.width,framing.height)
	quad.center_offset=Vector3.UP*float(framing.mid)
	var painted:=ShaderMaterial.new()
	painted.shader=CARD
	painted.set_shader_parameter("views",VIEWS[kind])
	quad.material=painted
	far_cards=group(quad)

func group(mesh: Mesh) -> MultiMesh:
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh
	multi.instance_count=positions.size()
	multi.visible_instance_count=0
	var band:=MultiMeshInstance3D.new()
	band.multimesh=multi
	band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(band)
	return multi

func classify(eye: Vector3,quality: int) -> void:
	var reset:=quality!=preset or not last_eye.is_finite()
	if not reset and eye.distance_squared_to(last_eye)<.49: return
	last_eye=eye
	preset=quality
	var limit: float=[9.0,14.5,22.][quality]
	var changed:=reset
	for i in positions.size():
		var placement:=positions[i]
		var reach: float=limit+placement.basis.x.length()*(.73 if species=="banyan" else .46)
		if nearby[i]==1: reach+=1.7
		var gap:=eye-placement.origin
		var close:=int(gap.x*gap.x+gap.z*gap.z<reach*reach)
		if close!=nearby[i]:
			nearby[i]=close
			changed=true
	if not changed: return
	var near_count:=0
	var far_count:=0
	for i in positions.size():
		if nearby[i]==1:
			for mesh: MultiMesh in near_meshes: mesh.set_instance_transform(near_count,positions[i])
			near_count+=1
		else:
			far_cards.set_instance_transform(far_count,positions[i])
			far_count+=1
	for mesh: MultiMesh in near_meshes: mesh.visible_instance_count=near_count
	far_cards.visible_instance_count=far_count
