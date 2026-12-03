extends Node3D

const SKY_MAT := preload("res://sets/matte-sky.gdshader")
const SHADOW := preload("res://sets/contact.gdshader")
var director
var hero
var camera: Camera3D
var sun: DirectionalLight3D
var scenery: Node3D
var quality := 0
var time := 0.
var stage_id := ""
var touch_move := Vector2.ZERO
var input_walk := Vector2.ZERO
var qa_move := Vector2.ZERO
var use_qa_move := false
var shadow: MeshInstance3D
var hud_key := ""
var last_direction := Vector3.FORWARD
var warm := false
var paused := false

var entry_mark := 0
var build_phase := 0
var prepared := false
var warmup:=preload("res://scripts/material_warmup.gd").new()
var view_layers:=0
var daylight:=preload("res://scripts/daylight.gd").new()
var actor_type: Script
var set_resource: PackedScene
var backdrop: Texture2D
var is_court := false

func prepare_next() -> void:
	match build_phase:
		0:
			setup_light(backdrop,is_court)
			view_layers=camera.cull_mask
			camera.cull_mask=0
			camera.position=Vector3(-2.9,1.6,2.8) if is_court else Vector3(.6,2.1,10.8)
			camera.look_at(Vector3.UP if is_court else Vector3(0,1.,-3.))
		1:
			scenery=set_resource.instantiate()
			add_child(scenery)
		2:
			hero=actor_type.new()
			if is_court: hero.ritual=true
			add_child(hero)
			for piece: GeometryInstance3D in hero.find_children("*","GeometryInstance3D",true,false): piece.lod_bias=2.3
			shadow=contact(Vector2(1.13,1.15))
		3:
			prepare_set()
		4:
			prepare_actors()
		5:
			prepare_entry()
			apply_quality(director.profile.quality)
		6:
			daylight.inspect(self,sun)
			daylight.select(quality==0)
			warmup.collect(self,stage_id+"-"+str(quality))
			camera.cull_mask=view_layers
		_:
			prepared=warmup.next()
	build_phase+=1

func preparation_progress() -> float:
	return .45*minf(1.,build_phase/7.) if build_phase<=6 else .45+.55*warmup.fraction()

func prepare_set() -> void: pass
func prepare_actors() -> void: pass
func prepare_entry() -> void: pass
func begin_play() -> void:
	camera.make_current()
	step(0.)

func setup_light(panorama: Texture2D,court: bool) -> void:
	camera=Camera3D.new()
	camera.fov=47. if court else 57.
	camera.near=.075
	camera.far=105.
	add_child(camera)
	camera.current=true
	var env:=Environment.new()
	var sm:=ShaderMaterial.new()
	sm.shader=SKY_MAT
	sm.set_shader_parameter("landscape",panorama)
	sm.set_shader_parameter("horizon",.095 if court else .110)
	sm.set_shader_parameter("vertical_span",.87 if court else .85)
	sm.set_shader_parameter("repeats",1.60 if court else 2.)
	sm.set_shader_parameter("exposure",.72 if court else .94)
	var sky:=Sky.new()
	sky.sky_material=sm
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	sky.process_mode=Sky.PROCESS_MODE_QUALITY
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("baced2") if court else Color("a4bac4")
	env.ambient_light_energy=.46 if court else .47
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.96
	env.fog_enabled=not court
	env.fog_light_color=Color("7b948a")
	env.fog_density=.008
	env.fog_sky_affect=.0
	camera.environment=env
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-40,0)
	sun.light_color=Color("ffe4bd")
	sun.light_energy=.76 if court else .73
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=16
	sun.shadow_bias=.07
	add_child(sun)


func contact(size: Vector2) -> MeshInstance3D:
	var p:=PlaneMesh.new()
	p.size=size
	var m:=ShaderMaterial.new()
	m.shader=SHADOW
	var node:=MeshInstance3D.new()
	node.mesh=p
	node.material_override=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func apply_quality(value: int) -> void:
	quality=value
	daylight.select(value==0)
	sun.shadow_enabled=value>0
	for piece: MeshInstance3D in scenery.find_children("*","MeshInstance3D",true,false):
		for i in piece.mesh.get_surface_count():
			var m:=piece.mesh.surface_get_material(i) as BaseMaterial3D
			if m!=null and piece.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_COLOR:
				m.vertex_color_use_as_albedo=true
		var label:=str(piece.name)
		if label=="ExtraGrass": piece.visible=value>0
		if label=="RiverLight": piece.visible=value>0
		if label.begins_with("SalGrove") or label in ["Earth","Grass","ExtraGrass","ShallowRun","RiverLight"]:
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if value>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func hint(title: String,detail: String,action: String="",meter: float=-1.,listen: bool=false) -> void:
	director.hud.game_hint(title,detail,action,meter,listen)

func step(delta: float) -> void:
	time+=delta
	shadow.position=Vector3(hero.position.x,.013,hero.position.z)
	var v:=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up")))
	if Input.get_connected_joypads().size()>0:
		var device:=Input.get_connected_joypads()[0]
		var pad:=Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y))
		if pad.length()>.18: v+=pad
	input_walk=(qa_move if use_qa_move else v+touch_move).limit_length(1.)

func action(_pressed: bool) -> void: pass
func listen() -> void: pass
func look(_relative: Vector2) -> void: pass
func takes_pointer_aim() -> bool: return false

func suspend_stage(flag: bool) -> void:
	paused=flag
	visible=not flag
	for p in find_children("*","AudioStreamPlayer3D",true,false)+find_children("*","AudioStreamPlayer",true,false):
		p.stream_paused=flag
	process_mode=Node.PROCESS_MODE_DISABLED if flag else Node.PROCESS_MODE_INHERIT

func stop_audio() -> void:
	for p in find_children("*","AudioStreamPlayer3D",true,false)+find_children("*","AudioStreamPlayer",true,false):
		p.stop()
		p.stream=null

func clear_input() -> void:
	touch_move=Vector2.ZERO
	input_walk=Vector2.ZERO
	qa_move=Vector2.ZERO

func camera_to(eye: Vector3,interest: Vector3,delta: float,stiffness: float) -> void:
	if not warm:
		camera.position=eye
		camera.look_at(interest,Vector3.UP)
		warm=true
		return
	var k:=1.-exp(-delta*stiffness)
	camera.position=camera.position.lerp(eye,k)
	var desired:=camera.transform.looking_at(interest,Vector3.UP)
	camera.basis=camera.basis.slerp(desired.basis,k).orthonormalized()

func state_description() -> String:
	return stage_id
