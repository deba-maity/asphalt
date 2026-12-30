extends RefCounted

# A second archer with an independent armature and a physical point of
# release. Arrow paths below retain the target at launch so a roll or an
# allied interception can still avert the shot in flight.
const BOW=preload("res://scripts/bow.gd")
const HAND=preload("res://scripts/chapter_hand.gd")
const ARROW=preload("res://scripts/arrow.gd")
const GRAVITY:=Vector3.DOWN*6.71
const SHOOT=preload("res://mithila/space/archery.res")
var w
var bow
var who
var stage:Node3D
var origin:=Vector3.ZERO
var flight:=[]
var impacts:=[]
var aim:=Vector3.ZERO
var total:=0
var elapsed:=.0
var loss:=.0

func fit(journey,actor) -> void:
	w=journey
	stage=w.tasks.stage
	who=actor
	if not who.player.has_animation_library("range"):who.player.add_animation_library("range",SHOOT)
	bow=BOW.new()
	who.rig.add_child(bow)
	w.props.dress_bow(bow)
	bow.show()

func pose(dt:float,target:Vector3,load_amount:float,released:=.0) -> void:
	aim=target
	elapsed+=dt
	var delta:Vector3=target-who.position
	who.rotation.y=lerp_angle(who.rotation.y,atan2(delta.x,delta.z),1.-exp(-12.471*dt))
	var stage_time:=1.04+load_amount*.68 if released<=.0 else 1.763+minf(released,.431)
	who.acting("range/Shoot",dt,stage_time,w.clock,{},.0,"resolve",target)
	var wrist:Transform3D=who.rig.get_bone_global_pose(who.wrist_l)
	var left:=wrist*HAND.marker(HAND.FIELD_RADIUS)
	var right:Vector3=who.rig.get_bone_global_pose(who.wrist_r)*Vector3(.0,.084,.018)
	var cant:=wrist.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
	var point:=right
	if who.studio_fit.voice=="indrajit":
		point=preload("res://mithila/space/company/war_bow.gd").clear_plate(who,cant,right,load_amount)
	bow.pose(left,point,cant,load_amount,smoothstep(.0,.061,released),point,stage_time,Vector3.BACK)
	# Keep the original target and flight origin for counters and dodges.
	origin=bow.to_global(bow.nock+(right-point)*bow.hook)

func fire(to:Vector3,span:float,kind:="",offset:=Vector3.ZERO) -> Dictionary:
	return spawn(origin+offset,to,span,kind)

func spawn(start:Vector3,to:Vector3,span:float,kind:="") -> Dictionary:
	var shaft:=ARROW.new()
	stage.add_child(shaft)
	shaft.get_child(0).material_override=w.props.shafts
	var v:Vector3=(to-start)/span-GRAVITY*span*.5
	shaft.align_from(start,v)
	var info:={"start":start,"to":to,"v":v,"age":.0,"span":span,"point":start,"kind":kind,"shaft":shaft,"deflected":false,"id":total}
	total+=1
	flight.append(info)
	return info

func deflect(info:Dictionary,kick:Vector3) -> void:
	if info.deflected or not is_instance_valid(info.shaft):return
	info.deflected=true
	info.start=info.point
	info.v=kick
	info.span=.681
	info.age=.0

func future(info:Dictionary,lead_time:float) -> Vector3:
	var t:=clampf(float(info.age)+lead_time,.0,float(info.span))
	return info.start+info.v*t+GRAVITY*t*t*.5

func tick(dt:float) -> void:
	impacts.clear()
	for i in range(flight.size()-1,-1,-1):
		var item:Dictionary=flight[i]
		item.age+=dt
		item.point=future(item,.0)
		var direct:Vector3=item.v+GRAVITY*item.age
		item.shaft.align_from(item.point-direct.normalized()*ARROW.LENGTH,direct)
		if item.deflected:item.shaft.rotation.z+=item.age*13.731
		if item.age>=item.span or item.point.y<-.13:
			if not item.deflected:impacts.append(item)
			item.shaft.queue_free()
			flight.remove_at(i)

func clear() -> void:
	for f in flight:
		if is_instance_valid(f.shaft):f.shaft.queue_free()
	flight.clear()
	impacts.clear()

func end() -> void:
	clear()
	if is_instance_valid(bow):bow.queue_free()
