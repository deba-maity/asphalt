extends SceneTree
## Replay uneven browser frame intervals against the final Godot actors.
## The stress pass combines approach, dialogue, interruption and departure.
## This exercises the actor API and does not time the headless renderer.
const Actor=preload("res://mithila/space/performer.gd")
const Files=preload("res://mithila/space/assets.gd")
const ROLES:=["rama","lakshmana","sita","vishvamitra","janaka","dasharatha","ketu","malini"]
const BOUNDS=Rect2(-85.,-85.,170.,170.)
const Blocking=preload("res://mithila/space/promise/blocking.gd")
var voices:Dictionary
var dt_sets:Dictionary
var target: String
var faults: Array=[]
var props: Dictionary={}

func _initialize()->void:
	call_deferred("test")

func test()->void:
	seed(270319)
	var args:=OS.get_cmdline_user_args()
	dt_sets=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	target=args[1]
	voices=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	var report:={}
	for role:String in ROLES:
		if args.size()>2 and not args.has(role):continue
		var stage:=Files.costume(role)
		for path in Files.files(role,stage)+[Files.MOTION,Files.DIALOGUE,Files.ROAD_QUESTION,Files.ROAD_STRIDE]:
			if not props.has(path):props[path]=load(path)
		report[role]={}
		for cadence:String in dt_sets:
			for shortened:bool in [false,true]:
				var actor:=Actor.new()
				root.add_child(actor)
				actor.assemble(role,stage,props)
				if role in ["ketu","malini"]:
					actor.chaperone=true
					actor.pace_offset=.37
				if role in ["janaka","dasharatha"]:
					actor.pace_clip="promise/PaceElder"
					actor.rest_clip="promise/RestElder"
				var choice:=cadence+("-cut" if shortened else "-full")
				var stats:=exercise(actor,role,dt_sets[cadence],shortened)
				report[role][choice]=stats
				print(role," ",choice," lines ",stats.lines," frames ",stats.frames," angle ",snappedf(stats.rotation.deg,.01)," distance ",snappedf(stats.hand.step_mm,.01)," mm")
				actor.free()
		var result:=FileAccess.open(target,FileAccess.WRITE)
		result.store_string(JSON.stringify({"actors":report,"issues":faults},"  "))
		result.close()
	quit(0 if faults.is_empty() else 1)

func exercise(actor:Actor,role:String,durations:Array,shortened:bool)->Dictionary:
	var checksum:=HashingContext.new()
	checksum.start(HashingContext.HASH_SHA256)
	var labels:=["Head","neck_01","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","hand_l","hand_r"]
	var indices:=PackedInt32Array()
	var last:Array[Quaternion]=[]
	for label:String in labels:
		var index:=actor.rig.find_bone(label)
		if index<0:
			faults.append([role,label,"missing"])
			return {}
		indices.append(index)
		last.append(Quaternion.IDENTITY)
	var stats:={"lines":0,"frames":0,"interrupted":0,"finery_rad":0.,
			"hand":{"step_mm":0.},"eyes":{"step_mm":0.},"rotation":{"deg":0.}}
	var previous:Array[Vector3]=[]
	var steps:=PackedFloat32Array()
	var eye_rate:=PackedFloat32Array()
	var rate:=PackedFloat32Array()
	var next_speed:=PackedFloat32Array()
	var previous_v:=Vector3.ZERO
	var previous_dt:=0.
	var previous_w:=Vector3.ZERO
	var elapsed:=.0
	for key:String in voices:
		var cue:Dictionary=voices[key]
		if str(cue.speaker).to_lower()!=role or not actor.face_acting.atlas.has(cue.key):continue
		var duration:float=float(cue.seconds)+.33
		var stop:=duration
		if shortened:
			stop*=.34+.11*float(int(stats.lines)%5)
			stats.interrupted+=1
		var t:=-.71
		var sign_x:=1. if int(stats.lines)%2==0 else -1.
		actor.face_acting.cue()
		var line_active:=false
		var frame:=0
		while t<stop+1.35:
			var dt:=clampf(float(durations[int(stats.frames)%durations.size()])*.001,.006,.099)
			t+=dt
			elapsed+=dt
			var talk:=t>=.0 and t<stop
			var speaking:Dictionary=cue if talk else {}
			var at:=maxf(.0,t)
			var gaze:=actor.to_global(Vector3(.285*sign_x,1.68+.06*sin(elapsed*2.1),1.82))
			# In the actual blocking, the player stops before delivering a line.
			# Companions can continue to approach their marks as speech begins.
			var approaching:=t<(.0 if role=="rama" else minf(.63,stop*.52))
			var leaving:=t>=stop+.26
			if approaching or leaving:
				var wish:=Vector3(.17*sign_x,0.,1.24)
				if leaving:wish=Vector3(-.58*sign_x,0.,1.07) if t<stop+.89 else Vector3.ZERO
				actor.walk(wish,dt,BOUNDS,elapsed,speaking,at,gaze)
			else:
				if actor.travelling or actor.pivot_span>0.:
					actor.stop()
					actor.travelling=false
				var clip:=actor.rest_clip
				var phase:=elapsed
				var scene:=key.trim_prefix("promise").get_slice("-",0)
				if role=="rama" and talk and Blocking.ACTING.has(scene):
					var options:Array=Blocking.ACTING[scene]
					var index:=int(key.get_slice("-",1))
					clip=options[index] if index<options.size() else "promise/Answer"
					if not actor.player.has_animation(clip):clip=actor.rest_clip
					if clip!=actor.rest_clip:
						var span:float=actor.player.get_animation(clip).length
						phase=clampf(at/maxf(1.,duration-.42),0.,1.)*span
				actor.acting(clip,dt,phase,elapsed,speaking,at,"warm",gaze,clip==actor.rest_clip)
			if talk: line_active=true
			var poses:Array[Vector3]=[actor.palm(false),actor.palm(true),actor.eye_position()]
			checksum.update(PackedVector3Array(poses).to_byte_array())
			if not previous.is_empty():
				var v:=(poses[0]-previous[0])/dt
				var w:=(poses[1]-previous[1])/dt
				steps.append(maxf(v.length(),w.length()))
				if previous_dt>0.:
					next_speed.append(2.*maxf((v-previous_v).length(),(w-previous_w).length())/(dt+previous_dt))
				previous_dt=dt
				previous_v=v
				previous_w=w
				eye_rate.append((poses[2]-previous[2]).length()/dt)
			for i in poses.size():
				var p:=poses[i]
				if not p.is_finite():faults.append([role,key,"position",frame])
				if previous.is_empty():continue
				var d:=p.distance_to(previous[i])*1000.
				var field:="hand" if i!=2 else "eyes"
				if d>stats[field].step_mm:
					stats[field]={"step_mm":d,"key":key,"t":t,"dt_ms":dt*1000.,"side":i,"clip":actor.motion}
			var turn:=0.
			for j in labels.size():
				var rot:=actor.rig.get_bone_pose_rotation(indices[j])
				if not rot.is_finite():faults.append([role,key,"rotation",frame])
				var angle:=rad_to_deg(rot.angle_to(last[j]))
				if not previous.is_empty() and angle>stats.rotation.deg:
					stats.rotation={"deg":angle,"key":key,"t":t,"dt_ms":dt*1000.,"joint":labels[j],"clip":actor.motion}
				turn=maxf(turn,angle)
				last[j]=rot
			if not previous.is_empty():rate.append(turn/dt)
			for angle: Vector2 in actor.finery.sway:
				stats.finery_rad=maxf(stats.finery_rad,angle.length())
				if not angle.is_finite():faults.append([role,key,"accessory",frame])
			previous=poses
			stats.frames+=1
			frame+=1
		if not line_active:faults.append([role,key,"missing line"])
		if actor.phrases and not actor.phrases.signature.is_empty():faults.append([role,key,"gesture did not release"])
		stats.lines+=1
	if stats.lines==0:faults.append([role,"no cues"])
	stats.track_sha256=checksum.finish().hex_encode()
	stats.velocity=distribution(steps)
	stats.acceleration=distribution(next_speed)
	stats.spin=distribution(rate)
	stats.eyes_velocity=distribution(eye_rate)
	return stats

func distribution(array:PackedFloat32Array)->Array:
	if array.size()==0:return []
	array.sort()
	return [array[int(.95*array.size())],array[int(.99*array.size())],array[int(.999*array.size())],array[-1]]
