extends Node3D

const FIGURE:=preload("res://actors/hanuman.glb")
const MOTIONS:=preload("res://actors/vanara_motion.res")
var attention:=preload("res://scripts/attention.gd").new()
var rig: Skeleton3D
var player: AnimationPlayer
var tip := -1
var pose := ""
var stride:=preload("res://scripts/stride.gd").new()
var catch_offset:=Vector3.ZERO

func _ready() -> void:
	var figure:=FIGURE.instantiate()
	add_child(figure)
	var skin:=figure.find_child("Hanuman",true,false) as MeshInstance3D
	if skin:
		for i in skin.mesh.get_surface_count():
			var material:=skin.mesh.surface_get_material(i) as StandardMaterial3D
			if material: material.vertex_color_use_as_albedo=true
	rig=figure.find_children("*","Skeleton3D",true,false)[0]
	attention.bind(rig)
	tip=rig.find_bone("Tail07")
	player=AnimationPlayer.new()
	rig.get_parent().add_child(player)
	player.root_node=player.get_path_to(rig.get_parent())
	player.add_animation_library("",MOTIONS)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("LedgeReach")
	player.seek(1.30,true)
	catch_offset=to_local(palms())
	player.stop()
	pose="SeaBalance"
	player.play(pose)
	player.advance(0.)

func face_direction(direction: Vector3,delta: float,rate: float) -> void:
	if direction.length_squared()>.0005:
		rotation.y=lerp_angle(rotation.y,atan2(direction.x,direction.z),1.-exp(-delta*rate))

func travel(speed: float,delta: float) -> void:
	var next:="RoofRun" if speed>.24 else "SeaBalance"
	if pose!=next:
		player.play(next,.12)
		pose=next
	if next=="RoofRun": stride.advance(player,next,speed*delta)
	else:
		stride.reset()
		player.advance(delta)

func leap(t: float,id: String="LedgeLeap") -> void:
	if pose!=id:
		stride.reset()
		pose=id
		player.play(pose,.105)
		player.advance(.105)
	player.seek(t,true)

func palm(side: String) -> Vector3:
	var pos:=Vector3(0,.073,.016) if side=="l" else Vector3(0,.084,.018)
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone("hand_"+side))*pos)

func palms() -> Vector3:
	return (palm("l")+palm("r"))*.5

func sole_height(side: String) -> float:
	var sx:=1. if side=="l" else -1.
	var foot:=rig.get_bone_global_pose(rig.find_bone("foot_"+side))
	var ball:=rig.get_bone_global_pose(rig.find_bone("ball_"+side))
	var heel:=rig.to_global(foot*Vector3(sx*.01033,.095269,.040624))
	var toe:=rig.to_global(ball*Vector3(sx*.011429,.067844,-.020277))
	return minf(heel.y,toe.y)

func tail_tip() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(tip).origin)
