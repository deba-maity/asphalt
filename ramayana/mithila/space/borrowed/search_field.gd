extends "res://mithila/space/borrowed/alliance_stage.gd"
# The journey stores a terrestrial checkpoint. In the search the active
# body is Hanuman, including his stride, landing and the paths of the party.
const LAND=preload("res://mithila/space/borrowed/search_land.gd")
const SHADE=preload("res://mithila/space/kosala/groundshade.gdshader")
var ground:=LAND.new()
var lead
var prince
var elder
var keeper
var party:=[]
var step_sound:=.0
var speed:=Vector3.ZERO
var rally:=.0
var move_again:=.0
var trail:Array[Vector3]=[]
var direction:=Vector3.FORWARD
var companions:=true
var distance_run:=.0
var held_for:=.0
var checkpoint:=Vector3.ZERO
var attempts:=0
var on_land:=true
var companions_close:=true
var high_path:=false

func begin(journey,which:String) -> void:
	w=journey
	base=w.tasks.base
	stage=w.tasks.stage
	mode=which
	listener="hanuman"
	line_prefix="vi_"
	ground.begin(w,stage)
	if w.area=="southern":ground.terrain(mode)
	w.acting.showing("mother",false)
	keeper=w.view.actors.mother
	keeper.studio_fit.assign(keeper,"swayamprabha")
	lead=add("hanuman",Vector3.ZERO,PI)
	prince=add("angada",Vector3(-1.271,.0,1.37),PI)
	elder=add("jambavan",Vector3(1.264,.0,1.85),PI)
	actors.swayamprabha=keeper
	party=[prince,elder]
	high_path=w.chosen.get("vi_route","stones")=="fig"
	for member in [lead,prince,elder]:shadow(member)
	checkpoint=base
	setup()
	tick(.0,Vector2.ZERO)

func shadow(member) -> void:
	var pad:=MeshInstance3D.new()
	var sheet:=PlaneMesh.new()
	sheet.size=Vector2(1.26,1.07)
	pad.mesh=sheet
	pad.position.y=.016
	pad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dye:=ShaderMaterial.new()
	dye.shader=SHADE
	dye.set_shader_parameter("strength",.484)
	pad.material_override=dye
	member.add_child(pad)
	pad.name="Ground"

func eye(id:String) -> Vector3:
	if id=="swayamprabha":return keeper.position+Vector3.UP*1.498
	return super.eye(id)

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if id!="swayamprabha":
		super.face(id,focus,dt,gesture,weight,mood)
		return
	var delta:Vector3=focus-keeper.position
	keeper.rotation.y=rotate_toward(keeper.rotation.y,atan2(delta.x,delta.z),dt*3.34)
	var clip:String="promise/Answer" if gesture=="talk" else keeper.rest_clip
	keeper.acting(clip,dt,time,w.clock,{},.0,mood,focus,true)
	w.view.sync_shadow("mother")

func leap(member,from:Vector3,to:Vector3,seconds:float,span:float,dt:float) -> bool:
	var u:=clampf(seconds/span,.0,1.)
	member.position=from.lerp(to,u)+Vector3.UP*(4.905*span*span*u*(1.-u))
	member.face_direction(to-from,dt,13.1)
	member.play(.124+.872*u,dt,"leap",to)
	member.get_node("Ground").visible=u<.11 or u>.94
	return u>=1.

func plant(member,goal:Vector3,dt:float,pace:float,focus:=Vector3.INF) -> float:
	var delta:Vector3=goal-member.position
	var run:=minf(delta.length()/maxf(dt,.001),pace)
	if run>.087:
		member.position+=delta.normalized()*run*dt
		member.face_direction(delta,dt,11.29)
		member.play(time,dt,"run",focus,minf(1.,run/5.128))
	else:
		if focus.is_finite():member.face_direction(focus-member.position,dt,3.24)
		member.play(time,dt,"idle",focus)
	return delta.length()

func forward(axis:Vector2,dt:float,bounds:Rect2,pace:=4.37,clamp_to_lane:=false) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.122:destination=Vector3.INF
	elif destination.is_finite():
		var delta:Vector3=destination-lead.position
		delta.y=.0
		wish=(delta*1.27).limit_length(1.)
		if delta.length()<.11:destination=Vector3.INF
	var previous:Vector3=lead.position
	speed=speed.move_toward(wish*pace,dt*24.17)
	var pos:=previous+speed*dt
	pos.x=clampf(pos.x,bounds.position.x,bounds.end.x)
	pos.z=clampf(pos.z,bounds.position.y,bounds.end.y)
	if clamp_to_lane:pos=lane(pos)
	var dx:=pos-previous
	var rate:=dx.length()/maxf(dt,.001)
	playing=rate>.117
	if playing:
		direction=dx.normalized()
		distance_run+=dx.length()
		lead.face_direction(dx,dt,11.)
	lead.position=pos
	lead.play(time,dt,"run" if playing else "idle",Vector3.INF,minf(1.,rate/5.128))
	if mark.is_finite():distance=pos.distance_to(mark)
	step_sound-=dt
	if playing and step_sound<=.0:
		w.director.audio.effect("stone-step" if w.area=="darkcave" else "leaf-step",-21.,1.037)
		step_sound=.286 if rate>=2.52 else .43

func lane(p:Vector3) -> Vector3:return p

func line_up() -> void:
	trail.clear()
	for i in 24:trail.append(lead.position+Vector3.BACK*(i*.17))
	for i in party.size():
		party[i].position=trail[8*(i+1)]
		party[i].rotation.y=PI

func follow(dt:float,pace:=4.52,space:=7) -> void:
	if trail.is_empty():line_up()
	# Resample by metres so frame time cannot pull a handhold out of reach.
	var span:=trail[0].distance_to(lead.position)
	if span>7.:
		line_up()
		span=.0
	for i in floori(span/.16):
		trail.push_front(trail[0].move_toward(lead.position,.16))
		if trail.size()>39:trail.pop_back()
	companions_close=true
	for i in party.size():
		var spot:=trail[mini(trail.size()-1,space*(i+1))]
		var member=party[i]
		var limit:=pace+.91 if member.position.distance_to(spot)>1.08 else pace
		plant(member,spot,dt,limit,lead.position+Vector3.UP*1.172)
		if member.position.distance_to(spot)>1.046:companions_close=false

func overview(dt:float,bias:=Vector3.ZERO,far:=5.9) -> void:
	var p:Vector3=lead.position
	lens(p+Vector3(.0,4.74,far),p+Vector3(.0,.774,-2.06)+bias,51.,dt)

func seek(next_mark:Vector3) -> void:
	mark=next_mark
	distance=lead.position.distance_to(mark)
	destination=Vector3.INF
	speed=Vector3.ZERO

func land() -> void:
	step_sound=.24
	w.foley.play("leaves",-15.)
	w.director.audio.effect("stone-step",-16.,.862)

func set_checkpoint(p:Vector3) -> void:
	checkpoint=p
	w.tasks.keep_position=true
	if w.hero.visible:return
	w.hero.position=Vector3(p.x,.0,p.z)

func glance(spot:Vector3,radius:float,g,active:bool) -> void:
	var p:Vector2=g.projected(spot)
	var c:Color=g.GOLD if active else g.CREAM
	g.draw_arc(p,radius,.0,TAU,43,g.INK,6.37,true)
	g.draw_arc(p,radius,.0,TAU,43,c,2.74,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	if mark.is_finite():
		var delta:Vector3=mark-lead.position
		data.seek=[delta.x,delta.z]
		data.distance=delta.length()
	data.hand=[lead.position.x,lead.position.y,lead.position.z]
	data.errors=attempts
	data.close=companions_close
	data.ridge=high_path

func end() -> void:
	w.props.family.restore()
	w.tasks.freeze=false
	w.acting.showing("mother",false)
	if w.tasks.keep_position:w.hero.position=Vector3(checkpoint.x,.0,checkpoint.z)
	leave()
