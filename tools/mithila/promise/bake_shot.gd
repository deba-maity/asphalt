extends SceneTree

# Bake the wrist targets into the existing shot. Keep the original legs,
# finger keys and torso twist. Forearms clear the chest of the fitted rig.
const HAND:=preload("res://scripts/chapter_hand.gd")
var rig:Skeleton3D
var player:AnimationPlayer

func _initialize() -> void:
	call_deferred("bake")

func turn(bone:int,desired:Basis) -> void:
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(bone)).basis
	rig.set_bone_pose_rotation(bone,(parent.inverse()*desired).orthonormalized().get_rotation_quaternion())

func reach(side:String,point:Vector3,pole:Vector3,palm:Basis) -> void:
	var a:=rig.find_bone("upperarm_"+side)
	var b:=rig.find_bone("lowerarm_"+side)
	var c:=rig.find_bone("hand_"+side)
	var upper:=rig.get_bone_global_pose(a)
	var lower:=rig.get_bone_global_pose(b)
	var wrist:=rig.get_bone_global_pose(c)
	var arm:=lower.origin-upper.origin
	var fore:=wrist.origin-lower.origin
	var ray:=point-upper.origin
	var d:=clampf(ray.length(),absf(arm.length()-fore.length())+.001,arm.length()+fore.length()-.003)
	var axis:=ray.normalized()
	var along:=(arm.length_squared()-fore.length_squared()+d*d)/(2.*d)
	var height:=sqrt(maxf(0.,arm.length_squared()-along*along))
	var elbow:=axis*along+pole.slide(axis).normalized()*height
	var distal:=axis*d-elbow
	turn(a,Basis(Quaternion(arm.normalized(),elbow.normalized()))*upper.basis)
	turn(b,Basis(Quaternion(fore.normalized(),distal.normalized()))*lower.basis)
	turn(c,palm)

func bake() -> void:
	var clips:AnimationLibrary=load("res://actors/chapter_motion.res")
	var body:Node3D=load("res://mithila/space/art/promise-rama.glb").instantiate()
	root.add_child(body)
	rig=body.find_children("*","Skeleton3D",true,false)[0]
	player=AnimationPlayer.new()
	rig.get_parent().add_child(player)
	player.root_node=player.get_path_to(rig.get_parent())
	player.add_animation_library("",clips)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("ForestShot",0.)
	var original:=clips.get_animation("ForestShot")
	var draw:=Animation.new()
	draw.length=original.length
	var tracks:Dictionary={}
	for i in original.get_track_count():
		var path:=original.track_get_path(i)
		if original.track_get_type(i)==Animation.TYPE_ROTATION_3D and path.get_subname_count()==1 and str(path.get_subname(0)) in ["upperarm_l","lowerarm_l","hand_l","upperarm_r","lowerarm_r","hand_r"]:
			var index:=draw.add_track(Animation.TYPE_ROTATION_3D)
			draw.track_set_path(index,path)
			tracks[rig.find_bone(path.get_subname(0))]=index
		else:
			original.copy_track(i,draw)
	assert(tracks.size()==6)
	for frame in range(240):
		var t:=minf(draw.length,frame/90.)
		player.seek(t,true)
		var pull:=smoothstep(.89,1.68,t)
		var snap:=smoothstep(1.75,1.94,t)
		var rest:=smoothstep(1.96,2.61,t)
		var hold:=pull*(1.-rest)
		var cant:=HAND.field_cant(.65+.35*hold)
		var left:=HAND.on_handle(cant)
		var grip:=Vector3(-.144,1.218,.539).lerp(Vector3(-.136,1.446,.732),hold)
		grip.y+=.013*snap*(1.-rest)
		reach("l",grip-left*HAND.marker(HAND.FIELD_RADIUS),Vector3(.79,-.68,0),left)
		var right:=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN).rotated(Vector3.UP,-.24)
		var nock:=Vector3(-.181,1.303,.346).lerp(Vector3(-.148,1.495,.156),pull)
		nock+=Vector3(-.062,.012,-.103)*snap
		nock=nock.lerp(Vector3(-.276,1.16,.094),rest)
		reach("r",nock-right*Vector3(0,.084,.018),Vector3(-.97,.44,-.58),right)
		for joint:int in tracks:
			draw.rotation_track_insert_key(tracks[joint],t,rig.get_bone_pose_rotation(joint))
		if t>=draw.length:break
	var shot:=AnimationLibrary.new()
	shot.add_animation("Shoot",draw)
	quit(ResourceSaver.save(shot,"res://mithila/space/archery.res",ResourceSaver.FLAG_COMPRESS))
