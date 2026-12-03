extends Node3D

const BODY := preload("res://actors/rama.glb")
const PORTRAIT := preload("res://actors/portrait.glb")
const MOTION := preload("res://actors/archer_motion.res")
const SKIN := preload("res://actors/portrait-skin.webp")
const NORMAL := preload("res://actors/portrait-skin-normal.webp")
const BOW := preload("res://scripts/bow.gd")
const LEFT := Vector3(0,.073,.016)
const RIGHT := Vector3(0,.084,.018)
const FULL_DRAW := 1.62
const RELEASE := 1.76
var attention:=preload("res://scripts/attention.gd").new()
var rig: Skeleton3D
var player: AnimationPlayer
var portrait: MeshInstance3D
var garment: MeshInstance3D
var draw_form:=-1
var bow
var left := -1
var right := -1
var pointer_finger := -1
var quiver_joint := -1
var quiver_socket := Vector3.ZERO
var face_clock := 0.
var ritual := false
var shot := ""
var action_time := 0.
var draw_fraction := 0.
var expression := 0.
var face_visible := true
var distance_walked := 0.
var stride:=preload("res://scripts/stride.gd").new()
var gait := "Breathe"
var grip_world: Vector3
var nock_world: Vector3

func _ready() -> void:
	var body:=BODY.instantiate()
	add_child(body)
	rig=body.find_children("*","Skeleton3D",true,false)[0]
	attention.bind(rig)
	left=rig.find_bone("hand_l")
	right=rig.find_bone("hand_r")
	pointer_finger=rig.find_bone("index_04_leaf_r")
	quiver_joint=rig.find_bone("spine_03")
	quiver_socket=rig.get_bone_global_rest(quiver_joint).affine_inverse()*Vector3(-.309,1.705,-.164)
	var head:=BoneAttachment3D.new()
	head.bone_name="Head"
	rig.add_child(head)
	var face:=PORTRAIT.instantiate() as Node3D
	head.add_child(face)
	face.basis=rig.get_bone_global_rest(rig.find_bone("Head")).basis.inverse()
	portrait=face.find_child("WayfarerFace",true,false)
	var skin:=StandardMaterial3D.new()
	skin.albedo_texture=SKIN
	skin.albedo_color=Color(.91,.84,.77)
	skin.normal_enabled=true
	skin.normal_texture=NORMAL
	skin.normal_scale=.46
	skin.roughness=.83
	portrait.material_override=skin
	var loose_curls:=face.find_child("WayfarerCurls",true,false)
	if loose_curls: loose_curls.queue_free()
	garment=body.find_child("WoodlandArcher",true,false) as MeshInstance3D
	if garment:
		draw_form=garment.find_blend_shape_by_name("DrawForm")
		for surface in garment.mesh.get_surface_count():
			var m:=garment.mesh.surface_get_material(surface) as StandardMaterial3D
			if m: m.vertex_color_use_as_albedo=true
	player=AnimationPlayer.new()
	rig.get_parent().add_child(player)
	player.root_node=player.get_path_to(rig.get_parent())
	player.add_animation_library("",MOTION)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Breathe")
	player.advance(0.)
	bow=BOW.new()
	bow.ritual=ritual
	add_child(bow)
	refresh_prop()

func face_direction(direction: Vector3,delta: float,rate: float=10.) -> void:
	if Vector2(direction.x,direction.z).length_squared()<.001: return
	rotation.y=lerp_angle(rotation.y,atan2(direction.x,direction.z),1.-exp(-rate*delta))

func move_pose(speed: float,delta: float,listening: bool=false) -> void:
	face_clock+=delta
	if shot.is_empty():
		var next:=("Listen" if listening else "Breathe") if speed<.12 else ("Walk" if speed<2.55 else "Run")
		if next!=gait or player.current_animation!=next: player.play(next,.16)
		gait=next
		if next in ["Breathe","Listen"]:
			stride.reset()
			player.advance(delta)
		else: stride.advance(player,next,speed*delta)
		distance_walked+=speed*delta
	if face_visible:
		var blink:=fposmod(face_clock,3.68)
		portrait.set_blend_shape_value(0,.04+(.94*sin(PI*blink/.15) if blink<.15 else 0.))
		portrait.set_blend_shape_value(1,.10+.49*draw_fraction)
		portrait.set_blend_shape_value(2,.035+.052*(1.-draw_fraction)*(.5+.5*sin(face_clock*2.28)))
	if shot.is_empty(): refresh_prop()
	else:
		grip_world=bow.to_global(bow.grip)
		nock_world=bow.to_global(bow.nock)

func pose_at(id: String,t: float) -> void:
	if shot==id and absf(t-action_time)<.00001: return
	if shot!=id:
		shot=id
		player.play(id,.12)
		player.advance(.12)
	action_time=t
	player.seek(t,true)
	draw_fraction=smoothstep(1.80,3.04,t) if ritual else (smoothstep(.62,FULL_DRAW,t) if id=="WoodlandShot" else 0.)
	if draw_form>=0:
		var recovery:=smoothstep(3.36,4.15,t) if ritual else smoothstep(RELEASE+.13,2.56,t)
		garment.set_blend_shape_value(draw_form,draw_fraction*(1.-recovery))
	refresh_prop()

func let_go() -> void:
	shot=""
	if draw_form>=0: garment.set_blend_shape_value(draw_form,0.)
	stride.reset()
	draw_fraction=0.
	gait=""
	bow.broken=false

func refresh_prop() -> void:
	var a:=rig.get_bone_global_pose(left)*LEFT
	var b:=rig.get_bone_global_pose(right)*RIGHT
	var guide:=0.
	var loose:=0.
	if shot=="WoodlandShot":
		guide=smoothstep(.05,.72,action_time)*(1.-smoothstep(RELEASE+.17,2.63,action_time))
		loose=smoothstep(RELEASE,RELEASE+.052,action_time)
	elif shot=="ShivaLift":
		guide=smoothstep(.14,1.15,action_time)
		loose=smoothstep(3.22,3.30,action_time)
	var carry:=rig.get_bone_global_pose(quiver_joint)*quiver_socket
	var inspecting:=smoothstep(.03,.73,action_time)*(1.-smoothstep(1.08,1.85,action_time)) if shot=="ReadTrail" else 0.
	bow.pose(a,b,guide,draw_fraction,loose,carry,action_time if shot=="WoodlandShot" else -1.,inspecting)
	grip_world=rig.to_global(a)
	nock_world=rig.to_global(bow.nock)

func fingertip() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(pointer_finger).origin)

func grip_error() -> float:
	return grip_world.distance_to(bow.to_global(bow.grip))


func foot_contact() -> Vector3:
	if stride.landed.is_empty(): return global_position
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone("ball_"+stride.landed)).origin)
