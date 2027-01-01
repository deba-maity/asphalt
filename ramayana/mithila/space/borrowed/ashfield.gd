extends RefCounted

const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const TREAD=preload("res://mithila/space/scenery/ash_tread.gdshader")
const SMOKE=preload("res://mithila/space/scenery/ash_smoke.gdshader")
const EARTH=preload("res://mithila/space/art/earth.webp")
const CENTRE:=Vector3(.0,.0,-20.797)
const TURNS:=[Vector3(.11,.0,-1.179),Vector3(1.13,.0,.103),Vector3(.971,.0,.741),Vector3(-.181,.0,.987)]

static func shadows() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=FORT.CONTACT
	return mat

static func particles(program:Shader,ink:ShaderMaterial) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=program
	mat.set_shader_parameter("earth",EARTH)
	mat.set_shader_parameter("dusk",ink.get_shader_parameter("dusk"))
	return mat

static func damage(stage:Node3D,tracks:=true) -> void:
	var scenery=stage.get_meta("location_scenery")
	var ink:=FORT.finish(scenery,Color("a34322"),false)
	var root:=Node3D.new()
	root.name="AshRoad"
	stage.add_child(root)
	var wheels:=[]
	var defence:=[]
	var shards:=[]
	for side:float in [-1.,1.]:
		var left:=side<.0
		wheels.append(FORT.pose(side*(11.414 if left else 17.503),-31.326,1.+.073*side))
		defence.append(FORT.pose(side*(17.463 if left else 11.382),-31.319,.97-.058*side))
		shards.append(FORT.pose(side*9.731,-25.782,1.,side*.211))
		shards.append(FORT.pose(side*17.187,-25.81,.837,-side*.367))
	scenery.group(root,"AshPavise",defence).material_override=ink
	scenery.group(root,"AshWreck",wheels).material_override=ink
	scenery.group(root,"AshShade",defence+wheels).material_override=shadows()
	scenery.group(root,"AshSplinters",shards).material_override=ink
	var smoke:MultiMeshInstance3D=scenery.group(root,"AshSmoke",wheels)
	smoke.material_override=particles(SMOKE,ink)
	smoke.extra_cull_margin=.94
	if not tracks:return
	var marks:MeshInstance3D=scenery.prop(root,"AshTread",Vector3.ZERO)
	marks.material_override=particles(TREAD,ink)
	marks.lod_bias=128.

static func crossing(stage:Node3D) -> void:
	var scenery=stage.get_meta("location_scenery")
	var poses:=[]
	for s:float in [-1.,1.]:poses.append(FORT.pose(s*2.397,-13.841,.93+s*.113,.074*s))
	scenery.group(stage,"LitterHurdle",poses).material_override=FORT.finish(scenery,Color("714335"),false)

static func lamp(stage:Node3D,at:Vector3,side:float,index:int) -> MeshInstance3D:
	var scenery=stage.get_meta("location_scenery")
	# Mark the outside of each turn. The front carrier passes through
	# the target more than a metre before the centre of the litter.
	var post:MeshInstance3D=scenery.prop(stage,"LitterLamp",at+TURNS[index]*Vector3(side,1.,1.))
	post.material_override=FORT.finish(scenery,Color("dd8a2e"),false)
	scenery.prop(post,"LitterShade",Vector3.ZERO).material_override=shadows()
	return post

static func litter(stage:Node3D,at:Vector3) -> MeshInstance3D:
	var scenery=stage.get_meta("location_scenery")
	var frame:MeshInstance3D=scenery.prop(stage,"Litter",at)
	frame.material_override=FORT.finish(scenery,Color("36847c"),false)
	scenery.prop(frame,"LitterBaseShade",Vector3.ZERO).material_override=shadows()
	return frame

static func surgery(stage:Node3D) -> void:
	var scenery=stage.get_meta("location_scenery")
	var ink:=FORT.finish(scenery,Color("218681"),false)
	var tent:MeshInstance3D=scenery.prop(stage,"HealersTent",CENTRE)
	tent.material_override=ink
	scenery.prop(tent,"HealersShade",Vector3.ZERO).material_override=shadows()
	scenery.prop(tent,"HealersStand",Vector3(-1.573,.0,.189),.317).material_override=ink
	scenery.prop(tent,"HealersChest",Vector3(1.563,.0,.726),-.243).material_override=ink
