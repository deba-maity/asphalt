extends SceneTree

# Read or replace only the chosen animation channels in the Chapter I
# animation library. The imported source rig and other chapters stay intact.
const Actor=preload("res://mithila/space/performer.gd")
const Files=preload("res://mithila/space/assets.gd")

func _initialize() -> void:
	call_deferred("go")

func pack(frame: Transform3D) -> Array:
	var q:=frame.basis.orthonormalized().get_rotation_quaternion()
	var p:=frame.origin
	return [p.x,p.y,p.z,q.x,q.y,q.z,q.w]

# The source torso has a long, slowly changing breath. A short phrase
# may end part-way through the breath. Ease the two ends towards their
# common pose before solving instrument contact against the skeleton.
func even_cycle(clip:String,source:Animation) -> Animation:
	if clip.get_file() not in ["Reed","Pulse","RestDrummer","RestPiper"]:return source
	var a:=Animation.new()
	a.length=source.length
	a.loop_mode=source.loop_mode
	a.resource_name=source.resource_name
	var last:=a.length-.0001
	var count:=roundi(a.length*60.)
	for i in source.get_track_count():
		var kind:=source.track_get_type(i)
		a.add_track(kind)
		a.track_set_path(i,source.track_get_path(i))
		if kind!=Animation.TYPE_ROTATION_3D and kind!=Animation.TYPE_POSITION_3D:
			for j in source.track_get_key_count(i):
				a.track_insert_key(i,source.track_get_key_time(i,j),source.track_get_key_value(i,j))
			continue
		var correction:=Quaternion.IDENTITY
		var shift:=Vector3.ZERO
		if kind==Animation.TYPE_ROTATION_3D:
			correction=source.rotation_track_interpolate(i,last)*source.rotation_track_interpolate(i,.0).inverse()
			if correction.w<.0:correction=-correction
		else:
			shift=source.position_track_interpolate(i,last)-source.position_track_interpolate(i,.0)
		for j in count+1:
			var stamp:=a.length*float(j)/count
			var t:=minf(stamp,last)
			var blend:=.5*(smoothstep(.0,.361,a.length-stamp)-smoothstep(.0,.361,stamp))
			if kind==Animation.TYPE_ROTATION_3D:
				var q:=source.rotation_track_interpolate(i,t)
				var weight:=Quaternion.IDENTITY.slerp(correction,absf(blend))
				if blend<.0:weight=weight.inverse()
				a.rotation_track_insert_key(i,stamp,(weight*q).normalized())
			else:
				a.position_track_insert_key(i,stamp,source.position_track_interpolate(i,t)+shift*blend)
	return a

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	if args[0] in ["write","personal"]:
		var personal:=args[0]=="personal"
		var primary:AnimationLibrary=load(Files.MOTION)
		var shared:AnimationLibrary=load("res://mithila/space/promise-performance.res")
		var library: AnimationLibrary=AnimationLibrary.new() if personal else primary
		var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
		for clip: String in data:
			var tag:=clip.get_file()
			var source:Animation=shared.get_animation(tag) if clip.begins_with("promise/") else primary.get_animation(tag)
			if args.has("cycles"):source=even_cycle(clip,source)
			var animation:=Animation.new()
			animation.length=source.length
			animation.loop_mode=source.loop_mode
			animation.resource_name=source.resource_name
			var channels: Dictionary=data[clip]
			var done:=0
			for i in source.get_track_count():
				var kind:=source.track_get_type(i)
				animation.add_track(kind)
				animation.track_set_path(i,source.track_get_path(i))
				var key:=str(animation.track_get_path(i).get_concatenated_subnames())
				if kind!=Animation.TYPE_ROTATION_3D or not channels.has(key):
					for key_id in source.track_get_key_count(i):
						var value=source.track_get_key_value(i,key_id)
						var stamp:=source.track_get_key_time(i,key_id)
						animation.track_insert_key(i,stamp,value)
					continue
				for frame in channels[key]:
					var rot:=Quaternion(frame[1],frame[2],frame[3],frame[4])
					animation.rotation_track_insert_key(i,frame[0],rot.normalized())
				done+=1
			if done!=channels.size():
				push_error("Missing animation channel")
				quit(1)
				return
			animation.compress(262144,1024,4.)
			if library.has_animation(tag):library.remove_animation(tag)
			library.add_animation(tag,animation)
			print("UPDATED ",clip," ",done," channels")
		quit(0 if ResourceSaver.save(library,args[2],ResourceSaver.FLAG_COMPRESS)==OK else 1)
		return
	var role:=args[1]
	var cache: Dictionary={}
	var scene: String="janaka" if role in ["rama","sita"] else "road"
	for path in Files.files(role,scene)+[Files.MOTION,Files.DIALOGUE,Files.ROAD_QUESTION,Files.ROAD_STRIDE]:
		cache[path]=load(path)
	var model:=Actor.new()
	root.add_child(model)
	model.assemble(role,scene,cache)
	var rig: Skeleton3D=model.rig
	var channels: Array=[]
	for side in ["r","l"]:
		for label in ["clavicle","upperarm","lowerarm","hand","middle_01"]:
			channels.append(rig.find_bone(label+"_"+side))
	channels.append(rig.find_bone("Head"))
	channels.append(rig.find_bone("spine_03"))
	if args.size()>4 and args[4]=="fingers":
		for side in ["r","l"]:
			for finger in ["index","middle","ring","pinky","thumb"]:
				for step in [1,2,3]:
					var bone:=rig.find_bone("%s_%02d_%s"%[finger,step,side])
					if not channels.has(bone): channels.append(bone)
		for mark in ["pelvis","spine_02","neck_01"]:
			channels.append(rig.find_bone(mark))
	if args.size()>4 and args[4]=="steps":
		for part in ["root","pelvis","spine_01","spine_02","thigh_l","calf_l","foot_l","ball_l","thigh_r","calf_r","foot_r","ball_r"]:
			channels.append(rig.find_bone(part))
	var names: Array=[]
	var rest: Array=[]
	for i in channels:
		names.append(str(rig.get_bone_name(i)))
		rest.append(pack(rig.get_bone_global_rest(i)))
	var out: Dictionary={"rest":rest,"names":names,"clips":{}}
	for clip in args[2].split(","):
		var name_: String="chapter/"+clip if not "/" in clip else clip
		if not model.player.has_animation(name_):continue
		if args.has("cycles"):
			var source:=model.player.get_animation(name_)
			var fixed:=even_cycle(clip,source)
			if fixed!=source:
				var library:=model.player.get_animation_library("promise")
				library.remove_animation(clip.get_file())
				library.add_animation(clip.get_file(),fixed)
			model.player.play(name_,.0)
			model.player.advance(.0)
		var span:=model.player.get_animation(name_).length
		if clip.begins_with("RoadGesture"):
			var take:=model.player.get_animation(name_)
			var joints: Array[String]=[]
			for j in take.get_track_count():joints.append(take.track_get_path(j).get_concatenated_subnames())
			print(clip," bones ",joints)
		var count:=roundi(span*60.)
		var rows: Array=[]
		for i in count+1:
			var t:=span*float(i)/float(count)
			if args.has("cycles"):model.player.seek(minf(t,span-.0001),true)
			else:model.pose(name_,t,.0)
			var row: Array=[t]
			for id in channels:
				row.append(pack(rig.get_bone_global_pose(id)))
			rows.append(row)
		out.clips[clip]=rows
		print(clip," ",span," ",count)
	model.free()
	var file:=FileAccess.open(args[3],FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()
	quit()
