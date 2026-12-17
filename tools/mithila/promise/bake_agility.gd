extends SceneTree
# Generate in-place movement on Rama's fitted skeleton. Travel and collision
# belong to the controller. Both archers share the same bone lengths.
const STRIDE:=3.36
const STANCE:=.245
const FOLD:=.94
var rig:Skeleton3D
var source:AnimationPlayer
var feet:=preload("res://mithila/space/footwork.gd").new()
var player:=AnimationLibrary.new()

func _initialize() -> void: call_deferred("build")

func index(key:String)->int: return rig.find_bone(key)
func bone(key:String)->Transform3D: return rig.get_bone_global_pose(index(key))
func rest(key:String)->Transform3D: return rig.get_bone_global_rest(index(key))

func turn(key:String,frame:Basis)->void:
	var i:=index(key)
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i))
	rig.set_bone_pose_rotation(i,(parent.basis.inverse()*frame).orthonormalized().get_rotation_quaternion())

func shift(delta:Vector3)->void:
	var i:=index("pelvis")
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i))
	rig.set_bone_pose_position(i,rig.get_bone_pose_position(i)+parent.basis.inverse()*delta)

func point(key:String,child:String,dir:Vector3)->void:
	var initial:=rest(key)
	var ray:=initial.origin.direction_to(rest(child).origin)
	turn(key,Basis(Quaternion(ray,dir.normalized()))*initial.basis)

func leg(side:String,ankle:Vector3,pole:Vector3)->void:
	var a:="thigh_"+side
	var b:="calf_"+side
	var c:="foot_"+side
	var ray:=ankle-bone(a).origin
	var axis:=ray.normalized()
	var u:=rest(a).origin.distance_to(rest(b).origin)
	var v:=rest(c).origin.distance_to(rest(b).origin)
	var length:=clampf(ray.length(),absf(u-v)+.002,u+v-.002)
	var reach:=(u*u-v*v+length*length)/(2.*length)
	var knee:=axis*reach+pole.slide(axis).normalized()*sqrt(maxf(0.,u*u-reach*reach))
	point(a,b,knee)
	point(b,c,length*axis-knee)

func jog(phase:float)->void:
	source.seek(phase*.86,true)
	# Absorb weight at mid stance, then extend into a short flight.
	var wave:=cos(TAU*phase)
	var flight:=.5-.5*cos(2.*TAU*(phase-.123))
	shift(Vector3(.012*sin(TAU*phase),.883+.068*flight,-.01)-bone("pelvis").origin)
	turn("pelvis",Basis(Vector3.UP,-.105*wave)*rest("pelvis").basis)
	for i in 5:
		var key:String=["spine_01","spine_02","spine_03","neck_01","Head"][i]
		var pitch:float=[.206,.279,.321,.228,.066][i]
		var twist:float=[.012,.086,.148,.076,.024][i]
		turn(key,Basis(Vector3.UP,twist*wave)*Basis(Vector3.RIGHT,pitch)*rest(key).basis)
	for i in 2:
		var side:String=["l","r"][i]
		var sign_x:=1. if i==0 else -1.
		var p:=fposmod(phase-.5*i,1.)
		var foot:="foot_"+side
		var angle:float
		var toe:Vector3
		if p<STANCE:
			angle=lerpf(-.24,.78,smoothstep(.055,STANCE+.029,p))
			toe=Vector3(.084*sign_x,.007,.438-STRIDE*p)
		else:
			var s:=(p-STANCE)/(1.-STANCE)
			# Heel lifts under the hamstrings before the knee travels
			# forward. Match toe velocity on both sides of ground contact.
			angle=.743+.59*sin(PI*minf(s/.55,1.))-1.01*smoothstep(.26,.84,s)
			var back:=.438-STRIDE*STANCE
			var z:=lerpf(back,.438,smoothstep(.126,.97,s))
			z-=STRIDE*(1.-STANCE)*s*(1.-s)*(1.-2.*s)*.69
			var high:=(.33+.083*smoothstep(.48,.78,s))*pow(sin(PI*s),1.46)*(1.31-.72*s)
			toe=Vector3(sign_x*(.084+.038*sin(s*PI)),.007+high,z)
		var rot:=Basis(Vector3.RIGHT,angle)
		var local:=rest("ball_"+side)*Vector3(.011429*sign_x,.067844,-.020277)-rest(foot).origin
		var ankle:=toe-rot*local
		leg(side,ankle,Vector3(.086*sign_x,0,1))
		turn(foot,rot*rest(foot).basis)
		rig.set_bone_pose_rotation(index("ball_"+side),rig.get_bone_rest(index("ball_"+side)).basis.get_rotation_quaternion())
		# Drive the elbow back and bring the opposite fist to the lower ribs.
		var swing:=-cos(TAU*(p+.04))
		var upper:=-.223+.854*swing
		var lower:=upper+1.57+.25*swing
		var u:=Vector3(sign_x*.22,-cos(upper),sin(upper))
		var v:=Vector3(-sign_x*(.135+.15*maxf(0.,swing)),-cos(lower),sin(lower))
		var hand:="hand_"+side
		var wrist:=bone(hand).basis
		var fore:=bone(hand).origin-bone("lowerarm_"+side).origin
		point("upperarm_"+side,"lowerarm_"+side,u)
		point("lowerarm_"+side,hand,v)
		turn(hand,Basis(Quaternion(fore.normalized(),v.normalized()))*wrist)

func axis_angle(key:String,angle:float,base:Basis)->void:
	turn(key,base*Basis(Vector3.RIGHT,angle)*rest(key).basis)

func roll(p:float)->void:
	source.seek(.16,true)
	# Load the legs, reach down, tuck the chin and cross one shoulder,
	# then come up onto staggered feet. Roll off the side opposite the quiver.
	var tuck:=smoothstep(.0,.24,p)*(1.-smoothstep(.67,1.,p))
	var fold:=smoothstep(.0,.29,p)*(1.-smoothstep(.65,1.,p))
	var angle:=TAU*smoothstep(.135,.844,p)
	var side:=sin(PI*smoothstep(.14,.8,p))
	var base:=Basis(Vector3.BACK,-.57*side)*Basis(Vector3.RIGHT,angle)
	shift(Vector3(.096*side,1.,0.)-bone("pelvis").origin)
	axis_angle("pelvis",.14*tuck,base)
	for i in 5:
		var key:String=["spine_01","spine_02","spine_03","neck_01","Head"][i]
		var bend:float=[.48,.85,1.16,1.49,1.84][i]
		axis_angle(key,.105+bend*tuck,base)
	for i in 2:
		var tag:String=["l","r"][i]
		var sign_x:=1. if i==0 else -1.
		var offset:=sign_x*(.24+.094*sin(TAU*p))
		var thigh:=-.36+offset-1.70*fold
		var knee:=.625+2.03*fold
		var toe:=.035+.42*fold+.28*offset
		axis_angle("thigh_"+tag,thigh,base)
		axis_angle("calf_"+tag,thigh+knee,base)
		axis_angle("foot_"+tag,toe,base)
		rig.set_bone_pose_rotation(index("ball_"+tag),rig.get_bone_rest(index("ball_"+tag)).basis.get_rotation_quaternion())
		var reach:=smoothstep(0.,.193,p)*(1.-smoothstep(.265,.422,p))
		var opening:=smoothstep(.68,.8,p)*(1.-smoothstep(.8,.96,p))
		var swing:=.36*sign_x+tuck*.56+reach*(.64-.32*sign_x)-opening*.62
		var upper:=base*Vector3(sign_x*(.34+.17*fold),-cos(swing),sin(swing))
		var lower:=base*Vector3(-sign_x*(.09+.32*fold),-cos(swing+1.02),sin(swing+1.02))
		var wrist:="hand_"+tag
		var old:=bone(wrist).basis
		var fore:=bone(wrist).origin-bone("lowerarm_"+tag).origin
		point("upperarm_"+tag,"lowerarm_"+tag,upper)
		point("lowerarm_"+tag,wrist,lower)
		turn(wrist,base*Basis(Quaternion(fore.normalized(),(base.inverse()*lower).normalized()))*old)
	var low:=INF
	for i in 2:
		var tag:String=["l","r"][i]
		low=minf(low,minf(feet.mark(i,true).y,feet.mark(i,false).y))
		for pair in [["calf_",.081],["upperarm_",.115],["lowerarm_",.062],["hand_",.062],["foot_",.083]]:
			low=minf(low,bone(pair[0]+tag).origin.y-float(pair[1]))
	for pair in [["Head",.172],["spine_03",.186],["spine_02",.17],["pelvis",.162]]:
		low=minf(low,bone(pair[0]).origin.y-float(pair[1]))
	shift(Vector3.UP*(.006-low))

func bake(name:String,duration:float,looped:bool)->void:
	var clip:=Animation.new()
	clip.length=duration
	if looped:clip.loop_mode=Animation.LOOP_LINEAR
	var tracks:={}
	for i in rig.get_bone_count():
		var key:=str(rig.get_bone_name(i))
		if key.begins_with("Bend") or key.begins_with("Road") or key.begins_with("Travel"):continue
		var t:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(t,NodePath("Skeleton3D:"+key))
		tracks[i]=t
	var root_track:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(root_track,NodePath("Skeleton3D:pelvis"))
	var frames:=72 if looped else 96
	var origins:=PackedVector3Array()
	for k in frames+1:
		var p:=float(k)/frames
		if looped:jog(fposmod(p,1.))
		else:roll(p)
		for id:int in tracks:
			clip.rotation_track_insert_key(tracks[id],duration*p,rig.get_bone_pose_rotation(id))
		origins.append(rig.get_bone_pose_position(index("pelvis")))
	# Filter the sharp changes of support between palm, shoulder, back
	# and hip. Never lower the body through a ground contact.
	for k in frames+1:
		var origin:=origins[k]
		if not looped:
			var support:=0.
			for j in range(-5,6):
				support+=origins[clampi(k+j,0,frames)].z*(6-abs(j))/36.
			origin.z=maxf(origin.z,support)
		clip.position_track_insert_key(root_track,duration*k/frames,origin)
	# Keep the sampled contacts. Curve reduction can flatten the hip drop.
	player.add_animation(name,clip)

func build()->void:
	var model=load("res://mithila/space/art/promise-rama.glb").instantiate()
	root.add_child(model)
	rig=model.find_children("*","Skeleton3D",true,false)[0]
	feet.bind(rig)
	source=AnimationPlayer.new()
	rig.get_parent().add_child(source)
	source.root_node=source.get_path_to(rig.get_parent())
	source.add_animation_library("",load("res://mithila/space/art/road-rama-stride.res"))
	source.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	source.play("Jog",0.)
	bake("Sprint",.61,true)
	bake("Roll",FOLD,false)
	var path:=OS.get_cmdline_user_args()[0]
	var error:=ResourceSaver.save(player,path,ResourceSaver.FLAG_COMPRESS)
	print("Agility ",error_string(error))
	quit(error)
