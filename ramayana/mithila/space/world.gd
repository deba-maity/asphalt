extends Control

const ASSETS:=preload("res://mithila/space/assets.gd")
const PERFORMER:=preload("res://mithila/space/performer.gd")
const SHADOW:=preload("res://scripts/ground_shadow.gd")
const STAVE:=preload("res://mithila/space/palace_stave.gd")
const REST:=preload("res://scripts/bow_rest.gd")
const CEREMONY:=preload("res://scripts/ceremonial_bow.gd")
const STANCE:=Vector3(0,0,.10)
const STANCE_YAW:=PI
const ROAD_BOUNDS:=Rect2(-3.02,-8.25,6.24,19.8)
const FOOTHILLS=preload("res://mithila/space/promise/foothills.gd")
var hills:MeshInstance3D
var hill_region:=""
const COURT_BOUNDS:=Rect2(-6.75,-4.27,13.5,11.8)
var director
var location:=""
var viewport:=SubViewport.new()
var programs:=preload("res://mithila/space/native_rehearsal.gd").new()
var picture:=TextureRect.new()
const LENS=preload("res://mithila/space/promise/grade.gdshader")
var last_grade:ShaderMaterial
var grade_level:=-1
var cast_focus:=preload("res://mithila/space/company/focus.gd").new()
var world:=Node3D.new()
var camera:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var actors: Dictionary={}
var lead:="rama"
var shoulder_weight:=.0
var shoulder_side:=1.
var aim_lens:=.0
var animation_age: Dictionary={}
var shadows: Dictionary={}
var pigments:=preload("res://mithila/space/pigments.gd").new()
var contact:=preload("res://mithila/space/promise/sole.gd").new()
var silhouette:=preload("res://mithila/space/shadow_study.gd").new()
var environment_meshes:=0
var river_view:RefCounted
var figure_root: Node3D
var set_root: Node3D
var warm_air:Texture2D
var orchard
var bow
var bow_table
var staff: Node3D
var phase:=0
var quality:=0
var elapsed:=0.
var scale_factor:=1.
var target_pixels:=Vector2i.ZERO
var frame_ready:=false
var prepared:=false
var public_gallery: RefCounted
var adapting:=0.
var late:=0.
var on_time:=0.
var last_sample:=0
var yaw:=0.
var sight_yaw:=0.
var sight_pitch:=.19
var clear_party:=false
var party_lift:=.0
var awnings:Array[Vector4]=[]
var sight_length:=3.81
var tracking:=Vector3.ZERO
var tracking_rate:=Vector3.ZERO
var sprint_fov_weight:=.0
var pitch:=.19
var distance:=3.38
var stage_branches:ShaderMaterial
var stage_leaves:ShaderMaterial
var camera_eye:=Vector3.ZERO
var camera_query:=PhysicsShapeQueryParameters3D.new()
var has_camera_solids:=false
var focus_point:=Vector3.ZERO
var directed_frame:=false
var manual_camera:=false
var hand_drag:=false
var orbit_finger:=-1
var move_finger:=-1
var touch_origin:=Vector2.ZERO
var touch_axes:=Vector2.ZERO
var shadow_planes: Dictionary={}
var has_shown:=false
var frozen:=false
var intervals:=PackedFloat32Array()
var timing_cursor:=0
var interval_count:=0

func make(owner_director,id: String) -> void:
	director=owner_director
	location=id
	pigments.location=id
	intervals.resize(240)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.own_world_3d=true
	viewport.handle_input_locally=false
	viewport.gui_disable_input=true
	viewport.audio_listener_enable_3d=false
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.positional_shadow_atlas_size=0
	add_child(viewport)
	viewport.add_child(world)
	world.add_child(camera)
	var clearance:=SphereShape3D.new()
	clearance.radius=.16
	camera_query.shape=clearance
	camera_query.collision_mask=16
	camera.near=.075
	camera.far=102.
	camera.current=true
	camera.cull_mask=1
	camera.fov=48.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("a1cbca")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffedcf")
	env.ambient_light_energy=.78
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	camera.environment=env
	world.add_child(sun)
	sun.rotation_degrees=Vector3(-48.,-33.,0.)
	sun.light_color=Color("ffeed7")
	# The architecture is already lit in the paintings. Light the cast's
	# physical surfaces separately, including saddles, tusks and the pelts.
	sun.light_cull_mask=preload("res://mithila/space/company/library.gd").CAST_LIGHT
	sun.light_energy=.91
	sun.light_specular=.54
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=18.
	sun.shadow_bias=.09
	sun.shadow_normal_bias=1.4
	figure_root=Node3D.new()
	world.add_child(figure_root)
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.texture=viewport.get_texture()
	# Use the same colour response for free play, the road and the assembly.
	# The wedding and the walking stages supply their own light cues.
	var grade:=ShaderMaterial.new()
	grade.shader=LENS
	picture.material=grade
	picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	silhouette.attach(self,viewport,0)
	contact.setup(world)
	apply_quality(director.profile.quality)
	match id:
		"road": yaw=.08;distance=3.16
		"lift": yaw=.33;distance=3.48
		_: yaw=.20;distance=3.7

func configure_pixels() -> void:
	var window:=Vector2(get_window().size)
	if window.x<16. or window.y<16.: window=Vector2(1280,720)
	var ceiling: float=[648.,900.,1080.][quality]
	var size_f:=window*minf(1.,ceiling/window.y)*scale_factor
	var pixels:=Vector2i(maxi(128,roundi(size_f.x*.5)*2),maxi(80,roundi(size_f.y*.5)*2))
	if pixels!=target_pixels:
		target_pixels=pixels
		viewport.size=pixels

func apply_quality(level: int) -> void:
	quality=clampi(level,0,2)
	if is_instance_valid(hills):FOOTHILLS.detail_for(hills,quality,hill_region)
	scale_factor=1.
	late=0.;adapting=0.;on_time=0.;last_sample=0
	silhouette.apply_quality(quality)
	viewport.mesh_lod_threshold=[2.35,1.65,1.0][quality]
	sun.directional_shadow_max_distance=19. if quality==2 else 12.
	viewport.msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
	for patch in shadow_planes.values(): patch.visible=quality==0
	configure_pixels()

func build(cache: Dictionary) -> void:
	if prepared: return
	if phase==0:
		pigments.fire=location=="wedding"
		pigments.sunset=.90 if pigments.fire else 0.
		set_root=cache[ASSETS.environment_path(location)].instantiate()
		world.add_child(set_root)
		register_solid_walls(set_root)
		for mesh: MeshInstance3D in set_root.find_children("*","MeshInstance3D",true,false):
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			environment_meshes+=1
			if mesh.name=="River":
				var water:=ShaderMaterial.new()
				water.shader=preload("res://mithila/space/river.gdshader")
				water.set_shader_parameter("heavens",cache[ASSETS.HEAVENS])
				water.set_shader_parameter("cloud_depth",cache.get(ASSETS.CLOUD_DEPTH))
				water.set_shader_parameter("cloud_dusk",pigments.sunset)
				water.set_shader_parameter("hills",preload("res://mithila/space/art/horizon.webp"))
				if location=="road":
					water.set_shader_parameter("videha",cache[ASSETS.CITADEL].get_meta("reflection"))
					water.set_shader_parameter("on_approach",true)
				mesh.material_override=water
			elif mesh.name=="DistantHillPainting":
				mesh.extra_cull_margin=500.
				var horizon:=ShaderMaterial.new()
				horizon.shader=preload("res://mithila/space/horizon.gdshader")
				horizon.set_shader_parameter("heavens",cache[ASSETS.HEAVENS])
				horizon.set_shader_parameter("cloud_depth",cache.get(ASSETS.CLOUD_DEPTH))
				horizon.set_shader_parameter("sunset",pigments.sunset)
				horizon.set_shader_parameter("terrain",true)
				if location!="road":
					hill_region="palace"
					hills=FOOTHILLS.install(set_root,camera,quality,hill_region,pigments.sunset)
				horizon.set_shader_parameter("painting",preload("res://mithila/space/art/horizon.webp"))
				mesh.material_override=horizon
			elif mesh.name in ["MarbleCourt", "Riverbank"]:
				# Register the walkable path and the layered ceremonial inlay to the rig's ground plane.
				mesh.position.y+=.017 if mesh.name=="Riverbank" else .006
				if location=="wedding" and mesh.name=="MarbleCourt":
					preload("res://mithila/space/scenery/ceremony.gd").wedding_paving(mesh)
				light_ground(mesh, cache[ASSETS.floor_light(location)])
			else: pigments.finish_mesh(mesh)
		if location=="road":
			hills=FOOTHILLS.install(set_root,camera,quality)
			var city:=MeshInstance3D.new()
			city.mesh=cache[ASSETS.CITADEL]
			var plaster:=ShaderMaterial.new()
			plaster.shader=preload("res://mithila/space/promise/videha.gdshader")
			plaster.set_shader_parameter("sandstone",preload("res://mithila/space/art/sandstone.webp"))
			city.material_override=plaster
			city.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			set_root.add_child(city)
			environment_meshes+=1
		orchard=preload("res://mithila/space/promise/film_grove.gd").new()
		orchard.build(set_root,cache,location=="road",pigments.sunset)
		preload("res://mithila/space/scenery/ceremony.gd").assemble(set_root,cache,location,pigments.sunset)
		if location=="road":FOOTHILLS.plant_bank(hills,quality,orchard.grove.canopy)
	elif phase<=ASSETS.CAST[location].size():
		var identity: String=ASSETS.CAST[location][phase-1]
		var actor:=PERFORMER.new()
		figure_root.add_child(actor)
		actor.assemble(identity,location,cache)
		actor.studio_fit.costume(actor,location)
		pigments.finish_tree(actor, identity)
		silhouette.cast_actor(actor,cache[ASSETS.silhouette_path(ASSETS.files(identity,location)[0])])
		actors[identity]=actor
		var patch:=MeshInstance3D.new()
		world.add_child(patch)
		var shadow:=SHADOW.new()
		shadow.bind(patch,actor.rig,sun)
		shadow_planes[identity]=patch
		shadows[identity]=shadow
		patch.visible=quality==0
		place_actor(identity,actor)
	else:
		if location in ["lift","janaka","thunder"]: place_bow()
		if location in ["road","janaka","thunder"]:
			staff=cache[ASSETS.STAFF].instantiate()
			world.add_child(staff)
			pigments.finish_tree(staff)
			silhouette.cast_tree(staff)
			sync_staff()
		if location=="wedding":
			var pavilion: Node3D=cache[ASSETS.BASE+"wedding-pavilion.glb"].instantiate()
			world.add_child(pavilion)
			register_solid_walls(pavilion)
			for mesh: MeshInstance3D in pavilion.find_children("*","MeshInstance3D",true,false):
				if mesh.name=="SacredFireCourt": light_ground(mesh,cache[ASSETS.floor_light(location)],true)
				pigments.finish_mesh(mesh)
			make_fire()
		if location!="road":
			public_gallery=preload("res://mithila/space/promise/festival.gd").new()
			public_gallery.guests(world,cache,location=="wedding")
			public_gallery.ground_ink.set_shader_parameter("span",48.)
			public_gallery.ground_ink.set_shader_parameter("cover_map",cache[ASSETS.floor_light(location)])
		prepared=true
	phase+=1

func light_ground(mesh: MeshInstance3D, light_map: Texture2D,only_inlay:=false) -> void:
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in mesh.mesh.get_surface_count():
		var original:=mesh.mesh.surface_get_material(index) as StandardMaterial3D
		if only_inlay and original.resource_name!="inlay": continue
		var painted:=ShaderMaterial.new()
		painted.shader=preload("res://mithila/space/ground.gdshader")
		if original.albedo_texture:
			painted.set_shader_parameter("cloth_and_stone",original.albedo_texture)
		painted.set_shader_parameter("tint",original.albedo_color)
		painted.set_shader_parameter("ground_light",light_map)
		painted.set_shader_parameter("meadow",original.resource_name=="turf")
		pigments.tint(painted)
		silhouette.receive(painted)
		mesh.set_surface_override_material(index,painted)

func register_solid_walls(root: Node3D) -> void:
	for obstacle: StaticBody3D in root.find_children("*","StaticBody3D",true,false):
		obstacle.collision_layer=16
		obstacle.collision_mask=0
		has_camera_solids=true

func clear_sight(focus: Vector3,eye: Vector3) -> Vector3:
	if not has_camera_solids: return eye
	var arm:=eye-focus
	camera_query.transform=Transform3D(Basis.IDENTITY,focus)
	camera_query.motion=arm
	var hit:=world.get_world_3d().direct_space_state.cast_motion(camera_query)
	if hit.size()==2 and hit[0]<.999:
		return focus+arm*maxf(.09,hit[0]-.025)
	return eye

func performance_delta(id: String,dt: float,principal: bool) -> float:
	# Dialogue close-ups keep full-rate lips and eyes. A distant listener can hold a pose between frames.
	if dt==0. or principal or not has_shown:
		animation_age[id]=0.
		return dt
	var who=actors[id]
	# Frame the entire body, including the reach of an arm outside the
	# head's silhouette. A long lens can make a distant listener prominent.
	var relative: Vector3=who.position+Vector3.UP*.94-camera.global_position
	var basis:=camera.global_basis
	var depth:=-relative.dot(basis.z)
	var half_height:=maxf(.0,depth)*tan(deg_to_rad(camera.fov*.5))
	var half_width:=half_height*float(viewport.size.x)/maxf(1.,viewport.size.y)
	var seen:=depth>-.66 and absf(relative.dot(basis.y))<half_height+1.13 and absf(relative.dot(basis.x))<half_width+.94
	var featured:=seen and half_height<3.53
	var age:=float(animation_age.get(id,0.))+dt
	# Never round a nearly-on-time foreground frame down to half speed.
	var period:=.061 if seen else .119
	if not featured and age<period:
		animation_age[id]=age
		return -1.
	animation_age[id]=0.
	return age

func place_actor(id: String,actor) -> void:
	var places: Dictionary
	if location=="road":
		places={"rama":Vector3(.1,0,6.4),"lakshmana":Vector3(-1.08,0,7.53),"vishvamitra":Vector3(.96,0,3.75)}
		actor.rotation.y=PI
	elif location=="wedding":
		if id in ["rama","sita"]:
			actor.transform=preload("res://mithila/space/promise/pair.gd").mark(id,true)
			return
		places={"janaka":Vector3(-2.24,0,-1.38),"dasharatha":Vector3(2.32,0,-1.65),"lakshmana":Vector3(2.95,0,-2.81)}
		actor.rotation.y=.96 if id=="janaka" else -.92
	else:
		places={"rama":Vector3(-.39,0,3.45) if location=="lift" else STANCE,"janaka":Vector3(1.5,0,-2.24),"sita":Vector3(2.53,0,-1.59),"vishvamitra":Vector3(1.53,0,1.34)}
		actor.rotation.y={"rama":STANCE_YAW,"janaka":-.42,"sita":-.64,"vishvamitra":-2.34}[id]
		if id in ["janaka","sita"]:
			places[id]=Vector3(-1.84,0,-2.36) if id=="janaka" else Vector3(-2.86,0,-1.66)
			actor.rotation.y=.735 if id=="janaka" else 1.078
	actor.position=places[id]

func place_bow() -> void:
	var mount:=Node3D.new()
	world.add_child(mount)
	mount.position=STANCE
	mount.rotation.y=STANCE_YAW
	bow=STAVE.new()
	mount.add_child(bow)
	var stands:=REST.new()
	world.add_child(stands)
	# The rest is built in exactly the space in which the bow is carried.
	var rest_rig:=Skeleton3D.new()
	mount.add_child(rest_rig)
	stands.build(bow,rest_rig)
	bow_table=preload("res://mithila/space/promise/court_rest.gd").new()
	bow_table.build(self)
	if location=="lift":
		var floor_plan:=preload("res://mithila/space/court_walk.gd").new()
		for witness in ["janaka","sita"]:
			floor_plan.keep_clear(actors[witness].position,.52)
		var cradle:=CEREMONY.orientation(0.)
		for side in [-1.,1.]:
			var foot:=CEREMONY.REST+cradle*Vector3(bow.curve(.53,side,0.))
			floor_plan.keep_clear(mount.to_global(foot),.36)
		floor_plan.keep_clear(mount.to_global(CEREMONY.REST),.33)
		actors.rama.walk_clearance=floor_plan
	rest_rig.queue_free()
	pigments.finish_tree(mount)
	pigments.finish_tree(stands)
	silhouette.cast_tree(mount)
	silhouette.cast_tree(stands)
	if location=="thunder": bow.at_rest_after_break(0.,CEREMONY.grip(CEREMONY.END))
	else: bow.pose_with_load(CEREMONY.REST,CEREMONY.draw_hand(0.),0.)

func make_fire() -> void:
	warm_air=preload("res://mithila/space/promise/hearth.gd").new().build(world)

func grip_bow(t: float) -> void:
	var hero=actors.rama
	var left: Vector3=bow.to_local(hero.palm(true,true))
	var right: Vector3=bow.to_local(hero.palm(false))
	# Let the forward shoulder open with the string, then ease back as
	# the wood breaks. All fragments and the final grip share this mark.
	var load_arm:=smoothstep(1.59,2.661,t)*(1.-smoothstep(CEREMONY.BREAK,3.74,t))
	left+=Vector3(.024,-.026,.071)*load_arm
	bow.broken=t>=CEREMONY.BREAK
	bow.pose_with_load(left,right,t)
	hero.stave=bow
	var grip:=smoothstep(.38,.806,t)
	var brace:=grip*(1.-smoothstep(1.28,1.62,t))
	var string:=smoothstep(1.69,1.951,t)*(1.-smoothstep(CEREMONY.BREAK,CEREMONY.BREAK+.11,t))
	hero.bearing=Vector3(grip,brace,string)

func sync_staff() -> void:
	if not staff or not actors.has("vishvamitra"): return
	var sage=actors.vishvamitra
	staff.global_transform=sage.pilgrim.staff_transform()

func sync_shadow(id: String) -> void:
	if quality==0 and shadows.has(id): shadows[id].sample(actors[id].position)

func axes(input: Vector2) -> Vector3:
	return Vector3(cos(yaw)*input.x+sin(yaw)*input.y,0.,-sin(yaw)*input.x+cos(yaw)*input.y)

func sprinting(raw:Vector2)->bool:
	if director.profile.held(KEY_SHIFT):return true
	if move_finger>=0 and raw.length()>.84:return true
	for pad in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_STICK):return true
		if Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)).length()>.88:return true
	return false

func movement() -> Vector2:
	var right:bool=director.profile.held(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left:bool=director.profile.held(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var forward:bool=director.profile.held(KEY_W) or Input.is_key_pressed(KEY_UP)
	var back:bool=director.profile.held(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var v:=Vector2(float(right)-float(left),float(back)-float(forward))+touch_axes
	if Input.get_connected_joypads().size():
		var d:=Input.get_connected_joypads()[0]
		var pad:=Vector2(Input.get_joy_axis(d,JOY_AXIS_LEFT_X),Input.get_joy_axis(d,JOY_AXIS_LEFT_Y))
		if pad.length()>.18: v+=pad
	return v.limit_length(1.)

func recenter() -> void:
	if not actors.has(lead): return
	manual_camera=false
	directed_frame=false
	yaw=wrapf(actors[lead].rotation.y+PI,-PI,PI)
	pitch=.19
	distance=3.81 if location=="road" else 3.48

func take_camera() -> void:
	if directed_frame and has_shown:
		var arm:=camera_eye-focus_point
		var arm_length:=arm.length()
		if arm_length>.1:
			yaw=atan2(arm.x,arm.z)
			pitch=clampf(asin(clampf(arm.y/arm_length,-1.,1.)),-.05,.69)
			distance=clampf(arm_length,2.,5.75)
	directed_frame=false
	manual_camera=true

func look(relative: Vector2) -> void:
	relative*=director.profile.sensitivity
	take_camera()
	yaw=wrapf(yaw-relative.x*.005,-PI,PI)
	pitch=clampf(pitch+relative.y*.003,-.05,.69)

func orbit_input(dt: float) -> void:
	var horizontal:=float(director.profile.held(KEY_L))-float(director.profile.held(KEY_J))
	var vertical:=float(director.profile.held(KEY_K))-float(director.profile.held(KEY_I))
	if Input.get_connected_joypads().size():
		var d:=Input.get_connected_joypads()[0]
		var pad:=Vector2(Input.get_joy_axis(d,JOY_AXIS_RIGHT_X),Input.get_joy_axis(d,JOY_AXIS_RIGHT_Y))
		if pad.length()>.19:
			horizontal+=pad.x
			vertical+=pad.y
	if absf(horizontal)+absf(vertical)>.01: look(Vector2(horizontal*375.,vertical*275.)*dt)

func zoom_by(direction: float) -> void:
	take_camera()
	distance=clampf(distance+direction*.38,2.65,5.75)

# Keep the player's yaw and steering fixed as a companion crosses the
# boom. Start to rise before a shoulder obscures the lead. Ease back down
# more slowly, so a moving arm or a stride cannot bounce the camera.
func above_party(at:Vector3,axis:Vector3,length:float,dt:float,snap:bool) -> float:
	var target:=pitch
	var side:=Vector3(axis.z,.0,-axis.x)
	# Ease above the awning before the camera boom touches the cart.
	# Use the horizontal footprint, including the overhang at each end.
	var ground:=Vector2(at.x,at.z)
	var across:=Vector2(side.x,side.z)
	var toward:=Vector2(axis.x,axis.z)
	for box in awnings:
		var gap:=Vector2(box.x,box.y)-ground
		if gap.length_squared()>67.:continue
		var reach:=gap.dot(toward)
		var depth:=gap.length()-box.z
		if reach<=.0 or depth>length+.31:continue
		var cross:=absf(gap.dot(across))
		var ease_side:=1.-smoothstep(box.z+.21,box.z+1.07,cross)
		var ease_depth:=1.-smoothstep(length-1.,length+.31,depth)
		var aim:=atan2(box.w-1.19+.354,maxf(depth,1.56))
		target=maxf(target,lerpf(pitch,aim,ease_side*ease_depth))
	var runner=actors[lead]
	for id in actors:
		if id==lead:continue
		var who=actors[id]
		if not who.visible:continue
		var delta:Vector3=who.position-at
		if delta.length_squared()>(length+1.26)*(length+1.26):continue
		var fore:=delta.dot(axis)
		if fore<.26 or fore>length+1.1:continue
		var sideways:=delta.dot(side)-.19*(1.-fore/length)
		var change:float=(who.velocity-runner.velocity).dot(side)
		var predicted:=minf(absf(sideways),absf(sideways+change*.151))
		var width:=1.-smoothstep(.28,.942,predicted)
		var overlap:=smoothstep(.26,.72,fore)*(1.-smoothstep(length+.02,length+.81,fore))
		var angle:=clampf(atan2(1.037,fore),.19,.673)
		target=maxf(target,lerpf(pitch,angle,overlap*width))
	var lift:=target-pitch
	var ease:=1. if snap else 1.-exp(-dt*(12.8 if lift>party_lift else 3.52))
	party_lift=lerpf(party_lift,lift,ease)
	return minf(.713,pitch+party_lift)

# Settle the shoulder camera with a critically damped spring. Steering
# still uses yaw, not the extra look-room or framing of the character.
# The three components are travel speed, lateral intent and roll weight.
func track_motion(at:Vector3,side:Vector3,dt:float,snap:bool)->void:
	var moving=actors.get(lead)
	var goal:=Vector3.ZERO
	if moving and moving.visible and moving.position.distance_squared_to(at)<.64:
		var v:Vector3=moving.velocity
		var dive:=.0
		if moving.rolling:
			var progress:float=moving.roll_age/moving.ROLL_SECONDS
			dive=sin(PI*progress)
			v=moving.roll_vector.normalized()*lerpf(3.1,5.65,dive)
		var speed:=v.length()
		goal=Vector3(smoothstep(1.86,5.58,speed),clampf(side.dot(v)/4.,-1.,1.),dive)
	if snap:
		tracking=goal
		tracking_rate=Vector3.ZERO
		sprint_fov_weight=goal.x
		return
	var t:=clampf(dt,.0,.12)
	var freq:=12.6
	var decay:=exp(-freq*t)
	var error:=tracking-goal
	var gain:=tracking_rate+freq*error
	tracking=goal+(error+gain*t)*decay
	tracking_rate=(tracking_rate-freq*t*gain)*decay
	# The lens breathes out after the shoulders have started accelerating.
	sprint_fov_weight=lerpf(sprint_fov_weight,tracking.x,1.-exp(-t*(6.5 if tracking.x>sprint_fov_weight else 3.9)))

func frame_orbit(at: Vector3,dt: float,immediate:=false) -> void:
	orbit_input(dt)
	# Turn on an arc. Lerp between opposite camera positions used to pass
	# through the player. Keep camera-relative steering independent of pitch.
	var snap:=immediate or directed_frame or not has_shown
	var gain:=1. if snap else 1.-exp(-18.*dt)
	sight_yaw=lerp_angle(sight_yaw,yaw,gain)
	var forward:=Vector3(sin(sight_yaw),0.,cos(sight_yaw))
	var side:=Vector3(forward.z,.0,-forward.x)
	track_motion(at,side,dt,snap)
	var focus:=at+Vector3.UP*(1.128-.168*tracking.z-.041*tracking.x)
	var actor=actors.get(lead)
	if actor and "mobility" in actor:
		focus.y-=actor.mobility.low*.419
		if actor.mobility.airborne:
			focus.y-=.69*(at.y-actor.mobility.start.y)
	# Offset the entire boom while the bow is raised, including its
	# clearance test. Keep free-look yaw independent of the crop.
	var offset:=shoulder_weight
	focus+=Vector3.UP*(.419*offset)+side*(.821*offset*shoulder_side)
	var length:=clampf(distance+.11*tracking.x-1.36*offset,2.65,5.75)
	var chosen:=above_party(at,forward,length,dt,snap) if clear_party else pitch
	var angle:=lerpf(sight_pitch,chosen,gain)
	var arm: Vector3
	# Lift above nearby walls instead of shortening the boom to chest level.
	for i in 5:
		arm=forward*cos(angle)+Vector3.UP*sin(angle)
		var reach:=clear_sight(focus,focus+arm*length).distance_to(focus)
		if reach>=2.61 or angle>=1.49:
			length=clampf(reach,2.61,length)
			break
		angle=minf(1.5,maxf(angle+.19,acos(clampf(reach*cos(angle)/2.75,0.,1.))))
	sight_pitch=angle
	sight_length=minf(length,lerpf(sight_length,length,1. if snap else 1.-exp(-6.*dt)))
	var eye:=focus+arm*sight_length
	var clearance:=smoothstep(2.55,3.39,sight_length)*(1.-smoothstep(.45,1.05,angle))
	var side_room:=.18+clearance*(.131+.074*tracking.x+.29*tracking.y)
	var lead_room:=Vector3.UP*(.091*tracking.x+.043*tracking.z)
	var lens:=46.25+(0. if director.profile.reduce_motion else 5.1*sprint_fov_weight+1.08*tracking.z)-2.84*offset-2.*aim_lens
	frame(eye,focus+side*side_room*lerpf(1.,shoulder_side,offset)+lead_room,lens,dt,true,false)

func frame(eye: Vector3,focus: Vector3,lens: float,dt: float,immediate:=false,directed:=true) -> void:
	directed_frame=directed and not manual_camera
	var gain:=1. if immediate or not has_shown else 1.-exp(-12.*dt)
	camera_eye=camera_eye.lerp(eye,gain)
	focus_point=focus_point.lerp(focus,gain)
	camera.position=camera_eye
	camera.look_at(focus_point,Vector3.UP)
	camera.fov=lerpf(camera.fov,lens,gain)
	has_shown=true

func render(dt: float) -> void:
	if frozen: return
	cast_focus.update(self,dt)
	if stage_branches or stage_leaves:
		var reach:=maxf(.0,camera_eye.distance_to(focus_point)-.39)
		if stage_branches:stage_branches.set_shader_parameter("sightline",reach)
		if stage_leaves:stage_leaves.set_shader_parameter("sightline",reach)
	var grade:=picture.material as ShaderMaterial
	if grade and grade.shader==LENS and (grade!=last_grade or grade_level!=quality):
		last_grade=grade
		grade_level=quality
		grade.set_shader_parameter("quality",quality)
	if orchard:
		orchard.flowering.frame(camera,quality)
		orchard.season.frame(camera,quality)
	if public_gallery: public_gallery.refresh(Vector3.ZERO,quality,dt,camera)
	elapsed+=dt
	if actors.has(lead): silhouette.expose(actors[lead].position,dt)
	contact.update(actors,camera,quality,location=="wedding")
	if river_view:river_view.update(self,dt)
	var now:=Time.get_ticks_usec()
	var seconds:=(now-last_sample)*.000001
	if last_sample and seconds>0.:
		intervals[timing_cursor]=seconds*1000.
		timing_cursor=(timing_cursor+1)%intervals.size()
		interval_count=mini(intervals.size(),interval_count+1)
	if not director.profile.adaptive:
		if quality==2 and viewport.msaa_3d!=Viewport.MSAA_2X:
			viewport.msaa_3d=Viewport.MSAA_2X
		scale_factor=1.
		adapting=0.
		late=0.
		on_time=0.
	elif last_sample and seconds>0. and seconds<.18:
		adapting+=seconds
		if seconds>1.25/float(director.profile.fps): late+=seconds
		if adapting>=1.5:
			if late>adapting*.26:
				# At Ultra HD, preserve the eye, thread and lip detail before
				# dropping pixels. Keep the lighter mode through the current
				# scene so slow and fast cuts can't toggle MSAA repeatedly.
				if quality==2 and viewport.msaa_3d==Viewport.MSAA_2X:
					viewport.msaa_3d=Viewport.MSAA_DISABLED
				else:
					scale_factor=maxf(.70,scale_factor-.09)
				on_time=0.
			elif late<adapting*.065:
				on_time+=adapting
				if on_time>14.:
					scale_factor=minf(1.,scale_factor+.045)
					on_time=0.
			else: on_time=0.
			adapting=0.;late=0.
	last_sample=now
	configure_pixels()
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	frame_ready=true

func frame_summary() -> String:
	if interval_count<30: return ""
	var samples:=intervals.slice(0,interval_count)
	samples.sort()
	var total:=0.
	for sample in samples: total+=sample
	return "Last played   %.1f FPS   ·   p95 %.1f ms   ·   %d × %d"%[1000.*interval_count/total,samples[ceili(interval_count*.95)-1],target_pixels.x,target_pixels.y]

func hold() -> void:
	frozen=true
	hand_drag=false;move_finger=-1;orbit_finger=-1;touch_axes=Vector2.ZERO
	last_sample=0
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func resume_render() -> void:
	frozen=false
	last_sample=0
