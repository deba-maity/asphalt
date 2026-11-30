class_name PerformanceFigure
extends Figure

# Authored poses are sampled independently of physics rate. Locomotion shares a
# distance-driven phase; action clips use the combat clock and its damage windows.
var library: AnimationLibrary
var model_root: Node3D
var rotations: Array[Quaternion]=[]
var positions: Array[Vector3]=[]
var previous_rotations: Array[Quaternion]=[]
var previous_positions: Array[Vector3]=[]
var blend_duration: float=.16
var pose_key: String=""
var locomotion_phase: float=0
var locomotion_weight: float=0
var smooth_speed: float=0
var contact_solver=PerformanceFeet.new()
var current_clip: String="Sword_Idle"
var current_time: float=0
var death_time: float=0
var roll_yaw: float=0
var hand_index: int
var motion_scale: float=1
var transition=PoseTransition.new()
var interpolator=PoseInterpolator.new()
var angular_velocity: Array[Vector3]=[]
var linear_velocity: Array[Vector3]=[]
var physics_delta: float=1.0/60
var last_actor_position=Vector3.ZERO
var teleport: bool=true
var phase_offsets: Dictionary={}
var all_bones := PackedInt32Array()
var upper_bones := PackedInt32Array()
var bind_positions := PackedVector3Array()
var pelvis_bone := -1
var grip_rotations: Array[Quaternion] = []
var is_regent := false
var oath_time := 0.0
var flask: Node3D
var dropped_weapon: bool=false
var dropped_body: RigidBody3D
var grip_bones: Array[int]=[]
var balance=PerformanceBalance.new()
var recoil_age: float=1
var recoil_strength: float=0
var reaction_time: float=0
var reaction_duration: float=.38
var cape: PerformanceCape
var shore_stance := ShoreStance.new()
var sheathed_hilt: Node3D
var echo_appearance := EchoAppearance.new()
var regalia: EchoRegalia
var expression: WayfarerExpression

func _ready() -> void:
	var character="rayan" if role=="rayan" else "warden"
	model_root=load("res://assets/performance/"+character+".glb").instantiate()
	model_root.rotation.y=PI
	add_child(model_root)
	apply_materials()
	TrialCostume.fit_shadow(model_root,character=="rayan")
	body_skeleton=model_root.find_children("*","Skeleton3D",true,false)[0]
	# Parent movement is interpolated by Godot. Bone poses and their attachments
	# are interpolated below, so disable a second transform interpolation here.
	body_skeleton.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	if role == "rayan":
		TrialCostume.dress(body_skeleton,-1)
		expression = WayfarerExpression.new()
		expression.fit(body_skeleton)
	library=PerformanceMotion.library_for(character == "warden")
	motion_scale=float(library.get_meta("root_scale",1.0))
	phase_offsets=JSON.parse_string(FileAccess.get_file_as_string("res://assets/performance/gait_phases.json"))[character].phases
	pelvis_bone = body_skeleton.find_bone("pelvis")
	interpolator.translation_bones.append(pelvis_bone)
	for i in body_skeleton.get_bone_count():
		var tag := String(body_skeleton.get_bone_name(i))
		all_bones.append(i)
		bind_positions.append(body_skeleton.get_bone_rest(i).origin)
		body_skeleton.set_bone_pose_position(i,bind_positions[i])
		if tag != "root" and i != pelvis_bone and not tag.get_slice("_",0) in ["thigh","calf","foot","ball"]:
			upper_bones.append(i)
		rotations.append(body_skeleton.get_bone_pose_rotation(i))
		positions.append(body_skeleton.get_bone_pose_position(i))
		angular_velocity.append(Vector3.ZERO)
		linear_velocity.append(Vector3.ZERO)
	previous_rotations=rotations.duplicate()
	previous_positions=positions.duplicate()
	hand_index=body_skeleton.find_bone("hand_r")
	var grip=BoneAttachment3D.new()
	grip.bone_name="hand_r"
	body_skeleton.add_child(grip)
	weapon=Node3D.new()
	grip.add_child(weapon)
	# Local Y follows the fingers; X is the palm normal. The blade extends
	# along +Z, from the little-finger side toward the index knuckle.
	weapon.position=Vector3(0,.055,.025)
	weapon.rotation.x=-PI/2
	var fittings := TrialCostume.sword(role == "rayan")
	TrialCostume.mount(weapon,fittings.HeldHilt,"HeldHilt")
	blade = TrialCostume.mount(weapon,fittings.HeldBlade,"HeldBlade")
	flask=Node3D.new(); grip.add_child(flask)
	flask.position=Vector3(0,.075,.025); flask.rotation.x=PI/2
	Figure.cylinder(flask,.038,.044,.14,Vector3.ZERO,Color("34524a"),16)
	Figure.cylinder(flask,.025,.018,.055,Vector3(0,.095,0),Color("8b7960"),16)
	Figure.cylinder(flask,.014,.014,.002,Vector3(0,.124,0),Color("151b18"),16)
	flask.visible=false
	for bone in body_skeleton.get_bone_count():
		var bone_name=body_skeleton.get_bone_name(bone)
		if bone_name.ends_with("_r") and bone_name.get_slice("_",0) in ["thumb","index","middle","ring","pinky"]:
			grip_bones.append(bone)
			grip_rotations.append(library.get_animation("Sword_Idle").rotation_track_interpolate(bone*2,0))
	fit_scabbard()
	sample_pose("Sword_Idle",0,rotations,positions)
	apply_pose()
	cape=PerformanceCape.new(); cape.figure=self; add_child(cape)
	if expression:
		# Layer two adds the portrait bounce to Rayan while he listens.
		for piece: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
			piece.set_layer_mask_value(2,true)

# Fit the harness to the authored handoff pose of each retargeted character.
# The hand and back grips coincide during the swap, including on scaled enemies.
func fit_scabbard() -> void:
	sample_pose("Sword_Enter", .65, rotations, positions)
	apply_pose()
	var spine := body_skeleton.find_bone("spine_03")
	var back := BoneAttachment3D.new()
	back.bone_name = "spine_03"
	body_skeleton.add_child(back)
	var harness := Node3D.new()
	harness.name = "SwordHarness"
	back.add_child(harness)
	harness.transform = body_skeleton.get_bone_global_pose(spine).affine_inverse() * body_skeleton.get_bone_global_pose(hand_index) * weapon.transform
	sheathed_hilt = Node3D.new()
	harness.add_child(sheathed_hilt)
	for part in weapon.get_children():
		if part != blade: sheathed_hilt.add_child(part.duplicate())
	sheathed_hilt.hide()
	TrialCostume.mount(harness,TrialCostume.sword(role=="rayan").BeltScabbard,"FittedScabbard")

# Title, briefing and ending frames can be paused before a physics tick. Dress
# the skeleton, harness and interpolated mantle together for that first frame.
func settle_on_shore() -> void:
	shore_stance.arrive()
	if expression: expression.rest()
	if dropped_weapon:
		clear_dropped_weapon()
		dropped_weapon = false
	current_clip = "Idle"
	current_time = 0.0
	pose_key = ""
	transition.active = false
	locomotion_weight = 0.0
	smooth_speed = 0.0
	model_root.rotation.y = PI
	contact_solver.reset()
	sample_pose(current_clip, current_time, rotations, positions)
	for bone in rotations.size():
		angular_velocity[bone] = Vector3.ZERO
		linear_velocity[bone] = Vector3.ZERO
	apply_pose()
	interpolator.capture(body_skeleton, true)
	weapon.hide()
	flask.hide()
	sheathed_hilt.show()
	cape.reset_cloth(cape.anchor_transform())
	cape.present(1.0)

func listen_to_keeper(time: float, delta: float) -> void:
	# Only render the quiet breathing performance on the portrait card.
	# The encounter and the cloth stay at their checkpoint while the player reads.
	sample_pose("Idle",time,rotations,positions)
	if expression: expression.remember(time,rotations)
	apply_pose()
	PoseInterpolator.sync_attachments(body_skeleton)
	if expression: expression.advance(delta,get_parent().model,time,null,true)

func apply_materials() -> void:
	for instance in model_root.find_children("*","MeshInstance3D",true,false):
		if instance.name == "TravelSleeves":
			instance.material_override = TrialCostume.material()
			continue
		for surface in instance.mesh.get_surface_count():
			var original=instance.get_active_material(surface)
			if not original is StandardMaterial3D or original.albedo_texture==null: continue
			if String(instance.name).begins_with("Knight"):
				var steel=original.duplicate() as StandardMaterial3D
				steel.albedo_color=Color("a99a88") if role=="rayan" else Color("6d7a80")
				steel.normal_scale=.8
				# The teaching echoes adjust these same uniforms after appearing.
				# Keep one compiled armor shader for the living and the dead.
				steel.rim_enabled=true
				steel.rim=0.0
				steel.emission_enabled=true
				steel.emission=Color.BLACK
				instance.set_surface_override_material(surface,steel)
				continue
			var material=ShaderMaterial.new()
			material.shader=preload("res://assets/performance/cloth.gdshader")
			material.set_shader_parameter("albedo_map",original.albedo_texture)
			material.set_shader_parameter("albedo_factor",original.albedo_color)
			material.set_shader_parameter("cloth_color",Color("70413a") if role=="rayan" else Color("353e3c"))
			material.set_shader_parameter("leather_shade",.55 if "Feet" in String(instance.name) else (.70 if "Belt" in String(instance.name) else 1.0))
			material.set_shader_parameter("has_normal",original.normal_enabled and original.normal_texture!=null)
			material.set_shader_parameter("normal_map",original.normal_texture)
			material.set_shader_parameter("normal_strength",original.normal_scale)
			material.set_shader_parameter("metallic_factor",original.metallic)
			material.set_shader_parameter("roughness_factor",original.roughness)
			material.set_shader_parameter("has_orm",original.roughness_texture!=null)
			material.set_shader_parameter("orm_map",original.roughness_texture)
			instance.set_surface_override_material(surface,material)

func sample_pose(clip: String, time: float, out_rot: Array[Quaternion], out_pos: Array[Vector3]) -> void:
	var animation=library.get_animation(clip)
	if animation==null: return
	time=fposmod(time,animation.length) if animation.loop_mode!=Animation.LOOP_NONE else clampf(time,0,animation.length)
	for bone in body_skeleton.get_bone_count():
		out_rot[bone]=animation.rotation_track_interpolate(bone*2,time)
		out_pos[bone]=bind_positions[bone]
	# Both rigs use the same retarget. Only the pelvis translates within a clip.
	out_pos[pelvis_bone]=animation.position_track_interpolate(pelvis_bone*2+1,time)

func mix_pose(clip: String, time: float, weight: float, upper_only: bool=false) -> void:
	if weight<=.001: return
	var animation=library.get_animation(clip)
	if animation==null: return
	time=fposmod(time,animation.length) if animation.loop_mode!=Animation.LOOP_NONE else clampf(time,0,animation.length)
	for bone in (upper_bones if upper_only else all_bones):
		rotations[bone]=rotations[bone].slerp(animation.rotation_track_interpolate(bone*2,time),weight)
	if not upper_only:
		positions[pelvis_bone]=positions[pelvis_bone].lerp(animation.position_track_interpolate(pelvis_bone*2+1,time),weight)

func animate(delta: float, model: CombatModel, speed: float, travel: Vector3=Vector3.ZERO, _speaking: bool=false) -> void:
	physics_delta=delta
	visual_clock+=delta
	if expression: expression.advance(delta,model,visual_clock,get_parent().target)
	recoil_age+=delta
	var old_rot := rotations
	var old_pos := positions
	rotations=previous_rotations
	positions=previous_positions
	previous_rotations=old_rot
	previous_positions=old_pos
	var changed=false
	echo_appearance.advance(delta, model.state, get_parent().scale.y)
	var was_sheathed := shore_stance.sword_on_back
	shore_stance.step(delta, model.state, speed, library)
	if was_sheathed != shore_stance.sword_on_back and model.state == "idle":
		var actor: Fighter = get_parent()
		actor.world.foley.event("draw", actor.global_position, .47 if shore_stance.sword_on_back else .72)
	var idle_clip := shore_stance.resting_clip()
	var idle_time := shore_stance.sample_time(visual_clock)
	if is_regent and idle_clip=="Sword_Idle":
		if model.state != "idle": oath_time = 1.50
		if oath_time < 1.50:
			idle_clip = "Warden_Oath"
			idle_time = oath_time
			oath_time += delta
		else:
			idle_clip = "Warden_HighWatch" if get_parent().phase==1 else "Warden_LowWatch"
	var key=model.state+str(model.swing_serial if model.state=="attack" else 0)
	if model.state=="idle": key += idle_clip
	if model.state=="hit": key+=str(get_parent().reaction_serial)
	var turn: PerformanceTurn=get_parent().turning
	if turn.active: key+="_"+turn.clip
	if key!=pose_key:
		changed=true
		blend_duration=.08 if model.state in ["attack","hit"] else .18
		pose_key=key
		if model.state in ["dodge","dead"]: contact_solver.reset()
		if model.state=="dodge":
			var actor=get_parent()
			var direction: Vector3=actor.global_basis.inverse()*actor.dodge_vector
			roll_yaw=atan2(-direction.x,-direction.z) if model.config.get("dodge_clip","Roll")=="Roll" else 0.0
		if model.state=="dead": death_time=0
		if model.state=="hit":
			reaction_time=0
			reaction_duration=float(model.config.get("hit_duration",.38))-minf(0,model.elapsed)
	model_root.rotation.y=lerp_angle(model_root.rotation.y,PI+(roll_yaw if model.state=="dodge" else 0.0),1-exp(-delta*30))
	smooth_speed=lerpf(smooth_speed,speed,1-exp(-delta*12))
	current_time=model.elapsed
	flask.visible=model.state=="heal"
	if model.state=="dead" and not dropped_weapon: drop_weapon()
	weapon.visible = model.state != "heal" and not dropped_weapon and not shore_stance.sword_on_back
	sheathed_hilt.visible = shore_stance.sword_on_back and not dropped_weapon
	match model.state:
		"attack":
			current_clip=model.attack.get("windup_pose",model.attack.get("clip","Sword_Regular_A"))
			current_time=PerformanceMotion.attack_time(model)
			var end: float=model.attack.get("clip_length",.433333)
			if current_time>end and not str(model.attack.get("recovery_clip","")).is_empty():
				current_clip=model.attack.get("return_pose",model.attack.recovery_clip)
				current_time-=end
		"dodge":
			current_clip=model.config.get("dodge_clip","Roll")
			current_time=model.elapsed*library.get_animation(current_clip).length/float(model.config.dodge.duration)
		"dead": death_time+=delta; current_clip="Death01"; current_time=death_time
		"hit":
			reaction_time+=delta
			current_clip=get_parent().reaction_clip
			var length=library.get_animation(current_clip).length
			current_time=minf(reaction_time,.12)+maxf(0,reaction_time-.12)*(length-.12)/maxf(.01,reaction_duration-.12)
		"heal": current_clip="Drink"; current_time=model.elapsed*3.0/float(model.config.get("heal_duration",2.3))
		"guard": current_clip="Sword_Block"; current_time=minf(model.elapsed,.2)
		_: current_clip = idle_clip; current_time = idle_time
	if turn.active: current_clip=turn.clip; current_time=turn.time
	sample_pose(current_clip,current_time,rotations,positions)
	if model.state in ["idle", "guard"]:
		locomotion_weight = move_toward(locomotion_weight, clampf(speed / .65, 0, 1), delta * 7)
	if turn.active:
		mix_pose("Sword_Block" if model.state=="guard" else idle_clip,.2 if model.state=="guard" else idle_time,.88,true)
	elif model.state in ["idle","guard"] and locomotion_weight > .001:
		if travel.length()>.001: stride_direction=stride_direction.lerp(travel.normalized(),1-exp(-delta*16)).normalized()
		var sprint=clampf((smooth_speed-4.8)/1.2,0,1)
		sprint*=smoothstep(.7,.95,-stride_direction.z)
		var fade_from_rest := locomotion_weight < 1.0
		var idle_rot := rotations.duplicate() if fade_from_rest else []
		var idle_pelvis := positions[pelvis_bone]
		var names=["Fwd","Fwd_R","Right","Bwd_R","Bwd","Bwd_L","Left","Fwd_L"]
		var angle=fposmod(atan2(stride_direction.x,-stride_direction.z),TAU)/(PI/4)
		var first=int(angle)%8; var second=(first+1)%8; var fraction=angle-floorf(angle)
		var walk_names=["Fwd","Fwd_R","R","Bwd_R","Bwd","Bwd_L","L","Fwd_L"]
		var walk_a="Walk_"+walk_names[first]; var walk_b="Walk_"+walk_names[second]
		var jog_a="Jog_"+names[first]; var jog_b="Jog_"+names[second]
		var walk_stride=lerpf(PerformanceMotion.stride(walk_a),PerformanceMotion.stride(walk_b),fraction)
		var jog_stride=lerpf(PerformanceMotion.stride(jog_a),PerformanceMotion.stride(jog_b),fraction)
		var walk_speed=walk_stride*motion_scale/library.get_animation(walk_a).length
		var jog_speed=jog_stride*motion_scale/library.get_animation(jog_a).length
		var gait=clampf((smooth_speed-walk_speed)/maxf(.1,jog_speed-walk_speed),0,1)
		# Lateral/backward jogging has a low, quick return step. Blending it
		# halfway with the long-contact walk flattens that step into a shuffle.
		var directional_gait=smoothstep(.8,2.0,smooth_speed)
		gait=lerpf(directional_gait,gait,smoothstep(.25,.85,-stride_direction.z))
		var stride=lerpf(lerpf(walk_stride,jog_stride,gait),PerformanceMotion.stride("Sprint"),sprint)*motion_scale
		locomotion_phase=fposmod(locomotion_phase+Vector2(travel.x,travel.z).length()/stride,1)
		if sprint >= 1.0:
			sample_pose("Sprint",gait_time("Sprint"),rotations,positions)
		else:
			if gait < 1.0:
				sample_pose(walk_a,gait_time(walk_a),rotations,positions)
				mix_pose(walk_b,gait_time(walk_b),fraction)
			if gait > 0.0:
				var walk_rot := rotations.duplicate() if gait < 1.0 else []
				var walk_pelvis := positions[pelvis_bone]
				sample_pose(jog_a,gait_time(jog_a),rotations,positions)
				mix_pose(jog_b,gait_time(jog_b),fraction)
				if gait < 1.0:
					for bone in rotations.size():
						rotations[bone]=walk_rot[bone].slerp(rotations[bone],gait)
					positions[pelvis_bone]=walk_pelvis.lerp(positions[pelvis_bone],gait)
			mix_pose("Sprint",gait_time("Sprint"),sprint)
		if model.state == "guard":
			mix_pose("Sword_Block", .2, .82, true)
		elif idle_clip != "Idle":
			mix_pose(idle_clip, idle_time, .82 if sprint < .1 else .3, true)
		if fade_from_rest:
			for bone in rotations.size():
				rotations[bone]=idle_rot[bone].slerp(rotations[bone],locomotion_weight)
			positions[pelvis_bone]=idle_pelvis.lerp(positions[pelvis_bone],locomotion_weight)
	if model.state in ["idle","dodge"] and not shore_stance.sword_on_back:
		for i in grip_bones.size(): rotations[grip_bones[i]]=grip_rotations[i]
	if model.state=="guard" and recoil_age<.45:
		var recoil_weight=sin(clampf(recoil_age/.45,0,1)*PI)*recoil_strength
		mix_pose("Hit_Chest",minf(recoil_age,.333),recoil_weight,true)
	balance.apply(self,get_parent(),delta)
	if changed:
		var incoming_rot=rotations.duplicate(); var incoming_pos=positions.duplicate()
		var incoming_angular: Array[Vector3]=[]; var incoming_linear: Array[Vector3]=[]
		if model.state not in ["idle","guard"]:
			var rate=PerformanceMotion.sample_rate(model) if model.state=="attack" else 1.0
			if model.state=="heal": rate=3.0/float(model.config.get("heal_duration",2.3))
			if model.state=="dodge": rate=library.get_animation(current_clip).length/float(model.config.dodge.duration)
			sample_pose(current_clip,current_time+.001*rate,incoming_rot,incoming_pos)
			if model.state=="dodge":
				for bone in grip_bones: incoming_rot[bone]=rotations[bone]
		for bone in rotations.size():
			incoming_angular.append(PoseTransition.logarithm(incoming_rot[bone]*rotations[bone].inverse())/.001)
			incoming_linear.append((incoming_pos[bone]-positions[bone])/.001)
		transition.begin(old_rot,old_pos,rotations,positions,angular_velocity,linear_velocity,incoming_angular,incoming_linear,blend_duration)
	transition.apply(delta,rotations,positions)
	for bone in rotations.size():
		angular_velocity[bone]=PoseTransition.logarithm(rotations[bone]*old_rot[bone].inverse())/maxf(.001,delta)
		linear_velocity[bone]=(positions[bone]-old_pos[bone])/maxf(.001,delta)
	apply_pose()

func recoil(parried: bool) -> void:
	recoil_age=0
	recoil_strength=.42 if parried else .28

func apply_pose() -> void:
	for bone in rotations.size():
		body_skeleton.set_bone_pose_rotation(bone,rotations[bone])
	body_skeleton.set_bone_pose_position(pelvis_bone,positions[pelvis_bone])
	body_skeleton.force_update_all_bone_transforms()

func plant_feet(actor: CharacterBody3D, state: String, speed: float) -> void:
	contact_solver.apply(body_skeleton,actor,state,speed)
	foot_placement.contact_count=contact_solver.contact_count
	teleport=actor.global_position.distance_to(last_actor_position)>2
	last_actor_position=actor.global_position
	cape.step(physics_delta,teleport)
	interpolator.capture(body_skeleton,teleport)
	if teleport: actor.reset_physics_interpolation()

func _process(_delta: float) -> void:
	if get_tree().is_physics_interpolation_enabled():
		interpolator.display(body_skeleton,Engine.get_physics_interpolation_fraction())

func gait_time(clip: String) -> float:
	return fposmod(locomotion_phase+float(phase_offsets.get(clip,0)),1)*library.get_animation(clip).length

func clear_dropped_weapon() -> void:
	if is_instance_valid(dropped_body) and not dropped_body.is_queued_for_deletion():
		dropped_body.queue_free()
	dropped_body = null

func _exit_tree() -> void:
	# Restore the skinned mesh before its surface materials leave the renderer.
	echo_appearance.clear()
	clear_dropped_weapon()

func drop_weapon() -> void:
	if dropped_weapon: return
	dropped_weapon=true
	var body=RigidBody3D.new()
	dropped_body = body
	body.name="DroppedSword"
	body.collision_layer=0; body.collision_mask=1
	body.mass=1.4; body.continuous_cd=true
	for part in [[Vector3(.14,.9,.07),-.57],[Vector3(.27,.09,.09),-.14],[Vector3(.11,.29,.11),0.0]]:
		var shape=CollisionShape3D.new(); var box=BoxShape3D.new()
		box.size=part[0]; shape.shape=box; shape.position.y=part[1]
		body.add_child(shape)
	var surface=PhysicsMaterial.new(); surface.friction=.7; surface.bounce=.08
	body.physics_material_override=surface
	body.contact_monitor=true; body.max_contacts_reported=1
	var visual=weapon.duplicate() as Node3D
	visual.transform=Transform3D.IDENTITY; visual.visible=true
	body.add_child(visual)
	get_parent().world.add_child(body)
	body.global_transform=weapon.global_transform
	body.reset_physics_interpolation()
	body.linear_velocity=get_parent().velocity*.35+Vector3(.3,.25,0)
	body.angular_velocity=Vector3(1.2,.3,.7)
	body.body_entered.connect(func(_other):
		if is_instance_valid(get_parent().world): get_parent().world.foley.event("guard",body.global_position,.45)
	,CONNECT_ONE_SHOT)
