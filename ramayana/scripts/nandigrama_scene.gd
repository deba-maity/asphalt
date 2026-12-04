extends Node3D

const BLOCK:=preload("res://scripts/nandigrama_blocking.gd")
var projection:=preload("res://scripts/chapter_plate.gd").new()
var shadow:=preload("res://scripts/ground_shadow.gd").new()
var bench: Node3D
var sandals: Node3D
var bharata
var screen: TextureRect
var camera: Camera3D
var palms:=Vector2i(-1,-1)

func stage_regent(actor,light: DirectionalLight3D,plate: Texture2D,seat: PackedScene,shoes: PackedScene,back: TextureRect,cam: Camera3D,line: int) -> void:
	bharata=actor
	screen=back
	camera=cam
	if not bench:
		projection.set_shader_parameter("capture_eye",Vector3(.92,1.52,-1.77))
		projection.set_shader_parameter("capture_back",Vector2(.461,.887).normalized())
		bench=seat.instantiate()
		add_child(bench)
		bench.position=BLOCK.ORIGIN+BLOCK.SEAT
		sandals=shoes.instantiate()
		add_child(sandals)
		var lighting:=preload("res://scripts/chapter_light.gd").new()
		lighting.inspect(self,light,"forest-film")
		lighting.select(true)
		var shade:=MeshInstance3D.new()
		add_child(shade)
		shadow.bind(shade,bharata.rig,light)
		palms=Vector2i(bharata.rig.find_bone("hand_l"),bharata.rig.find_bone("hand_r"))
		var footshade:=MeshInstance3D.new()
		var footplane:=PlaneMesh.new()
		footplane.size=Vector2(1.26,.83)
		footshade.mesh=footplane
		var tone:=ShaderMaterial.new()
		tone.shader=preload("res://sets/contact.gdshader")
		footshade.material_override=tone
		add_child(footshade)
		footshade.position=bench.position+Vector3.UP*.009
	projection.mount(back,plate)
	camera.far=18.
	bharata.transform=Transform3D(Basis.IDENTITY,BLOCK.ORIGIN)
	bharata.carry(null)
	bharata.play("chapter/SeatTheSandals" if line==0 else "chapter/KeepTheSeat",line==0,0.)
	bharata.show()

func advance(dt: float,t: float,scene_t: float,line_t: float,voice: Dictionary,line: int) -> void:
	var settled:=line>0 or t>=BLOCK.FREE
	var goal:=BLOCK.ORIGIN+BLOCK.REST
	var eyes:=Vector3(.48,1.67,-1.50)
	var regard:=smoothstep(3.12,4.60,t) if line==0 else .0
	bharata.step(dt,scene_t,line_t,voice if line==0 else {},"tender",1.,t,goal.lerp(eyes,regard*.81))
	shadow.sample(bharata.position)
	if settled:
		sandals.transform=Transform3D(Basis.IDENTITY,goal)
	else:
		var rig: Skeleton3D=bharata.rig
		var l:=rig.to_global(rig.get_bone_global_pose(palms.x)*Vector3(0.,.073,.016))
		var r:=rig.to_global(rig.get_bone_global_pose(palms.y)*Vector3(0.,.084,.018))
		var x:=(l-r).normalized()
		var z:=x.cross(Vector3.UP).normalized()
		var held:=Transform3D(Basis(x,z.cross(x),z),(l+r)*.5+Vector3.UP*.040)
		sandals.transform=held.interpolate_with(Transform3D(Basis.IDENTITY,goal),smoothstep(BLOCK.LAND-.08,BLOCK.LAND+.07,t))
	if line==0:
		var lower:=smoothstep(.30,2.50,t)
		var lift:=smoothstep(3.09,5.28,t)
		camera.fov=38.-3.5*lower+1.2*lift
		camera.position=BLOCK.ORIGIN+Vector3(1.41-.25*lower,1.65-.51*lower+.37*lift,2.48-.17*lower)
		camera.look_at(BLOCK.ORIGIN+Vector3(.0,1.27-.36*lower+.28*lift,.22+.14*lower))
	else:
		var reveal:=smoothstep(.33,4.56,t)
		camera.fov=33.+3.*reveal
		camera.position=BLOCK.ORIGIN+Vector3(.49+.38*reveal,1.095+.39*reveal,1.61+.85*reveal)
		camera.look_at(BLOCK.ORIGIN+Vector3(-.017,.818+.29*reveal,.53-.31*reveal))
	projection.photograph(camera,screen.size.aspect())
