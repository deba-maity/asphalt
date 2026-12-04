extends Node3D

const POT:=preload("res://scripts/forest_pot.gd")

var pitcher: Node3D
var water: Node3D
var camera: Camera3D
var cast: Dictionary

func arrange(people: Dictionary,jar: PackedScene,cam: Camera3D,light: DirectionalLight3D,line: int,quality: int) -> void:
	cast=people
	camera=cam
	if not pitcher:
		pitcher=jar.instantiate()
		add_child(pitcher)
		water=pitcher.find_child("SurfaceWater",true,false) as Node3D
		var clay:=preload("res://scripts/chapter_light.gd").new()
		clay.inspect(pitcher,light,"forest-film")
		clay.select(true)
		clay.detail(quality)
	cast.sita.position=Vector3(-.48,0.,.22)
	cast.sita.rotation.y=.58
	cast.lakshmana.position=Vector3(1.05,0.,-.12)
	cast.lakshmana.rotation.y=-1.03
	cast.rama.position=Vector3(.26,0.,-.74)
	cast.rama.rotation.y=-.76
	for id: String in ["sita","lakshmana","rama"]:
		var person=cast[id]
		person.visible=id in [["sita","rama"],["lakshmana"],["rama"]][line]
		person.carry(null)
		var clip: String={"sita":"LiftThePitcher","lakshmana":"UnderTheEaves","rama":"FiveBanyans"}[id]
		var speaking: bool=id==["sita","lakshmana","rama"][line]
		person.play("shelter/"+(clip if speaking or id=="sita" else "AtHome"),speaking,.57)
	pitcher.visible=cast.sita.visible
	camera.far=9.
	light.light_color=Color("ffe2af")

func advance(delta: float,t: float,scene_t: float,line_t: float,voice: Dictionary,line: int) -> void:
	var lead: String=["sita","lakshmana","rama"][line]
	var weight:=smoothstep(.42,3.8,t)
	var jar_time:=t if line==0 else 4.42+.40*sin(scene_t*1.5)
	var held: Transform3D=cast.sita.global_transform*POT.jar_pose(jar_time)
	pitcher.global_transform=held
	if water:
		var level:=water.global_transform
		level.basis=Basis(Vector3.UP,cast.sita.rotation.y).scaled(Vector3.ONE*cast.sita.scale.x)
		water.global_transform=level
	for id: String in ["sita","lakshmana","rama"]:
		var person=cast[id]
		if not person.visible: continue
		var speaking:=id==lead
		var partner: String=["rama","sita","lakshmana"][line] if speaking else lead
		var focus: Vector3=cast[partner].face_acting.eyes_world()
		if line==0 and id=="sita": focus=focus.lerp(held.origin+Vector3.UP*.28,.82*(1.-smoothstep(1.25,2.54,t)))
		if line==1 and id=="lakshmana": focus=focus.lerp(Vector3(.69,2.40,-.03),.87*smoothstep(.32,1.23,t)*(1.-smoothstep(2.35,3.73,t)))
		if line==2 and id=="rama": focus=focus.lerp(Vector3(-1.8,1.64,7.),.78*smoothstep(1.01,2.78,t))
		person.step(delta,scene_t,line_t,voice if speaking else {},"warm",1.,jar_time if id=="sita" else t,focus)
	if line==0:
		camera.fov=36.2
		camera.position=Vector3(.02+.08*weight,1.25+.20*weight,2.18+.15*weight)
		camera.look_at(Vector3(-.32,1.16+.19*weight,.17))
	elif line==1:
		camera.fov=39.
		camera.position=Vector3(.35+.07*weight,1.55+.035*weight,2.13-.13*weight)
		camera.look_at(Vector3(.78,1.43+.055*sin(weight*PI),-.10))
	else:
		camera.fov=36.
		camera.position=Vector3(-.57-.08*weight,1.53+.04*weight,1.52-.15*weight)
		camera.look_at(Vector3(.21,1.43,-.68))
