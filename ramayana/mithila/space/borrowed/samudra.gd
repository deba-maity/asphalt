extends "res://mithila/space/borrowed/rains.gd"

const COURT=preload("res://mithila/space/borrowed/court_costume.gd")
const SHAFT=preload("res://scripts/arrow.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
var costume:=COURT.new()
var storm:=SIGN.new()
var ripple:=[]
var king
var bow
var aim:=Vector2(.69,.617)
var release_at:=-1.
var guide:=0.
var goal:=Vector3.ZERO
var target:=Vector2.ZERO
var trail:=[]
var projectile
var flight:=.0
var arm:=0.
var assist:=.0
var landmark:=false
var hit:=false
var breakage:=.0
var shock:Node3D
var dawn:=.0

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	match mode:
		"pray":
			gather("rama",Vector3.ZERO)
			gather("lakshmana",Vector3(-1.416,.0,-1.148))
			gather("pilot",Vector3(1.614,.0,-1.841))
			costume.fit(standing.pilot,"vibhishana")
			var mat:Node3D=w.props.part("darbha",stage,base+Vector3.UP*.024,.0,false)
			mat.scale=Vector3(1.271,1.,1.642)
		"sea":
			gather("rama",Vector3(-.547,.0,1.321))
			gather("lakshmana",Vector3(1.446,.0,.041))
			gather("valmiki",Vector3(.0,.0,6.713))
			king=standing.valmiki
			king.studio_fit.assign(king,"ocean")
			king.rotation.y=PI
			var crown:=G.new()
			for j in 13:
				var p:=Vector3(.186*sin(j*TAU/13.),.0,.171*cos(j*TAU/13.))
				crown.rod(p,p+Vector3.UP*(.134+.081*cos(j*2.417)),.067,.016,Color("f2cc76"),7)
				crown.oval(p+Vector3.UP*.067,Vector3.ONE*.027,Color("1f929c"),5)
			crown.finish(king,Vector3.UP*1.747)
			for i in 4:
				var ripple_mesh:=TorusMesh.new()
				ripple_mesh.inner_radius=.958
				ripple_mesh.outer_radius=1.
				ripple_mesh.rings=43
				ripple.append(storm.mesh(stage,ripple_mesh,king.position,Vector3.ONE,"92d6d2"))
		"builder":
			gather("nala",Vector3(.211,.0,.914))
			gather("sugriva",Vector3(.837,.0,-1.163))
			gather("rama",Vector3(-1.461,.0,.154))
		"arrow":line_up()

func entered() -> void:
	super.entered()
	if actor=="Ocean":speaking="valmiki"
	if actor=="Vibhishana":speaking="pilot"
	if actor=="Narrator":speaking="rama"

func pose(dt:float,axis:Vector2) -> void:
	w.props.family.restore()
	if mode=="arrow":
		shot(dt,axis)
		return
	present(dt)
	match mode:
		"pray":
			var seat:=smoothstep(.0,2.21,line_age) if index==1 else 1. if index==2 else 1.-smoothstep(.0,duration,line_age) if index==3 else .0
			w.props.family.body(standing.rama).lower(seat,.552,true,true)
			if index in [1,2]:
				standing.rama.rotation.y=.0
				var q:=line_age/duration
				dawn=sin(q*PI) if index==2 else .0
				w.district.grade.set_shader_parameter("storm",dawn*.698)
				frame(base+Vector3(2.877,.928+q*.571,-.586),base+Vector3(.0,1.087-.272*seat,.484),44.,dt)
			else:dialogue(dt)
		"sea":
			var rise:=smoothstep(.0,1.456,line_age) if index==0 else 1.
			king.position.y=-1.671*(1.-rise)+.074*sin(elapsed*2.)
			for i in ripple.size():
				var u:=fposmod(elapsed*.349+i*.25,1.)
				var ring_mesh:Node3D=ripple[i]
				ring_mesh.position.y=.029*sin(2.*elapsed+i)
				ring_mesh.scale=Vector3(.416+3.*u,1.-u,.417+3.*u)
			if index==0:frame(base+Vector3(-2.763,2.462,-.28),king.position+Vector3.UP*1.117,47.,dt)
			elif speaking=="valmiki":frame(king.position+Vector3(-.672,1.57,-1.748),king.position+Vector3.UP*1.478,39.,dt)
			else:dialogue(dt)
		_:dialogue(dt)

func line_up() -> void:
	w.hero.position=base
	w.hero.rotation.y=PI
	w.hero.show()
	bow=w.archery
	bow.cancel()
	bow.bow.show()
	bow.yaw=PI
	w.props.armoury.carried[0].hide()
	w.hero.travel_kit.draw_from_bag(true)
	goal=base+Vector3(-1.129,3.539,-29.117)
	bow.marks.assign([goal])
	var rock:=G.new()
	var sun:=G.new()
	for i in 12:
		var s:=i-5.442
		var p:=goal+Vector3(s*2.437,-3.63,-1.086*absf(s))
		var to:=p+Vector3(.156,1.446+.731*absf(s)+.341*cos(i*2.48),.31)
		rock.rod(p,to,2.438,1.361,Color("875d43"),7)
		rock.oval(to,Vector3(1.321,.654,1.131),Color("be8f57"),7)
	rock.finish(stage)
	for i in 14:
		var t:=TAU*i/14.
		var a:=Vector3(sin(t),cos(t),.0)*.093
		sun.rod(a,a*2.491,.014,.006,Color("ffcb69"),5)
	sun.oval(Vector3.ZERO,Vector3.ONE*.128,Color("fff2aa"),7)
	shock=sun.finish(stage,goal)
	for i in 17:
		var part:=storm.bead(stage,Vector3.ZERO,Vector3.ONE*.031,"f5cf79")
		part.hide()
		trail.append(part)

func shot(dt:float,axis:Vector2) -> void:
	var shoulder:=base+Vector3(.641,1.731,1.494)
	frame(shoulder,base+Vector3(.0,2.471,-13.961),39.,dt)
	var camera=w.view.camera
	target=camera.unproject_position(goal)/Vector2(w.view.viewport.size)
	if release_at<.0:
		if axis.length()>.121:
			assist=.0
			aim=(aim+axis*dt*Vector2(.364,.649)).clamp(Vector2(.08,.17),Vector2(.906,.813))
		elif assist>.0:
			assist-=dt
			aim=aim.move_toward(target,dt*.58)
		landmark=((aim-target)*w.size).length()<w.size.y*.066
		if guide>.0:arm=minf(1.,arm+dt*1.572)
	else:release_at+=dt
	bow.aim=aim
	bow.shoulder=shoulder
	bow.pull=arm
	bow.release_time=release_at
	bow.pose(dt)
	if release_at>=.0:
		if not hit:
			var t:=minf(release_at,flight)
			var tangent:Vector3=(bow.velocity+bow.GRAVITY*t).normalized()
			var tip:Vector3=bow.position_at(t)
			projectile.align_from(tip-tangent*SHAFT.LENGTH,tangent)
			for i in trail.size():
				trail[i].visible=t>i*.011
				trail[i].position=bow.position_at(maxf(.0,t-.011*i))
			if t>=flight:
				projectile.hide()
				hit=true
				w.impact("splinter",-9.,.741)
		else:
			breakage+=dt
			shock.scale=Vector3.ONE*(2.19+9.442*sin(minf(1.,breakage)*PI))
			for i in trail.size():
				trail[i].position=goal+Vector3(sin(i*2.771)*3.721,2.163+cos(i*1.436)*4.,.29*cos(i))*breakage-Vector3.UP*breakage*breakage*5.04
			if breakage>1.131:
				w.chosen.viii_north=true
				finish()

func decide() -> void:
	if mode!="arrow" or release_at>=.0:return
	if guide<=.0:
		guide=1.
		w.director.audio.effect("bow-creak",-16.)
		return
	if not landmark:
		assist=.749
		return
	if arm<.965:return
	bow.pull=1.
	bow.aim=aim
	bow.release_time=.0
	bow.pose(.0)
	bow.origin=bow.bow.to_global(bow.bow.nock)
	flight=bow.solve(goal)
	projectile=SHAFT.new()
	stage.add_child(projectile)
	projectile.get_child(0).material_override=w.props.shafts
	projectile.align_from(bow.origin,bow.velocity)
	w.director.audio.effect("loose",-9.)
	release_at=.0

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	aim=(p/w.size).clamp(Vector2(.08,.13),Vector2(.91,.83))
	assist=.0
	if guide<=.0:act()

func in_play() -> bool:return release_at>=.0 or guide>.0 and arm<1.
func prompt() -> String:
	if directed:return "Skip scene"
	if release_at>=.0:return ""
	if guide<=.0:return "Draw"
	return "Release" if landmark and arm>.96 else "Aim north" if not landmark else ""

func advice() -> String:
	return "" if directed else "Send the arrow through the gap in the northern hills."

func draw(g) -> void:
	if directed:
		g.speech(actor,words)
		return
	if release_at>=.0:return
	var color:Color=g.GOLD if landmark else g.CREAM
	var center:Vector2=aim*g.size
	g.draw_arc(center,lerpf(49.,22.,arm),.0,TAU,41,Color("291c1b"),6.)
	g.draw_arc(center,lerpf(49.,22.,arm),.0,TAU,41,color,2.)
	g.diamond(target*g.size,9.,g.GOLD)
	g.text_ink("N",target*g.size-Vector2(0,19),23,g.CREAM,91.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.aimed=landmark
	data.draw=arm
	data.launched=release_at>=.0

func end() -> void:
	super.end()
	w.props.family.restore()
	if mode=="pray":
		costume.end()
		w.district.grade.set_shader_parameter("storm",.0)
	if mode=="arrow":
		w.hero.travel_kit.draw_from_bag(false)
		w.props.armoury.carried[0].show()
		bow.bow.hide()
		bow.cancel()
