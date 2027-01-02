extends RefCounted

# One leg of the route is a section of the same gorge. Shear it between
# successive steering points, then add larger outcrops at irregular spacing.
const STONE=preload("res://mithila/space/scenery/flightpass.gdshader")
var ground:=ShaderMaterial.new()
var stream:=ShaderMaterial.new()
var panels:Array[Node3D]=[]
var peaks:Array[Node3D]=[]
var ocean:=false

func build(scenery,stage,groups:Array,route:String,sea:bool,below:bool) -> void:
	ocean=sea
	var evening:float=stage.sky.water.get_shader_parameter("evening")
	if ocean:
		ground=preload("res://mithila/space/scenery/malaya.gd").marine(evening)
		ground.set_shader_parameter("overflight",true)
		stream.shader=preload("res://mithila/space/scenery/wakes.gdshader")
		stream.set_shader_parameter("foam_map",stage.sky.water.get_shader_parameter("foam_map"))
		stream.set_shader_parameter("evening",evening)
		for group in groups:
			var island:MeshInstance3D=scenery.prop(group,"OuterReef",Vector3.ZERO)
			island.material_override=ground
			peaks.append(island)
			var wave:MeshInstance3D=scenery.prop(island,"OuterFoam",Vector3.ZERO)
			wave.scale=Vector3(6.848,1.,4.193)
			wave.material_override=stream
			wave.extra_cull_margin=1.844
			wave.lod_bias=5.
		return
	var snow:=route in ["balance","storm","voices"]
	var vein:=route=="gale" or (route=="upland" and not below)
	ground.shader=STONE
	ground.set_shader_parameter("mineral",preload("res://mithila/space/art/river-stone.webp"))
	ground.set_shader_parameter("soil",preload("res://mithila/space/art/earth.webp"))
	ground.set_shader_parameter("grain",preload("res://mithila/space/art/mango-bark.webp"))
	ground.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	ground.set_shader_parameter("evening",evening)
	ground.set_shader_parameter("snow",snow)
	ground.set_shader_parameter("vein",vein)
	var distant:ShaderMaterial=ground.duplicate()
	distant.set_shader_parameter("distant",true)
	var crest:MeshInstance3D=scenery.prop(stage.root,"ColdCrest",Vector3.ZERO)
	crest.material_override=distant
	stream=ground.duplicate()
	stream.set_shader_parameter("channel",true)
	for group in groups:
		var wall:MeshInstance3D=scenery.prop(group,"SkyPass",Vector3.ZERO)
		wall.material_override=ground
		wall.extra_cull_margin=4.5
		wall.lod_bias=3.6
		panels.append(wall)
		var ribbon:MeshInstance3D=scenery.prop(wall,"SkyRiver",Vector3.ZERO)
		ribbon.material_override=stream
		ribbon.lod_bias=4.1
		var spire:MeshInstance3D=scenery.prop(group,"RidgeNeedles",Vector3.ZERO)
		spire.material_override=ground
		spire.extra_cull_margin=4.5
		peaks.append(spire)

func align(j:int,current:int,here:float,ahead:float,leg:float) -> void:
	var k:=current+j
	var side:=-1. if k%2 else 1.
	var depth:=6.73*sin(k*2.239)
	var yaw:=k*1.973
	if ocean:
		var size:=.971+.227*cos(2.436*k)
		var pose:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size)
		var x:=side*(21.48+2.36*cos(k*1.317))
		peaks[j].transform=Transform3D(pose,Vector3(x,.0,depth))
		return
	var delta:=ahead-here
	var shape:=Basis(Vector3.RIGHT,Vector3.UP,Vector3(-delta/leg,.0,1.))
	panels[j].transform=Transform3D(shape,Vector3(delta*.5,.0,.0))
	var width:=1.126+.193*cos(k*2.14)
	var height:=1.686+.546*sin(k*2.437)
	var crown:=Basis(Vector3.UP,yaw).scaled(Vector3(width,height,width))
	var foot:=Vector3(side*(26.37+1.46*cos(k*1.737)),7.319,depth)
	peaks[j].transform=panels[j].transform*Transform3D(crown,foot)

func wash(elapsed:float,run:float,along:float) -> void:
	stream.set_shader_parameter("clock",elapsed)
	# Ocean foam travels with the swell. Mountain contours stay fixed
	# to the rock even after circling back to a missed pass.
	if ocean:
		stream.set_shader_parameter("distance_run",run)
	else:
		ground.set_shader_parameter("along",along)
		stream.set_shader_parameter("along",along)
