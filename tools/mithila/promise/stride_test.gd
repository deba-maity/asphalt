extends SceneTree
# Look for a phase that preserves foot contact across the pivot, the full
# circle and the transition to a standing posture at a range of frame rates.
const FILES=preload("res://mithila/space/assets.gd")
const PERSON=preload("res://mithila/space/performer.gd")
const WEDDING=preload("res://mithila/space/promise/vows.gd")
const MARKS=preload("res://mithila/space/promise/pair.gd")
var cache: Dictionary={}
var vows:=WEDDING.new()
var output: FileAccess
var rate: float=30.

func _initialize() -> void: call_deferred("sweep")
func sweep() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():quit(2);return
	output=FileAccess.open(args[0],FileAccess.WRITE)
	if not output:quit(3);return
	cache[FILES.MOTION]=load(FILES.MOTION)
	cache[FILES.DIALOGUE]=load(FILES.DIALOGUE)
	for id in ["sita","rama"]:
		for path in FILES.files(id,"wedding"):
			if not cache.has(path):cache[path]=load(path)
		for fps in [30.,60.,24.,20.]:
			rate=fps
			for response in [0.,.3,.63,.89,1.]:
				vows.grip=response
				for n in 32:
					var shift: float=n/32.
					vows.left_entry=shift
					vows.right_entry=shift
					var data:=test(id)
					output.store_line(JSON.stringify([id,fps,shift,response]+data))
				print(id," ",fps," fps, grip ",response)
				output.flush()
	quit()

func test(id: String) -> Array:
	var p=PERSON.new()
	root.add_child(p)
	p.assemble(id,"wedding",cache)
	p.transform=MARKS.mark(id,true)
	var dt:=1./rate
	for frame in 16:p.acting(p.rest_clip,dt,frame*dt,0.,{},0.,"warm",Vector3.INF,true)
	var foot_speed:=PackedFloat32Array()
	var sole_error:=.0
	var max_vertical:=0.
	var last_foot: Array[Vector3]=[]
	var last_head: Vector3=p.eye_position()
	var old_v:=Vector3.ZERO
	var impulses:=PackedFloat32Array()
	var head_v:=.0
	var air:=0
	var sink:=0
	for i in int(rate*10.9):
		var t:=i*dt
		vows.walk_round(p,id,dt,t,t)
		var speed:=INF
		var floor_y:=INF
		for j in 4:
			var marker: Vector3=p.feet.mark(j/2,j%2==0)
			floor_y=minf(floor_y,marker.y)
			if i==0:last_foot.append(marker)
			elif maxf(marker.y,last_foot[j].y)<.012:speed=minf(speed,last_foot[j].distance_to(marker)*rate)
			last_foot[j]=marker
		if floor_y<-.001:sink+=1
		if floor_y>.013: air+=1
		sole_error=maxf(sole_error,absf(.004-floor_y))
		if is_finite(speed):foot_speed.append(speed)
		var v: Vector3=(p.eye_position()-last_head)*rate
		if i>0:
			head_v=maxf(head_v,v.length())
			max_vertical=maxf(max_vertical,absf(v.y))
			impulses.append(v.distance_to(old_v)*rate)
		old_v=v
		last_head=p.eye_position()
	p.free()
	impulses.sort()
	foot_speed.sort()
	var mean:=.0
	for speed in foot_speed:mean+=speed
	mean/=maxi(foot_speed.size(),1)
	return [mean,foot_speed[int(.95*foot_speed.size())],foot_speed[-1],sole_error,head_v,max_vertical,impulses[int(.99*impulses.size())],impulses[-1],air,sink]
