extends RefCounted
# Short player-triggered beats use the same skeleton, camera and held props as the walk.
var walk
var hero
var view
var target:=Vector3.ZERO
var point:=Vector3.ZERO
var foot:=Vector3.ZERO
var facing:=0.
var angle:=0.
var source:=Vector3.ZERO
var approach:=0.
var played:=0.
var clip:=""
var event:=""
var length:=0.
var moving:=false
var phase:=""
var carry:=false
var lamp: MeshInstance3D
var flame: MeshInstance3D
var glint: MeshInstance3D
var dust: MeshInstance3D
var reach:=Vector3.ZERO
var begin_cam:=Vector3.ZERO
var camera_wing:=.0
var base_idle: String
var base_walk: String

func setup(player) -> void:
	walk=player
	hero=walk.hero
	view=walk.view
	base_idle=hero.rest_clip
	base_walk=hero.pace_clip
	lamp=walk.district.object("Ember",Vector3.ZERO)
	lamp.scale=Vector3.ONE*.48
	glint=MeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(.68,.66)
	glint.mesh=mesh
	glint.material_override=walk.district.flicker
	glint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	walk.district.root.add_child(glint)
	flame=walk.district.object("Ember",Vector3.ZERO)
	flame.scale=Vector3.ONE*.46
	dust=MeshInstance3D.new()
	var petal:=SphereMesh.new()
	petal.radius=.037
	petal.height=.052
	petal.radial_segments=12
	petal.rings=5
	dust.mesh=petal
	var saffron:=StandardMaterial3D.new()
	saffron.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	saffron.albedo_color=Color("ff9a29")
	dust.material_override=view.pigments.surface(saffron,"")
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	walk.district.root.add_child(dust)
	lamp.hide()
	glint.hide()
	flame.hide()
	dust.hide()

func route(shared) -> void:
	carry=shared.mode=="search" and shared.action_type=="light"
	hero.rest_clip="promise/Protect" if carry else base_idle
	hero.pace_clip="promise/Carry" if carry else base_walk
	hero.chaperone=carry
	if shared.mode=="off":phase=""
	attach()

func arrive(shared) -> void:
	shared.mode="offer"
	walk.toast_clock=.0
	angle=hero.rotation.y
	phase="arrive"
	event=shared.action_type
	clip={"wheel":"GuideWater","ear":"HearCall","light":"ShareLight","petals":"ChoosePetal"}.get(event,"Study")
	clip="promise/"+clip
	length=hero.player.get_animation(clip).length
	source=hero.position
	point=walk.place(shared.origin)
	if event=="light":
		var p: Array=shared.plan[shared.stop]
		point=Vector3(p[0]+(-3. if p[0]>=0. else 3.),.0,p[1])
	var line: Vector3=source-point
	if line.length()<.18:line=-hero.global_basis.z
	line=line.normalized()
	var offset: float=.66 if event=="light" else (.74 if event=="wheel" else .67)
	foot=point+line*offset
	if event=="ear":
		foot=source
		point=foot+hero.global_basis.z
	elif event=="wheel":
		shared.group.rotation.y=atan2(line.x,line.z)
	if not walk.paths.can_stand(Vector2(foot.x,foot.z)):
		for j in [1,-1,2,-2,3,-3,4]:
			var p:=point+line.rotated(Vector3.UP,float(j)*PI*.25)*offset
			if walk.paths.can_stand(Vector2(p.x,p.z)):
				foot=p
				break
	facing=atan2(point.x-foot.x,point.z-foot.z)
	approach=0.
	played=0.
	begin_cam=view.camera.position
	camera_wing=.0
	hero.stop()
	walk.interact_lock=.38
	walk.guide.refresh()

func shift_to_mark(dt: float) -> void:
	approach+=dt
	var delta: Vector3=foot-hero.position
	if delta.length()>.065 and approach<2.42:
		var advance:=delta.normalized()*minf(1.83,delta.length()*4.4)
		hero.walk(advance,dt,walk.paths.LIMITS,walk.clock,{},.0,point+Vector3.UP*1.36)
		return
	hero.stop()
	hero.travelling=false
	phase="perform"
	angle=hero.rotation.y
	played=0.

func update(dt: float,shared) -> bool:
	if shared.mode not in ["offer","valve"]:return false
	if phase=="arrive":shift_to_mark(dt)
	else:
		played+=dt
		var at:=played*1.36
		var blend:=smoothstep(0.,.33,played)
		hero.rotation.y=lerp_angle(angle,facing,blend)
		var height: float={"ear":1.62,"light":1.43,"petals":1.04,"wheel":1.13}.get(event,.96)
		hero.acting(clip,dt,at,walk.clock,{},at,"warm",point+Vector3.UP*height,event=="wheel")
		if shared.mode=="offer":
			if event=="wheel" and played>.20:
				ready(shared)
			elif event!="wheel" and at>=length-.20:
				ready(shared)
	attach()
	return true

func ready(shared) -> void:
	dust.hide()
	flame.hide()
	if event=="wheel":
		phase="perform"
		shared.mode="valve"
		shared.clocks=.0
		shared.approach=.0
		walk.target.action="Stop the wheel in the gold arc twice"
		walk.interact_lock=.27
		walk.toast_clock=0.
	else:
		phase=""
		shared.complete()

func attach() -> void:
	lamp.visible=carry
	glint.visible=carry
	if carry:
		lamp.position=hero.palm(false)+Vector3.UP*.056
		glint.position=lamp.position+Vector3.UP*.054
	var touching:=phase=="perform"
	flame.visible=touching and event=="light" and played>.71
	dust.visible=touching and event=="petals" and played>.55 and played<1.46
	if flame.visible:
		flame.position=lamp.position.lerp(point+Vector3.UP*1.33,smoothstep(.71,.94,played))
		flame.scale=Vector3.ONE*lerpf(.46,1.,smoothstep(.71,1.21,played))
	if dust.visible:dust.position=hero.palm(false)+Vector3.UP*.018

func room(subject: Vector3,eye: Vector3) -> float:
	# Prefer the open side before cutting to an activity. Evaluate both the player
	# and the object so another actor cannot step between the camera and either.
	var distance:=eye.distance_to(subject)
	var position:=Vector2(eye.x,eye.z)
	var hero_mark:=Vector2(foot.x,foot.z)
	var axis:=Vector2(subject.x,subject.z)
	var room_left:=2.3
	for p in view.actors.values():
		if not p.visible or p==hero:continue
		var other:=Vector2(p.position.x,p.position.z)
		room_left=minf(room_left,other.distance_to(Geometry2D.get_closest_point_to_segment(other,position,axis)))
		room_left=minf(room_left,other.distance_to(Geometry2D.get_closest_point_to_segment(other,position,hero_mark)))
	for guest in walk.district.layout.crowd:
		var other:=Vector2(guest[0],guest[1])
		if other.distance_squared_to(position)>19.:continue
		room_left=minf(room_left,other.distance_to(Geometry2D.get_closest_point_to_segment(other,position,axis)))
		room_left=minf(room_left,other.distance_to(Geometry2D.get_closest_point_to_segment(other,position,hero_mark)))
	return minf(1.28,room_left)+distance*.24

func camera(dt: float,turning: bool) -> void:
	var fwd:=Vector3(sin(facing),0.,cos(facing))
	var side:=Vector3(-fwd.z,0.,fwd.x)
	var center: Vector3=point.lerp(hero.position,.39)+Vector3.UP*(1.32 if event=="ear" else 1.15)
	var eye: Vector3=center+side*2.33+fwd*.62+Vector3.UP*.44
	if event=="wheel":
		center=point+Vector3.UP*1.05
		# Look over the near edge so the spokes stay clear of Rama's silhouette.
		eye=center-fwd*1.72-side*3.24+Vector3.UP*.72
	var alternate:=eye-side*(eye-center).dot(side)*2.
	if camera_wing==.0:
		var a: Vector3=view.clear_sight(center,eye)
		var b: Vector3=view.clear_sight(center,alternate)
		camera_wing=-1. if room(center,b)>room(center,a)+.02 else 1.
	var cut: Vector3=view.clear_sight(center,eye if camera_wing>0. else alternate)
	if not turning:
		cut=begin_cam.lerp(cut,smoothstep(0.,.63,approach+played))
	view.frame(cut,center,43. if turning else 39.,dt,false,false)
