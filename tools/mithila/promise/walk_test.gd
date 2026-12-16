extends SceneTree
# Offline motion survey. Evaluate measured travel, sole drift, acceleration
# through the torso and changes in the bend of both knees at real frame rates.
const FILES=preload("res://mithila/space/assets.gd")
const BODY=preload("res://mithila/space/performer.gd")
var cache: Dictionary={}
var dt:=1./30.
var actor
var sink:=0
const LIMIT=Rect2(-100.,-100.,200.,200.)
var output: FileAccess

func _initialize() -> void: call_deferred("survey")

func survey() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():quit(2);return
	output=FileAccess.open(args[0],FileAccess.WRITE)
	if not output:quit(3);return
	cache[FILES.MOTION]=load(FILES.MOTION)
	cache[FILES.DIALOGUE]=load(FILES.DIALOGUE)
	cache[FILES.ROAD_STRIDE]=load(FILES.ROAD_STRIDE)
	cache[FILES.ROAD_QUESTION]=load(FILES.ROAD_QUESTION)
	var ids:=["rama","lakshmana","sita","bharata"]
	for id in ids:
		for path in FILES.files(id,FILES.costume(id)):
			if not cache.has(path):cache[path]=load(path)
		for speed in ["walk","run","turn","bend"]:
			if id!="rama" and speed=="run":continue
			for rate in [20,24,30,45,60]:
				dt=1./float(rate)
				for blend in [.153,.185,.210,.235,.277]:
					for phase in [.0,.06,.115,.16,.205,.247,.287,.32,.365,.402,.458]:
						measure(id,speed,rate,phase,blend)
				output.flush()
				print(id," ",speed," ",rate)
	quit()

func measure(id: String,speed: String,rate: int,phase: float,blend: float) -> void:
	actor=BODY.new()
	root.add_child(actor)
	actor.assemble(id,FILES.costume(id),cache)
	if id=="sita" or id=="bharata":
		actor.pace_clip="promise/PacePiper" if id=="sita" else "promise/PaceDrummer"
		actor.pace_offset=.37
	actor.takeoff=phase
	actor.stride_blend=blend
	var old: Array[Vector3]=[]
	var prior:=Vector3.ZERO
	var prior_eye:=Vector3.ZERO
	var v_prior:=Vector3.ZERO
	var first:=PackedFloat32Array()
	var stationary:=PackedFloat32Array()
	var mid:=PackedFloat32Array()
	var eye_speeds:=PackedFloat32Array()
	var knee_speeds:=PackedFloat32Array()
	var old_knees: Array[Quaternion]=[Quaternion.IDENTITY,Quaternion.IDENTITY]
	var peak_accel:=.0
	var over_ground:=.0
	var clip:=.0
	var air:=0
	var travel:=.0
	var support:=0.
	var active:=0.
	for i in int(rate*4.88):
		var t:=i*dt
		var dir:=Vector3.BACK
		if speed=="turn":
			if t>=1.24:dir=-dir
			if t>=3.01:dir=Vector3.RIGHT
		if speed=="bend":dir=dir.rotated(Vector3.UP,.82*(t-.37))
		var amount:=2.89 if speed=="run" else 1.76
		if t<.37 or t>4.14:amount=0.
		actor.walk(dir*amount,dt,LIMIT,t)
		var slip:=INF
		var low:=INF
		for j in 4:
			var pt: Vector3=actor.feet.mark(j/2,j%2==0)
			low=minf(low,pt.y)
			if i==0:old.append(pt)
			elif maxf(pt.y,old[j].y)<.012:
				var off:=pt-old[j]
				slip=minf(slip,Vector2(off.x,off.z).length()*rate)
			old[j]=pt
		if i>0:
			var distance:=prior.distance_to(actor.position)
			active+=distance
			if is_finite(slip):
				support+=distance
				travel+=slip*dt
				if t<1.12:first.append(slip)
				elif t>4.15:stationary.append(slip)
				else:mid.append(slip)
			if low>.013:air+=1
			clip=maxf(clip,-low)
			over_ground=maxf(over_ground,low)
		var v: Vector3=(actor.eye_position()-prior_eye)*rate
		if i>1:
			var accel:=v.distance_to(v_prior)*rate
			eye_speeds.append(accel)
			peak_accel=maxf(peak_accel,accel)
		prior_eye=actor.eye_position()
		v_prior=v
		prior=actor.position
		for k in 2:
			var knee: Quaternion=actor.rig.get_bone_pose_rotation(actor.feet.legs[k][1])
			if i>0:knee_speeds.append(knee.angle_to(old_knees[k])*rate)
			old_knees[k]=knee
	actor.free()
	var final: Array=[id,speed,rate,phase,blend,active,support,travel,clip,over_ground,air*dt,peak_accel]
	for row in [first,mid,stationary,eye_speeds,knee_speeds]:
		row.sort()
		final.append(row[int(.95*row.size())] if row.size()>0 else .0)
		final.append(row[-1] if row.size()>0 else .0)
	output.store_line(JSON.stringify(final))
