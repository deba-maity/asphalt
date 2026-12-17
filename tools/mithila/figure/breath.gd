extends SceneTree
# Join the first and final breath of each waiting pose. The original
# compression samples the last frame separately from the first. Fit one
# continuous segment across the wrap with the two original end velocities.
const SPAN:=.367
const SAMPLE:=.054
const ACTORS:=["mithila","promise","janaka","dasharatha","ketu","malini"]

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2:
		quit(2)
		return
	for name in ACTORS:
		var filename:String=name+"-performance.res"
		var lib:AnimationLibrary=load(args[0].path_join(filename))
		for key in lib.get_animation_list():
			if not (key.begins_with("Rest") or key=="WitnessElder"):continue
			var clip:=lib.get_animation(key)
			if clip.loop_mode!=Animation.LOOP_LINEAR:continue
			var body:=close(clip)
			lib.remove_animation(key)
			lib.add_animation(key,body)
			print(filename," ",key," ",body.length)
		if ResourceSaver.save(lib,args[1].path_join(filename),ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	quit()

func curve(a:Vector3,b:Vector3,c:Vector3,d:Vector3,t:float) -> Vector3:
	var v0:=(b-a)*(2.*SPAN/SAMPLE)
	var v1:=(d-c)*(2.*SPAN/SAMPLE)
	return b.lerp(c,t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*v0-t*v1)

func point(a:Animation,j:int,t:float) -> Vector3:
	if a.track_get_type(j)==Animation.TYPE_POSITION_3D:return a.position_track_interpolate(j,t)
	return a.scale_track_interpolate(j,t)

func close(source:Animation) -> Animation:
	var dst:=Animation.new()
	dst.resource_name=source.resource_name
	dst.length=source.length
	dst.loop_mode=source.loop_mode
	var count:=roundi(source.length*60.)
	var times:=[source.length-SPAN-SAMPLE,source.length-SPAN,SPAN,SPAN+SAMPLE]
	for j in source.get_track_count():
		var kind:=source.track_get_type(j)
		dst.add_track(kind)
		dst.track_set_path(j,source.track_get_path(j))
		var rotation:=kind==Animation.TYPE_ROTATION_3D
		if not rotation and kind!=Animation.TYPE_POSITION_3D and kind!=Animation.TYPE_SCALE_3D:
			for k in source.track_get_key_count(j):
				dst.track_insert_key(j,source.track_get_key_time(j,k),source.track_get_key_value(j,k))
			continue
		var base:=source.rotation_track_interpolate(j,times[1]) if rotation else Quaternion.IDENTITY
		var values:Array[Vector3]=[]
		for time:float in times:
			if not rotation:
				values.append(point(source,j,time))
			else:
				var relative:=base.inverse()*source.rotation_track_interpolate(j,time)
				if relative.w<.0:relative=-relative
				values.append(Vector3(relative.x,relative.y,relative.z))
		for frame in count+1:
			var at:=source.length*frame/count
			var across:=at-source.length if at>source.length*.5 else at
			if absf(across)<SPAN:
				var t:=(across+SPAN)/(2.*SPAN)
				var p:=curve(values[0],values[1],values[2],values[3],t)
				if rotation:
					var q:=Quaternion(p.x,p.y,p.z,sqrt(maxf(.0,1.-p.length_squared())))
					dst.rotation_track_insert_key(j,at,(base*q).normalized())
				else:dst.track_insert_key(j,at,p)
			else:
				if rotation:dst.rotation_track_insert_key(j,at,source.rotation_track_interpolate(j,at))
				else:dst.track_insert_key(j,at,point(source,j,at))
	dst.compress(262144,1200,4.)
	return dst
