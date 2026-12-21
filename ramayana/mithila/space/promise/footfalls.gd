extends RefCounted

# A short ring of world-space events. The walk animation supplies the strike
# time and the sole gives the contact position. No per-particle nodes.
const INK:=preload("res://mithila/space/promise/footfalls.gdshader")
const CAPACITY:=28
var batch:=MultiMesh.new()
var material:=ShaderMaterial.new()
var mesh:MultiMeshInstance3D
var cursor:=0
var time:=0.
var end:=0.
var awake:=false
var level:=-1

func make(parent:Node3D) -> void:
	var pos:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var order:=PackedInt32Array()
	for piece in 13:
		for corner:Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
			pos.append(Vector3(corner.x,corner.y,float(piece)))
			uv.append(corner)
		for index:int in [0,1,2,0,2,3]:order.append(piece*4+index)
	var channels:=[]
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX]=pos
	channels[Mesh.ARRAY_TEX_UV]=uv
	channels[Mesh.ARRAY_INDEX]=order
	var sheet:=ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
	sheet.custom_aabb=AABB(Vector3(-1.4,-.1,-1.8),Vector3(2.8,1.4,3.6))
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=sheet
	batch.instance_count=CAPACITY
	batch.visible_instance_count=0
	mesh=MultiMeshInstance3D.new()
	mesh.name="Disturbed ground"
	mesh.multimesh=batch
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader=INK
	material.render_priority=1
	mesh.material_override=material
	parent.add_child(mesh)

func land(actor,soil:bool,place:String) -> void:
	if actor.step_side.is_empty() or actor.rolling or level<0:return
	var speed:float=actor.velocity.length()
	if speed<.69:return
	var index:=0 if actor.step_side=="l" else 1
	var heel:Vector3=actor.feet.mark(index,true)
	var toe:Vector3=actor.feet.mark(index,false)
	var spot:=(heel+toe)*.5
	if absf(spot.y)>.17:return
	# Do not plant a footprint on the removable gangway or the river stones.
	if place=="ford" and spot.z>22. and spot.z<42.:return
	var axis:=toe-heel
	var orientation:=atan2(axis.x,axis.z)
	var drive:=clampf(speed/5.65,.12,1.)
	var field:=1. if soil else .0
	spot.y=.012
	if not awake:
		mesh.show()
		awake=true
	batch.set_instance_transform(cursor,Transform3D(Basis(Vector3.UP,orientation),spot))
	batch.set_instance_custom_data(cursor,Color(time,drive,field,float(index)))
	if batch.visible_instance_count<CAPACITY:batch.visible_instance_count+=1
	cursor=(cursor+1)%CAPACITY
	end=time+8.

func tick(dt:float,quality:int) -> void:
	if level!=quality:
		level=quality
		material.set_shader_parameter("detail",level)
	if not awake:return
	time+=dt
	if time>end:
		mesh.hide()
		batch.visible_instance_count=0
		cursor=0
		time=0.
		awake=false
	material.set_shader_parameter("seconds",time)
