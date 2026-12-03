extends Node3D

var rig: Skeleton3D
var player: AnimationPlayer
var portrait: MeshInstance3D
var shapes: Dictionary={}
var active_mouth: Array[int]=[]
var blink_offset:=0.
var carried: Node3D
var palms:=Vector2i(-1,-1)
var take:=""
var actor:=""
var main_subject:=true
var gesture_time:=0.

func dress(identity: String,body: PackedScene,head: PackedScene,albedo: Texture2D,normal: Texture2D,library: AnimationLibrary) -> void:
	actor=identity
	var body_node:=body.instantiate()
	add_child(body_node)
	rig=body_node.find_children("*","Skeleton3D",true,false)[0]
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
	skin.albedo_color=Color(.96,.90,.85)
	skin.normal_enabled=true
	skin.normal_texture=normal
	skin.normal_scale=.32
	skin.roughness=.79
	portrait.material_override=skin
	portrait.lod_bias=8.
	for i in portrait.get_blend_shape_count(): shapes[str(portrait.mesh.get_blend_shape_name(i))]=i
	player=AnimationPlayer.new()
	rig.get_parent().add_child(player)
	player.root_node=player.get_path_to(rig.get_parent())
	player.add_animation_library("",library)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	blink_offset=fmod(absf(float(identity.hash()))*.0091,3.79)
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
	take=clip
	gesture_time=0.
	player.play(clip,.13)
	player.advance(.13)
	if clip in ["Breathe","Walk","Speak","Listen"]: player.seek(phase,true)

func set_expression(label: String,value: float) -> void:
	if shapes.has(label): portrait.set_blend_shape_value(shapes[label],value)

func step(delta: float,clock: float,line_time: float,voice: Dictionary,expression: String,look_sign: float) -> void:
	gesture_time+=delta
	if take not in ["Breathe","Speak","Listen","Walk","BearSandals"] and gesture_time>4.5:
		take="Speak" if main_subject else "Breathe"
		player.play(take,.26)
	player.advance(delta*(.94 if actor in ["vishvamitra","dasharatha"] else 1.))
	if carried and carried.visible: place_sandals()
	var blink:=fposmod(clock+blink_offset,4.03)
	var eye_close:=sin(PI*blink/.156) if blink<.156 else .0
	if expression=="alarm" and line_time<.55: eye_close*=.25
	set_expression("Blink",eye_close)
	set_expression("Focus",.40 if expression=="alarm" else (.17 if expression=="resolve" else .05))
	set_expression("Concern",.37 if expression=="alarm" else .12)
	set_expression("Smile",.19 if expression=="tender" else .0)
	var eyes:=.22 if main_subject else .28
	var tracking:=eyes*clampf(.7+.23*sin(clock*1.45+blink_offset)+.12*sin(clock*3.07),0.,1.)
	set_expression("LookLeft",tracking if look_sign>0. else .0)
	set_expression("LookRight",tracking if look_sign<0. else .0)
	var mouth: Array=voice.get("mouth",[])
	var m:=floori(line_time*24.)
	var amplitude:=float(mouth[m])/255. if main_subject and m>=0 and m<mouth.size() else 0.
	var weight_now: Dictionary={}
	var keys: Array=voice.get("shapes",[])
	if main_subject and amplitude>.005:
		var now:=line_time*1000.
		for i in range(0,keys.size(),3):
			var start:=float(keys[i]); var end:=float(keys[i+1])
			if start>now+65.: break
			if end<now-60.: continue
			var index: int=int(keys[i+2])
			var value:=smoothstep(start-65.,start+18.,now)*(1.-smoothstep(end-22.,end+60.,now))
			if value>.003 and index>0:
				weight_now[index]=maxf(weight_now.get(index,0.),value)
	for index in active_mouth:
		if not weight_now.has(index): set_expression("Mouth%02d"%index,0.)
	active_mouth.clear()
	for index: int in weight_now:
		active_mouth.append(index)
		set_expression("Mouth%02d"%index,weight_now[index]*clampf(.33+.50*amplitude,0.,.82))
	set_expression("Breath",(.025+.028*sin(clock*1.8+blink_offset))+(.29*amplitude if keys.is_empty() else .072*amplitude))