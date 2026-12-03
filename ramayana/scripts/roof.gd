extends "res://scripts/stage.gd"

const LINES := ["The sea wall. If I can reach it, I can leave these roofs behind.","Two ways across. The high terrace, or the copper awning.","The sea. At last, I can hear it."]
const HOUSES:="res://sets/lanka.glb"
const STREET:="res://sets/lanka-street.glb"
const ATLAS:="res://sets/lanka-street.webp"
const BAKED_STREET:=preload("res://sets/roof-street.gdshader")
var batched:=false
const HORIZON:=preload("res://art/lanka-distant.webp")
const FIRE:=preload("res://scripts/roof_fire.gd")
const WIND:=preload("res://audio/roof-air.ogg")
const TILE_NORMAL:="res://sets/roof-tiles-normal.webp"
var roofs: Array=[]
var fires
var wind: AudioStreamPlayer
var current_roof:=0
var choice:=1
var mode:="travel"
var velocity:=Vector3.ZERO
var heading:=Vector3.FORWARD
var camera_yaw:=0.
var age:=0.
var gather_time:=0.
var flight_time:=0.
var flight_elapsed:=0.
var air_seconds:=.81
var landing_time:=0.
var launch_point:=Vector3.ZERO
var landing_point:=Vector3.ZERO
var passage:=Vector3.FORWARD
var secure:=true
var heel:=false
var caught:=false
var vaulting:=false
var lip_point:=Vector3.ZERO
var max_catch_error:=0.
var max_palm_surface_error:=0.
var max_catch_snap:=0.
var max_sole_gap:=0.
var feedback:=""
var feedback_left:=0.
var done_time:=0.
var failed_jumps:=0
var landings:=0
var heat_light:=0.
var look_time:=0.
var voice_index:=-1
var voice_left:=0.

func _init() -> void:
	actor_type=preload("res://scripts/vanara.gd")
	stage_id="roof"
	backdrop=HORIZON

func _ready() -> void:
	batched=director.profile.quality==0
	set_resource=load(STREET if batched else HOUSES)

func finish_street() -> void:
	if batched:
		var surface:=ShaderMaterial.new()
		surface.shader=BAKED_STREET
		surface.set_shader_parameter("sheet",load(ATLAS))
		for piece: MeshInstance3D in scenery.find_children("*","MeshInstance3D",true,false):
			piece.material_override=surface
	else:
		var tiled:=scenery.find_child("Roofing",true,false) as MeshInstance3D
		var material:=tiled.mesh.surface_get_material(0) as StandardMaterial3D
		material.normal_enabled=true
		material.normal_texture=load(TILE_NORMAL)
		material.normal_scale=.57

func prepare_set() -> void:
	var routes: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/rooftops.json"))
	roofs=routes.roofs
	fires=FIRE.new()
	fires.positions=routes.fires
	add_child(fires)
	finish_street()
	camera.environment.fog_light_color=Color("62586a")
	camera.environment.fog_density=.012
	camera.environment.ambient_light_color=Color("a0a4bc")
	camera.environment.ambient_light_energy=.73
	sun.rotation_degrees=Vector3(-25.,-131.,0.)
	sun.light_color=Color("f5a775")
	sun.light_energy=.72
	var sky:=camera.environment.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter("horizon",.165)
	sky.set_shader_parameter("vertical_span",1.24)
	sky.set_shader_parameter("repeats",1.65)

func prepare_actors() -> void:
	# A cool, shadowless sky fill keeps moving limbs distinct against copper and fire.
	for piece: GeometryInstance3D in hero.find_children("*","GeometryInstance3D",true,false): piece.layers=2
	var sky_fill:=DirectionalLight3D.new()
	sky_fill.rotation_degrees=Vector3(-34.,27.,0.)
	sky_fill.light_color=Color("c6d9f0")
	sky_fill.light_energy=.87
	sky_fill.light_specular=.48
	sky_fill.light_cull_mask=2
	sky_fill.shadow_enabled=false
	add_child(sky_fill)
	wind=AudioStreamPlayer.new()
	wind.stream=WIND
	wind.volume_db=-11.
	add_child(wind)
	wind.finished.connect(func(): if is_inside_tree() and not paused: wind.play())

func prepare_entry() -> void:
	current_roof=clampi(entry_mark,0,roofs.size()-1)
	var roof: Dictionary=roofs[current_roof]
	hero.position=center(current_roof)+Vector3(0,0,float(roof.d)*.20)
	hero.rotation.y=PI
	choose_landing()
	hero.travel(0.,0.)
	fires.step(0.,hero.position,hero.tail_tip())

func begin_play() -> void:
	wind.play()
	if current_roof==0: voice_line(0)
	super.begin_play()

func apply_quality(value: int) -> void:
	if is_instance_valid(scenery) and batched!=(value==0):
		daylight.select(false)
		daylight.surfaces.clear()
		daylight.materials.clear()
		remove_child(scenery)
		scenery.queue_free()
		batched=value==0
		set_resource=load(STREET if batched else HOUSES)
		scenery=set_resource.instantiate()
		add_child(scenery)
		finish_street()
		daylight.inspect(self,sun)
	super.apply_quality(value)
	if fires: fires.detail(value)

func center(id: int) -> Vector3:
	var r: Dictionary=roofs[id]
	return Vector3(r.x,r.y,r.z)

func choose_landing() -> void:
	var options: Array=roofs[current_roof].next
	if options.is_empty():
		choice=-1
		return
	choice=options[0]
	if options.size()>1:
		var lean: float=hero.position.x+input_walk.x*1.21
		choice=options[1] if lean>float(roofs[current_roof].x)+.20 else options[0]
	var r: Dictionary=roofs[choice]
	landing_point=center(choice)
	landing_point.x=clampf(hero.position.x,r.x-r.w*.5+.59,r.x+r.w*.5-.59)
	landing_point.z=r.z+r.d*.5-.55
	passage=(landing_point-hero.position).slide(Vector3.UP).normalized()

func distance_to_lip() -> float:
	var r: Dictionary=roofs[current_roof]
	return hero.position.z-(float(r.z)-float(r.d)*.5)

func look(relative: Vector2) -> void:
	camera_yaw=clampf(camera_yaw-relative.x*.0032,-.78,.78)
	look_time=1.5

func step(delta: float) -> void:
	super.step(delta)
	age+=delta
	feedback_left=maxf(0.,feedback_left-delta)
	look_time=maxf(0.,look_time-delta)
	if look_time<=0.: camera_yaw=move_toward(camera_yaw,0.,delta*.30)
	match mode:
		"travel": travel(delta)
		"gather":
			gather_time=minf(.47,gather_time+delta)
			hero.face_direction(passage,delta,10.)
			hero.leap(gather_time)
		"leap": leap_step(delta)
		"hang":
			age=minf(2.8,age)
			hero.leap(.01+.02*sin(age*3.)*.5,"WallVault")
			lock_palms()
			if age>=2.8: drop()
		"climb":
			landing_time+=delta
			hero.leap(landing_time,"WallVault")
			if landing_time<=.67:
				lock_palms()
				launch_point=hero.position
			else:
				var mix_t:=smoothstep(.67,1.02,landing_time)
				hero.position=launch_point.lerp(landing_point,mix_t)
			if landing_time>=1.01:
				director.audio.effect("tile-land",-10.,1.08)
				arrive()
		"fall":
			hero.position.y-=delta*(2.6+age*7.)
			hero.position+=passage*delta*.46
			hero.leap(1.15)
			if age>.86:
				director.retry()
				return
		"finish":
			done_time+=delta
			hero.travel(0.,delta)
			if done_time>maxf(1.25,director.audio.line_seconds("roofline-2",2.0)):
				director.stage_complete()
				return
	var reading:=0.
	if choice>=0 and mode in ["travel","gather","leap"]:
		reading=.78*(1.-smoothstep(.35,2.0,distance_to_lip())) if mode=="travel" else .85
	hero.attention.look_at_point(landing_point+Vector3.UP*.12,reading,delta)
	fires.step(delta,hero.position,hero.tail_tip())
	var land_height:=float(roofs[choice].y) if heel and mode=="leap" and choice>=0 else float(roofs[current_roof].y)
	shadow.position=Vector3(hero.position.x,land_height+.014,hero.position.z)
	shadow.visible=mode in ["travel","gather","finish"] or (mode=="leap" and heel)
	voice_left=maxf(0.,voice_left-delta)
	heat_light+=delta
	if quality>0 and heat_light>.12:
		heat_light=0.
		sun.light_energy=.72+.052*sin(time*1.7)+.023*sin(time*4.3)
	frame_camera(delta)
	update_hint()

func travel(delta: float) -> void:
	var direction:=Vector3(input_walk.x,0,input_walk.y).rotated(Vector3.UP,camera_yaw*.55)
	var goal:=direction*(4.47 if Input.is_physical_key_pressed(KEY_SHIFT) or use_qa_move or touch_move.length()>.82 else 2.88)
	velocity=velocity.move_toward(goal,delta*(10. if goal.length()>.1 else 15.))
	var next: Vector3=hero.position+velocity*delta
	var r: Dictionary=roofs[current_roof]
	next.x=clampf(next.x,r.x-r.w*.5+.13,r.x+r.w*.5-.13)
	next.z=clampf(next.z,r.z-r.d*.5+.095,r.z+r.d*.5-.14)
	var pace: float=hero.position.distance_to(next)/maxf(.001,delta)
	hero.position=next
	choose_landing()
	if pace>.13:
		heading=velocity.normalized()
		hero.face_direction(heading,delta,11.5)
	elif choice>=0 and distance_to_lip()<1.9: hero.face_direction(passage,delta,4.)
	hero.travel(pace,delta)
	if not hero.stride.landed.is_empty(): director.audio.effect("stone-step",-19.,.84+.12*sin(time))

func action(pressed: bool) -> void:
	if pressed and mode=="travel" and choice>=0:
		if distance_to_lip()>1.58:
			feedback="Move to the far edge of the roof."
			feedback_left=2.0
			return
		choose_landing()
		mode="gather"
		velocity=Vector3.ZERO
		gather_time=0.
		hero.leap(0.)
	elif not pressed and mode=="gather":
		mode="leap"
		launch_point=hero.position
		flight_time=.38
		flight_elapsed=0.
		var horizontal:=Vector2(launch_point.x,launch_point.z).distance_to(Vector2(landing_point.x,landing_point.z))
		air_seconds=clampf(.60+horizontal*.040+maxf(0.,landing_point.y-launch_point.y)*.043,.64,.88)
		heel=false
		caught=false
		vaulting=float(roofs[choice].y)-float(roofs[current_roof].y)>.93
		lip_point=Vector3(landing_point.x,landing_point.y+.018,float(roofs[choice].z)+float(roofs[choice].d)*.5-.085)
		secure=gather_time>=.23 and Vector2(launch_point.x,launch_point.z).distance_to(Vector2(landing_point.x,landing_point.z))<=5.62
		director.audio.effect("tile-slip",-12.,.94)
	elif pressed and mode=="hang":
		mode="climb"
		caught=true
		landing_time=0.
		launch_point=hero.position
		director.audio.effect("tile-slip",-14.,.72)

func leap_step(delta: float) -> void:
	flight_elapsed+=delta
	if flight_elapsed<=.11: flight_time=.38+flight_elapsed
	elif flight_elapsed<.11+air_seconds: flight_time=.49+.81*(flight_elapsed-.11)/air_seconds
	else: flight_time=1.30+flight_elapsed-.11-air_seconds
	var reaching:=not secure or vaulting
	var towards:=passage.slerp(Vector3.FORWARD,smoothstep(.72,1.21,flight_time)) if reaching else passage
	hero.face_direction(towards,delta,15.)
	var airborne:=clampf((flight_time-.49)/.81,0.,1.)
	var target: Vector3=lip_point-Basis(Vector3.UP,PI)*hero.catch_offset if reaching else landing_point
	var planar:=launch_point.lerp(target,airborne)
	var apex: float=air_seconds*air_seconds*2.26
	hero.position=planar+Vector3.UP*(4.*airborne*(1.-airborne)*apex)
	hero.leap(flight_time,"LedgeReach" if reaching else "LedgeLeap")
	if airborne>=1. and not heel:
		heel=true
		if not secure or vaulting:
			mode="climb" if secure else "hang"
			age=0.
			landing_time=0.
			var before: Vector3=hero.position
			hero.rotation.y=PI
			hero.leap(0.,"WallVault")
			lock_palms()
			max_catch_snap=maxf(max_catch_snap,hero.position.distance_to(before))
			launch_point=hero.position
			director.audio.effect("tile-slip",-9.,.77)
			return
		max_sole_gap=maxf(max_sole_gap,absf(hero.sole_height("l")-landing_point.y))
		director.audio.effect("tile-land",-6.2,.91)
	var driving:=input_walk.y<-.38 and secure
	if flight_time>=(1.86 if driving else 2.04): arrive(driving)

func lock_palms() -> void:
	hero.position+=lip_point-hero.palms()
	max_catch_error=maxf(max_catch_error,hero.palms().distance_to(lip_point))
	for side in ["l","r"]:
		var p: Vector3=hero.palm(side)
		max_palm_surface_error=maxf(max_palm_surface_error,Vector2(p.y-lip_point.y,p.z-lip_point.z).length())

func arrive(driving: bool=false) -> void:
	current_roof=choice
	hero.position=landing_point
	director.remember_trail(current_roof)
	landings+=1
	if current_roof==2: voice_line(1)
	elif current_roof==6: voice_line(2)
	choose_landing()
	mode="travel" if choice>=0 else "finish"
	feedback="The sea is ahead." if choice<0 else ""
	feedback_left=1.6
	age=0.
	velocity=passage*1.30 if driving and choice>=0 else Vector3.ZERO

func drop() -> void:
	mode="fall"
	age=0.
	failed_jumps+=1
	feedback="The tile gives way."
	feedback_left=1.0

func voice_line(index: int) -> void:
	voice_index=index
	voice_left=director.audio.line_seconds("roofline-"+str(index),2.6)
	director.audio.speak("roofline-"+str(index))

func frame_camera(delta: float) -> void:
	var bias:=passage if mode!="travel" else Vector3.FORWARD
	var forward:=Vector3.FORWARD.lerp(bias,.53).rotated(Vector3.UP,camera_yaw).normalized()
	var side:=forward.cross(Vector3.UP)
	var gap:=sin(PI*clampf((flight_time-.49)/.81,0.,1.)) if mode=="leap" else 0.
	var contact:=smoothstep(1.12,1.44,flight_time) if mode=="leap" else (1. if mode in ["hang","climb"] else 0.)
	var eye: Vector3=hero.position-forward*(3.41+.54*gap-.61*contact)+side*(1.04+gap*1.26+.93*contact)+Vector3.UP*(1.96+.25*gap-.33*contact)
	var interest: Vector3=hero.position+forward*(1.21+.52*gap-.41*contact)+Vector3.UP*(1.03-.23*contact)
	if mode=="gather":
		interest=interest.lerp(landing_point+Vector3.UP*.85,.18)
	camera.fov=lerpf(camera.fov,50.+5.*gap-2.6*contact,1.-exp(-delta*4.))
	camera_to(eye,interest,delta,7.5)

func update_hint() -> void:
	var detail:=feedback if feedback_left>0. else ""
	match mode:
		"travel":
			var name: String=roofs[current_roof].name
			if detail.is_empty():
				detail="Choose the left terrace or the copper awning." if roofs[current_roof].next.size()>1 else "Cross to the far edge."
				if distance_to_lip()<1.6 and choice>=0: detail="Hold to gather. Release to leap."
			hint(name,detail,"Leap" if distance_to_lip()<1.8 else "")
		"gather": hint("Measure the gap","Release when his weight drops into his heels.","Release",gather_time/.40)
		"hang": hint("The edge is crumbling","Pull yourself onto the terrace.","Climb",1.-age/2.8)
		"fall": hint("","[A loose tile falls into the street.]")
		"finish": hint("The sea wall","[The wind turns seaward.]")
		_: hint("","")
	if voice_left>0. and director.hud.stage_subtitle:
		director.hud.stage_subtitle.text="Hanuman  ·  "+str(LINES[voice_index])
	elif voice_index>=0 and director.hud.stage_subtitle and director.hud.stage_subtitle.text.begins_with("Hanuman  ·"): director.hud.stage_subtitle.text=""

func clear_input() -> void:
	super.clear_input()
	velocity=Vector3.ZERO
	if mode=="gather": mode="travel"

func state_description() -> String:
	return "Lanka · "+str(roofs[current_roof].name) if not roofs.is_empty() else "Lanka"
