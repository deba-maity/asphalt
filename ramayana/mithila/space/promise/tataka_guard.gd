extends RefCounted

# These are removable hit targets on the existing forest actor. Follow
# the live rig. All costume colours stay on Tataka's own materials.
const GUARD:="res://mithila/space/promise/promise-tataka-guard.glb"
const LOOM=preload("res://mithila/space/kosala/loom.gdshader")
const PIECES:=[
	["ShoulderRight","upperarm_r"],["ShoulderLeft","upperarm_l"],
	["HornedVisage","Head"],["BlackThornMantle","spine_03"],["AmberBelt","pelvis"],
	["BarkRight","lowerarm_r"],["BarkLeft","lowerarm_l"]
]
var wearer
var mounts:Array[Node3D]=[]
var joints:Array[int]=[]
var rests:Array[Basis]=[]

func mount(node:Node3D,joint:String) -> void:
	var id:int=wearer.rig.find_bone(joint)
	mounts.append(node)
	joints.append(id)
	rests.append(wearer.rig.get_bone_global_rest(id).basis.inverse())

func bind(actor) -> void:
	wearer=actor
	dress()
	var file:PackedScene=load(GUARD)
	var costume:=file.instantiate()
	for part in PIECES:
		var mesh:=costume.find_child(part[0],true,false) as MeshInstance3D
		mesh.owner=null
		mesh.get_parent().remove_child(mesh)
		mesh.material_override=chasing
		mesh.set_meta("campaign_prop",true)
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.rig.add_child(mesh)
		mount(mesh,part[1])
	costume.free()

func update(broken:int) -> void:
	for i in joints.size():
		var pose:Transform3D=wearer.rig.get_bone_global_pose(joints[i])
		pose.basis=pose.basis*rests[i]
		mounts[i].transform=pose
		mounts[i].visible=i>=broken

func mark(index:int) -> Vector3:
	return mounts[index].to_global(Vector3(-.1 if index==0 else .1,.027,.21))

var chasing:ShaderMaterial

func dress() -> void:
	chasing=ShaderMaterial.new()
	chasing.shader=LOOM
	chasing.set_shader_parameter("fibres",preload("res://mithila/space/art/saffron-silk.webp"))
	chasing.set_shader_parameter("rind",preload("res://mithila/space/art/mango-bark.webp"))
	for piece:MeshInstance3D in wearer.find_children("*","MeshInstance3D",true,false):
		if not piece.mesh:continue
		for sid in piece.mesh.get_surface_count():
			var cloth:=piece.get_active_material(sid) as ShaderMaterial
			if not cloth or not cloth.shader or not cloth.shader.resource_path.ends_with("brocade.gdshader"):continue
			var texture=cloth.get_shader_parameter("needlework")
			var top:bool=texture and texture.resource_path.ends_with("sita-choli-weave.webp")
			cloth.set_shader_parameter("dye",Vector3(.14,.144,.132) if top else Vector3(.336,.087,.043))
			if not top:
				cloth.set_shader_parameter("fold_trim",Vector4(.107,.071,.057,-.88))
				cloth.set_shader_parameter("sari_weave",5)
