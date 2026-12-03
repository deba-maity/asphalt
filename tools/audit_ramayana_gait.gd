extends SceneTree

func _initialize() -> void: call_deferred("inspect")

func inspect() -> void:
	var takes:={}
	var reference: bool="--uncompressed-reference" in OS.get_cmdline_user_args()
	var moves_dir:="res://../tools/cache/ramayana-human/reference/" if reference else "res://actors/"
	var soles: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://../tools/cache/ramayana-human/soles.json"))
	for entry in [["rama","archer_motion",["Walk","Run","ReadTrail","WoodlandShot","ShivaLift"]],["hanuman","vanara_motion",["RoofRun","LedgeLeap","LedgeReach","WallVault"]]]:
		var body: Node3D=load("res://actors/"+str(entry[0])+".glb").instantiate()
		root.add_child(body)
		var rig:=body.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var player:=AnimationPlayer.new()
		rig.get_parent().add_child(player)
		player.root_node=player.get_path_to(rig.get_parent())
		var moves:=load(moves_dir+str(entry[1])+".res") as AnimationLibrary
		player.add_animation_library("",moves)
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for id: String in entry[2]:
			player.play(id)
			player.advance(0.)
			var duration:=player.current_animation_length
			var frames: Array=[]
			for i in 121:
				var time:=duration*i/120.
				player.seek(minf(time,duration-.00001),true)
				rig.force_update_all_bone_transforms()
				var row: Array=[time]
				for tag in ["foot_l","ball_l","foot_r","ball_r","hand_l","hand_r","pelvis"]:
					var local:=rig.get_bone_global_pose(rig.find_bone(tag))
					var p:=local*Vector3(0,.084,.018) if tag=="hand_r" else (local*Vector3(0,.073,.016) if tag=="hand_l" else local.origin)
					row.append([p.x,p.y,p.z])
				for landmark in ["heel_l","toe_l","heel_r","toe_r"]:
					var anchor: Array=soles[entry[0]][landmark]
					var offset: Array=anchor[1]
					var local:=rig.get_bone_global_pose(rig.find_bone(anchor[0]))
					var p:=local*Vector3(offset[0],offset[1],offset[2])
					row.append([p.x,p.y,p.z])
				for landmark in ["index_04_leaf_r","upperarm_r","calf_r"]:
					var p:=rig.get_bone_global_pose(rig.find_bone(landmark)).origin
					row.append([p.x,p.y,p.z])
				frames.append(row)
			takes[id]=frames
		body.free()
	var out:=FileAccess.open("res://../tools/cache/ramayana-human/"+("uncompressed.json" if reference else "gaits.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(takes))
	out.close()
	quit()