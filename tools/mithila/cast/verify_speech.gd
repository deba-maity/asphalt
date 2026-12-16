extends SceneTree
# Compute actual mouth clearance on the imported animated head, including
# listening/expression layers and the player's normal audio playhead.
const Actor=preload("res://mithila/space/performer.gd")
const Assets=preload("res://mithila/space/assets.gd")
var base:=.0
var movement:=PackedFloat32Array()
var actor: Actor
var failed:=false

func _initialize() -> void:
	call_deferred("check")

func landmark(uv:PackedVector2Array,point:Vector2) -> int:
	var index:=0
	for i in uv.size():
		if uv[i].distance_squared_to(point)<uv[index].distance_squared_to(point):index=i
	return index

func markers() -> void:
	var mesh:=actor.portrait.mesh as ArrayMesh
	var arrays:=mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var top:=landmark(uv,Vector2(.499994,.403258))
	var bottom:=landmark(uv,Vector2(.499994,.403731))
	if top==bottom:
		top=landmark(uv,Vector2(.5,.40436))
		bottom=landmark(uv,Vector2(.5,.405045))
	base=1000.*(pos[top].y-pos[bottom].y)
	for shape: Array in mesh.surface_get_blend_shape_arrays(0):
		var v:PackedVector3Array=shape[Mesh.ARRAY_VERTEX]
		var gap:=1000.*(v[top].y-v[bottom].y)
		if mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED: gap-=base
		movement.append(gap)
	if top==bottom or absf(base)>3.: failed=true

func gap() -> float:
	var result:=base
	for i in movement.size():
		result+=movement[i]*actor.portrait.get_blend_shape_value(i)
	return result

func check_rate(voices: Array,fps: int) -> void:
	var samples := PackedFloat32Array()
	var record := fps==60 and OS.get_cmdline_user_args().size()>1
	var count:=0
	var peak:=-10.
	var dt:=1./fps
	var at:=0.
	var closures:=0
	var misses:=0
	var worst:=-100.
	var gaps:=PackedFloat32Array()
	var exhausted:=0
	var events:=0
	var max_step:=0.
	var blink:=false
	for voice:Dictionary in voices:
		var frames:=ceili((voice.seconds+.31)*fps)
		var track:=PackedFloat32Array()
		var previous:=.0
		actor.face_acting.cue()
		for frame in frames:
			var t:=frame*dt
			if actor.phrases and actor.phrases.available(voice):
				actor.acting(actor.rest_clip,dt,at,at,voice,t,"warm",Vector3(.2,1.56,.97),true)
			else:
				actor.face_acting.speak(dt,at,t,voice,"vow",true)
				actor.face_acting.look_at_mark(Vector3(.2,1.56,.97),dt,.57,"vow",at,true)
			var value:=gap()
			if record:
				for i in movement.size():
					samples.append(actor.portrait.get_blend_shape_value(i))
			peak=maxf(peak,value)
			if frame>0:max_step=maxf(max_step,absf(value-previous))
			if not is_finite(value) or value>21. or value< -6.:failed=true
			gaps.append(value)
			track.append(value)
			var w:=actor.portrait.get_blend_shape_value(actor.portrait.find_blend_shape_by_name("Blink"))
			if not blink and w>.81:events+=1
			blink=w>.81
			previous=value
			at+=dt
			count+=1
		var keys:Array=voice.shapes
		for k in range(0,keys.size(),3):
			if int(keys[k+2])!=1: continue
			var goal:float=(.53*keys[k]+.47*keys[k+1])*.001-.016
			var best:=clampi(roundi(goal*fps),0,frames-1)
			var value:=track[best]
			worst=maxf(worst,value)
			closures+=1
			if value>.42: misses+=1
		actor.face_acting.speak(dt,at,0.,{},"warm",false)
		if gap()>.2:exhausted+=1
	gaps.sort()
	if record:
		var file:=FileAccess.open(OS.get_cmdline_user_args()[1],FileAccess.WRITE)
		file.store_buffer(samples.to_byte_array())
		file.close()
	print("CAST_VOICE ",JSON.stringify({"actor":actor.actor,"rate":fps,"count":count,"seconds":at,
		"rest_mm":base,"lines":voices.size(),"closures":closures,"missed_contact":misses,
		"outside_mm":worst,"p95_mm":gaps[floori(.95*gaps.size())],"peak_mm":peak,
		"max_step_mm":max_step,"blinks":events,"interruption_open":exhausted}))
	if misses>0 or exhausted>0 or peak<5. or count==0:failed=true

func check() -> void:
	var role:=OS.get_cmdline_user_args()[0]
	var cache:Dictionary={}
	var scene:=Assets.costume(role)
	for path in Assets.files(role,scene)+[Assets.MOTION,Assets.DIALOGUE,Assets.ROAD_QUESTION,Assets.ROAD_STRIDE]:
		cache[path]=load(path)
	actor=Actor.new()
	root.add_child(actor)
	actor.assemble(role,scene,cache)
	markers()
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	var lines: Array=[]
	for key: String in data:
		var voice: Dictionary=data[key]
		if str(voice.speaker).to_lower()==role and actor.face_acting.atlas.has(voice.key):
			lines.append(voice)
	if lines.is_empty():
		push_error("No dialogue found for "+role)
		quit(1)
		return
	for rate in [20,24,30,45,60,90]:check_rate(lines,rate)
	actor.free()
	quit(1 if failed else 0)
