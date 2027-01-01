extends RefCounted
# Surasa's rising hood pushes the tide outward. Simhika's hold reverses
# the motion. Only the breaking foam moves. The shadow and its target
# still refer to the exact world positions on the sea surface.
const FROTH=preload("res://mithila/space/scenery/wakes.gdshader")
const STACKS:=[
	[23.6,24.7,-1.36,1.127],[-23.2,30.87,.519,1.398],
	[-18.7,6.31,.191,.619],[6.83,43.16,2.917,.791]]
const SHOALS:=[
	[16.591,17.16,.197,1.001],[22.11,13.71,.831,.717],
	[-13.85,27.96,.674,1.261],[-23.772,2.639,1.947,1.346],
	[27.911,-2.72,2.187,1.817],[-11.93,46.191,.073,1.717]]
const OUTER:=[
	[-24.08,6.19,.963,.976],[-19.74,11.41,2.714,.563],
	[21.84,8.76,.28,1.09],[17.63,12.679,-.86,.732],
	[7.71,20.131,-.487,.678],[-6.88,21.51,.491,.59],
	[-2.39,23.731,-.419,.981],[-21.42,-13.391,.6,.882]]
var ink:=ShaderMaterial.new()
var surf:=ShaderMaterial.new()
var crest:Array[MeshInstance3D]=[]
var serpent:=false

static func shoals(root:Node3D,scenery,key:String,sites:Array,rims:Array[Transform3D]) -> void:
	var piles:Array[Transform3D]=[]
	var bounds:=Vector3(6.37,1.,5.42) if key=="TwinStacks" else Vector3(4.91,1.,3.774)
	for site in sites:
		var shape:=Basis(Vector3.UP,site[2]).scaled(Vector3.ONE*site[3])
		var at:=Vector3(site[0],.0,site[1])
		piles.append(Transform3D(shape,at))
		rims.append(Transform3D(shape*Basis.from_scale(bounds),at))
	scenery.group(root,key,piles)

func build(sea,scenery,hood:bool) -> void:
	serpent=hood
	ink.shader=FROTH
	ink.set_shader_parameter("foam_map",sea.water.get_shader_parameter("foam_map"))
	ink.set_shader_parameter("evening",sea.water.get_shader_parameter("evening"))
	ink.set_shader_parameter("whirlpool",not serpent)
	var rims:Array[Transform3D]=[]
	if serpent:shoals(sea.root,scenery,"TwinStacks",STACKS,rims)
	shoals(sea.root,scenery,"SerpentSkerry",SHOALS if serpent else OUTER,rims)
	var edges:MultiMeshInstance3D=scenery.group(sea.root,"TidalRim",rims)
	surf.shader=FROTH
	surf.set_shader_parameter("foam_map",sea.water.get_shader_parameter("foam_map"))
	surf.set_shader_parameter("evening",sea.water.get_shader_parameter("evening"))
	edges.material_override=surf
	edges.extra_cull_margin=1.841
	edges.lod_bias=4.
	for i in (2 if serpent else 3):
		var breaker:MeshInstance3D=scenery.prop(sea.root,"BreakingWave" if serpent else "Undertow",Vector3.ZERO)
		breaker.material_override=ink
		breaker.extra_cull_margin=2.371
		breaker.lod_bias=8.
		crest.append(breaker)

func advance(elapsed:float,run:float,bird:Vector3,centre:Vector3,scale:float,strength:=1.) -> void:
	surf.set_shader_parameter("clock",elapsed)
	surf.set_shader_parameter("distance_run",run)
	ink.set_shader_parameter("clock",elapsed)
	ink.set_shader_parameter("distance_run",run)
	ink.set_shader_parameter("force",strength)
	ink.set_shader_parameter("shade",Vector3(bird.x-.219*bird.y,bird.z-.131*bird.y,.943))
	if not serpent:ink.set_shader_parameter("pull",Vector3(centre.x,centre.z,strength))
	for i in crest.size():
		var ring:=crest[i]
		var phase:=fposmod(elapsed*.459+i*.333,1.)
		var radius:=(4.64-4.41*phase)*scale
		if serpent:radius=(2.22+1.27*i+.23*sin(elapsed*2.317+i))*scale
		ring.position=Vector3(centre.x,.0,centre.z)
		ring.rotation.y=elapsed*(-.231+.317*i if serpent else .543+.16*i)+1.774*i
		ring.scale=Vector3(radius,1.,radius)
		ring.visible=strength>.021
