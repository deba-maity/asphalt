extends RefCounted

const SHADOW := preload("res://sets/figure-shadow.gdshader")
const HUMAN := ["pelvis","spine_03","Head","calf_l","ball_l","calf_r","ball_r","hand_l","hand_r"]
const STAG := ["Spine","Withers","Poll","HindL1","HindL4","ForeR1","ForeR3","ForeL3","HindR4"]
const LINKS := [[0,1],[1,2],[0,3],[3,4],[0,5],[5,6],[1,7],[1,8]]
var rig: Skeleton3D
var plane: MeshInstance3D
var surface := ShaderMaterial.new()
var indices := PackedInt32Array()
var projected := PackedVector2Array()
var segments := PackedVector4Array()
var direction := Vector2.ZERO

func bind(target: MeshInstance3D, skeleton: Skeleton3D, sun: DirectionalLight3D, animal: bool=false) -> void:
	rig=skeleton
	plane=target
	var quad:=PlaneMesh.new()
	quad.size=Vector2(4.3,4.3)
	plane.mesh=quad
	plane.custom_aabb=AABB(Vector3(-4.,-.04,-4.),Vector3(8.,.10,8.))
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.shader=SHADOW
	plane.material_override=surface
	var light:=sun.global_basis.z
	direction=-Vector2(light.x,light.z)/maxf(.55,light.y)
	for landmark in (STAG if animal else HUMAN):
		indices.append(rig.find_bone(landmark))
	projected.resize(indices.size())
	segments.resize(LINKS.size())
	surface.set_shader_parameter("widths",PackedFloat32Array([.215,.125,.10,.059,.10,.059,.052,.05] if animal else [.175,.105,.102,.062,.102,.062,.056,.056]))

func sample(at: Vector3) -> void:
	var origin:=Vector2(at.x,at.z)
	plane.global_position=Vector3(at.x,.018,at.z)
	plane.global_rotation=Vector3.ZERO
	var pose:=rig.global_transform
	var soles:=Vector2.ZERO
	var low:=Vector2(INF,INF)
	var high:=-low
	for i in indices.size():
		var point: Vector3=pose*rig.get_bone_global_pose(indices[i]).origin
		var local:=Vector2(point.x,point.z)-origin
		projected[i]=local+direction*maxf(0.,point.y)
		low=low.min(projected[i])
		high=high.max(projected[i])
		if i==4 or i==6:
			low=low.min(local)
			high=high.max(local)
			surface.set_shader_parameter("foot_l" if i==4 else "foot_r",local)
			soles[0 if i==4 else 1]=1.-smoothstep(.10,.29,point.y)
	for i in LINKS.size():
		var a:=projected[LINKS[i][0]]
		var b:=projected[LINKS[i][1]]
		segments[i]=Vector4(a.x,a.y,b.x,b.y)
	surface.set_shader_parameter("contact_strength",soles)
	surface.set_shader_parameter("limbs",segments)
	# Eight capsules and both footprints have zero opacity outside this rectangle.
	surface.set_shader_parameter("footprint_bounds",Vector4(low.x-.32,low.y-.32,high.x+.32,high.y+.32))
