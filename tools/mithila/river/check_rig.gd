extends SceneTree

const ACTOR = preload("res://mithila/space/performer.gd")
const ASSETS = preload("res://mithila/space/assets.gd")
const ROAD_BOUNDS := Rect2(-12., -12., 24., 24.)

var body: Array
var binds: Array[Transform3D] = []
var bones := PackedInt32Array()
var neck: Array[Vector2i] = []
var shoulder: Array[Vector2i] = []
var jaw_positions := PackedVector3Array()
var worst_neck := 0.
var worst_shoulder := 0.
var worst_expression_seam := 0.
var samples := 0
var smallest_eye_shift := 1.
var max_silk_angle := 0.
var max_turn_sway := 0.
var settled_silk := 0.
var interrupted_drop := 0.
var jog_elbow_drop := INF
var jog_loop_gap := 0.
var jog_wrist_speed := 0.

func _initialize() -> void:
	call_deferred("check")

func collect(actor) -> void:
	var piece: MeshInstance3D
	for candidate: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if not candidate.skin: continue
		for i in candidate.mesh.get_surface_count():
			if candidate.mesh.surface_get_material(i).resource_name=="Skin":
				piece=candidate
				break
		if piece: break
	for i in piece.mesh.get_surface_count():
		if piece.mesh.surface_get_material(i).resource_name=="Skin":
			body=piece.mesh.surface_get_arrays(i)
			break
	for i in piece.skin.get_bind_count():
		binds.append(piece.skin.get_bind_pose(i))
		bones.append(actor.rig.find_bone(piece.skin.get_bind_name(i)))
	var verts: PackedVector3Array=body[Mesh.ARRAY_VERTEX]
	# Find the open topological boundary after welding UV duplicates.
	# The portrait need not sit at the bottom of a texture page.
	var faces:PackedInt32Array=body[Mesh.ARRAY_INDEX]
	var representative:Dictionary={}
	var ids:=PackedInt32Array()
	var edge_counts:Dictionary={}
	var ring:Dictionary={}
	for vertex in verts:
		var key:=Vector3i((vertex*100000.).round())
		if not representative.has(key):representative[key]=representative.size()
		ids.append(representative[key])
	for i in range(0,faces.size(),3):
		if maxf(verts[faces[i]].y,maxf(verts[faces[i+1]].y,verts[faces[i+2]].y))<1.57:continue
		for k in 3:
			var u:=ids[faces[i+k]]
			var w:=ids[faces[i+(k+1)%3]]
			var edge:=Vector2i(mini(u,w),maxi(u,w))
			edge_counts[edge]=int(edge_counts.get(edge,0))+1
	for edge:Vector2i in edge_counts:
		if edge_counts[edge]==1:
			ring[edge.x]=true
			ring[edge.y]=true
	jaw_positions=actor.portrait.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var seen: Dictionary={}
	for i in verts.size():
		var v:=verts[i]
		if v.y>1.58 and ring.has(ids[i]):
			var local:Vector3=v-actor.rig.get_bone_global_rest(actor.head_index).origin
			var best: int=0
			for j in jaw_positions.size():
				if local.distance_squared_to(jaw_positions[j])<local.distance_squared_to(jaw_positions[best]):
					best=j
			neck.append(Vector2i(i,best))
		if v.y>1.16 and v.y<1.55 and absf(v.x)>.115 and absf(v.x)<.64:
			var key:=Vector3i((v*100000.).round())
			if seen.has(key):
				shoulder.append(Vector2i(seen[key],i))
			else:
				seen[key]=i
	# A talking or blinking face must leave the sewn collar edge in the same place.
	var shapes: Array=actor.portrait.mesh.surface_get_blend_shape_arrays(0)
	for shape: Array in shapes:
		var values: PackedVector3Array=shape[Mesh.ARRAY_VERTEX]
		for pair in neck:
			var offset:=values[pair.y]
			if actor.portrait.mesh.get_blend_shape_mode()==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
				offset-=jaw_positions[pair.y]
			worst_expression_seam=maxf(worst_expression_seam,offset.length())

func check_eye_directions(actor) -> void:
	var mesh: ArrayMesh=actor.portrait.mesh
	var uv: PackedVector2Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var shapes:=mesh.surface_get_blend_shape_arrays(0)
	for label: String in ["LookLeft","LookRight","LookUp","LookDown"]:
		var index: int=actor.portrait.find_blend_shape_by_name(label)
		var moved: PackedVector3Array=shapes[index][Mesh.ARRAY_VERTEX]
		var axis: Vector3={"LookLeft":Vector3.RIGHT,"LookRight":Vector3.LEFT,"LookUp":Vector3.UP,"LookDown":Vector3.DOWN}[label]
		var total:=0.
		var count:=0
		for i in moved.size():
			if (uv[i]-Vector2(.2635,.932)).length()>.024 or jaw_positions[i].y<.075: continue
			var delta:=moved[i]
			if mesh.get_blend_shape_mode()==Mesh.BLEND_SHAPE_MODE_NORMALIZED: delta-=jaw_positions[i]
			total+=delta.dot(axis)
			count+=1
		smallest_eye_shift=minf(smallest_eye_shift,total/maxf(1.,count))


func check_jog(actor) -> void:
	# Sample the whole cycle. The runner's elbows should stay beneath his shoulders
	# and neither wrist should jump between the final frame and the first footfall.
	var take: Animation=actor.player.get_animation(actor.jog_clip)
	var interval:=take.length/64.
	var start: Array[Vector3]=[]
	var previous: Array[Vector3]=[]
	for k in range(65):
		actor.pose(actor.jog_clip,k*interval,0.)
		actor.finish_pose(interval,k*interval,{},0.,"warm",Vector3.INF)
		for side in 2:
			var label: String=["l","r"][side]
			var shoulder: Vector3=actor.rig.get_bone_global_pose(actor.rig.find_bone("upperarm_"+label)).origin
			var elbow: Vector3=actor.rig.get_bone_global_pose(actor.rig.find_bone("lowerarm_"+label)).origin
			var wrist: Vector3=actor.rig.get_bone_global_pose(actor.rig.find_bone("hand_"+label)).origin
			jog_elbow_drop=minf(jog_elbow_drop,shoulder.y-elbow.y)
			if k==0:
				start.append(wrist)
				previous.append(wrist)
			else:
				jog_wrist_speed=maxf(jog_wrist_speed,wrist.distance_to(previous[side])/interval)
				previous[side]=wrist
			if k==64: jog_loop_gap=maxf(jog_loop_gap,wrist.distance_to(start[side]))

func skinned(index: int, matrices: Array[Transform3D]) -> Vector3:
	var v: Vector3=body[Mesh.ARRAY_VERTEX][index]
	var result:=Vector3.ZERO
	for k in 4:
		var weight: float=body[Mesh.ARRAY_WEIGHTS][index*4+k]
		if weight>0.:
			result+=(matrices[body[Mesh.ARRAY_BONES][index*4+k]]*v)*weight
	return result

func measure(actor) -> void:
	var matrices: Array[Transform3D]=[]
	for i in binds.size():
		matrices.append(actor.rig.get_bone_global_pose(bones[i])*binds[i])
	for pair in neck:
		var p: Vector3=actor.rig.to_global(skinned(pair.x,matrices))
		var q: Vector3=actor.portrait.to_global(jaw_positions[pair.y])
		worst_neck=maxf(worst_neck,p.distance_to(q))
	for pair in shoulder:
		worst_shoulder=maxf(worst_shoulder,skinned(pair.x,matrices).distance_to(skinned(pair.y,matrices)))
	samples+=1

func check() -> void:
	# Each brother keeps one fitted body and face across the whole chapter.
	var role:="lakshmana" if OS.get_cmdline_user_args().has("lakshmana") else "rama"
	var spoken:=0 if role=="lakshmana" else 2
	var equipment:=ASSETS.files(role,"road")
	for location in ASSETS.CAST:
		if not ASSETS.CAST[location].has(role):continue
		if ASSETS.files(role,location)!=equipment or equipment[0].get_file()!="promise-"+role+".glb":
			push_error(role+" continuity failed at "+location)
			quit(1)
			return
	for area in ASSETS.QUARTERS:
		var required:=ASSETS.walk_assets(area)
		for path in equipment:
			if not required.has(path):
				push_error("Missing "+path+" in "+area)
				quit(1)
				return
	var cache: Dictionary={}
	for path in ASSETS.files(role,"road")+[ASSETS.DIALOGUE,ASSETS.MOTION,ASSETS.ROAD_QUESTION,ASSETS.ROAD_STRIDE]:
		cache[path]=load(path)
	var speech: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))["road-"+str(spoken)]
	var moving_clips: Dictionary={}
	var shapes_played: Dictionary={}
	var cycle_actor=ACTOR.new()
	root.add_child(cycle_actor)
	cycle_actor.assemble(role,"road",cache)
	check_jog(cycle_actor)
	cycle_actor.free()
	for fps in [30,60]:
		var actor=ACTOR.new()
		root.add_child(actor)
		actor.assemble(role,"road",cache)
		if neck.is_empty():
			collect(actor)
			check_eye_directions(actor)
		var dt:=1./float(fps)
		for step in int(6*fps):
			var t:=float(step)*dt
			var wish:=Vector3.ZERO
			if t>.28 and t<1.56: wish=Vector3(0.,0.,1.70)
			elif t>=1.56 and t<1.94: wish=Vector3(.8,0.,3.2)
			elif t>=1.94 and t<2.55: wish=Vector3(.84,0.,5.43)
			elif t>=3.11 and t<4.44: wish=Vector3(0.,0.,-1.62)
			var speaking:=t>.62 and t<(1.64 if fps==30 else 3.21)
			var before: float=actor.river_motion.gesture_weight
			actor.spoken_line=spoken if speaking else -1
			actor.walk(wish,dt,ROAD_BOUNDS,t,speech if speaking else {},t-.62,Vector3(1.3,1.55,3.9))
			moving_clips[actor.motion]=true
			if not speaking and before>.001:
				interrupted_drop=maxf(interrupted_drop,before-actor.river_motion.gesture_weight)
			# The brothers steer continuously through a turn. The elder
			# still uses a fixed-length pivot take with a planted staff.
			if actor.pivot_span>0. or absf(actor.yaw_speed)>.85:
				if actor.curls:
					for joint:int in actor.curls.joints:
						var origin:Quaternion=actor.rig.get_bone_rest(joint).basis.get_rotation_quaternion()
						max_turn_sway=maxf(max_turn_sway,origin.angle_to(actor.rig.get_bone_pose_rotation(joint)))
				else:
					for angle:Vector2 in actor.trimmings.angles:
						max_turn_sway=maxf(max_turn_sway,absf(angle.x))
			for k in actor.river_motion.silk.size():
				var i: int=actor.river_motion.silk[k]
				var theta: float=actor.rig.get_bone_pose_rotation(i).angle_to(actor.river_motion.silk_rest[k])
				max_silk_angle=maxf(max_silk_angle,theta)
				if t>5.82: settled_silk=maxf(settled_silk,theta)
			for j in actor.portrait.get_blend_shape_count():
				if actor.portrait.get_blend_shape_value(j)>.10:
					shapes_played[actor.portrait.mesh.get_blend_shape_name(j)]=true
			if step%maxi(1,roundi(fps/15.))==0:
				await process_frame
				measure(actor)
		actor.free()
	var metrics: Dictionary={"samples":samples,"collar_vertices":neck.size(),"shoulder_seams":shoulder.size(),
		"neck_mm":1000.*worst_neck,"shoulder_mm":1000.*worst_shoulder,"facial_seam_mm":1000.*worst_expression_seam,
		"pivot_hair_degrees":rad_to_deg(max_turn_sway),"gaze_shift_mm":1000.*smallest_eye_shift,"silk_peak_degrees":rad_to_deg(max_silk_angle),
		"silk_settled_degrees":rad_to_deg(settled_silk),"largest_release_step":interrupted_drop,
		"jog_elbow_clearance_m":jog_elbow_drop,"jog_wrist_speed_mps":jog_wrist_speed,"jog_loop_gap_mm":1000.*jog_loop_gap,
		"takes":moving_clips.keys(),"active_face_shapes":shapes_played.keys()}
	print("ROAD_"+role.to_upper()+"_RIG ",JSON.stringify(metrics))
	if neck.size()<18 or shoulder.size()<10 or samples<130 or moving_clips.size()<4 or shapes_played.size()<5 or worst_neck>.0005 or worst_shoulder>.0005 or worst_expression_seam>.0003 or smallest_eye_shift<.001 or max_turn_sway<.009 or max_silk_angle<.003 or settled_silk>.028 or interrupted_drop>.201 or jog_elbow_drop<.155 or jog_loop_gap>.004 or jog_wrist_speed>3.5:
		push_error("The road rig failed its moving seam or performance check")
		quit(1)
		return
	quit()
