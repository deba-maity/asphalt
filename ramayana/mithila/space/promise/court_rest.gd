extends RefCounted

# Both attempts, the trial and the following shot use the very same
# pedestal positions. The flowers hang by the two carved shoulders.
const MOTION=preload("res://scripts/ceremonial_bow.gd")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const GOLD:=Color("ffcc61")
const TRIM:=Color("925729")
const RUBY:=Color("942434")
const IVORY:=Color("fff4c8")
const YELLOW:=Color("ffb11b")
var seat:MeshInstance3D
var left_tip:=Vector3.ZERO
var right_tip:=Vector3.ZERO
var blossom:=MultiMesh.new()
var dust:MeshInstance3D
var veil:=ShaderMaterial.new()
var inlay:=ShaderMaterial.new()
var drift:=.0
var resting:=false
var cracked:=false
var staged:=false
var bottom:=.0
var dust_weight:=.0

func velvet(root:Node3D,at:Vector3) -> MeshInstance3D:
	var silk:=FORM.new()
	silk.oval(Vector3.ZERO,Vector3(.123,.031,.094),RUBY.darkened(.32),22)
	silk.oval(Vector3.UP*.006,Vector3(.125,.031,.092),RUBY,24)
	for i in 28:
		var a:=TAU*i/28.
		var b:=TAU*(i+1)/28.
		var tip:=Vector3(.124*cos(a),.0,.093*sin(a))
		var next:=Vector3(.124*cos(b),.0,.093*sin(b))
		silk.rod(tip,next,.0031,.0031,GOLD)
		if i%7:continue
		var end:=tip*1.056-Vector3.UP*.036
		silk.rod(tip,end,.0026,.0039,TRIM,6)
		silk.oval(end,Vector3(.0063,.009,.0063),GOLD,8)
		for k in 5:
			var t:=end+Vector3(.004*sin(k*2.),-.028-.006*cos(k*4.),.006*cos(k*2.))
			silk.rod(end,t,.0017,.0027,GOLD if k%2 else RUBY,5)
	for sign_x:float in [-1.,1.]:
		for k in 15:
			var a:=PI*k/15.
			var b:=PI*(k+1)/15.
			var from:=Vector3(.093*sign_x,.022*sin(a)+.006,.059*cos(a))
			var to:=Vector3(.093*sign_x,.022*sin(b)+.006,.059*cos(b))
			silk.rod(from,to,.002,.002,GOLD,5)
	var thing:=silk.finish(root,at)
	thing.material_override=inlay
	return thing

func cord(root:Node3D) -> void:
	var form:=FORM.new()
	for k in 5:
		var p:=Vector3(.012*cos(TAU*k/5.),.012*sin(TAU*k/5.),.0)
		form.oval(p,Vector3(.012,.012,.018),Color.WHITE,5)
	form.rod(Vector3(.0,-.019,.0),Vector3(.0,.019,.0),.008,.007,IVORY,6)
	var stamp:=form.finish(root)
	blossom.transform_format=MultiMesh.TRANSFORM_3D
	blossom.use_colors=true
	blossom.mesh=stamp.mesh
	blossom.instance_count=48
	stamp.hide()
	stamp.queue_free()
	var pos:=MultiMeshInstance3D.new()
	pos.name="TempleFlowers"
	pos.multimesh=blossom
	pos.material_override=inlay
	pos.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pos)
	for i in blossom.instance_count:
		var shade:=RUBY if i%12<2 else IVORY if i%5<3 else YELLOW
		blossom.set_instance_color(i,shade.lightened(.065*sin(7.*i)))

func build(view) -> void:
	inlay.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	inlay.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	var stand:Transform3D=view.bow.global_transform
	var arc:=MOTION.orientation(.0)
	left_tip=stand*(MOTION.REST+arc*view.bow.curve(.53,1.,.0))
	right_tip=stand*(MOTION.REST+arc*view.bow.curve(.53,-1.,.0))
	seat=velvet(view.world,right_tip-Vector3.UP*.054)
	velvet(view.world,left_tip-Vector3.UP*.054)
	cord(view.world)
	if view.location=="janaka":stone(view.world)
	drop(2. if view.location=="thunder" else -1.)

func shift(offset:float) -> void:
	drift=clampf(offset,.0,1.)
	seat.position=right_tip+Vector3(.047*drift,-.054,.032*drift)
	seat.rotation.y=-.493*drift

func tassel() -> Vector3:
	return seat.to_global(Vector3(.114,.002,-.024))

func stone(root:Node3D) -> void:
	# Crossed motes kick out from the stand's rim. The material is
	# deterministic at the clip time, so pausing freezes the dust too.
	var dirt:=SurfaceTool.new()
	dirt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 72:
		var alpha:=2.39996*i
		var stand:=right_tip if i%2 else left_tip
		var ray:=Vector3(sin(alpha),.0,cos(alpha))
		var edge:=Vector3(stand.x,.067,stand.z)+ray*.12
		var size:=.051+.045*(.5+.5*sin(i*11.18))
		for uv:Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
			dirt.set_uv(uv)
			dirt.set_color(Color(size,sin(alpha)*.5+.5,cos(alpha)*.5+.5,fposmod(i*.617,1.)))
			dirt.add_vertex(edge+Vector3(uv.x,uv.y,.0)*.001)
	dust=MeshInstance3D.new()
	dust.mesh=dirt.commit()
	dust.extra_cull_margin=.53
	veil.shader=preload("res://mithila/space/promise/pedestal_powder.gdshader")
	dust.material_override=veil
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(dust)
	dust.hide()

func powder(t:float) -> void:
	if not dust:return
	dust_weight=smoothstep(.0,.21,t)*(1.-smoothstep(.77,1.33,t))
	dust.visible=dust_weight>.0
	if dust.visible:veil.set_shader_parameter("seconds",t)

func drop(shock:float) -> void:
	if resting:return
	if staged and shock<.0:return
	staged=true
	if shock>=.0:cracked=true
	bottom=INF
	for i in blossom.instance_count:
		var u:=i/float(blossom.instance_count-1)
		var origin:=left_tip.lerp(right_tip,u)
		var p:=origin+Vector3(.0,-.096-.183*sin(u*PI),-.132-.031*sin(u*PI))
		# The knot next to the king slips first. Gravity reaches the
		# far end after the last tight loop twists free of the post.
		var dt:=maxf(.0,shock-.052-.139*u)
		var hit:=sqrt(2.*(p.y-.029)/9.81)
		var since:=maxf(.0,dt-hit)
		p.y=maxf(.029,p.y-4.905*dt*dt)+.038*absf(sin(since*25.))*exp(-since*8.9)
		var travel:=smoothstep(.0,hit+.173,dt)
		p.z-=travel*(.247+.053*sin(8.94*u))
		p.x+=travel*(.042*sin(5.73*u))
		var spin:=Basis.from_euler(Vector3(7.2*i+travel*3.74,.19*sin(i*1.384),.24*cos(PI*u)))
		blossom.set_instance_transform(i,Transform3D(spin,p))
		bottom=minf(bottom,p.y)
	resting=shock>1.18
