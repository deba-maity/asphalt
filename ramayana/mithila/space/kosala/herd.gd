extends RefCounted
# A grazing herd keeps a loose formation along the open lane. Rama
# controls its pace by where he stands, and can approach from either flank. Every hoof belongs to its animal.
const OFFSETS:=[Vector2(-.9,2.75),Vector2(.99,2.46),Vector2(-1.73,.19),Vector2(.17,.0),Vector2(1.78,.1),Vector2(-1.18,-2.48),Vector2(1.13,-2.51)]
const TINT:=[Vector3(.84,.72,.54),Vector3(1.,.95,.84),Vector3(.56,.39,.32),Vector3(.91,.71,.46),Vector3(.76,.712,.613),Vector3(.952,.857,.738),Vector3(.462,.31,.253)]
var w
var lane:=Curve2D.new()
var herd:Array=[]
var distant:Array=[]
var distance:=.0
var total:=.0
var direction:=Vector2.DOWN
var stand:=Vector2.ZERO
var speed:=.0
var reached:=false
var elapsed:=.0
var instruction:=""
var centre:=Vector2.ZERO
var staff:MeshInstance3D
var batches:Dictionary={}
var body_list:Dictionary={}
var rest_time:=.0
var ground_shadow:MultiMesh
var launch:=Vector3.ZERO
var landed:=false
const BANK:=Vector3(-17.89,.035,-32.26)
const PARTS:=["cow_body","cow_head","cow_tail","cow_front","cow_rear","cow_foot"]
const Pasture=preload("res://mithila/space/company/pasture.gd")

class Cow:
	var at:=Vector2.ZERO
	var home:=Vector2.ZERO
	var facing:=.0
	var motion:=Vector2.ZERO
	var variation:=.0
	var stride:=.0
	var neck:=.0
	var call_length:=.0
	var call_time:=5.
	var adult:=false
	var base:Node3D
	var body:Node3D
	var head:Node3D
	var tail:Node3D
	var legs:Array=[]
	var feet:Array=[]
	var weight:=.0
	var animal

	func build(p,place:Vector2,angle:float,tone:Vector3,scale:float,index:int) -> void:
		home=place
		at=place
		facing=angle
		variation=2.38*index
		stride=variation
		weight=scale
		base=p.bundle(p.root,Vector3(at.x,0.,at.y))
		base.rotation.y=facing
		base.scale=Vector3.ONE*scale
		base.hide()
		var shade:=Color(tone.x,tone.y,tone.z,1.)
		body=p.part("cow_body",base,Vector3.ZERO,.0,false)
		head=p.part("cow_head",body,Vector3(.0,1.293,1.064),.0,false)
		tail=p.part("cow_tail",body,Vector3(.0,1.199,-.841),.0,false)
		for piece in [body,head,tail]:piece.set_meta("tint",shade)
		for j in 4:
			var rear:=j>=2
			var limb=p.part("cow_rear" if rear else "cow_front",base,Vector3(.19 if j%2 else -.19,.921,-.583 if rear else .447),.0,false)
			limb.set_meta("tint",shade)
			var hoof=p.part("cow_foot",limb,Vector3(.0,-.487,-.052 if rear else .0),.0,false)
			hoof.set_meta("tint",shade)
			legs.append(limb)
			feet.append(hoof)
		adult=scale>.86
		if not adult:head.scale=Vector3.ONE*1.075
		animal=Pasture.new()
		if not animal.fit(self,shade):animal=null
		for part in [body,head,tail]+legs+feet:part.set_meta("herd_base",base)

	func nearby() -> bool:
		return animal!=null and animal.model.visible

	func pose(time:float,dt:float,travel:bool,visitor:Vector2) -> void:
		var active:=motion.length()
		var action:=smoothstep(.07,.73,active)
		var t:=time+variation
		var grazing:=.0 if travel else smoothstep(-.57,.82,sin(.743*t))*smoothstep(1.68,4.9,at.distance_to(visitor))
		call_time+=dt
		var voicing:=smoothstep(.0,.38,call_time)*(1.-smoothstep(call_length-.47,call_length,call_time))
		neck=lerpf(neck,grazing*.968*(1.-voicing),1.-exp(-dt*4.68))
		stride=fposmod(stride+active*dt/maxf(.87,1.449*weight),1.)
		var roll:=sin(TAU*stride*2.)
		var response:=1.-smoothstep(.7,5.,at.distance_to(visitor))
		var gaze:=visitor-at
		var look:=clampf(angle_difference(facing,atan2(gaze.x,gaze.y)),-.58,.58)
		head.rotation.y=lerp_angle(head.rotation.y,.121*sin(.99*t)+response*look,1.-exp(-dt*3.))
		head.rotation.x=neck*.992+.051*action*roll+.031*cos(.931*t)-voicing*(.189+.037*sin(call_time*5.38))
		head.position.y=1.294-.15*neck
		head.position.z=1.06-.087*neck
		tail.rotation.z=sin(4.41*t)*(.09+.41*smoothstep(.18,.94,cos(t)))
		tail.rotation.x=.08+.17*action
		base.position=Vector3(at.x,.0,at.y)
		base.rotation.y=facing
		body.rotation.x=.002*sin(1.2*t)+.014*action*cos(stride*2.*TAU)
		body.rotation.z=.021*action*sin(stride*TAU)
		body.position.y=.007*sin(1.573*t)+.014*action*(1.-roll)
		for k in 4:
			var shift:=.5 if k%2 else .0
			var phase:=fposmod(stride+shift+(.72 if k>=2 else .0),1.)
			var lift:=sin(PI*clampf((phase-.58)/.42,.0,1.))
			var forward:=cos(TAU*phase)
			var flex:=lift*action*(.68 if k<2 else -.539)
			var angle:=-action*.388*forward
			legs[k].rotation.x=angle-.56*flex
			feet[k].rotation.x=flex
			legs[k].position.y=.921-.049*action*forward*forward-.038*lift*action
		if animal:animal.follow(self,t,action,base.get_viewport().get_camera_3d())

func at_distance(d:float) -> Vector2:
	if d<.0:return lane.sample_baked(.0)+(lane.sample_baked(1.)-lane.sample_baked(.0)).normalized()*d
	if d>total:return lane.sample_baked(total)+Vector2.DOWN*(d-total)
	return lane.sample_baked(d,true)

func heading(d:float) -> Vector2:
	return (at_distance(d+2.45)-at_distance(d-2.45)).normalized()

func gate(d:float) -> void:
	var p:=at_distance(d)
	var n:=heading(d)
	var angle:=atan2(n.x,n.y)
	var mark:=Vector3(p.x,.0,p.y)
	# Raise the crosspiece clear of the drover's raised camera and bow.
	w.props.part("cattle_gate",w.props.root,mark,angle).scale.y=1.576
	for sign_x in [-1.,1.]:
		var off:Vector2=n.orthogonal()*5.36*sign_x
		w.props.part("fence",w.props.root,mark+Vector3(off.x,.0,off.y),angle)

func cow(p:Vector2,facing:float,scale:float,k:int) -> Cow:
	var c:=Cow.new()
	c.build(w.props,p,facing,TINT[k%TINT.size()],scale,k)
	var parts:=[c.body,c.head,c.tail]+c.legs+c.feet
	for i in parts.size():
		var id:String=PARTS[i] if i<3 else "cow_front" if i<5 else "cow_rear" if i<7 else "cow_foot"
		body_list[id].append(parts[i])
	return c

func batch(label:String,mesh:Mesh,material:Material,count:int,custom:=false) -> MultiMesh:
	var draw:=MultiMeshInstance3D.new()
	var group:=MultiMesh.new()
	group.mesh=mesh
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_colors=custom
	group.instance_count=count
	draw.multimesh=group
	draw.name=label
	draw.material_override=material
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.props.root.add_child(draw)
	return group

func setup_batches() -> void:
	# One draw per articulated part, even while a calf turns independently.
	var coat:ShaderMaterial=w.props.material
	for label:String in PARTS:
		var members:Array=body_list[label]
		var group:=batch(label,members[0].mesh,coat,members.size(),true)
		for i in members.size():group.set_instance_color(i,members[i].get_meta("tint"))
		batches[label]=group
	var ornament=preload("res://mithila/space/ensemble/companions.gd")
	var bell=ornament.jewel("Cow")
	var calf_bell=ornament.jewel("Calf")
	if bell and calf_bell:
		batches["Bells"]=batch("Bells",bell,ornament.finish(),body_list["cow_body"].size()-2)
		batches["SmallBells"]=batch("SmallBells",calf_bell,ornament.finish(),2)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	var ellipse:=PlaneMesh.new()
	ellipse.size=Vector2(1.65,3.02)
	ground_shadow=batch("Hoofprints",ellipse,shade,herd.size()+distant.size())

func display() -> void:
	for beast:Cow in herd+distant:beast.base.set_meta("close_up",beast.nearby())
	for label in PARTS:
		var members:Array=body_list[label]
		var group:MultiMesh=batches[label]
		for i in members.size():
			var replaced:bool=members[i].get_meta("herd_base").get_meta("close_up")
			group.set_instance_transform(i,Pasture.HIDDEN if replaced else members[i].global_transform)
	if batches.has("Bells"):
		var bells:MultiMesh=batches["Bells"]
		var cattle:Array=body_list["cow_body"]
		var calves:MultiMesh=batches["SmallBells"]
		var young:=0
		for i in cattle.size():
			var replaced:bool=cattle[i].get_meta("herd_base").get_meta("close_up")
			var at:Transform3D=Pasture.HIDDEN if replaced else cattle[i].global_transform
			if i==3 or i==5:
				calves.set_instance_transform(young,at)
				young+=1
			else:bells.set_instance_transform(i-young,at)
	var j:=0
	for beast:Cow in herd+distant:
		var t:=beast.base.transform
		t.origin+=Vector3(.123,.018,-.269)
		ground_shadow.set_instance_transform(j,t)
		j+=1

func build(property) -> void:
	w=property.w
	staff=w.props.part("walking_staff",w.props.root)
	staff.hide()
	for label in PARTS:body_list[label]=[]
	var route:Array=w.tracks.herd
	var points:=PackedVector2Array()
	for p in route:points.append(Vector2(p[0],p[1]))
	lane.bake_interval=.32
	for k in points.size():
		var a:=points[maxi(0,k-1)]
		var b:=points[mini(points.size()-1,k+1)]
		var control:=(b-a).normalized()*minf(3.1,a.distance_to(b)*.154)
		lane.add_point(points[k],-control,control)
	total=lane.get_baked_length()
	gate(16.)
	gate(total*.575)
	gate(total-6.32)
	for k in OFFSETS.size():
		var d:float=OFFSETS[k].y
		var n:=heading(d)
		var p:Vector2=at_distance(d)+n.orthogonal()*OFFSETS[k].x
		var size:float=[1.035,.965,.893,.773,.997,.703,.982][k]
		herd.append(cow(p,atan2(n.x,n.y)+sin(k*3.81)*.54,size,k))
	for k in 4:
		var point:Vector2=[Vector2(-19.53,-32.7),Vector2(-15.47,-31.93),Vector2(-17.85,-35.49),Vector2(-22.87,-35.1)][k]
		distant.append(cow(point,1.29+2.27*k,1.117 if k==0 else 1.-.091*k,k+7))
	setup_batches()
	idle(.19)

func update_leg() -> void:
	if w.leg>1:place_staff()
	if w.leg>2 and not reached:
		reached=true
		distance=total
		for i in herd.size():
			var c:Cow=herd[i]
			c.at=home(i)
			c.facing=i*2.9
			c.pose(w.clock,.13,false,w.at())
		display()

func home(i:int) -> Vector2:
	return Vector2(-32.+(i%3)*2.55,57.94+floori(i/3.)*2.96)

func idle(dt:float) -> void:
	rest_time+=dt
	if rest_time<.063 and w.phase!="scene":return
	var player:Vector2=w.at()
	for c:Cow in distant:c.pose(w.clock,rest_time,false,player)
	for i in herd.size():
		var c:Cow=herd[i]
		var dest:Vector2=home(i) if reached else c.home
		var delta:=dest-c.at
		var diff:=c.at-player
		if diff.length()<1.65:
			delta+=diff.normalized()*(1.65-diff.length())*1.87
		var aim:=delta.limit_length(1.49)
		if aim.length()<.25:aim=Vector2.ZERO
		c.motion=c.motion.move_toward(aim,2.16*rest_time)
		if c.motion.length()>.15:c.facing=rotate_toward(c.facing,atan2(c.motion.x,c.motion.y),rest_time*1.9)
		c.at+=c.motion*rest_time
		c.pose(w.clock,rest_time,false,player)
	rest_time=.0
	display()

func guide() -> void:
	centre=at_distance(distance)
	direction=heading(distance)
	stand=at_distance(distance-5.8)

func start() -> void:
	guide()
	w.hero.stop()
	w.hero.rotation.y=atan2(direction.x,direction.y)
	w.view.yaw=wrapf(w.hero.rotation.y+PI,-PI,PI)
	w.view.pitch=.31
	w.view.frame_orbit(w.hero.position,.0,true)
	w.footpath.clear()
	instruction="Walk behind the calves to start the herd."

func follow(dt:float,player:Vector2) -> void:
	for i in herd.size():
		var c:Cow=herd[i]
		var d:float=distance+OFFSETS[i].y
		var n:=heading(d)
		var spread:float=OFFSETS[i].x+.188*sin(.917*elapsed+c.variation)
		var goal:=at_distance(d)+n.orthogonal()*spread
		var target:=(goal-c.at)*1.73+n*speed
		for other:Cow in herd:
			if c==other:continue
			var gap:=c.at-other.at
			var length:=gap.length()
			if length<1.46:target+=gap.normalized()*(1.46-length)*1.39
		var separation:=c.at-player
		if separation.length()<2.09:target+=separation.normalized()*(2.09-separation.length())*2.39
		c.motion=c.motion.move_toward(target.limit_length(2.48),dt*3.8)
		if c.motion.length()>.17:
			c.facing=rotate_toward(c.facing,atan2(c.motion.x,c.motion.y),dt*2.7)
		c.at+=c.motion*dt
		c.pose(w.clock,dt,speed>.1,player)
	display()

func tick(dt:float,raw:Vector2) -> bool:
	elapsed+=dt
	var moving:=raw.length()>.065
	var running:bool=w.view.sprinting(raw)
	var velocity:Vector3=w.view.axes(raw)*(3.78 if running else 1.62)
	if moving:w.steer_to.clear()
	elif not w.steer_to.is_empty():velocity=w.destination_velocity(dt).limit_length(3.73)
	w.hero.step_side=""
	w.hero.walk(velocity,dt,w.PATHS.LIMITS,w.clock)
	var player:Vector2=w.at()
	if w.hero.step_side!="":w.director.audio.effect("leaf-step",-23.,.964)
	if w.footpath.is_empty() or w.hero.position.distance_squared_to(w.footpath[-1])>.096:
		w.footpath.append(w.hero.position)
		if w.footpath.size()>52:w.footpath.remove_at(0)
	var side_distance:=player.distance_to(stand)
	var behind:float=(centre-player).dot(direction)
	var open:=smoothstep(.23,3.74,behind)*(1.-smoothstep(1.4,4.76,side_distance))
	var rate:=clampf(1.59+.42*(5.8-behind),.0,2.39)
	speed=move_toward(speed,open*rate,dt*1.63)
	instruction="Keep behind the herd as the path bends."
	if behind<2.7:instruction="Give the calves room. Get behind them."
	elif side_distance>3.52:instruction="Walk to the gold mark behind the calves."
	elif distance>total-21.:instruction="Bring the last calves through the gate."
	if moving or w.hero.travelling or speed>.28:w.director.played_seconds+=dt
	distance=minf(total,distance+speed*dt)
	guide()
	follow(dt,player)
	w.acting.update(dt)
	w.view.frame_orbit(w.hero.position,dt)
	return distance>=total

func end() -> void:
	w.chosen.herd=true
	w.footpath.clear()
	w.hero.stop()
	reached=true
	w.view.pitch=.17

func place_staff() -> void:
	staff.show()
	staff.position=BANK
	staff.rotation=Vector3(PI*.5,1.03,.0)
	landed=true

func pose(scene:String,line:int,fraction:float) -> void:
	if scene not in ["cast","furrow"]:return
	var elder=w.view.actors.trijata
	var toss:=scene=="cast" and line==0
	if scene=="cast" and not toss:
		if not landed:place_staff()
		return
	staff.show()
	var dir:Vector3=elder.global_basis.z.normalized()
	var right:Vector3=-elder.global_basis.x.normalized()
	var wind:=smoothstep(.0,.179,fraction) if toss else .0
	var reach:=smoothstep(.169,.342,fraction) if toss else .0
	var release:=smoothstep(.301,.48,fraction) if toss else .0
	var shoulder:Vector3=elder.rig.to_global(elder.rig.get_bone_global_pose(elder.rig.find_bone("upperarm_r")).origin)
	var arm:=Vector3.UP*(-.409+wind*.845-.592*release)+dir*(.402-.631*wind+.718*reach)+right*(.094+.108*wind)
	var hand:=shoulder+arm
	var spin:float=-.124+wind*(-1.017)+reach*.895
	if not toss or fraction<=.34:
		staff.position=hand
		staff.basis=Basis(Vector3.UP,elder.rotation.y)*Basis(Vector3.RIGHT,spin)
		launch=hand
	if not toss or fraction<.5:
		var grasp:Vector3=w.props.hands.handle(elder,false,hand,staff.basis,1.-release,.921)
		if not toss or fraction<=.34:
			staff.position=grasp
			launch=grasp
	if toss and fraction>.34:
		var t:=clampf((fraction-.34)/.589,.0,1.)
		var path:=launch.lerp(BANK,t)
		path.y+=4.*5.85*t*(1.-t)
		staff.position=path
		staff.basis=Basis(Vector3.UP,PI+(.0-2.11)*t)*Basis(Vector3.RIGHT,-.343+(TAU*2.+1.914)*t)
		if t>=1. and not landed:
			place_staff()
			w.director.audio.effect("leaf-step",-13.,.68)

func lens(scene:String,line:int,f:float) -> Array:
	if scene=="furrow" and line==2:
		var elder=w.view.actors.trijata
		var at:Vector3=elder.eye_position()-Vector3.UP*.19
		var frame:Basis=elder.global_basis.orthonormalized()
		return [at+frame*Vector3(-.267,.09,1.953),at,32.,4]
	if scene=="cast" and line==0:
		var p:=staff.position
		if f<.246:
			var focus:Vector3=w.view.actors.trijata.eye_position()-Vector3.UP*.157
			return [focus+Vector3(-2.744+.454*f,.438,1.819),focus,35.,1]
		if f>.869:
			return [BANK+Vector3(-.12,1.19,4.19),BANK+Vector3(-.46,.63,.0),32.,3]
		return [p+Vector3(3.28,1.63,3.84),p+Vector3(.0,-.42,-.81),36.,2]
	if scene=="drove" and line==0:
		return [Vector3(24.7+.86*f,2.48,-1.29),Vector3(28.,1.31,3.93),43.,4]
	return []

func leave(scene:String) -> void:
	if scene=="cast":place_staff()
	if scene=="furrow":staff.hide()
