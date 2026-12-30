extends "res://mithila/space/borrowed/alliance_stage.gd"
const GROVE=preload("res://mithila/space/borrowed/grove.gd")
const WARDROBE=preload("res://mithila/space/borrowed/court_costume.gd")
const ITEM=preload("res://mithila/space/borrowed/signwork.gd")
const GRIP=preload("res://mithila/space/kosala/grip.gd")
const ARROW=preload("res://scripts/arrow.gd")
const YARD:=Rect2(-11.9,-24.,23.8,24.27)
var names:={}
var dress:=[]
var hands:=GRIP.new()
var kit:=ITEM.new()
var lead
var courtyard:Node3D
var aim:=Vector3.ZERO
var moving:=Vector3.ZERO
var beat:=.0
var misses:=0
var success:=0
var archers:={}
var arrows:=[]
var tied:Node3D

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	base=w.tasks.base
	stage=w.tasks.stage
	listener="hanuman"
	line_prefix="vii_"
	for id in w.view.actors:
		w.acting.showing(id,false)
		w.view.actors[id].walk_clearance=null
	lead=add("hanuman",GROVE.LAND-base,PI)
	var body:=MeshInstance3D.new()
	var film:=PlaneMesh.new()
	film.size=Vector2(1.257,1.597)
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.mesh=film
	var dye:=ShaderMaterial.new()
	dye.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	dye.set_shader_parameter("strength",.384)
	body.material_override=dye
	lead.add_child(body)
	body.position.y=.024
	body.name="Ground"
	setup()
	tick(.0,Vector2.ZERO)

func actor(id:String,rig_id:String,at:Vector3,yaw:=.0,on:=true):
	var person=w.view.actors[rig_id]
	w.tasks.speak_as(person,id)
	names[id]=rig_id
	actors[id]=person
	person.position=at
	person.rotation.y=yaw
	person.acting(person.rest_clip,.0,.0,w.clock,{},.0,"look",lead.eye_position(),true)
	show(id,on)
	if id in WARDROBE.INK:
		var look:=WARDROBE.new()
		look.fit(person,id)
		dress.append(look)
	return person

func show(id:String,on:bool) -> void:
	if names.has(id):w.acting.showing(names[id],on)
	else:actors[id].visible=on

func eye(id:String) -> Vector3:
	if id=="sita":return actors.sita.position+Vector3.UP*1.136
	return actors[id].eye_position()

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if id=="hanuman":
		super.face(id,focus,dt,gesture,weight,mood)
		return
	var person=actors[id]
	var p:Vector3=focus-person.position
	person.rotation.y=rotate_toward(person.rotation.y,atan2(p.x,p.z),dt*4.71)
	var clip:String="promise/Indicate" if gesture=="strike" else "promise/Answer" if gesture=="talk" else person.rest_clip
	if not person.player.has_animation(clip):clip=person.rest_clip
	var take:Dictionary={}
	var spoken:=.0
	if state=="dialogue" and reading[talk_line][0].to_lower()==id:
		take=w.director.audio.take(reading[talk_line][2])
		spoken=w.director.audio.dialogue_seconds(time)
	person.acting(clip,dt,weight*1.71 if gesture=="strike" else time,w.clock,take,spoken,mood,focus,true)
	if id=="sita":w.props.family.body(person).lower(.547,.212,true,true)
	w.view.sync_shadow(names[id])

func run(axis:Vector2,dt:float,bounds:Rect2,pace:=5.046) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.148:destination=Vector3.INF
	elif destination.is_finite():
		var step:Vector3=destination-lead.position
		step.y=.0
		wish=(step*1.32).limit_length(1.)
		if step.length()<.126:destination=Vector3.INF
	moving=moving.move_toward(wish*pace,dt*28.3)
	var next_position:Vector3=lead.position+moving*dt
	next_position.x=clampf(next_position.x,bounds.position.x,bounds.end.x)
	next_position.z=clampf(next_position.z,bounds.position.y,bounds.end.y)
	next_position=clear_path(next_position)
	var step:Vector3=next_position-lead.position
	playing=step.length()>.001
	if playing:
		lead.position=next_position
		lead.face_direction(step,dt,13.)
	lead.play(time,dt,"run" if playing else "idle",Vector3.INF,minf(1.,step.length()/maxf(.001,dt)/5.128))
	beat-=dt
	if playing and beat<.0:
		w.director.audio.effect("stone-step",-21.)
		beat=.281
	if mark.is_finite():distance=lead.position.distance_to(mark)

func clear_path(p:Vector3) -> Vector3:return p

# Clear a standing figure without changing the destination. A guided run
# aimed beyond a companion needs a sideways step to get around them.
func pass_ally(p:Vector3,ally:Node3D,radius:=.84) -> Vector3:
	var gap:=p-ally.position
	gap.y=.0
	if gap.length()>=radius:return p
	if gap.is_zero_approx():gap=Vector3.RIGHT
	if destination.is_finite() and destination.distance_to(ally.position)>radius:
		var tangent:=Vector3(-gap.z,.0,gap.x).normalized()
		if tangent.dot(destination-p)<.0:tangent=-tangent
		gap+=tangent*p.distance_to(lead.position)
	return Vector3(ally.position.x,p.y,ally.position.z)+gap.normalized()*radius

func seek(p:Vector3) -> void:
	mark=p
	distance=lead.position.distance_to(mark)
	destination=Vector3.INF
	moving=Vector3.ZERO

func leap(a:Vector3,b:Vector3,t:float,span:float,dt:float,gravity:=11.97) -> bool:
	var u:=clampf(t/span,.0,1.)
	lead.position=a.lerp(b,u)+Vector3.UP*(gravity*.5*span*span*u*(1.-u))
	lead.face_direction(b-a,dt,12.)
	lead.play(.147+.899*u,dt,"leap",b)
	lead.get_node("Ground").visible=u<.055 or u>.965
	return u>=1.

func bow(id:String) -> void:
	var item:=preload("res://mithila/space/company/war_bow.gd").new()
	item.fit(actors[id],w.props,id=="indrajit")
	archers[id]=item

func aim_bow(id:String,at:Vector3,dt:float,pull:float) -> void:
	archers[id].aim(actors[id],at,dt,w.clock,pull)
	w.view.sync_shadow(names[id])

func shoot(at:Vector3,p:Vector3,seconds:float,sound:=true) -> void:
	var item:=ARROW.new()
	stage.add_child(item)
	item.get_child(0).material_override=w.props.shafts
	item.align_from(at,p-at)
	arrows.append({"tail":at,"end":p,"age":.0,"span":seconds,"node":item})
	if sound:w.director.audio.effect("loose",-13.,.984)

func advance_flights(dt:float) -> void:
	for i in range(arrows.size()-1,-1,-1):
		var flight:Dictionary=arrows[i]
		flight.age+=dt
		var u:=minf(1.,flight.age/flight.span)
		var arc:float=4.905*flight.span*flight.span
		var point:Vector3=flight.tail.lerp(flight.end,u)+Vector3.UP*(arc*u*(1.-u))
		var direction:Vector3=(flight.end-flight.tail+Vector3.UP*(arc*(1.-2.*u))).normalized()
		flight.node.align_from(point-direction*ARROW.LENGTH,direction)
		if u>=1.:
			flight.node.queue_free()
			arrows.remove_at(i)

func restraints() -> Node3D:
	var rope:=preload("res://mithila/space/company/bonds.gd").new()
	rope.attach(lead)
	return rope

func bind_hands() -> void:
	if tied and tied.visible:
		# With the shoulders relaxed both palms turn further inwards.
		var spread:=.107 if lead.gesture=="guard" else .119
		lead.hands.carry(lead,lead.to_global(Vector3(.0,1.027,.352)),spread,.98,.774)

func tick(dt:float,axis:Vector2) -> void:
	hands.restore()
	w.props.family.restore()
	super.tick(dt,axis)
	advance_flights(dt)
	bind_hands()

func sample(data:Dictionary) -> void:
	super.sample(data)
	if mark.is_finite():
		var offset:Vector3=mark-lead.position
		data.seek=[offset.x,offset.z]
		data.distance=offset.length()
	data.lead=[lead.position.x,lead.position.y,lead.position.z]
	data.contacts=success
	data.retries=misses

func end() -> void:
	for weapon in archers.values():
		if is_instance_valid(weapon):
			weapon.hide()
			weapon.queue_free()
	archers.clear()
	hands.restore()
	w.props.family.restore()
	w.tasks.freeze=false
	for look in dress:look.end()
	for id in w.tasks.previous:
		w.acting.showing(id,w.tasks.previous[id][1] and not w.target.get("hide_end",false))
	leave()
