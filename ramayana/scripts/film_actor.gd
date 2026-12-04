extends Node3D

var rig: Skeleton3D
var bends:=preload("res://scripts/bend_rig.gd").new()
var trimmings:=preload("res://scripts/court_trimmings.gd").new()
var travel_kit:=preload("res://scripts/travel_kit.gd").new()
var player: AnimationPlayer
var portrait: MeshInstance3D
var face_acting:=preload("res://scripts/face_performance.gd").new()
var carried: Node3D
var palms:=Vector2i(-1,-1)
var take:=""
var actor:=""
var main_subject:=true
var gesture_time:=0.
var paired_time:=false

func dress(identity: String,body: PackedScene,head: PackedScene,albedo: Texture2D,normal: Texture2D,library: AnimationLibrary) -> void:
	actor=identity
	var body_node:=body.instantiate()
	add_child(body_node)
	rig=body_node.find_children("*","Skeleton3D",true,false)[0]
	bends.bind(rig)
	trimmings.bind(rig)
	travel_kit.bind(rig)
	for piece: MeshInstance3D in body_node.find_children("*","MeshInstance3D",true,false):
		piece.lod_bias=8.
		for i in piece.mesh.get_surface_count():
			var material:=piece.mesh.surface_get_material(i) as StandardMaterial3D
			if material and piece.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_COLOR: material.vertex_color_use_as_albedo=true
	var socket:=BoneAttachment3D.new()
	socket.bone_name="Head"
	rig.add_child(socket)
	var face:=head.instantiate() as Node3D
	socket.add_child(face)
	face.basis=rig.get_bone_global_rest(rig.find_bone("Head")).basis.inverse()
	portrait=face.find_children("*","MeshInstance3D",true,false)[0]
	var skin:=StandardMaterial3D.new()
	skin.albedo_texture=albedo
	skin.albedo_color=Color(.99,.975,.96)
	skin.normal_enabled=true
	skin.normal_texture=normal
	skin.normal_scale=.32
	skin.roughness=.79
	portrait.material_override=skin
	portrait.lod_bias=8.
	face_acting.bind(rig,portrait,identity)
	player=AnimationPlayer.new()
	rig.get_parent().add_child(player)
	player.root_node=player.get_path_to(rig.get_parent())
	player.add_animation_library("",library)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if identity in ["sita","kaikeyi"]: scale=Vector3.ONE*(.934 if identity=="sita" else .951)
	elif identity=="vishvamitra": scale=Vector3.ONE*.971

func carry(prop: PackedScene) -> void:
	if carried:
		carried.visible=prop!=null
		return
	if not prop: return
	carried=prop.instantiate()
	add_child(carried)
	palms=Vector2i(rig.find_bone("hand_l"),rig.find_bone("hand_r"))

func place_sandals() -> void:
	var l:=to_local(rig.to_global(rig.get_bone_global_pose(palms.x)*Vector3(0.,.073,.016)))
	var r:=to_local(rig.to_global(rig.get_bone_global_pose(palms.y)*Vector3(0.,.084,.018)))
	var across:=(l-r).normalized()
	var forward:=across.cross(Vector3.UP).normalized()
	carried.transform=Transform3D(Basis(across,forward.cross(across),forward),(l+r)*.5+Vector3.UP*.040)

func play(clip: String,primary: bool,phase: float) -> void:
	main_subject=primary
	face_acting.cue()
	trimmings.reset()
	travel_kit.reset()
	take=clip
	paired_time=clip.begins_with("chapter/") or clip.begins_with("shelter/")
	gesture_time=0.
	player.play(clip,0. if paired_time else .13)
	player.advance(0. if paired_time else .13)
	if clip in ["Breathe","Walk","Speak","Listen"]: player.seek(phase,true)

func step(delta: float,clock: float,line_time: float,voice: Dictionary,expression: String,_look_sign: float,pair_clock: float=-1.,focus:=Vector3.INF) -> void:
	gesture_time+=delta
	if not paired_time and take not in ["Breathe","Speak","Listen","Walk","BearSandals"] and gesture_time>4.5:
		take="Speak" if main_subject else "Breathe"
		player.play(take,.26)
	if paired_time:
		player.seek(minf(pair_clock,player.current_animation_length-.0001),true)
	else:
		player.advance(delta*(.94 if actor in ["vishvamitra","dasharatha"] else 1.))
	bends.sample()
	if carried and carried.visible: place_sandals()
	face_acting.speak(delta,clock,line_time,voice,expression,main_subject)
	face_acting.look_at_mark(focus,delta,.40 if paired_time else .69,expression,clock,main_subject)
	trimmings.sample(delta)
	travel_kit.sample(delta)
