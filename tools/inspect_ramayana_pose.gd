extends SceneTree

func _initialize() -> void:
	call_deferred("inspect")

func inspect() -> void:
	var actor=load("res://scripts/archer.gd").new()
	root.add_child(actor)
	var samples:={}
	for id in ["WoodlandShot","ShivaLift"]:
		for t in [.0,.25,.48,.73,1.32,1.62,1.87,2.63,3.08]:
			actor.ritual=id=="ShivaLift"
			actor.pose_at(id,t)
			actor.move_pose(0.,0.)
			var bones:={}
			for i in actor.rig.get_bone_count():
				var real: Transform3D=actor.rig.get_bone_global_pose(i)
				var rest: Transform3D=actor.rig.get_bone_global_rest(i)
				var transform:=real*rest.affine_inverse()
				bones[actor.rig.get_bone_name(i)]=[vec(transform.basis.x),vec(transform.basis.y),vec(transform.basis.z),vec(transform.origin)]
			samples[id+"_"+str(t)]=bones
	var file:=FileAccess.open("user://pose-deformation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(samples))
	actor.free()
	quit()

func vec(p: Vector3) -> Array:
	return [p.x,p.y,p.z]
