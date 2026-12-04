extends "res://../tools/chapter_audit.gd"


func percentile(values: PackedFloat32Array,at: float) -> float:
	values.sort()
	return values[floori(at*(values.size()-1))] if not values.is_empty() else .0

func clip_for(player: AnimationPlayer,prefix: String) -> StringName:
	for name_ in player.get_animation_list():
		if str(name_).begins_with(prefix): return name_
	push_error("Missing stag motion "+prefix)
	return &""

func audit() -> void:
	var animal: Node3D=load("res://actors/maricha.glb").instantiate()
	root.add_child(animal)
	var rig:=animal.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var player:=animal.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var windows:={"ForeL":[.035,.38],"HindR":[.17,.51],"ForeR":[.40,.76],"HindL":[.60,.975]}
	var report:={}
	var failures: Array[String]=[]
	var resting:={}
	player.play(clip_for(player,"Watch"),0.)
	player.advance(.35)
	for stem: String in windows:
		var tip:=rig.find_bone(stem+("3" if stem.begins_with("Fore") else "4"))
		resting[stem]=rig.get_bone_global_pose(tip).origin
	for sign_ in [1.,-1.]:
		var clip:="WheelLeft" if sign_>0 else "WheelRight"
		var residual:=PackedFloat32Array()
		var clearance:=PackedFloat32Array()
		var support_y:=PackedFloat32Array()
		var pins: Dictionary={}
		player.play(clip,0.)
		player.advance(0.)
		for k in 145:
			var u:=k/144.
			animal.rotation.y=sign_*PI*.5*smoothstep(.04,.96,u)
			player.seek(u*.72,true)
			for stem: String in windows:
				var label:=stem if sign_>0. else stem.left(-1)+("R" if stem.ends_with("L") else "L")
				var swing: Array=windows[label]
				var name_:=stem+("3" if stem.begins_with("Fore") else "4")
				var bone:=rig.get_bone_global_pose(rig.find_bone(name_))
				var sole:=rig.to_global(bone*Vector3(0.,-.038,.018))
				if u>swing[0] and u<swing[1]:
					pins.erase(stem)
					clearance.append(sole.y)
				else:
					if not pins.has(stem): pins[stem]=sole
					residual.append(sole.distance_to(pins[stem]))
					support_y.append(sole.y)
		report[clip]={"planted_drift_p95_m":percentile(residual,.95),"planted_drift_max_m":percentile(residual,1.),
			"lowest_support_m":percentile(support_y,0.),"support_height_p95_m":percentile(support_y,.95),"swing_height_p95_m":percentile(clearance,.95)}
		if report[clip].planted_drift_p95_m>.026 or report[clip].swing_height_p95_m<.072: failures.append(clip+" hoof contact failed")
	animal.rotation.y=0.
	player.play("BrowseAndListen",0.)
	player.advance(0.)
	var poll:=rig.find_bone("Poll")
	var jaw:=rig.find_bone("Jaw")
	var samples: Array=[]
	for t in [.7,1.72,3.13,4.67]:
		player.seek(t,true)
		var nose:=rig.to_global(rig.get_bone_global_pose(poll)*Vector3(0.,-.075,.248))
		samples.append({"time":t,"muzzle_m":[nose.x,nose.y,nose.z],"jaw_rad":rig.get_bone_pose_rotation(jaw).get_angle()})
	report["browse"]=samples
	var returns:={}
	for prior in ["Tread","Bound","WheelLeft","Startle"]:
		player.play(clip_for(player,prior),0.)
		player.advance(.37)
		player.play(clip_for(player,"Watch"),.13)
		for k in 21: player.advance(1./60.)
		var error:=.0
		for stem: String in windows:
			var tip:=rig.find_bone(stem+("3" if stem.begins_with("Fore") else "4"))
			error=maxf(error,rig.get_bone_global_pose(tip).origin.distance_to(resting[stem]))
		returns[prior]=error
	report["return_to_watch_max_hoof_error_m"]=returns
	for prior: String in returns:
		if returns[prior]>.02: failures.append(prior+" leaves a hoof displaced at rest")
	if samples[2].muzzle_m[1]-samples[0].muzzle_m[1]<.34: failures.append("Head does not rise from browsing")
	animal.free()
	var out:=FileAccess.open("res://../tools/cache/ch123-stag-audit.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"  "))
	print("CHITAL_MOTION ",JSON.stringify(report)," ",failures)
	quit(0 if failures.is_empty() else 1)
