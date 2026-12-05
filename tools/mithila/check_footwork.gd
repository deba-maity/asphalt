extends SceneTree

const PERFORMER:=preload("res://mithila/space/performer.gd")
const ASSETS:=preload("res://mithila/space/assets.gd")
const BOUNDS:=Rect2(-25,-25,50,50)

func _initialize() -> void: call_deferred("measure")

func sole(rig: Skeleton3D,side: String,heel: bool) -> Vector3:
	var sign_x:=1. if side=="l" else -1.
	var local:=Vector3(sign_x*.01033,.095269,.040624) if heel else Vector3(sign_x*.011429,.067844,-.020277)
	var joint:=rig.find_bone(("foot_" if heel else "ball_")+side)
	return rig.to_global(rig.get_bone_global_pose(joint)*local)

func percentile(values: Array[float],fraction: float) -> float:
	values.sort()
	var index: float=(values.size()-1)*fraction
	return lerpf(values[floori(index)],values[ceili(index)],index-floorf(index))

func supporting_foot(rows: Array) -> Dictionary:
	var heights: Array[float]=[]
	var speeds: Array[float]=[]
	for frame in range(1,rows.size()):
		var row: Array=rows[frame]
		var previous: Array=rows[frame-1]
		if row[0]<=.75 or row[0]>=1.85: continue
		for side in 2:
			var phase:=fposmod(float(row[2])-.49267*side,1.)
			if phase<.06 or phase>.51: continue
			var marker:=4+side*2
			if row[marker+1][1]<row[marker][1]: marker+=1
			var current: Array=row[marker]
			var last: Array=previous[marker]
			heights.append(current[1]*1000.)
			speeds.append(Vector2(current[0]-last[0],current[2]-last[2]).length()/(row[0]-previous[0]))
	if heights.is_empty(): return {}
	return {"samples":heights.size(),"median_support_clearance_mm":percentile(heights,.5),
		"p90_ground_marker_speed_m_s":percentile(speeds,.90)}

func measure() -> void:
	var cache: Dictionary={}
	for path in ASSETS.files("rama","road")+[ASSETS.DIALOGUE,ASSETS.MOTION]:
		cache[path]=load(path)
	var report: Dictionary={}
	var contacts: Dictionary={}
	var passed:=true
	for hz in [30,60]:
		var actor:=PERFORMER.new()
		root.add_child(actor)
		actor.assemble("rama","road",cache)
		actor.rotation.y=PI
		var frames: Array=[]
		for f in range(8*hz):
			var t:=float(f)/float(hz)
			var wish:=Vector3.ZERO
			if t<2.: wish=Vector3.FORWARD*1.70
			elif t>=2.60 and t<4.20: wish=Vector3.RIGHT*1.70
			elif t>=4.20 and t<6.70: wish=Vector3.LEFT*2.77
			actor.walk(wish,1./float(hz),BOUNDS,t)
			var row: Array=[snappedf(t,.0001),actor.motion,snappedf(actor.gait_phase,.0001),snappedf(actor.rotation.y,.0001)]
			for side in ["l","r"]:
				for heel in [true,false]:
					var p:=sole(actor.rig,side,heel)
					row.append([snappedf(p.x,.00001),snappedf(p.y,.00001),snappedf(p.z,.00001)])
			frames.append(row)
		report[str(hz)]=frames
		var metrics:=supporting_foot(frames)
		contacts[str(hz)]=metrics
		if metrics.is_empty() or absf(metrics.median_support_clearance_mm)>12. or metrics.p90_ground_marker_speed_m_s>.08:
			push_error("The supporting foot slips or misses the calibrated road at "+str(hz)+" Hz")
			passed=false
		actor.free()
	var folder:=ProjectSettings.globalize_path("res://../tools/cache/mithila-space")
	DirAccess.make_dir_recursive_absolute(folder)
	var file:=FileAccess.open(folder.path_join("footwork.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report))
	file.close()
	print("MITHILA_FOOTWORK ",JSON.stringify(contacts))
	quit(0 if passed else 1)
