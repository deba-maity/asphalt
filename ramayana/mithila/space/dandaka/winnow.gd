extends RefCounted
# Sita's fan separates seed from husk. The grains share a real flight
# path with their catch test. Husk loses vertical speed sooner and the
# wind takes it well beyond the far lip of the basket.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const WHEAT:=Color("dbae53")
const STRAW:=Color("edd583")
const EDGE:=Color("925434")
const SEEDS:=68
const HUSKS:=42
const GRAVITY:=9.81
const LOFT:=2.784
const SLOW:=.518
const END:=1.358
const RADIUS:=.322
var tray:Node3D
var heap:Node3D
var motes:MultiMesh
var samples:Array[Vector3]=[]
var gust:Array[float]=[]
var pull:Array[float]=[]
var count:=0
var gone:=0
var drift:=1.
var time:=.0
var origin:=Vector3.ZERO
var guide:=false
var bearing:=.0
var shift:=.0
var repeat:=0
var flying:=false
var contact:=.0

func build(stage:Node3D,direction:float) -> void:
	drift=direction
	var weave:=FORM.new()
	for j in 24:
		var p:=Vector3(cos(j*TAU/24.)*.317,.047,sin(j*TAU/24.)*.284)
		var q:=Vector3(cos((j+1)*TAU/24.)*.317,.047,sin((j+1)*TAU/24.)*.284)
		weave.rod(p,q,.019,.018,EDGE,6)
		weave.section(p,q,q*.874-Vector3.UP*.059,p*.874-Vector3.UP*.059,WHEAT,EDGE)
		weave.rod(Vector3.ZERO,p,.009,.006,STRAW,5)
	weave.oval(Vector3.ZERO,Vector3(.281,.029,.252),WHEAT,12)
	for j in [-1.,1.]:weave.rod(Vector3(j*.247,.011,-.109),Vector3(j*.247,.017,.11),.024,.024,EDGE)
	tray=weave.finish(stage)
	var grain:=FORM.new()
	grain.oval(Vector3.UP*.023,Vector3(.236,.056,.198),STRAW,10)
	heap=grain.finish(tray)
	var rng:=RandomNumberGenerator.new()
	rng.seed=111772
	for j in SEEDS+HUSKS:
		var rotation:=2.4*j
		var spread:=sqrt(rng.randf())*.215
		samples.append(Vector3(cos(rotation)*spread,.0,sin(rotation)*spread*.71))
		gust.append(rng.randf_range(2.387,3.141) if j<SEEDS else rng.randf_range(6.37,11.48))
		pull.append(rng.randf_range(.968,1.033))
	var piece:=FORM.new()
	piece.oval(Vector3.ZERO,Vector3(.014,.013,.029),Color.WHITE,5)
	var mesh:=piece.finish(stage)
	var batch:=MultiMeshInstance3D.new()
	motes=MultiMesh.new()
	motes.transform_format=MultiMesh.TRANSFORM_3D
	motes.use_colors=true
	motes.mesh=mesh.mesh
	motes.instance_count=samples.size()
	for j in samples.size():motes.set_instance_color(j,WHEAT if j<SEEDS else Color("fcf4b2"))
	motes.visible_instance_count=0
	batch.multimesh=motes
	batch.material_override=mesh.material_override
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(batch)
	mesh.queue_free()

func cast() -> void:
	time=.0
	count=0
	gone=0
	shift=.0
	pull_together()
	origin=tray.position
	origin.x=.0
	guide=repeat>=2
	bearing=drift*.427
	flying=true
	heap.hide()
	motes.visible_instance_count=samples.size()

func pull_together() -> void:
	for j in samples.size():samples[j].y=.0

func travel(input:float,dt:float) -> void:
	time+=dt
	var steer:=input
	if guide:steer=clampf((bearing-shift)*6.32,-1.,1.)
	if absf(input)>.09:
		guide=false
		steer=input
	shift=clampf(shift+dt*steer*.964,-.514,.514)

func pose(w,person,dt:float,low:float,walking:bool) -> void:
	var rise:=sin(PI*smoothstep(.0,.396,time))*.139 if flying else .0
	var toward:Vector3=person.basis.z
	var up:=1.012+rise-.342*low
	if not walking:
		person.position.x=w.tasks.base.x+shift
		person.acting(person.rest_clip,dt,w.clock,w.clock,{},.0,"warm",person.position+toward*.68+Vector3.UP*.884,true)
		w.props.family.body(person).lower(low,.318,false,false)
	var target:Vector3=person.position+toward*.386+Vector3.UP*up
	var full:Vector3=w.props.hands.balance(person,target,.247)
	contact=maxf(contact,w.props.hands.carry(person,full,.247,1.,.573))
	tray.global_transform=Transform3D(person.global_basis.orthonormalized(),full)

func update() -> bool:
	var duration:=time*SLOW
	for j in samples.size():
		if samples[j].y<.0:continue
		var part:float=duration-.027*(j%4)
		var grain:=j<SEEDS
		var y:float=LOFT*pull[j]*part-.5*GRAVITY*part*part
		var travel_time:=maxf(.0,part)
		var p:=origin+samples[j]+Vector3(drift*.5*gust[j]*travel_time*travel_time,.063+maxf(.0,y),.134*sin(j)*travel_time)
		var axis:=Vector3(.47,.0,.657).normalized()
		var shape:=Basis(axis,part*9.51+j)
		if not grain:shape=shape.scaled(Vector3(1.37,.63,1.966))
		if y<=.0 and part>.206:
			if grain and Vector2(p.x-tray.position.x,p.z-tray.position.z).length()<RADIUS:count+=1
			if not grain:gone+=1
			samples[j].y=-1.
			p.y=-2.
		motes.set_instance_transform(j,Transform3D(shape,p))
	if time<END:return false
	flying=false
	heap.show()
	motes.visible_instance_count=0
	if count<SEEDS*.523:
		repeat+=1
		shift=.0
		return false
	heap.scale=Vector3(.866,.514+.48*float(count)/SEEDS,.911)
	return true

func draw(g) -> void:
	var middle:=Vector2(g.size.x*.5,g.size.y-184.)
	g.strip(Rect2(middle-Vector2(175.,44.),Vector2(350.,94.)))
	var gold:Color=g.GOLD
	var ink:Color=g.MINT if absf(bearing-shift)<.17 and flying else g.CREAM
	var lip:=middle+Vector2(248.*shift,13.)
	var mark:=middle+Vector2(248.*drift*.427,13.)
	g.draw_line(middle+Vector2(-141.,13.),middle+Vector2(141.,13.),g.INK,9.)
	g.draw_line(lip-Vector2(27.,.0),lip+Vector2(27.,.0),ink,6.)
	g.diamond(mark,11.,gold,true)
	g.text_ink("Breeze to the "+("right" if drift>.0 else "left"),middle-Vector2(.0,12.),18,g.CREAM,314.,true)
