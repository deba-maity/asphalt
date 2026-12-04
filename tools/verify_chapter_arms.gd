extends "res://../tools/chapter_audit.gd"

const CLIPS:={
	"SmileAtTheBoys":"l", "PaceVishvamitra":"l", "PointToMithila":"l",
	"TrailWalk":"r", "TrailRun":"r", "ForestShot":"r", "HoldInTheGrove":"r",
	"ReadTheGrove":"r", "CeremonialLift":"r", "BlessPromise":"r", "GiveHand":"r"
}

func audit() -> void:
	var actor:=load("res://actors/rama.glb").instantiate() as Node3D
	root.add_child(actor)
	var rig:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var player:=AnimationPlayer.new()
	rig.get_parent().add_child(player)
	player.root_node=player.get_path_to(rig.get_parent())
	player.add_animation_library("chapter",load("res://actors/chapter_motion.res"))
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var results:={}
	var failures: Array[String]=[]
	for take: String in CLIPS:
		var side: String=CLIPS[take]
		var elbow:=rig.find_bone("lowerarm_"+side)
		var hand:=rig.find_bone("hand_"+side)
		var upper:=rig.find_bone("upperarm_"+side)
		var clip:=player.get_animation("chapter/"+take)
		player.play("chapter/"+take,0.)
		player.advance(0.)
		var previous: Array[Transform3D]=[]
		var elbow_travel:=0.
		var hand_travel:=0.
		var upper_turn:=0.
		var forearm_turn:=0.
		var palm_turn:=0.
		for step in range(ceili(clip.length*120.)+1):
			player.seek(minf(clip.length-.000001,step/120.),true)
			var now: Array[Transform3D]=[rig.get_bone_global_pose(upper),rig.get_bone_global_pose(elbow),rig.get_bone_global_pose(hand)]
			if not previous.is_empty():
				upper_turn=maxf(upper_turn,rotation_step(previous[0],now[0]))
				forearm_turn=maxf(forearm_turn,rotation_step(previous[1],now[1]))
				palm_turn=maxf(palm_turn,rotation_step(previous[2],now[2]))
				elbow_travel=maxf(elbow_travel,now[1].origin.distance_to(previous[1].origin)*1000.)
				hand_travel=maxf(hand_travel,now[2].origin.distance_to(previous[2].origin)*1000.)
			previous=now
		results[take]={"sample_hz":120,"max_elbow_step_mm":elbow_travel,"max_wrist_step_mm":hand_travel,
			"max_upper_rotation_degrees":upper_turn,"max_forearm_rotation_degrees":forearm_turn,"max_palm_rotation_degrees":palm_turn}
		if elbow_travel>75. or hand_travel>65. or maxf(palm_turn,maxf(upper_turn,forearm_turn))>31.:
			failures.append(take+" has an abrupt change of arm pose between samples")
	var file:=FileAccess.open("res://../tools/cache/ch123-arm-continuity.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(results,"  "))
	print("CHAPTER_ARM_CONTINUITY ",failures)
	quit(0 if failures.is_empty() else 1)

func rotation_step(start: Transform3D,finish: Transform3D) -> float:
	var first:=start.basis.orthonormalized().get_rotation_quaternion()
	var last:=finish.basis.orthonormalized().get_rotation_quaternion()
	return rad_to_deg(2.*acos(clampf(absf(first.dot(last)),0.,1.)))
