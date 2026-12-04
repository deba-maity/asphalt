extends "res://../tools/chapter_audit.gd"

const TURN:=preload("res://scripts/trail_turn.gd")
const ARCHER:=preload("res://scripts/archer.gd")
const MOTOR:=preload("res://scripts/trail_motor.gd")
var issues: Array[String]=[]
var results: Dictionary={}


func sole(rig: Skeleton3D,side: String,heel: bool) -> Vector3:
	var x:=1. if side=="l" else -1.
	var local:=Vector3(x*.01033,.095269,.040624) if heel else Vector3(x*.011429,.067844,-.020277)
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone(("foot_" if heel else "ball_")+side))*local)

func audit() -> void:
	for cap in [30,60]:
		var archer=ARCHER.new()
		root.add_child(archer)
		var motor=MOTOR.new()
		var turns: Array=[]
		var started:=-1.
		var max_yaw_step:=0.
		var stop_distance:=0.
		var max_pose_jump:=0.
		var largest_event: Array=[]
		var pelvis_height:=INF
		var before: Array[Vector3]=[]
		var stable:=PackedFloat32Array()
		var pin_error:=PackedFloat32Array()
		var last_mid: Dictionary={}
		var pivot_starts: Dictionary={}
		var elapsed:=0.
		var dt:=1./float(cap)
		var was:=""
		var moving:=false
		var tracking_steps:=0
		for k in int(15.*cap):
			var t:=k*dt
			var wish:=Vector3.ZERO
			if t>.70 and t<3.3: wish=Vector3.BACK*3.95
			elif t>=3.3 and t<5.45: wish=Vector3.FORWARD*3.95
			elif t>=6.40 and t<8.45: wish=Vector3.RIGHT*1.88
			elif t>=8.46 and t<10.4: wish=Vector3.LEFT*1.88
			elif t>=11.3 and t<13.2: wish=Vector3(-.65,0.,.76).normalized()*3.95
			var prev_yaw: float=archer.rotation.y
			var v: Vector3=motor.steer(archer,wish,dt)
			archer.position+=dt*v
			archer.move_pose(v.length(),dt,false,motor.acceleration,motor.yaw_rate)
			if t>5.45 and t<6.40: stop_distance+=v.length()*dt
			if motor.pivot!=was:
				if motor.pivot!="":
					started=t
					pivot_starts={"l":Vector3.INF,"r":Vector3.INF}
				elif started>=0.:
					turns.append([was,snappedf(t-started,.001)])
					started=-1.
				was=motor.pivot
			max_yaw_step=maxf(max_yaw_step,absf(angle_difference(prev_yaw,archer.rotation.y)))
			var here: Array[Vector3]=[]
			for name_ in ["Head","hand_l","hand_r","foot_l","foot_r"]:
				here.append(archer.rig.to_global(archer.rig.get_bone_global_pose(archer.rig.find_bone(name_)).origin))
			if not before.is_empty():
				for j in here.size():
					var displacement: float=here[j].distance_to(before[j])
					if displacement>max_pose_jump:
						max_pose_jump=displacement
						largest_event=[t,["Head","hand_l","hand_r","foot_l","foot_r"][j],archer.gait,archer.shot,motor.clock,archer.player.current_animation_position]
			before=here
			pelvis_height=minf(pelvis_height,archer.rig.get_bone_global_pose(archer.rig.find_bone("pelvis")).origin.y)
			for side in ["l","r"]:
				var heel:=sole(archer.rig,side,true); var toe:=sole(archer.rig,side,false)
				var mid:=(heel+toe)*.5
				if not motor.pivot.is_empty() and motor.clock>.13:
					var p: float=motor.clock/motor.duration
					var ideal: Vector3=archer.global_transform*TURN.step_at(side,motor.angle,p)
					var flat:=Vector2(mid.x-ideal.x,mid.z-ideal.z)
					pin_error.append(flat.length())
					if TURN.step_at(side,motor.angle,p).y<.009 and minf(heel.y,toe.y)<.024:
						if pivot_starts[side].is_finite():
							var s: Vector3=pivot_starts[side]
							stable.append(Vector2(s.x-mid.x,s.z-mid.z).length())
						else: pivot_starts[side]=mid
					else: pivot_starts[side]=Vector3.INF
				last_mid[side]=mid
			if not archer.stride.landed.is_empty(): tracking_steps+=1
			elapsed+=dt
		stable.sort();pin_error.sort()
		results[str(cap)]={"turns":turns,"footfalls":tracking_steps,"stop_distance_m":stop_distance,"yaw_max_degrees_per_frame":rad_to_deg(max_yaw_step),"landmark_max_m_per_frame":max_pose_jump,"largest_event":largest_event,"pivot_sole_p95_m":quantile(pin_error,.95),"pivot_stance_drift_p95_m":quantile(stable,.95),"minimum_pelvis_y":pelvis_height}
		if turns.size()<3: issues.append("U-turn input did not produce a planted turn at "+str(cap))
		if turns.size()>5: issues.append("Repeated turn without a new direction at "+str(cap))
		if tracking_steps<12: issues.append("Missing walking contacts at "+str(cap))
		if stable.is_empty() or quantile(stable,.95)>.017: issues.append("Planted pivot foot travels more than 17 mm at "+str(cap)+" FPS")
		if pin_error.is_empty() or quantile(pin_error,.95)>.009: issues.append("Pivot sole misses the authored contact at "+str(cap)+" FPS")
		if stop_distance>.77: issues.append("Excessive braking distance at "+str(cap))
		if not is_finite(max_pose_jump) or max_pose_jump>.30: issues.append("Discontinuous landmark at "+str(cap))
		archer.free()
	var file:=FileAccess.open("res://../tools/cache/ch123-tracker-audit.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"steps":results,"failures":issues},"  "))
	print("TRACKER_AUDIT ",JSON.stringify(results)," issues=",issues)
	quit(0 if issues.is_empty() else 1)

func quantile(samples: PackedFloat32Array,p: float) -> float:
	return samples[floori((samples.size()-1)*p)] if not samples.is_empty() else -1.
