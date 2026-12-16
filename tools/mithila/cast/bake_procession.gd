extends SceneTree

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var library:AnimationLibrary=load("res://mithila/space/mithila-performance.res")
	var still:Animation=library.get_animation("RestSita")
	var walk:=Animation.new()
	walk.length=1.286
	walk.loop_mode=Animation.LOOP_LINEAR
	walk.resource_name="Procession"
	for i in still.get_track_count():
		var kind:=still.track_get_type(i)
		var path:=still.track_get_path(i)
		var bone:=str(path.get_concatenated_subnames())
		walk.add_track(kind)
		walk.track_set_path(i,path)
		if kind==Animation.TYPE_ROTATION_3D and data.has(bone):
			for row in data[bone]:
				walk.rotation_track_insert_key(i,row[0],Quaternion(row[1],row[2],row[3],row[4]).normalized())
		elif kind==Animation.TYPE_POSITION_3D and bone=="pelvis":
			for row in data.translation:
				walk.position_track_insert_key(i,row[0],Vector3(row[1],row[2],row[3]))
		elif kind==Animation.TYPE_ROTATION_3D:
			for k in 33:
				var u:=float(k)/32.
				var at:=1.623+.734*sin(TAU*u+.29)
				walk.rotation_track_insert_key(i,u*walk.length,still.rotation_track_interpolate(i,at))
		else:
			walk.track_insert_key(i,.0,still.track_get_key_value(i,0))
	walk.compress(262144,1024,4.)
	var result:=AnimationLibrary.new()
	result.add_animation("Procession",walk)
	print("PROCESSION ",walk.length," tracks ",walk.get_track_count())
	quit(ResourceSaver.save(result,args[1],ResourceSaver.FLAG_COMPRESS))