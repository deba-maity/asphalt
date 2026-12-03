extends Node3D

const FIRE:=preload("res://sets/fire-sheet.gdshader")
const SMOKE:=preload("res://sets/smoke.gdshader")
const SHEET:=preload("res://sets/oil-fire.webp")
const PLUME:=preload("res://sets/smoke.webp")
const POOLS:=[5,8,12]
var fire_material:=ShaderMaterial.new()
var smoke_material:=ShaderMaterial.new()
var positions: Array=[]
var panes: Array[MeshInstance3D]=[]
var layers: Array[MeshInstance3D]=[]
var light: OmniLight3D
var tail_fire: MeshInstance3D
var quality:=0
var next_cull:=0.
var last_position:=Vector3.INF
var count:=0
var elapsed:=0.

func card(size: Vector2,mat: ShaderMaterial) -> MeshInstance3D:
	var quad:=QuadMesh.new()
	quad.size=size
	quad.center_offset=Vector3(0,size.y*.46,0)
	quad.material=mat
	var m:=MeshInstance3D.new()
	m.mesh=quad
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func _ready() -> void:
	fire_material.shader=FIRE
	fire_material.set_shader_parameter("flame",SHEET)
	smoke_material.shader=SMOKE
	smoke_material.set_shader_parameter("billow",PLUME)
	for i in POOLS[2]:
		var node:=card(Vector2(.84,1.14),fire_material)
		node.hide()
		panes.append(node)
	tail_fire=card(Vector2(.26,.39),fire_material)
	for place in [Vector3(-12.,2.,-21.),Vector3(10.,.2,-34.),Vector3(-16.,.8,-41.),Vector3(13.,1.5,-8.),Vector3(16.,1.,-49.)]:
		var layer:=card(Vector2(7.2,9.4),smoke_material)
		layer.position=place
		layer.rotation.y=.15 if place.x<0. else -.34
		layers.append(layer)
	light=OmniLight3D.new()
	light.light_color=Color("ffa451")
	light.omni_range=3.8
	light.shadow_enabled=false
	add_child(light)
	detail(quality)

func detail(value: int) -> void:
	quality=value
	if not is_instance_valid(tail_fire): return
	fire_material.set_shader_parameter("interpolate",value>0)
	for i in layers.size(): layers[i].visible=i<[2,3,5][value]
	light.visible=value==2
	next_cull=0.
	last_position=Vector3.INF

func step(delta: float,focus: Vector3,wick: Vector3) -> void:
	elapsed+=delta
	next_cull-=delta
	fire_material.set_shader_parameter("clock",elapsed)
	smoke_material.set_shader_parameter("clock",elapsed)
	tail_fire.position=wick-Vector3.UP*.025
	if light.visible:
		light.position=wick
		light.light_energy=.57+.09*sin(elapsed*10.3)
	if next_cull>0. or focus.distance_squared_to(last_position)<.41: return
	next_cull=.30
	last_position=focus
	var nearby: Array=[]
	for p: Array in positions:
		var pos:=Vector3(p[0],p[1],p[2])
		var distance:=pos.distance_squared_to(focus)
		if distance<484.: nearby.append([distance,pos,p[3]])
	nearby.sort_custom(func(a,b):return a[0]<b[0])
	count=mini(nearby.size(),POOLS[quality])
	for i in panes.size():
		var node:=panes[i]
		node.visible=i<count
		if i<count:
			node.position=nearby[i][1]
			node.scale=Vector3.ONE*float(nearby[i][2])
