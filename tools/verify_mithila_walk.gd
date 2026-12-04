extends "res://../tools/chapter_audit.gd"

const ROAD:=preload("res://scripts/road_blocking.gd")
const HAND:=preload("res://scripts/chapter_hand.gd")


func quantile(q: PackedFloat32Array,frac: float) -> float:
	q.sort()
	return q[floori(frac*(q.size()-1))] if not q.is_empty() else -1.

func audit() -> void:
	var report:={}
	var trace: Array=[]
	var failures: Array[String]=[]
	for identity: String in ROAD.PLACES:
		var body:=load("res://actors/"+identity+".glb").instantiate() as Node3D
		root.add_child(body)
		var rig:=body.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var player:=AnimationPlayer.new()
		rig.get_parent().add_child(player)
		player.root_node=player.get_path_to(rig.get_parent())
		player.add_animation_library("chapter",load("res://actors/chapter_motion.res"))
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var fingertips:=rig.find_bone("hand_l")
		var phase_speeds:=PackedFloat32Array()
		var floor_low:=PackedFloat32Array()
		var cane_pose:=PackedFloat32Array()
		var cane_ground:=PackedFloat32Array()
		var pinned:=PackedFloat32Array()
		for line in 4:
			var primary: bool=identity==["lakshmana","vishvamitra","rama","vishvamitra"][line]
			player.play("chapter/"+(str(ROAD.LEADS[line]) if primary else "Pace"+identity.capitalize()))
			player.advance(0.)
			var previous: Dictionary={}
			var anchors: Dictionary={}
			for k in int(60*float(ROAD.BEATS[line])):
				var t:=k/60.
				body.transform=ROAD.place(identity,line,t)
				player.seek(t if primary else fposmod(t,ROAD.CYCLE),true)
				if identity=="vishvamitra":
					var hand:=rig.global_transform*rig.get_bone_global_pose(fingertips)
					var cant:=hand.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
					var toe:=hand*HAND.marker(.0205)-cant.y*(ROAD.STAFF_GRIP-.011)
					var desired:=body.transform*(ROAD.staff(t)*(Vector3.UP*.011))
					cane_pose.append(toe.distance_to(desired))
					if ROAD.phase(t,identity)<.516: cane_ground.append(absf(toe.y))
					if line==0 and k<77:
						trace.append({"phase":ROAD.phase(t,identity),"tip_y":toe.y,"handle_error":toe.distance_to(desired)})
				var lowest:=2.
				for side: String in ["l","r"]:
					var sg:=1. if side=="l" else -1.
					for heel in [true,false]:
						var label: String=("foot_" if heel else "ball_")+side
						var local:=Vector3(sg*.01033,.095269,.040624) if heel else Vector3(sg*.011429,.067844,-.020277)
						var sole:=rig.to_global(rig.get_bone_global_pose(rig.find_bone(label))*local)
						if line==0 and k<77 and identity=="vishvamitra":
							var point:=body.to_local(sole)
							trace.back()[label]=[point.x,point.y,point.z]
						lowest=minf(lowest,sole.y)
						var phase:=fposmod(ROAD.phase(t,identity)-(.0 if side=="l" else .49267),1.)
						var locked: bool=(phase>=.03 and phase<=.105) if heel else (phase>=.295 and phase<=.55)
						if locked:
							var horizontal:=Vector2(sole.x,sole.z)
							if not anchors.has(label): anchors[label]=horizontal
							pinned.append(horizontal.distance_to(anchors[label]))
						else: anchors.erase(label)
						if previous.has(label) and maxf(sole.y,previous[label].y)<.026:
							var speed: Vector3=(sole-previous[label])*60.
							phase_speeds.append(Vector2(speed.x,speed.z).length())
						previous[label]=sole
				floor_low.append(lowest)
		report[identity]={"ground_low_p05_m":quantile(floor_low,.05),"ground_high_p95_m":quantile(floor_low,.95),
			"low_sole_speed_p50_mps":quantile(phase_speeds,.50),"low_sole_speed_p95_mps":quantile(phase_speeds,.95),
			"planted_heel_or_toe_drift_p95_m":quantile(pinned,.95),"planted_heel_or_toe_drift_max_m":quantile(pinned,1.)}
		if report[identity].planted_heel_or_toe_drift_p95_m>.02: failures.append(identity+" slides in supporting stance")
		if identity=="vishvamitra":
			report[identity].staff_tip_error_p95_m=quantile(cane_pose,.95)
			report[identity].planted_staff_floor_p95_m=quantile(cane_ground,.95)
			if report[identity].planted_staff_floor_p95_m>.025: failures.append("Staff does not plant on the road")
		body.free()
	var out:=FileAccess.open("res://../tools/cache/ch123-road-audit.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"  "))
	var samples:=FileAccess.open("res://../tools/cache/ch123-road-ground.json",FileAccess.WRITE)
	samples.store_string(JSON.stringify(trace))
	print("MITHILA_WALK ",JSON.stringify(report)," ",failures)
	quit(0 if failures.is_empty() else 1)
