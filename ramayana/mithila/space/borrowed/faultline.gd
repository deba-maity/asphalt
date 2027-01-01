extends RefCounted

const DUST=preload("res://mithila/space/scenery/fault_dust.gdshader")
const SHADE=preload("res://mithila/space/scenery/fault_shade.gdshader")
const CONTACT=preload("res://mithila/space/scenery/contact.gdshader")
const EARTH=preload("res://mithila/space/art/earth.webp")

static func boulder(stage:Node3D,at:Vector3,span:float) -> MeshInstance3D:
	var scenery=stage.get_meta("location_scenery")
	# Preserve the grip face on the high shelf and the thrown rocks.
	var yaw:=PI*sin(at.x*1.928+at.z*1.712) if at.y<.37 else .0
	var stone:MeshInstance3D=scenery.prop(stage,"FaultBlock",at,yaw,span)
	var foot:MeshInstance3D=scenery.prop(stone,"FaultShade",Vector3.ZERO)
	var mat:=ShaderMaterial.new()
	mat.shader=SHADE
	foot.material_override=mat
	foot.extra_cull_margin=7.
	return stone

static func trail(stage:Node3D) -> MeshInstance3D:
	var scenery=stage.get_meta("location_scenery")
	var grit:MeshInstance3D=scenery.prop(stage,"FaultDust",Vector3.ZERO)
	var mat:=ShaderMaterial.new()
	mat.shader=DUST
	mat.set_shader_parameter("earth",EARTH)
	mat.set_shader_parameter("dusk",minf(1.,1.36*float(scenery.material.get_shader_parameter("sunset"))))
	grit.material_override=mat
	return grit

static func ridge(stage:Node3D,centre:Vector3) -> MeshInstance3D:
	var scenery=stage.get_meta("location_scenery")
	var p:=centre-Vector3.UP*2.561
	scenery.prop(stage,"SalPerch",p)
	var mat:=ShaderMaterial.new()
	mat.shader=CONTACT
	scenery.prop(stage,"SalPerchShade",p).material_override=mat
	var stone:=boulder(stage,centre,.962)
	stone.get_node("FaultShade").material_override.set_shader_parameter("support",centre.y-.562)
	return stone

# One draw per impact. Keep the original launch velocities and gravity.
# Evaluate position from elapsed time to avoid dropping the lower shards
# immediately when the first frame after impact is a short one.
class Burst:
	var batch:MultiMeshInstance3D
	var launches:=PackedVector3Array()
	var pieces:Array[Transform3D]=[]
	var elapsed:=.0

	func _init(stage:Node3D,key:String,at:Vector3,power:float,count:int) -> void:
		var scenery=stage.get_meta("location_scenery")
		for j in count:
			var size:=(.074+.071*(j%4))*power
			var basis:=Basis(Vector3.UP,2.417*j).scaled(Vector3.ONE*size)
			pieces.append(Transform3D(basis,Vector3.ZERO))
			launches.append(Vector3(3.776*sin(j*2.36),1.677+1.334*sin(j*4.713),4.39*cos(j*2.112))*power)
		batch=scenery.group(stage,key,pieces)
		batch.position=at

	func advance(dt:float) -> bool:
		elapsed+=dt
		var live:=0
		if elapsed<1.394:
			var drop:=4.905*elapsed*elapsed
			for i in launches.size():
				var p:=launches[i]*elapsed-Vector3.UP*drop
				if batch.position.y+p.y<.03 and launches[i].y<9.81*elapsed:continue
				var pose:=pieces[i]
				pose.origin=p
				pose.basis=pose.basis.rotated(Vector3.RIGHT,4.191*elapsed)
				batch.multimesh.set_instance_transform(live,pose)
				live+=1
		batch.multimesh.visible_instance_count=live
		if live==0:batch.queue_free()
		return live>0
