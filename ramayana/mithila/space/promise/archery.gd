extends RefCounted
const RANGE=preload("res://mithila/space/promise/river_range.gd")

const WOOD:=preload("res://mithila/space/promise/woodwork.gd")
const HAND:=preload("res://scripts/chapter_hand.gd")
const BOW:=preload("res://scripts/bow.gd")
const ARROW:=preload("res://scripts/arrow.gd")
const DRAW_TIME:=.52
const GRAVITY:=Vector3(0,-9.81,0)
const SPEED:=34.
var range_shift:=Vector3.ZERO
var backstop:=Vector3.INF
var straw_hit:=false
var shaft_ink:ShaderMaterial
var w
var footing:=preload("res://mithila/space/promise/draw_footing.gd").new()
var hero
var bow
var faces:Array[Node3D]=[]
var lodged:Array[Node3D]=[]
var marks:Array[Vector3]=[]
var hit:Array[bool]=[]
var sluice:=false
var swing_face:Node3D
var moving:=false
var phase:=0.
var hits:=0

func angle_after(seconds:float)->float:
	return .61*sin(phase+seconds*(1.24+.28*hits))

func swing(dt:float)->void:
	phase=fposmod(phase+dt*(1.24+.28*hits),TAU)
	swing_face.get_parent().rotation.z=angle_after(0.)
	if moving and not marks.is_empty():marks[0]=swing_face.global_position

var score:=0
var shots:=0
var aim:=Vector2(.51,.47)
var holding:=false
var pending:=false
var finger:=-1
var pull:=0.
var release_time:=-1.
var trigger_held:=false
var flight
var origin:=Vector3.ZERO
var velocity:=Vector3.ZERO
var travel:=0.
var duration:=0.
var struck:=-1
var radius:=0.
var correction:=.0
var feedback:=""
var show_for:=0.
var finish_in:=-1.
var yaw:=PI
var shoulder:=Vector3.ZERO

func build(walk,shift:=Vector3.ZERO) -> void:
	range_shift=shift
	w=walk
	hero=w.hero
	hero.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
	bow=BOW.new()
	hero.rig.add_child(bow)
	bow.hide()
	for i in WOOD.MARKS.size():
		faces.append(w.district.works.get_node("Stand%d/Face"%i))

	var rack:=Node3D.new()
	w.district.root.add_child(rack)
	rack.position=range_shift
	swing_face=WOOD.swinging_target(rack,faces[0])
	if w.area=="ford":
		RANGE.mound(w.district.root)
		for board in faces:board.get_parent().position+=RANGE.SHIFT
		const FINISH=preload("res://mithila/space/promise/fieldwork.gd")
		shaft_ink=FINISH.paint(w.view.pigments.sunset)
		FINISH.dress_bow(bow,shaft_ink)
		var straw:=shaft_ink.duplicate() as ShaderMaterial
		straw.set_shader_parameter("surface_kind",4)
		var timber:=shaft_ink.duplicate() as ShaderMaterial
		timber.set_shader_parameter("surface_kind",5)
		for assembly:Node3D in [w.district.works,rack]:
			for piece:MeshInstance3D in assembly.find_children("*","MeshInstance3D",true,false):
				if piece.name=="Spray":
					var foam:=shaft_ink.duplicate() as ShaderMaterial
					foam.set_shader_parameter("surface_kind",6)
					piece.material_override=foam
				elif piece.name=="Joinery":piece.material_override=timber
				else:piece.material_override=straw if piece in faces or piece==swing_face else shaft_ink

func begin(gate: bool,pendulum:=false) -> void:
	moving=pendulum
	hits=0
	sluice=gate
	marks.clear()
	hit.clear()
	if w.area=="ford":backstop=Vector3.INF if gate or moving else RANGE.STOP
	if gate: marks.append(WOOD.PIN)
	elif moving: marks.append(swing_face.global_position)
	else:
		for p in WOOD.MARKS: marks.append(p+RANGE.SHIFT if w.area=="ford" else p)
	for p in marks: hit.append(false)
	shots=0
	score=0
	cancel()
	feedback=""
	show_for=0.
	release_time=-1.
	finish_in=-1.
	aim=Vector2(.52,.45)
	hero.travelling=false
	hero.spoken_line=-1
	hero.position=Vector3(31,0,9) if gate else (w.place(WOOD.FAR_LINE)+range_shift if moving else RANGE.LINE if w.area=="ford" else Vector3(0,0,78))
	hero.rotation.y=PI
	hero.travel_kit.draw_from_bag(true)
	hero.blending.restore()
	bow.show()
	w.acting.showing("lakshmana",false)
	shoulder=hero.position+(Vector3(.66,1.69,2.24) if gate else Vector3(1.04,1.73,2.57))
	var centre:Vector3=Vector3(32.96,1.21,1.) if gate else Vector3(.02,1.31,69.5)
	if moving:centre=range_shift+WOOD.PIVOT+Vector3.DOWN*1.94
	elif w.area=="ford" and not sluice:centre+=RANGE.SHIFT
	w.view.frame(shoulder,centre,33.,0.,true)
	yaw=PI
	pose(0.)

func cancel() -> void:
	footing.clear()
	trigger_held=false
	holding=false
	pending=false
	finger=-1
	pull=0.

func end() -> void:
	cancel()
	bow.hide()
	if is_instance_valid(flight): flight.queue_free()
	flight=null
	w.acting.showing("lakshmana",true)
	hero.travel_kit.draw_from_bag(false)
	hero.stop()
	hero.rotation.y=PI
	hero.walk(Vector3.ZERO,0.,w.paths.LIMITS,w.clock)

func press(down:bool) -> void:
	if finish_in>=0. or release_time>=0. or pending: return
	if w.director.profile.tap_draw:
		if not down:return
		if holding:
			holding=false
			pending=true
			return
	if down:
		if holding: return
		holding=true
		w.director.audio.effect("bow-creak",-19.)
	elif holding:
		holding=false
		pending=true

func point(p:Vector2) -> void:
	aim=(p/w.size).clamp(Vector2(.015,.06),Vector2(.985,.93))
	if backstop.is_finite():
		# Keep the shot inside the earthen bank behind the city range.
		var surface:=aim_on_plane(backstop.z)
		var bound:=RANGE.HALF if w.area=="ford" else 3.22
		surface.x=clampf(surface.x,backstop.x-bound,backstop.x+bound)
		surface.y=clampf(surface.y,.026,backstop.y)
		aim=w.view.camera.unproject_position(surface)/Vector2(w.view.viewport.size)

func touch_point(p:Vector2) -> void:
	point(p+Vector2(.0,w.director.profile.aim_height*w.size.y))

func handle(event:InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.keycode in [KEY_SPACE,KEY_E,KEY_ENTER]: press(event.pressed)
		if event.keycode==KEY_F and event.pressed: w.finish_shooting(true)
		if event.keycode in [KEY_BACKSPACE,KEY_Z] and event.pressed:cancel()
	elif event is InputEventJoypadMotion and event.axis==JOY_AXIS_TRIGGER_RIGHT:
		if event.axis_value>.58 and not trigger_held:
			trigger_held=true
			press(true)
		elif event.axis_value<.24 and trigger_held:
			trigger_held=false
			press(false)
	elif event is InputEventJoypadButton:
		if event.button_index==JOY_BUTTON_A: press(event.pressed)
		if event.button_index==JOY_BUTTON_Y and event.pressed:cancel()
		if event.button_index==JOY_BUTTON_X and event.pressed: w.finish_shooting(true)
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if not pending and finger<0: point(event.position)
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:cancel()
		if event.button_index!=MOUSE_BUTTON_LEFT or pending: return
		if w.guide.hits_button(event.position):
			if not event.pressed: cancel()
			return
		point(event.position)
		press(event.pressed)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if finger>=0 or w.guide.hits_button(event.position) or pending: return
			finger=event.index
			touch_point(event.position)
			press(true)
		elif event.index==finger:
			finger=-1
			if w.guide.hits_button(event.position):
				cancel()
				return
			touch_point(event.position)
			press(false)
	elif event is InputEventScreenDrag and event.index==finger and not pending:
		touch_point(event.position)

func projected(i:int) -> Vector2:
	return w.view.camera.unproject_position(marks[i])/Vector2(w.view.viewport.size)

func aim_on_plane(z:float) -> Vector3:
	var ray:Vector3=w.view.camera.project_ray_normal(aim*Vector2(w.view.viewport.size))
	return shoulder+ray*((z-shoulder.z)/minf(-.01,ray.z))

func closest() -> int:
	var best:=INF
	var chosen:=0
	for i in marks.size():
		var d:float=((aim-projected(i))*w.size).length_squared()
		if d<best:
			best=d
			chosen=i
	return chosen

func pose(dt:float,reset_time:=.54) -> void:
	var focus:=aim_on_plane(marks[closest()].z)
	var direction:Vector3=focus-hero.position
	yaw=lerp_angle(yaw,atan2(direction.x,direction.z),1.-exp(-dt*16.))
	hero.rotation.y=yaw
	var t:=1.04+pull*.67 if release_time<0. else minf(2.57,1.76+release_time*1.52)
	# Follow through after the shot, then bring the fingers forwards to
	# meet the next nock. Keep the string and projectile on the shot clock.
	var return_hand:=smoothstep(minf(.114,reset_time*.255),reset_time,release_time)
	hero.acting("range/Shoot",dt,lerpf(t,1.04,return_hand),w.clock,{},0.,"warm",focus)
	footing.apply(hero,dt)
	var wrist:Transform3D=hero.rig.get_bone_global_pose(hero.wrist_l)
	var left:=wrist*HAND.marker(HAND.FIELD_RADIUS)
	var right:Vector3=hero.rig.get_bone_global_pose(hero.wrist_r)*Vector3(0,.084,.018)
	var cant:=wrist.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
	var loose:=smoothstep(1.76,1.812,t)
	bow.pose(left,right,cant,smoothstep(.62,1.62,t),loose,right,t,Vector3.BACK)
	w.view.sync_shadow("rama")

func rim() -> float:
	# Inscribed within the actual polygonal lip of the iron or straw disc.
	return .441 if sluice else .686

func centre_at(board:int,seconds:float) -> Vector3:
	if moving:return range_shift+WOOD.PIVOT+WOOD.DROP.rotated(Vector3.BACK,angle_after(seconds))
	return marks[board]

func solve(point:Vector3) -> float:
	var displacement:=point-origin
	var speed2:=SPEED*SPEED
	var b:=speed2+displacement.dot(GRAVITY)
	var t2:=2.*displacement.length_squared()/(b+sqrt(maxf(0.,b*b-GRAVITY.length_squared()*displacement.length_squared())))
	var seconds:=sqrt(maxf(t2,.000001))
	velocity=displacement/seconds-GRAVITY*(.5*seconds)
	return seconds

func choose_arc(board:int,point:Vector3) -> void:
	# Make a single correction at the draw. The projectile cannot turn or
	# score outside the physical rim, even on the widest assist setting.
	var seconds:=solve(point)
	correction=.0
	var assist:float=w.director.profile.aim_assist
	if assist<.999:return
	var edge:=rim()
	var intended:=centre_at(board,seconds)
	var excess:=point.distance_to(intended)-edge
	if excess<=.0 or excess>edge*maxf(.055,assist-1.):return
	for pass_index in 3:
		var centre:=centre_at(board,seconds)
		var target:=centre+(point-centre).limit_length(edge-.027)
		correction=point.distance_to(target)
		seconds=solve(target)

func loose_arrow() -> void:
	shots+=1
	pending=false
	release_time=0.
	origin=bow.to_global(bow.nock)
	var board:=closest()
	choose_arc(board,aim_on_plane(marks[board].z))
	# The same arc can still encounter a nearer board on the way.
	duration=minf(.92,(velocity.y+sqrt(velocity.y*velocity.y+19.62*maxf(.0,origin.y)))/9.81)
	struck=-1
	for i in marks.size():
		var at:=(marks[i].z-origin.z)/minf(-.01,velocity.z)
		if at<=0. or at>=duration:continue
		var r:=position_at(at).distance_to(centre_at(i,at))
		if r<=rim():
			duration=at
			struck=i
			radius=r
	straw_hit=false
	if struck<0 and backstop.is_finite():
		var stop:float=(backstop.z-origin.z)/minf(-.01,velocity.z)
		if stop<duration and stop>.0:
			duration=stop
			straw_hit=true
	flight=ARROW.new()
	w.district.root.add_child(flight)
	if shaft_ink:flight.get_child(0).material_override=shaft_ink
	travel=0.
	w.director.audio.effect("loose",-7.)
	if w.area=="ford" and w.district.birds.startle(origin):
		w.director.audio.effect("promise-flight",-11.7,randf_range(.94,1.043))

func position_at(t:float) -> Vector3:
	return origin+velocity*t+GRAVITY*(.5*t*t)

func land() -> void:
	show_for=1.3
	if struck<0:
		feedback="Miss"
		if straw_hit:
			w.director.audio.effect("promise-straw",-11.,.87)
			lodged.append(flight)
			if lodged.size()>12:lodged.pop_front().queue_free()
		else:flight.queue_free()
	else:
		if sluice:
			w.director.audio.effect("promise-peg",-5.8)
			flight.reparent(w.district.lever)
		else:
			w.director.audio.effect("promise-straw",-6.8,randf_range(.953,1.047))
			flight.reparent(swing_face if moving else faces[struck])
		lodged.append(flight)
		if lodged.size()>12: lodged.pop_front().queue_free()
		if hit[struck]: feedback="Already hit"
		else:
			hits+=1
			hit[struck]=not moving or hits==3
			var points:=10 if radius<.13 else (7 if radius<.35 else 4)
			score+=points
			feedback="Gate released" if sluice else ("Bullseye    +10" if points==10 else "Hit    +%d"%points)
			if not hit.has(false):
				finish_in=.12 if sluice else 1.35
				if not sluice: feedback="Three hits     %d / 30"%score
	flight=null

func tick(dt:float) -> void:
	if finish_in>=0.:
		finish_in-=dt
		if finish_in<=0.:
			w.finish_shooting()
			return
	show_for-=dt
	var stick:Vector2=w.view.movement()
	if not pending and stick.length()>.08:
		point(aim*w.size+stick*dt*w.director.profile.sensitivity*(285. if holding else 570.))
	if holding or pending or release_time>=0. or stick.length()>.08: w.director.played_seconds+=dt
	if release_time>=0.:
		release_time+=dt
		if release_time>.54 and not flight and finish_in<0.:
			release_time=-1.
			pull=0.
	elif holding or pending:
		pull=minf(1.,pull+dt/DRAW_TIME)
	pose(dt)
	if pending and pull>=1.: loose_arrow()
	if moving: swing(minf(dt,duration-travel) if flight else dt)
	if flight:
		travel=minf(duration,travel+dt)
		var tangent:=(velocity+GRAVITY*travel).normalized()
		flight.align_from(position_at(travel)-tangent*ARROW.LENGTH,tangent)
		if travel>=duration: land()

func draw_hud(g) -> void:
	var header:="THE RIVER GATE" if sluice else "BOW PRACTICE     /     %d OF 3     /     %d PTS"%[hit.count(true),score]
	if moving:header="SWINGING TARGET     /     %d OF 3     /     %d PTS"%[hits,score]
	g.strip(Rect2(28,24,411,81))
	g.text_ink(header,Vector2(46,50),16,g.GOLD,384)
	g.text_ink("Hit the red release arm" if sluice else ("Aim ahead and land three hits" if moving else "Hit each straw target once"),Vector2(46,85),23,g.CREAM,384)
	for i in marks.size():
		if hit[i] or sluice:
			var q:Vector2=projected(i)*g.size
			g.diamond(q-Vector2(0,87.),11.,g.MINT if hit[i] else g.GOLD)
	var p:Vector2=aim*g.size
	var r:=19.-8.*pull
	for i in 4:
		var n:=Vector2.RIGHT.rotated(i*PI*.5)
		g.draw_line(p+n*r,p+n*(r+9.),g.INK,5.,true)
		g.draw_line(p+n*r,p+n*(r+9.),g.CREAM,2.,true)
	g.draw_circle(p,3.6,g.INK)
	g.draw_circle(p,2.2,g.GOLD)
	if pull>0. and release_time<0.:g.draw_arc(p,25.,-PI*.5,-PI*.5+TAU*pull,48,g.GOLD,2.,true)
	var hint:="Tap a target or drag and release" if w.touch else "Click to shoot    ·    Hold to draw    ·    Arrows + %s"%OS.get_keycode_string(w.director.profile.key(KEY_SPACE))
	if not w.touch and g.pad_hints:hint="Left stick to aim    ·    Hold A to draw and release"
	if w.director.profile.tap_draw:hint="Tap again to release" if holding else "Tap to draw, then tap to release"
	if not sluice:
		if w.touch:
			hint+="    ·    Walk after practice"
		elif not g.pad_hints:
			var leave:=OS.get_keycode_string(w.director.profile.key(KEY_F))
			if not holding and not w.director.profile.tap_draw:
				hint="Aim with mouse or movement keys    ·    Click to shoot"
			hint+="    ·    %s to walk on"%leave
	g.bottom(feedback if show_for>0. else hint)
