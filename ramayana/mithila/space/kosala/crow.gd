extends RefCounted
# The settled days, before news reaches the hut. This incident is the
# private sign that Sita can later give Hanuman, not an archery challenge.
const CORVID=preload("res://mithila/space/kosala/corvid.gd")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const SITA:=Vector3(-.496,.0,-19.086)
const RAMA:=Vector3(.73,.0,-18.834)
const REFUGE:=RAMA+Vector3(-.123,.0,.589)
var w
var bird:=CORVID.new()
var root:Node3D
var mat:MeshInstance3D
var contact:MultiMeshInstance3D
var contact_ink:ShaderMaterial
var weight:MultiMeshInstance3D
var grass:MeshInstance3D
var flame:MeshInstance3D
var trail:=[]
var sparks:MeshInstance3D
var ribbon:=ImmediateMesh.new()
var before:={}
var lead:=""
var time:=.0
var age:=.0
var state:="quiet"
var start:=Vector3.ZERO
var prior:=Vector3.ZERO
var cursor:=.5
var screen:=Vector2.ZERO
var held:=.0
var focused:=false
var hand:=Vector3.ZERO
var start_blade:=Vector3.ZERO

func begin(journey) -> void:
	w=journey
	lead=w.view.lead
	for id in w.view.actors:
		var who=w.view.actors[id]
		before[id]=[who.transform,who.visible,who.controlled]
		who.controlled=false
		w.acting.showing(id,id in ["rama","sita"])
	for held_bow in w.props.armoury.carried:held_bow.hide()
	root=w.props.bundle(w.props.root,Vector3.ZERO)
	bird.build(w,root)
	mat=w.props.part("reed_mat",root,RAMA+Vector3(.0,.006,.0),-.386,false)
	mat.scale.y=.752
	reeds()
	bird.root.position=SITA+Vector3(-.941,.0,.934)
	prior=bird.root.position
	var form:=FORM.new()
	form.rod(Vector3(.0,.0,-.13),Vector3(.012,.041,.309),.012,.002,Color("bfd579"),7)
	form.rod(Vector3(.0,.0,.012),Vector3(-.017,.062,.261),.009,.001,Color("7a9334"),7)
	grass=form.finish(root,Vector3(.51,.043,-18.36))
	var light:=StandardMaterial3D.new()
	light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color=Color("fff6bc")
	var core:=SphereMesh.new()
	core.radius=.027
	core.height=.054
	core.radial_segments=9
	core.rings=5
	for i in 13:
		var point:=MeshInstance3D.new()
		point.mesh=core
		point.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		point.material_override=light
		root.add_child(point)
		trail.append(point)
		point.hide()
	flame=trail[0]
	sparks=MeshInstance3D.new()
	sparks.mesh=ribbon
	var glow:=StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo=true
	glow.cull_mode=BaseMaterial3D.CULL_DISABLED
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.material_override=glow
	root.add_child(sparks)
	if w.chosen.get("crow_flight","")=="watch":
		switch("rama")
		phase("watch")
	else:
		switch("sita")
		w.chosen.crow_flight="quiet"
		w.checkpoint()
	w.view.has_shown=false
	w.hero.stop()
	w.view.actors.sita.position=SITA
	w.view.actors.rama.position=RAMA

# The walking shadow follows the feet at ground level. A sleeper needs
# softer, much closer contact at each point bearing weight on the mat.
func reeds() -> void:
	var pads:=[
		Vector4(.0,-.247,.77,.921),Vector4(.0,.026,.682,.531),
		Vector4(-.313,-.142,.238,.578),Vector4(.309,-.149,.241,.571),
		Vector4(-.174,.28,.329,.608),Vector4(.174,.302,.329,.637),
		Vector4(-.161,.744,.208,.257),Vector4(.16,.791,.208,.257)
	]
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE
	contact_ink=ShaderMaterial.new()
	contact_ink.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	var marks:=MultiMesh.new()
	marks.transform_format=MultiMesh.TRANSFORM_3D
	marks.mesh=plane
	marks.instance_count=pads.size()
	for i in pads.size():
		var item:Vector4=pads[i]
		var scale:=Basis.IDENTITY.scaled(Vector3(item.z,1.,item.w))
		marks.set_instance_transform(i,Transform3D(scale,Vector3(item.x,.034,item.y)))
	contact=MultiMeshInstance3D.new()
	contact.multimesh=marks
	contact.material_override=contact_ink
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.add_child(contact)
	weight=MultiMeshInstance3D.new()
	weight.multimesh=MultiMesh.new()
	weight.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	weight.multimesh.mesh=plane
	weight.multimesh.instance_count=3
	weight.multimesh.visible_instance_count=2
	var dark:=contact_ink.duplicate()
	dark.set_shader_parameter("strength",.63)
	weight.material_override=dark
	weight.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	weight.visible=false
	mat.add_child(weight)

func kneel_on_mat(actor,fold:float) -> void:
	var body=w.props.family.body(actor)
	for i in 2:
		var centre:Vector3=actor.feet.midpoint(i)
		if i==0:
			centre.y=mat.global_position.y+.023
			body.plant(actor,0,centre,.0)
		elif fold>.0:
			centre=centre.lerp(actor.feet.mark(i,false),fold)
		var spot:=mat.to_local(centre)
		spot.y=.034
		var scale:=Vector3(.274,1.,.438)
		if i==1:scale.z-=.159*fold
		weight.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(scale),spot))
	if state=="mercy":
		var spot:=mat.to_local(REFUGE)
		spot.y=.034
		weight.multimesh.set_instance_transform(2,Transform3D(Basis.IDENTITY.scaled(Vector3(.476,1.,.666)),spot))
	weight.multimesh.visible_instance_count=3 if state=="mercy" and age<5.261 else 2

func switch(who:String) -> void:
	w.hero.controlled=false
	w.view.lead=who
	w.hero=w.view.actors[who]
	w.hero.controlled=true

func phase(next:String) -> void:
	state=next
	age=.0
	held=.0
	cursor=.5
	focused=false
	start=bird.root.position
	if state in ["warn","watch"]:
		w.interact_lock=.31
		w.foley.play("leaves",-17.)
	if state=="watch":
		switch("rama")
		w.chosen.crow_flight="watch"
		w.checkpoint()
	if state=="pursuit":
		start_blade=hand
		w.director.audio.effect("promise-flight",-12.)

func act() -> void:
	if state not in ["warn","watch"]:return
	if not focused:
		w.message_for("Keep the crow inside the ring for a moment.",1.38)
		return
	w.toast_clock=.0
	if state=="warn":phase("attack")
	else:phase("pursuit")

func handle(event:InputEvent) -> bool:
	if state not in ["warn","watch"]:return false
	var click:=event is InputEventScreenTouch or event is InputEventMouseButton
	var drag:=event is InputEventScreenDrag or event is InputEventMouseMotion
	if not click and not drag:return false
	if w.guide.hits_button(event.position):return false
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return true
	cursor=clampf(event.position.x/w.size.x,.07,.93)
	if click and not event.pressed and focused and w.interact_lock<=.0:act()
	return true

func reach(actor,spot:Vector3,strength:float,grasp:float) -> void:
	var axis:Vector3=actor.global_basis.x.normalized()
	var facing:Vector3=actor.global_basis.z.normalized().rotated(Vector3.UP,.19)
	var gap:Vector3=w.props.hands.slot(actor,false).correction(spot,axis,facing)
	w.props.family.raise_hand(actor,false,spot+gap,strength,grasp)

func faces(dt:float) -> void:
	var sita=w.view.actors.sita
	var rama=w.view.actors.rama
	var aim:Vector3=bird.chest.global_position
	sita.rotation.y=.221
	rama.rotation.y=-.386
	var waking:=smoothstep(1.21,3.64,age) if state=="attack" else .0 if state in ["quiet","warn"] else 1.
	var kneel:=smoothstep(.131,1.764,age) if state=="mercy" else .0
	for id in ["sita","rama"]:
		var actor=w.view.actors[id]
		var span:float=actor.player.get_animation(actor.rest_clip).length
		var mood:="loss" if state=="attack" else "tender" if state=="mercy" else "resolve"
		actor.acting(actor.rest_clip,dt,fposmod(time,span),w.clock,{},.0,mood,aim)
		w.view.sync_shadow(id)
	var family=w.props.family
	var standing=family.body(sita)
	standing.bow(.197*(1.-waking)+.088*kneel)
	contact.visible=waking<.624
	weight.visible=not contact.visible
	if waking<.624:
		contact_ink.set_shader_parameter("strength",.79*(1.-smoothstep(.0,.515,waking)))
		var rise:=smoothstep(.0,.624,waking)
		family.body(rama).recline(.984-.839*rise,rise,.314*(1.-rise),1.-rise)
		rama.position=RAMA+Vector3.UP*(.043+.098*rise)
	else:
		var folded:=maxf(1.-smoothstep(.624,1.,waking),kneel)
		rama.position=RAMA+Vector3.UP*.036
		family.body(rama).lower(folded,.259,false,false,.048)
		kneel_on_mat(rama,folded)
	w.acting.showing("sita",state!="warn")
	if state=="attack":
		var f:=sin(PI*smoothstep(.0,.897,age))
		reach(sita,SITA+Vector3(-.285,1.188+.328*f,.392),f,.046)
	if state in ["watch","pursuit"] or state=="attack" and age>2.143:
		var pick:=smoothstep(2.14,3.782,age) if state=="attack" else 1.
		var fling:=smoothstep(.0,.494,age) if state=="pursuit" else .0
		var pos:=RAMA+Vector3(-.319,1.057+.31*pick,.231+.294*fling)
		reach(rama,pos,pick,.786*(1.-fling))
		hand=w.props.hands.slot(rama,false).position
		if state!="pursuit":
			grass.position=Vector3(.51,.043,-18.36).lerp(hand,pick)
			grass.rotation.x=-1.163*pick
	elif state=="mercy":
		reach(rama,REFUGE+Vector3(.106,.643,-.078),kneel,.048)
	for actor in [rama,sita]:actor.bends.sample()

func fly(to:Vector3,dt:float,air:=1.,bow:=.0) -> void:
	var path:=to-prior
	if path.length()>.001:
		var yaw:=atan2(path.x,path.z)
		bird.root.rotation.y=lerp_angle(bird.root.rotation.y,yaw,minf(1.,dt*16.111))
		bird.root.rotation.x=lerp_angle(bird.root.rotation.x,-asin(path.normalized().y)*.357*air,minf(1.,dt*7.))
	bird.root.position=to
	prior=to
	bird.pose(dt,air,bow)

func focus_on(dt:float,raw:Vector2) -> void:
	var is_sita:=state=="warn"
	var origin:=SITA if is_sita else RAMA
	var eye:=origin+Vector3(.0,1.473,.19) if is_sita else origin+Vector3(-.721,1.631,-1.457)
	var centre:=origin+Vector3(.0,1.439,4.3)
	var rate:=.901 if is_sita else 1.091
	# Each pass slows near the perch. A missed swoop gives another
	# approach, without repeating the injury or the plot.
	var f:=sin(age*rate)
	var z:=3.953+1.089*cos(age*rate)
	var to:=origin+Vector3(f*1.48,1.14+.447*sin(age*rate*2.+.617),z)
	fly(to,dt)
	w.view.frame(eye,centre,42.,dt,true,false)
	screen=w.view.camera.unproject_position(bird.chest.global_position)/Vector2(w.view.viewport.size)
	if absf(raw.x)>.06:
		cursor=clampf(cursor+raw.x*.534*dt,.074,.926)
		w.director.played_seconds+=dt
	var aligned:=absf(screen.x-cursor)<(.063 if age<7. else .081)
	if aligned:held+=dt
	else:held=.0
	focused=held>.136
	if not is_sita:
		flame.show()
		flame.position=grass.to_global(Vector3(.012,.04,.276))
		flame.scale=Vector3.ONE*(.752+.21*sin(time*11.2))

func chase(t:float) -> Vector3:
	var f:=clampf(t/6.33,.0,1.)
	var scale:=sin(PI*f)
	var arc:=Vector3(7.17*sin(4.619*PI*f),7.344-2.637*cos(f*TAU),8.117+3.279*cos(TAU*f))
	return start.lerp(REFUGE,smoothstep(.0,1.,f))+arc*scale

func wake() -> void:
	ribbon.clear_surfaces()
	if not trail[1].visible:return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in trail.size():
		var tip:MeshInstance3D=trail[j]
		if not tip.visible:break
		var glow:=1.-float(j)/(trail.size()-1)
		var half_width:Vector3=w.view.camera.global_basis.x*.035*glow
		ribbon.surface_set_color(Color(1.,.769,.331,glow*.948))
		ribbon.surface_add_vertex(tip.position-half_width)
		ribbon.surface_add_vertex(tip.position+half_width)
	ribbon.surface_end()

func pursuit(dt:float) -> void:
	fly(chase(age),dt,1.-smoothstep(5.937,6.33,age),smoothstep(6.079,6.771,age))
	var center:Vector3=bird.chest.global_position
	for j in trail.size():
		var point:MeshInstance3D=trail[j]
		var t:=maxf(.0,age-.029*j)
		var line:=chase(maxf(.0,t-.391))+Vector3.UP*.16
		var rest:=REFUGE+Vector3(.566,.643,.278)
		point.position=start_blade.lerp(line,smoothstep(.0,.71,t)).lerp(rest,smoothstep(5.84,6.616,t))
		point.scale=Vector3.ONE*(1.167-j*.076)
		point.visible=age>.028*j
	wake()
	grass.position=flame.position
	grass.look_at(centre_safe(center),Vector3.UP,true)
	var wide:=smoothstep(.0,1.351,age)*(1.-smoothstep(4.471,6.231,age))
	var anchor:=center.lerp(flame.position,.36)
	var dist:=Vector3(-2.081,1.039,-2.436).lerp(Vector3(-6.234,2.66,-6.444),wide)
	w.view.frame(anchor+dist,anchor,39.7,dt,false,false)

func centre_safe(where:Vector3) -> Vector3:
	if Vector2(where.x-grass.position.x,where.z-grass.position.z).length()<.008:return where+Vector3.RIGHT*.031
	return where

func tick(dt:float,raw:Vector2) -> bool:
	age+=dt
	time+=dt
	faces(dt)
	match state:
		"quiet":
			bird.pose(dt,.0,.0)
			w.view.frame(SITA+Vector3(2.23,1.206,3.852),SITA+Vector3(.37,.807,.263),36.4,dt,true,false)
			if age>3.37:phase("warn")
		"warn","watch":focus_on(dt,raw)
		"attack":
			var high:=SITA+Vector3(.943,2.373,2.651)
			var low:=SITA+Vector3(-.233,1.237,.261)
			var to:=start.lerp(high,smoothstep(.0,.53,age)).lerp(low,smoothstep(.53,1.24,age))
			to=to.lerp(RAMA+Vector3(.0,1.16,5.04),smoothstep(1.24,2.017,age))
			fly(to,dt)
			if age>=1.163 and age-dt<1.163:w.foley.play("leaves",-11.)
			var centre:=SITA.lerp(RAMA,smoothstep(1.17,3.836,age))+Vector3(.0,.934+.319*smoothstep(1.36,3.72,age),.0)
			w.view.frame(centre+Vector3(-2.326,.647,2.438),centre,38.47,dt,false,false)
			if age>3.911:phase("watch")
		"pursuit":
			pursuit(dt)
			if age>7.13:
				phase("mercy")
				sparks.hide()
				w.foley.play("leaves",-18.)
		"mercy":
			var f:=smoothstep(1.66,2.716,age)
			# Spread the wings and tuck the feet before leaving the mat.
			# The body accelerates over a longer arc than the first wingbeat.
			var flight:=smoothstep(4.914,5.392,age)
			var fly_off:=smoothstep(5.11,7.04,age)
			var to:=REFUGE+Vector3.UP*.027+Vector3(-3.331,2.933,2.49)*fly_off
			fly(to,dt,flight,1.-smoothstep(3.17,4.891,age))
			bird.eye.visible=age<3.377
			grass.position=flame.position.lerp(REFUGE+Vector3(.251,.019,-.07),f)
			for j in trail.size():trail[j].visible=age<1.131+.038*j
			var anchor:=REFUGE+Vector3(.0,.243,.0)
			if age<3.437:
				w.view.frame(anchor+Vector3(-.91,.294,.804),anchor,32.69,dt,true,false)
			else:
				anchor=RAMA+Vector3(-.43,.831,.231)
				w.view.frame(anchor+Vector3(2.49,1.047,3.398),anchor,34.739,dt,true,false)
			if age>7.42:
				leave()
				return true
	return false

func leave() -> void:
	w.props.hands.restore()
	w.props.family.restore()
	for id in before:
		var actor=w.view.actors[id]
		actor.transform=before[id][0]
		actor.controlled=before[id][2]
		actor.stop()
		w.acting.showing(id,before[id][1])
	w.view.lead=lead
	w.hero=w.view.actors[lead]
	w.chosen.erase("crow_flight")
	w.chosen.sheltered_crow=true
	w.props.armoury.update_leg()
	root.hide()
	root.queue_free()
	w.view.has_shown=false

func verb() -> String:
	if state=="warn":return "Drive away"
	if state=="watch":return "Release grass"
	return ""

func draw(ui) -> void:
	match state:
		"quiet":ui.header("Chitrakuta   ·   The settled days","A crow comes to the cottage while Rama sleeps.")
		"warn","watch":
			var title:="Sita   ·   Keep the crow away" if state=="warn" else "Rama   ·   A blade of grass"
			var hint:="Move left or right to follow the swoop."
			if w.touch:hint="Slide to follow the crow. Lift inside the ring."
			if focused:hint="Drive the crow away." if state=="warn" else "Release the blade charged with Brahma’s weapon."
			ui.header(title,hint)
			var pos:=Vector2(cursor,screen.y)*Vector2(ui.size)
			var radius:float=ui.size.x*(.063 if age<7. else .081)
			ui.draw_arc(pos,radius,.0,TAU,64,Color("162120ab"),5.,true)
			ui.draw_arc(pos,radius,.0,TAU,64,ui.MINT if focused else ui.GOLD,2.,true)
			if not focused:ui.arrow(Vector2(signf(screen.x-cursor),.0),radius+17.,pos,ui.GOLD)
		"attack":
			if age>1.19:ui.header("The crow returns","Sita is hurt. Rama wakes beside her.")
		"pursuit":ui.header("The Brahma weapon","The crow flies far. The blade follows.")
		"mercy":
			if age<3.452:ui.header("Refuge","The crow returns and bows at Rama’s feet.")
			else:ui.header("Mercy","Rama spares its life. The right eye is forfeit.")
