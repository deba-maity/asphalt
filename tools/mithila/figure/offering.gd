extends SceneTree
# Write the fitted grip to the right hand only. The left hand carries
# the garland and the wrist marks are fixed by poise.gd.
const Actor=preload("res://mithila/space/performer.gd")
const Files=preload("res://mithila/space/assets.gd")

func _initialize() -> void:call_deferred("run")

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var plans:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var rows:Array=plans.frames
	var lib:AnimationLibrary=ResourceLoader.load(args[1],"",ResourceLoader.CACHE_MODE_IGNORE)
	var source:=lib.get_animation("GiveHand")
	var cache:Dictionary={}
	for file in Files.files("sita","wedding")+[Files.MOTION,Files.DIALOGUE]:cache[file]=load(file)
	var bride:=Actor.new()
	root.add_child(bride)
	bride.assemble("sita","wedding",cache)
	var rig:=bride.rig
	var hand:=rig.find_bone("hand_r")
	var edit:Dictionary={}
	var dst:=Animation.new()
	dst.resource_name=source.resource_name
	dst.length=source.length
	dst.loop_mode=source.loop_mode
	var rotation:Dictionary={}
	for j in source.get_track_count():
		var path:=source.track_get_path(j)
		var name:=str(path.get_concatenated_subnames())
		var kind:=source.track_get_type(j)
		dst.add_track(kind)
		dst.track_set_path(j,path)
		if kind==Animation.TYPE_ROTATION_3D:
			rotation[j]=rig.find_bone(name)
			if name.ends_with("_r") and name.get_slice("_",0) in plans.tracks:
				var segment:=int(name.get_slice("_",1))-1
				if segment>=0 and segment<3:
					edit[j]=[plans.tracks.find(name.get_slice("_",0))+1,plans.weights[segment]]
					continue
		for k in source.track_get_key_count(j):
			dst.track_insert_key(j,source.track_get_key_time(j,k),source.track_get_key_value(j,k))
	assert(edit.size()==12)
	var count:=ceili(60.*source.length)
	var row:=0
	rig.reset_bone_poses()
	for i in count+1:
		var t:=source.length*i/count
		while row+2<rows.size() and float(rows[row+1][0])<t:row+=1
		var before:Array=rows[row]
		var after:Array=rows[row+1]
		var alpha:=clampf(inverse_lerp(before[0],after[0],t),.0,1.)
		for j:int in rotation:
			var q:=source.rotation_track_interpolate(j,minf(t,source.length-.0001))
			if rotation[j]>=0:rig.set_bone_pose_rotation(rotation[j],q)
		var rest:=rig.get_bone_global_rest(hand).basis
		var axis:=(rig.get_bone_global_pose(hand).basis*rest.inverse()*Vector3.BACK).normalized()
		for j:int in edit:
			var joint:int=rotation[j]
			var index:int=edit[j][0]
			var angle:float=lerpf(before[index],after[index],alpha)*edit[j][1]*smoothstep(.86,1.19,t)
			var parent:=rig.get_bone_parent(joint)
			var direction:=(rig.get_bone_global_pose(parent).basis.inverse()*axis).normalized()
			var bend:=(Quaternion(direction,angle)*rig.get_bone_pose_rotation(joint)).normalized()
			dst.rotation_track_insert_key(j,t,bend)
	dst.compress(262144,1024,4.)
	lib.remove_animation("GiveHand")
	lib.add_animation("GiveHand",dst)
	var saved:=ResourceSaver.save(lib,args[2],ResourceSaver.FLAG_COMPRESS)
	bride.free()
	quit(0 if saved==OK else 2)
