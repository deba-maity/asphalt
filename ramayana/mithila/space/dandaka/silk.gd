extends RefCounted
# The player can look along the three woven memories. The one Sita
# chooses returns on the seat in Panchavati and beside the closing fire.
const CLOTH=preload("res://mithila/space/dandaka/silk.gdshader")
const BROCADE=preload("res://mithila/space/dandaka/dandaka-thread.webp")
const NAMES:=["The furrow","The broken bow","The bells"]
const THREADS:=[
	"Janaka found Sita in the furrow he had ploughed.",
	"Rama lifted Shiva’s bow. The wood gave way.",
	"From Ayodhya, the sound of the wedding procession."]
const JINGLES:=["leaves","timber","bangle"]
var w
var sita
var mother
var center:=Vector3.ZERO
var cloth:MeshInstance3D
var shade:ShaderMaterial
var left:=Vector3.ZERO
var right:=Vector3.ZERO
var state:="choose"
var choice:=1
var wait:=.0
var age:=.0
var t:=.0
var gap:=.0
var drive:=.0

static func texture() -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=CLOTH
	m.set_shader_parameter("brocade",BROCADE)
	return m

static func border(table:Node3D,chosen:int) -> void:
	var ribbon:=MeshInstance3D.new()
	table.add_child(ribbon)
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A narrow woven panel brought over the front edge of the seat.
	var path:=[Vector2(-.277,.467),Vector2(.229,.469),Vector2(.278,.486),Vector2(.338,.484),
		Vector2(.358,.457),Vector2(.37,.386),Vector2(.375,.227)]
	var v:=[.0,.085,.129,.158,.191,.38,1.]
	for k in path.size()-1:
		for i in 18:
			for pair in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var u:float=(i+pair.x)/18.
				var j:int=k+pair.y
				var p:Vector2=path[j]
				var fold:=sin(u*21.)*.006
				surface.set_uv(Vector2(u,v[j]))
				surface.add_vertex(Vector3((u-.5)*.42,p.y+(fold if j==6 else .0),p.x+fold))
	surface.generate_normals()
	ribbon.mesh=surface.commit()
	ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m:=texture()
	m.set_shader_parameter("cushion",true)
	m.set_shader_parameter("chosen",float(chosen))
	ribbon.material_override=m

func start(walk,key:String,at:Vector3) -> void:
	w=walk
	center=at
	sita=w.view.actors.sita
	mother=w.view.actors.mother
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(1.,.523)
	mesh.subdivide_width=77
	mesh.subdivide_depth=23
	cloth=MeshInstance3D.new()
	cloth.mesh=mesh
	cloth.name="Anasuya"
	cloth.custom_aabb=AABB(Vector3(-1.,.0,-1.),Vector3(2.,2.,2.))
	cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.props.root.add_child(cloth)
	cloth.position=center
	shade=texture()
	cloth.material_override=shade
	preload("res://mithila/space/company/hand_prop.gd").mount(cloth,preload("res://mithila/space/company/silk_mount.gd"))
	cloth.set("daughter",sita)
	cloth.set("elder",mother)
	for actor in [sita,mother]:
		var s:float=-1. if actor==sita else 1.
		actor.position=center+Vector3(s*.726,.0,-.109)
		actor.rotation.y=-s*.894
	if key=="fabric":pose(.0)

func corner(actor,which:bool,at:Vector3,weight:float) -> Vector3:
	var rig=w.props.hands.slot(actor,which)
	var across:=Vector3.RIGHT if which else Vector3.LEFT
	var up:=Vector3.UP
	var point:Vector3=at+rig.correction(at,across,up)
	var d:float=w.props.hands.touch(actor,which,point,across,up,weight,.89)
	if weight>.001:actor.rig.set_meta(&"handle_l" if which else &"handle_r",.982*weight)
	if weight>.999:gap=maxf(gap,d)
	return point

func hold(u:float,fold:float,lift:float) -> void:
	var a:=center+Vector3(-.547,1.224+lift+.015*cos(u*2.73),.361+.029*sin(u))
	var b:=center+Vector3(.547,1.249+.012*cos(u*2.27),.363+.023*cos(.873*u))
	var other:Vector3=b.lerp(center+Vector3(-.149,1.287,.054),fold)
	left=corner(sita,false,a.lerp(center+Vector3(-.687,1.357,.318),fold),1.)
	var handoff:=smoothstep(.24,.753,fold)
	var offered:=corner(mother,true,other,1.-handoff)
	var kept:=corner(sita,true,other,handoff)
	right=offered.lerp(kept,handoff)
	cloth.set("received",handoff)
	shade.set_shader_parameter("near_hand",left-center)
	shade.set_shader_parameter("far_hand",right-center)
	shade.set_shader_parameter("fold",fold)
	shade.set_shader_parameter("breath",u)

func pose(f:float) -> void:
	var lift:=.083*sin(PI*f) if w.line==0 else .0
	hold(w.acting_clock,.0,lift)

func lens(i:int,f:float) -> Array:
	if i==0 and f<.324:
		var at:Vector3=left.lerp(right,.3+.18*f)-Vector3.UP*.144
		return [at+Vector3(.097,.204,1.06),at,34.,false]
	if i==4:
		var at:=center+Vector3(.0,1.314,.015)
		return [at+Vector3(.27-.636*f,.106,3.093),at,37.,false]
	return []

func leave() -> void:
	if is_instance_valid(cloth):
		cloth.hide()
		cloth.queue_free()

func setup(a) -> void:
	start(a.w,"silk",a.base)
	for id in w.view.actors:
		w.acting.showing(id,id in ["sita","mother"])
	w.view.has_shown=false
	render(a,.0,true)

func open() -> bool:return state=="choose"
func prompt() -> String:return "Remember" if open() else "Keep"
func help(touch:bool) -> String:
	if not open():return "Sita keeps this pattern for her home."
	if touch:return "Tap a woven picture. Choose one for Sita’s home."
	return "%s to choose a pattern for Sita’s home."%w.steer_keys()

func select(index:int) -> void:
	choice=posmod(index,3)
	w.foley.play("leaves",-23.)

func point(a,p:Vector2) -> void:
	if state!="choose":return
	var d:=INF
	var best:=choice
	for j in 3:
		var uv:Vector2=w.view.camera.unproject_position(mark(j))/Vector2(w.view.viewport.size)
		var gap_to_point:=p.distance_to(w.size*uv)
		if gap_to_point<d:
			best=j
			d=gap_to_point
	select(best)

func mark(j:int) -> Vector3:
	var x:float=(j+.5)/3.
	return left.lerp(right,x)-Vector3.UP*(.262+.061*sin(x*PI))

func act(a) -> void:
	if not open():return
	state="receive"
	w.chosen["thread"]=choice
	w.foley.play(JINGLES[choice],-12.)
	if choice==2:w.director.audio.effect("promise-arrival",-13.,1.142)
	if choice==1:w.impact("splinter",-18.,.786)
	t=.0
	a.count=1

func tick(a,dt:float) -> void:
	age+=dt
	t+=dt
	if open():
		wait-=dt
		if absf(a.input.x)<.094:wait=.0
		elif absf(a.input.x)>.384 and wait<=.0:
			select(choice+(1 if a.input.x>.0 else -1))
			wait=.467
	elif t>2.567:
		a.finish()
		return
	render(a,dt)

func render(a,dt:float,instant:=false) -> void:
	var u:=smoothstep(.473,2.353,t) if not open() else .0
	var glance:=center+Vector3((choice-1)*.324,1.113,.353)
	for actor in [sita,mother]:
		var target:=glance.lerp(mother.eye_position() if actor==sita else sita.eye_position(),u)
		actor.acting(actor.rest_clip,dt,age,w.clock,{},.0,"warm",target,true)
		var id:="sita" if actor==sita else "mother"
		w.view.sync_shadow(id)
	hold(age,u,.024*sin(age*1.21))
	shade.set_shader_parameter("gleam",.676+.227*sin(4.61*age))
	shade.set_shader_parameter("chosen",float(choice))
	a.focus=mark(choice)
	drive=lerpf(drive,float(choice-1),1.-exp(-dt*7.14))
	var at:=center+Vector3(.087*drive,.891,.319)
	var target:Vector3=at.lerp(sita.eye_position()+Vector3(.209,-.263,.087),u)
	var lens:=Vector3(.087*drive,.125,1.352).lerp(Vector3(.35,.139,1.9),u)
	w.view.frame(target+lens,target,36.,dt,instant)

func overlay(g,a) -> void:
	if not open():return
	for j in 3:
		var at:Vector2=g.projected(mark(j)+Vector3.UP*.194)
		g.diamond(at,10. if j==choice else 6.,g.MINT if j==choice else g.GOLD,j==choice)
	var centre:=Vector2(g.size.x*.5,g.size.y-73.)
	g.strip(Rect2(centre-Vector2(274.,52.),Vector2(548.,101.)))
	g.text_ink(NAMES[choice],centre-Vector2(.0,11.),23,g.CREAM,526.,true,true)
	g.text_ink(THREADS[choice],centre+Vector2.DOWN*25.,17,g.GOLD,526.,true)

func sample(data:Dictionary) -> void:
	data.silk={"state":state,"chosen":choice,"gap":gap,"spread":left.distance_to(right),"points":[]}
	for i in 3:
		var uv:Vector2=w.view.camera.unproject_position(mark(i))/Vector2(w.view.viewport.size)
		data.silk.points.append([uv.x,uv.y])

func clear(_walk) -> void:leave()
