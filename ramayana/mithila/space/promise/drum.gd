extends RefCounted

const ASSETS:=preload("res://mithila/space/assets.gd")
const SURFACE:=preload("res://mithila/space/promise/music.gdshader")
const AXIS:=Basis(Vector3.BACK,1.33)
const ORIGIN:=Vector3(.04,.94,.294)
var shell:MeshInstance3D
var player
var fabric:=ShaderMaterial.new()
var collar:int
var anchor:Vector3

func bind(musician,body:MeshInstance3D,cache:Dictionary,dusk:float)->void:
	player=musician
	shell=body
	shell.material_override=null
	shell.mesh=null
	shell.mesh=cache[ASSETS.DRUM]
	fabric.shader=SURFACE
	fabric.set_shader_parameter("grain",cache[ASSETS.SKIN_DETAIL])
	fabric.set_shader_parameter("fibres",cache[ASSETS.STRANDS])
	fabric.set_shader_parameter("sunset",dusk)
	shell.material_override=fabric
	collar=player.rig.find_bone("clavicle_r")
	anchor=player.rig.get_bone_global_rest(collar).affine_inverse()*Vector3(-.142,1.55,-.021)
	follow()

func follow()->void:
	shell.visible=player.visible
	if not player.visible:return
	var rise:float=.0115*cos(TAU*(player.gait_phase-player.pace_offset)*2.) if player.travelling else .0
	var base:=ORIGIN+Vector3.UP*rise
	shell.global_transform=player.global_transform*Transform3D(AXIS,base)
	var site:Vector3=player.rig.get_bone_global_pose(collar)*anchor
	var movement:=site-Vector3(-.129,1.473+rise,-.045)
	fabric.set_shader_parameter("shoulder",AXIS.transposed()*movement.limit_length(.159))
	fabric.set_shader_parameter("left_palm",player.palm(true))
	fabric.set_shader_parameter("right_palm",player.palm(false))
