extends SceneTree

# Store the ordinary rotation tracks and a small eye, shoulder and brow
# score together. Silent listeners do not evaluate any of these curves.
func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var library:=Resource.new()
	var cues:Dictionary={}
	var count:=0
	for label:String in data:
		var row:Dictionary=data[label]
		var take:=Animation.new()
		take.length=float(row.length)
		take.resource_name=label
		var axes:=PackedFloat32Array(row.cues)
		for limb:String in row.arms:
			var t:=take.add_track(Animation.TYPE_ROTATION_3D)
			take.track_set_path(t,NodePath(":"+limb))
			for q in row.arms[limb]:
				var pose:=Quaternion(q[1],q[2],q[3],q[4]).normalized()
				take.rotation_track_insert_key(t,q[0],pose)
			count+=1
		if take.get_track_count()>0:take.compress(262144,1024,4.)
		if axes.size()%8!=0 or axes.size()<16 or cues.has(row.key):
			push_error("Unusable acting cue "+label)
			quit(1)
			return
		cues[row.key]=[take,axes]
		if row.has("gesture"):cues[row.key].append(PackedFloat32Array(row.gesture))
	library.set_meta("lines",cues)
	var error:=ResourceSaver.save(library,args[1],ResourceSaver.FLAG_COMPRESS)
	print("LINES ",cues.size()," tracks ",count," result ",error)
	quit(0 if error==OK else 1)