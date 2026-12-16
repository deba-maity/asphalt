extends RefCounted
# The instrument stays in her right hand even when she rests it on
# the walk. The same finger positions are used at all quality levels.
const ASSETS:=preload("res://mithila/space/assets.gd")
const SURFACE:=preload("res://mithila/space/promise/music.gdshader")
var pipe:MeshInstance3D
var player
var fabric:=ShaderMaterial.new()
var grip:Transform3D
var wrist:int

func bind(musician,body:MeshInstance3D,cache:Dictionary,dusk:float)->void:
	player=musician
	pipe=body
	pipe.mesh=cache[ASSETS.PIPE]
	pipe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fabric.shader=SURFACE
	fabric.set_shader_parameter("grain",cache[ASSETS.SKIN_DETAIL])
	fabric.set_shader_parameter("fibres",cache[ASSETS.STRANDS])
	fabric.set_shader_parameter("sunset",dusk)
	pipe.material_override=fabric
	wrist=player.rig.find_bone("hand_r")
	var joint:Transform3D=player.rig.get_bone_global_rest(wrist)
	var normal:=Vector3(-cos(.297),sin(.297),.0)
	var frame:=Basis(normal,Vector3.FORWARD,normal.cross(Vector3.FORWARD))
	grip=joint.affine_inverse()*Transform3D(frame,joint.origin+Vector3(-.083,-.0651,.268))
	follow()

func follow()->void:
	pipe.visible=player.visible
	if not player.visible:return
	pipe.global_transform=player.global_transform*player.rig.get_bone_global_pose(wrist)*grip
	fabric.set_shader_parameter("left_palm",player.palm(true))
	fabric.set_shader_parameter("right_palm",player.palm(false))
