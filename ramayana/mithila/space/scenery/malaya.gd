extends RefCounted

# The summit and jump routing remain local to the raised ocean stage.
# Stretch only the rock below each moss lip, never the plants or grip.
var surf:=ShaderMaterial.new()
var falls_ink:=ShaderMaterial.new()
var islands:Array[Node3D]=[]
var spans:Array[Node3D]=[]

static func marine(evening:float) -> ShaderMaterial:
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://mithila/space/scenery/marine.gdshader")
	paint.set_shader_parameter("mineral",preload("res://mithila/space/art/river-stone.webp"))
	paint.set_shader_parameter("grain",preload("res://mithila/space/art/mango-bark.webp"))
	paint.set_shader_parameter("soil",preload("res://mithila/space/art/earth.webp"))
	paint.set_shader_parameter("evening",evening)
	return paint

func climb(scenery,stage,shelves:Array) -> void:
	var rock:Array[Transform3D]=[]
	var lip:Array[Transform3D]=[]
	var turn:Array[Transform3D]=[]
	var rim:Array[Transform3D]=[]
	for i in shelves.size():
		var stops:Array=shelves[i]
		for j in stops.size():
			var top:Vector3=stops[j]
			var spin:=Basis(Vector3.UP,i*2.37+.916*j)
			var column:=spin.scaled(Vector3(1.,(top.y+.611)/6.,1.))
			rock.append(Transform3D(column,Vector3(top.x,-.896,top.z)))
			var edge:=Transform3D(spin,top)
			if j:turn.append(edge)
			else:lip.append(edge)
			var breaker:=Basis.from_scale(Vector3(2.541,1.,2.261))
			rim.append(Transform3D(spin*breaker,Vector3(top.x,.0,top.z)))
	var evening:float=stage.sky.water.get_shader_parameter("evening")
	var ink_stone:=marine(evening)
	scenery.group(stage.root,"MalayaRock",rock).material_override=ink_stone
	scenery.group(stage.root,"MalayaRim",lip).material_override=ink_stone
	scenery.group(stage.root,"MalayaTurn",turn).material_override=ink_stone
	scenery.prop(stage.root,"MalayaCliffs",Vector3.ZERO).material_override=ink_stone
	falls_ink.shader=preload("res://mithila/space/scenery/cascade.gdshader")
	falls_ink.set_shader_parameter("grain",preload("res://mithila/space/art/earth.webp"))
	falls_ink.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	falls_ink.set_shader_parameter("evening",evening)
	falls_ink.set_shader_parameter("cliff",true)
	var falls:MeshInstance3D=scenery.prop(stage.root,"CliffChutes",Vector3.ZERO)
	falls.material_override=falls_ink
	falls.lod_bias=9.
	surf.shader=preload("res://mithila/space/scenery/wakes.gdshader")
	surf.set_shader_parameter("foam_map",stage.sky.water.get_shader_parameter("foam_map"))
	surf.set_shader_parameter("evening",evening)
	var wave:MultiMeshInstance3D=scenery.group(stage.root,"MalayaSurf",rim)
	wave.material_override=surf
	wave.extra_cull_margin=1.79
	wave.lod_bias=4.
	var islands_at:Array[Transform3D]=[]
	islands_at.append(Transform3D(Basis(Vector3.UP,.416).scaled(Vector3.ONE*.869),Vector3(-7.614,.0,-24.687)))
	islands_at.append(Transform3D(Basis(Vector3.UP,2.836).scaled(Vector3.ONE*1.419),Vector3(11.136,.0,-37.181)))
	scenery.group(stage.root,"MalayaTor",islands_at).material_override=ink_stone

func overflight(scenery,stage,groups:Array[Node3D]) -> void:
	var evening:float=stage.sky.water.get_shader_parameter("evening")
	var stone:=marine(evening)
	var path:=ShaderMaterial.new()
	path.shader=preload("res://mithila/space/scenery/bridgeview.gdshader")
	path.set_shader_parameter("rock",preload("res://mithila/space/art/river-stone.webp"))
	path.set_shader_parameter("timber",preload("res://mithila/space/art/mango-bark.webp"))
	path.set_shader_parameter("earth",preload("res://mithila/space/art/earth.webp"))
	path.set_shader_parameter("evening",evening)
	surf.shader=preload("res://mithila/space/scenery/wakes.gdshader")
	surf.set_shader_parameter("foam_map",stage.sky.water.get_shader_parameter("foam_map"))
	surf.set_shader_parameter("evening",evening)
	for group in groups:
		var road:MeshInstance3D=scenery.prop(group,"SkyBridge",Vector3.ZERO)
		road.material_override=path
		spans.append(road)
		var panel:MeshInstance3D=scenery.prop(road,"BridgeFoam",Vector3.ZERO)
		panel.material_override=surf
		panel.extra_cull_margin=1.73
		panel.lod_bias=6.
		var island:MeshInstance3D=scenery.prop(group,"MalayaTor",Vector3.ZERO)
		island.material_override=stone
		islands.append(island)
		var wave:MeshInstance3D=scenery.prop(island,"MalayaSurf",Vector3.ZERO)
		wave.scale=Vector3(6.17,1.,4.287)
		wave.material_override=surf
		wave.extra_cull_margin=1.88
		wave.lod_bias=4.

func align(j:int,current:int,here:float,ahead:float,leg:float) -> void:
	# Every road face meets the next one exactly at z ±14. Both ends shift
	# with the steering targets. Change the basis, not the vertices.
	var delta:=ahead-here
	var shape:=Basis(Vector3.RIGHT,Vector3.UP,Vector3(-delta/leg,.0,1.))
	spans[j].transform=Transform3D(shape,Vector3(delta*.5,.0,.0))
	var k:=current+j
	var side:=1. if k%2 else -1.
	var depth:=5.66*sin(k*2.873)
	var size:=1.132+.19*cos(k*1.873)
	var yaw:=k*1.271
	var x:=side*(20.137+1.46*sin(k*1.62))
	var pose:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size)
	islands[j].transform=Transform3D(pose,Vector3(x,.0,depth))

func wash(elapsed:float,run:=.0) -> void:
	surf.set_shader_parameter("clock",elapsed)
	surf.set_shader_parameter("distance_run",run)
	if falls_ink.shader:falls_ink.set_shader_parameter("swell",elapsed)
