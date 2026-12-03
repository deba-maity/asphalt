extends SceneTree

func _initialize() -> void:
	call_deferred("measure")

func measure() -> void:
	var actor=load("res://actors/bharata.glb").instantiate()
	root.add_child(actor)
	var rig: Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
	var anim:=AnimationPlayer.new()
	rig.get_parent().add_child(anim)
	anim.root_node=anim.get_path_to(rig.get_parent())
	anim.add_animation_library("",load("res://actors/court_motion.res"))
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var output:={}
	for name in ["BearSandals","RecallPromise","AskMercy","Breathe","Speak","OfferPalm","WayAhead","KeepWatch","GoldInLeaves","HearCry","Walk"]:
		anim.play(name)
		anim.advance(.01)
		for t in [.02,.8,1.36,2.1,3.48]:
			anim.seek(t,true)
			rig.force_update_all_bone_transforms()
			var poses:={}
			for i in rig.get_bone_count():
				var real:=rig.get_bone_global_pose(i)
				var m:=real*rig.get_bone_global_rest(i).affine_inverse()
				poses[rig.get_bone_name(i)]=[vec(m.basis.x),vec(m.basis.y),vec(m.basis.z),vec(m.origin)]
			output[name+"_"+str(t)]=poses
	var file:=FileAccess.open("user://court-deformation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(output))
	actor.free()
	var bearer=load("res://scripts/film_actor.gd").new()
	root.add_child(bearer)
	bearer.dress("bharata",load("res://actors/bharata.glb"),load("res://actors/bharata-head.glb"),
		load("res://actors/bharata-face.webp"),load("res://actors/bharata-normal.webp"),load("res://actors/court_motion.res"))
	bearer.carry(load("res://actors/sandals.glb"))
	bearer.play("BearSandals",true,0.)
	var props:={}
	for t in [.02,.8,1.36,2.1,3.48]:
		bearer.player.seek(t,true)
		bearer.rig.force_update_all_bone_transforms()
		bearer.place_sandals()
		var pose: Transform3D=bearer.carried.transform
		props["BearSandals_"+str(t)]=[vec(pose.basis.x),vec(pose.basis.y),vec(pose.basis.z),vec(pose.origin)]
	file=FileAccess.open("user://court-padukas.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(props))
	bearer.free()
	quit()

func vec(p: Vector3) -> Array:
	return [p.x,p.y,p.z]
