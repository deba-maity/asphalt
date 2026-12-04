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
const HAND:=preload("res://scripts/chapter_hand.gd")
const TRAIL_CLIPS:={"Walk":"chapter/TrailWalk","Run":"chapter/TrailRun","Breathe":"chapter/TrailWait","Listen":"chapter/HearTheGrove"}
var transition:=preload("res://scripts/trail_pose_blend.gd").new()
var torso: int
var torso_parent: int
var attention:=preload("res://scripts/attention.gd").new()
var rig: Skeleton3D
var bends:=preload("res://scripts/bend_rig.gd").new()
var player: AnimationPlayer
var portrait: MeshInstance3D
var garment: MeshInstance3D
var draw_form:=-1
var bow
var left := -1
var right := -1
var pointer_finger := -1
var travel_kit:=preload("res://scripts/travel_kit.gd").new()
var face_clock := 0.
var ritual := false
var shot := ""
var action_time := 0.
var anchor_time:=0.
var draw_fraction := 0.
var expression := 0.
var face_visible := true
var field_body:=preload("res://scripts/field_double.gd").new()
var field_head:=preload("res://scripts/field_double.gd").new()
var distance_walked := 0.
var stride:=preload("res://scripts/stride.gd").new()
var gait := "Breathe"
var grip_world: Vector3
var nock_world: Vector3

func _ready() -> void:
	var dressed:=load("res://actors/rama-court.glb") as PackedScene if ritual else BODY
	var body:=dressed.instantiate()
	add_child(body)
	rig=body.find_children("*","Skeleton3D",true,false)[0]
	bends.bind(rig)
	transition.bind(rig)
	torso=rig.find_bone("spine_02")
	torso_parent=rig.get_bone_parent(torso)
	attention.bind(rig)
	left=rig.find_bone("hand_l")
	right=rig.find_bone("hand_r")
	pointer_finger=rig.find_bone("index_04_leaf_r")
	travel_kit.bind(rig)
	var head:=BoneAttachment3D.new()
	head.bone_name="Head"
	rig.add_child(head)
	var face:=PORTRAIT.instantiate() as Node3D
	head.add_child(face)
	face.basis=rig.get_bone_global_rest(rig.find_bone("Head")).basis.inverse()
	portrait=face.find_child("WayfarerFace",true,false)
	var skin:=StandardMaterial3D.new()
	skin.albedo_texture=SKIN
	skin.albedo_color=Color(.99,.975,.96)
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
	if not ritual and garment:
		field_body.attach(garment,load("res://actors/rama-field.res"),load("res://actors/rama-field.webp"))
		field_head.attach(portrait,load("res://actors/portrait-field.res"))
	player=AnimationPlayer.new()
	rig.get_parent().add_child(player)
	player.root_node=player.get_path_to(rig.get_parent())
	player.add_animation_library("",MOTION)
	player.add_animation_library("chapter",preload("res://actors/chapter_motion.res"))
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Breathe" if ritual else "chapter/TrailWait")
	player.advance(0.)
	bow=preload("res://scripts/ceremonial_stave.gd").new() if ritual else BOW.new()
	bow.ritual=ritual
	add_child(bow)
	refresh_prop()

func face_direction(direction: Vector3,delta: float,rate: float=10.) -> void:
	if Vector2(direction.x,direction.z).length_squared()<.001: return
	rotation.y=lerp_angle(rotation.y,atan2(direction.x,direction.z),1.-exp(-rate*delta))

func view_from(eye: Vector3,quality: int,close_action: bool) -> void:
	if not field_body.light: return
	var from_chest:=eye-global_position-Vector3.UP*1.29
	var distance:=from_chest.length()
	var threshold: float=[2.38,2.75,3.27][quality]+(.22 if field_body.near else 0.)
	field_body.detailed(close_action or distance<threshold)
	var in_front:=from_chest.dot(global_basis.z)/maxf(.01,distance)
	face_visible=distance<(threshold+.31) and in_front> (-.30 if field_head.near else -.10)
	field_head.detailed(face_visible)

func move_pose(speed: float,delta: float,listening: bool=false,acceleration: float=0.,turn_speed: float=0.) -> void:
	face_clock+=delta
	if shot.is_empty():
		var next:=("Listen" if listening else "Breathe") if speed<.12 else ("Walk" if speed<2.55 else "Run")
		var clip: String=TRAIL_CLIPS.get(next,next) if not ritual else next
		if next!=gait or player.current_animation!=clip:
			transition.begin(.17)
			player.play(clip,0.)
			player.advance(0.)
		else: transition.restore()
		gait=next
		if next in ["Breathe","Listen"]:
			stride.reset()
			player.advance(delta)
		else: stride.advance(player,next,speed*delta)
		if next in ["Walk","Run"]:
			var parent:=rig.get_bone_global_pose(torso_parent).basis.get_rotation_quaternion()
			var lean:=Quaternion(Vector3.RIGHT,clampf(acceleration*.012,-.092,.084))*Quaternion(Vector3.BACK,clampf(-turn_speed*speed*.010,-.12,.12))
			rig.set_bone_pose_rotation(torso,(parent.inverse()*lean*parent*rig.get_bone_pose_rotation(torso)).normalized())
		transition.sample(delta)
		distance_walked+=speed*delta
	if face_visible:
		var blink:=fposmod(face_clock,3.68)
		portrait.set_blend_shape_value(0,.04+(.94*sin(PI*blink/.15) if blink<.15 else 0.))
		portrait.set_blend_shape_value(1,.10+.49*draw_fraction)
		portrait.set_blend_shape_value(2,.035+.052*(1.-draw_fraction)*(.5+.5*sin(face_clock*2.28)))
	travel_kit.sample(delta)
	if shot.is_empty():
		bends.sample()
		if not ritual: bow.carried_step(rig.get_bone_global_pose(left)*LEFT,delta)
		refresh_prop()
	else:
		if shot=="WoodlandShot" and action_time<.78 and bow.arrow.visible:
			# The shoulder suspension has now advanced to this presentation.
			var bundle:=travel_kit.carrying()
			bow.place_reed(rig.get_bone_global_pose(right)*RIGHT,bundle*travel_kit.NOCK_LOCAL,action_time,bundle.basis*travel_kit.RESTING)
		grip_world=bow.to_global(bow.grip)
		nock_world=bow.to_global(bow.nock)

func pose_at(id: String,t: float,holding: float=0.) -> void:
	if shot==id and absf(t-action_time)<.00001 and is_equal_approx(holding,anchor_time): return
	var elapsed:=absf(t-action_time) if shot==id else .0
	var animation:=id
	var at:=t
	if id=="WoodlandShot":
		animation="chapter/HoldInTheGrove" if holding>0. else "chapter/ForestShot"
		if holding>0.: at=fposmod(holding,3.8)
	elif id=="ReadTrail":
		animation="chapter/ReadTheGrove"
	if shot!=id:
		if not ritual: transition.begin(.12)
		bow.last_palm=Vector3.INF
		stride.reset()
		shot=id
		player.play(animation,0.)
		player.advance(0.)
	else:
		transition.restore()
		if player.current_animation!=animation: player.play(animation,0.)
	action_time=t
	anchor_time=holding
	player.seek(at,true)
	if not ritual: transition.sample(elapsed)
	bends.sample()
	draw_fraction=smoothstep(1.80,3.04,t) if ritual else (smoothstep(.62,FULL_DRAW,t) if id=="WoodlandShot" else 0.)
	if draw_form>=0:
		var recovery:=smoothstep(3.36,4.15,t) if ritual else smoothstep(RELEASE+.13,2.56,t)
		garment.set_blend_shape_value(draw_form,draw_fraction*(1.-recovery))
	refresh_prop()

func let_go() -> void:
	shot=""
	anchor_time=0.
	if draw_form>=0: garment.set_blend_shape_value(draw_form,0.)
	stride.reset()
	draw_fraction=0.
	gait=""
	bow.broken=false

func refresh_prop() -> void:
	var left_mark:=HAND.marker(HAND.COURT_RADIUS if ritual else HAND.FIELD_RADIUS)
	var wrist:=rig.get_bone_global_pose(left)
	var a:=wrist*left_mark
	var b:=rig.get_bone_global_pose(right)*RIGHT
	if ritual:
		bow.pose_with_load(a,b,action_time)
		grip_world=rig.to_global(a)
		nock_world=rig.to_global(bow.nock)
		return
	var loose:=0.
	if shot=="WoodlandShot":
		loose=smoothstep(RELEASE,RELEASE+.052,action_time)
	travel_kit.draw_from_bag(shot=="WoodlandShot")
	var bundle:=travel_kit.carrying()
	var carry:=bundle*travel_kit.NOCK_LOCAL
	var cant:=wrist.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
	bow.pose(a,b,cant,draw_fraction,loose,carry,action_time if shot=="WoodlandShot" else -1.,bundle.basis*travel_kit.RESTING)
	grip_world=rig.to_global(a)
	nock_world=rig.to_global(bow.nock)

func fingertip() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(pointer_finger).origin)

func grip_error() -> float:
	return grip_world.distance_to(bow.to_global(bow.grip))


func foot_contact() -> Vector3:
	if stride.landed.is_empty(): return global_position
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone("ball_"+stride.landed)).origin)
