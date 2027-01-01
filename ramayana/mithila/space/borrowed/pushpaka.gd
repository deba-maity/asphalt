extends RefCounted
# Pushpaka, with a stepped central pavilion, lotus eaves and paired hamsas.
# The same floor, stairs and open rear entrance serve both landings.
const GOLD:=Color("ebb047")
const LEAF:=Color("ffe689")
const DARK:=Color("743738")
const IVORY:=Color("ffeed5")
const FIG:=Color("447849")
const BARK:=Color("794532")
const U:=Vector3.UP
const L:=Vector3.LEFT
const B:=Vector3.BACK
const DECK_HEIGHT:=.824

static func boarding_height(distance_from_hull:float) -> float:
	# Match the five nosings in pushpaka.deck. Ease across the upright
	# face of each step without lifting either traveller off the apron.
	var height:=DECK_HEIGHT
	for i in 5:
		var lip:=5.438+.278*i
		var rise:=.161 if i<4 else DECK_HEIGHT-4.*.161
		height-=rise*smoothstep(lip-.077,lip+.085,distance_from_hull)
	return maxf(.0,height)

static func finish(scenery) -> ShaderMaterial:
	var cloth:=ShaderMaterial.new()
	cloth.shader=preload("res://mithila/space/scenery/vessel.gdshader")
	for key in ["stone","timber","carving"]:
		cloth.set_shader_parameter(key,scenery.material.get_shader_parameter(key))
	cloth.set_shader_parameter("silk",scenery.material.get_shader_parameter("weave"))
	cloth.set_shader_parameter("dusk",scenery.material.get_shader_parameter("sunset"))
	return cloth

static func ship(scenery,parent:Node3D,at:Vector3) -> Node3D:
	var cloth:=finish(scenery)
	var hull:MeshInstance3D=scenery.prop(parent,"PushpakaDeck",at)
	hull.material_override=cloth
	for key in ["PushpakaRoof","PushpakaTrim"]:
		var part:MeshInstance3D=scenery.prop(hull,key,Vector3.ZERO)
		part.material_override=cloth
		part.extra_cull_margin=.212
	return hull

static func tree(poses:Array,p:Vector3,height:float,seed:int) -> void:
	var basis:=Basis(U,seed*2.4).scaled(Vector3.ONE*height*.25)
	poses.append(Transform3D(basis,p))

static func orchard(district,parent:Node3D,poses:Array,fruit:=false) -> void:
	if poses.is_empty():return
	var scenery=district.scenery
	scenery.group(parent,"FruitTree",poses)
	scenery.group(parent,"FruitCrown",poses).material_override=district.terraces.grove.canopy
	if fruit:scenery.group(parent,"Mangoes",poses)

static func ridge(district,parent:Node3D,at:Vector3,yaw:float,size:Vector3,finish:ShaderMaterial=null) -> void:
	var hill:MeshInstance3D=district.scenery.prop(parent,"WesternGhats",at,yaw)
	hill.scale=size
	if finish:hill.material_override=finish
	district.scenery.prop(hill,"HillForest",Vector3.ZERO).material_override=district.terraces.grove.canopy
