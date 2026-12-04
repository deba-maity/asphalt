extends Node3D

var shadow:=preload("res://scripts/ground_shadow.gd").new()
var attention:=preload("res://scripts/deer_attention.gd").new()
var twig:=preload("res://scripts/browsed_twig.gd").new()
var stag: Node3D
var player: AnimationPlayer
var rig: Skeleton3D
var poll: int
var camera: Camera3D
var backdrop: TextureRect

func set_animal(body: PackedScene,sun: DirectionalLight3D,quality: int) -> void:
	stag=body.instantiate()
	add_child(stag)
	stag.position=Vector3(-.12,0.,-4.18)
	stag.rotation.y=-.35
	rig=stag.find_children("*","Skeleton3D",true,false)[0]
	player=stag.find_children("*","AnimationPlayer",true,false)[0]
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("BrowseAndListen",0.)
	player.advance(0.)
	attention.bind(rig)
	poll=rig.find_bone("Poll")
	var lighting:=preload("res://scripts/chapter_light.gd").new()
	lighting.inspect(stag,sun,"forest-film")
	lighting.select(true)
	lighting.detail(quality)
	var shade:=MeshInstance3D.new()
	add_child(shade)
	shadow.bind(shade,rig,sun,true)
	add_child(twig)
	twig.grow(muzzle())

func mount(cam: Camera3D,screen: TextureRect,plate: Texture2D) -> void:
	camera=cam
	backdrop=screen
	backdrop.texture=plate
	backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	camera.far=18.

func muzzle() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(poll)*Vector3(0.,-.075,.248))

func advance(dt: float,t: float) -> void:
	attention.restore()
	player.seek(minf(5.94,t),true)
	var notice:=smoothstep(1.55,3.35,t)
	attention.observe(stag.position+Vector3(1.28,1.56,2.17),.42*notice,dt)
	twig.respond(muzzle(),t,dt)
	shadow.sample(stag.position)
	var gather:=smoothstep(.18,4.71,t)
	camera.fov=39.2-1.25*gather
	camera.position=stag.position+Vector3(3.12-.23*gather,1.29+.10*gather,2.14-.12*gather)
	var head:=rig.to_global(rig.get_bone_global_pose(poll).origin)
	var target: Vector3=(stag.position+Vector3(.0,1.035,.13)).lerp(head,.10+.11*gather)
	camera.look_at(target)
	backdrop.pivot_offset=backdrop.size*.5
	backdrop.scale=Vector2.ONE*(1.055+.014*gather)
	backdrop.position=Vector2(-backdrop.size.x*.007*gather,0.)
