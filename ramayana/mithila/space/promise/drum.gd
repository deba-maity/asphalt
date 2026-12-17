extends RefCounted

const ASSETS:=preload("res://mithila/space/assets.gd")
const SURFACE:=preload("res://mithila/space/promise/music.gdshader")
const AXIS:=Basis(Vector3.BACK,1.33)
const ORIGIN:=Vector3(.04,.94,.294)
var shell:MeshInstance3D
var player
var fabric:=ShaderMaterial.new()
# Model-space anchors and their positions in the rest curve of the strap.
# The long ends stay attached to the two brass rings on the barrel.
const GUIDES:=[
	["chest", "spine_03",Vector3(.040,1.468,.205),Vector3(.010,1.320,.195)],
	["shoulder","clavicle_r",Vector3(-.147,1.564,-.040),Vector3(-.129,1.487,-.057)],
	["blade","spine_03",Vector3(-.164,1.397,-.090),Vector3(-.133,1.344,-.143)],
	["back_mount","spine_02",Vector3(-.176,1.361,-.034),Vector3(-.152,1.286,-.109)],
	["waist","spine_01",Vector3(-.174,1.234,.099),Vector3(-.174,1.162,.0)]
]
var bones:=PackedInt32Array()
var anchors:=PackedVector3Array()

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
	bones.clear()
	anchors.clear()
	for guide:Array in GUIDES:
		var bone:int=player.rig.find_bone(guide[1])
		bones.append(bone)
		anchors.append(player.rig.get_bone_global_rest(bone).affine_inverse()*Vector3(guide[2]))
	follow()

func follow()->void:
	shell.visible=player.visible
	if not player.visible:return
	var rise:float=.0115*cos(TAU*(player.gait_phase-player.pace_offset)*2.) if player.travelling else .0
	var base:=ORIGIN+Vector3.UP*rise
	shell.global_transform=player.global_transform*Transform3D(AXIS,base)
	for i in bones.size():
		var site:Vector3=player.rig.get_bone_global_pose(bones[i])*anchors[i]
		var delta:Vector3=site-GUIDES[i][3]-Vector3.UP*rise
		fabric.set_shader_parameter(GUIDES[i][0],AXIS.transposed()*delta)
	fabric.set_shader_parameter("left_palm",player.palm(true))
	fabric.set_shader_parameter("right_palm",player.palm(false))
