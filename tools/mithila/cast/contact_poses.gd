extends SceneTree
# Capture the final moving skeleton, including cloth bones, in the actual chapter.
const Assets=preload("res://mithila/space/assets.gd")
const Character=preload("res://mithila/space/performer.gd")

func _initialize()->void:
	call_deferred("capture")

func capture()->void:
	var args:=OS.get_cmdline_user_args()
	var identity:=args[0]
	var scenes:=args[1].split(",")
	var poses: Array=[]
	var voices:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	for scene in scenes:
		var cache: Dictionary={}
		for path in Assets.files(identity,scene)+[Assets.MOTION,Assets.DIALOGUE,Assets.ROAD_QUESTION,Assets.ROAD_STRIDE]:
			cache[path]=load(path)
		var actor:=Character.new()
		root.add_child(actor)
		actor.assemble(identity,scene,cache)
		var actions: Array = [[actor.rest_clip,3],[actor.pace_clip,6]]
		if identity=="rama":
			if scene=="wedding": actions.append_array([["promise/Word",4],["chapter/TakeHand",3]])
			elif scene=="road": actions.append_array([["road/Jog",6],["chapter/Answer",4],["promise/Balance",3]])
			else: actions.append_array([["chapter/CeremonialLift",5],["chapter/Answer",4]])
		elif identity=="sita" and scene=="wedding":
			actions.append_array([["promise/Promise",5],["promise/VowSita",5],["chapter/GiveHand",6]])
		elif identity=="malini":
			actions=[["promise/RestPiper",3],["promise/PacePiper",5],["promise/Reed",6]]
		elif identity=="ketu":
			actions=[["promise/RestDrummer",3],["promise/PaceDrummer",5],["promise/Pulse",6]]
		elif identity in ["janaka","dasharatha"]:
			actions=[["promise/RestElder",2],["promise/PaceElder",4]]
			if scene=="wedding":actions=[["promise/WitnessElder",3],["promise/Blessing" if identity=="janaka" else "promise/GatherHands",5]]
			elif identity=="janaka":actions.append_array([[actor.rest_clip,4,"janaka-0"],[actor.rest_clip,3,"thunder-2"]])
		elif identity=="vishvamitra":
			actions=[[actor.rest_clip,2],[actor.pace_clip,4]]
			if scene=="road":actions.append_array([[actor.rest_clip,5,"road-1"],[actor.rest_clip,2,"road-3"]])
			else:actions.append([actor.rest_clip,2,"janaka-3"])
		for action in actions:
			var clip: String=action[0]
			if not actor.player.has_animation(clip): continue
			var voice:Dictionary=voices[action[2]] if action.size()>2 else {}
			var duration:float=voice.get("seconds",actor.player.get_animation(clip).length)
			for k in int(action[1]):
				var at:=duration*(k+.29)/float(action[1])
				var look:=Vector3(1.3*sin(4.*at+.5),1.63+.17*sin(at*2.),2.)
				for step in 27:
					actor.pose(clip,at,.01)
					if actor.pilgrim:
						actor.travelling=clip==actor.pace_clip
						actor.gait_phase=at/duration
					actor.finish_pose(1./48.,at,voice,at,"warm",look)
				var bones: Dictionary={}
				for i in actor.rig.get_bone_count():
					var tm:=actor.rig.get_bone_global_pose(i)*actor.rig.get_bone_global_rest(i).affine_inverse()
					var columns: Array=[]
					for v: Vector3 in [tm.basis.x,tm.basis.y,tm.basis.z,tm.origin]:
						columns.append([v.x,v.y,v.z])
					bones[str(actor.rig.get_bone_name(i))]=columns
				poses.append({"scene":scene,"clip":clip,"time":at,"bones":bones})
		actor.free()
	var file:=FileAccess.open(args[2],FileAccess.WRITE)
	if not file:
		quit(2)
		return
	file.store_string(JSON.stringify(poses))
	file.close()
	print("CAST_POSES ",identity," ",poses.size())
	quit()
