extends "res://mithila/space/borrowed/embassy_stage.gd"
const CAR=preload("res://mithila/space/borrowed/battle_car.gd")
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const FORESHORE=preload("res://mithila/space/borrowed/lasttide.gd")
const COURT=preload("res://mithila/space/borrowed/court_hall.gd")
const MATALI:=Vector3(-1.4,.0,-13.)
const CHARIOT:=Vector3(-2.1,.2,-12.)
const RAMA:=Vector3(.7,.0,-14.)
const FALLEN:=Vector3(.0,.0,-22.)
var rider
var car
var friend_king
var sea
var road:=[]
var gently:=true
var step_name:=""
var walker
var pace:=.0
var cloth:Node3D
var offering:Node3D
var shore:FORESHORE

func open_field() -> void:
	wall=SET.rampart(stage)
	camp=SET.camp(stage)
	actor("rama","rama",RAMA,PI)
	actor("lakshmana","lakshmana",RAMA+Vector3(1.581,.0,.38),-2.244)

func chariot() -> void:
	rider=actor("matali","prince",MATALI,2.137)
	var look:=WARDROBE.new()
	look.fit(rider,"aksha")
	dress.append(look)
	car=CAR.new()
	car.build(stage,CHARIOT,Color("f1d073"))
	car.run_to(CHARIOT,.0,.0,.0)

func go(id:String,point:Vector3,label:String) -> void:
	mark=point
	step_name=label
	walker=actors[id]
	distance=walker.position.distance_to(mark)
	destination=Vector3.INF

func walk_to(dt:float,axis:Vector2,radius:=.672,speed:=2.977,bounds:=FIELD) -> bool:
	var step:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if step.length()>.146:
		destination=Vector3.INF
		road.clear()
	elif destination.is_finite():
		var p:Vector3=mark if road.is_empty() else road[0]
		if p.distance_to(walker.position)<.669 and not road.is_empty():road.pop_front()
		step=((p-walker.position)*1.52).limit_length(1.)
	pace=move_toward(pace,speed*step.length(),dt*11.33)
	playing=step.length()>.102
	if walker==lead:
		walker.position+=step*dt*speed
		walker.position.x=clampf(walker.position.x,bounds.position.x,bounds.end.x)
		walker.position.z=clampf(walker.position.z,bounds.position.y,bounds.end.y)
		if playing:walker.face_direction(step,dt,8.71)
		walker.play(age,dt,"run" if playing else "idle",mark,pace/5.128)
	else:
		walker.walk(step*speed,dt,bounds,w.clock)
		for name in names:
			if actors[name]==walker:w.view.sync_shadow(names[name])
	var delta:Vector3=walker.position-mark
	if sea:
		walker.position=on_sand(walker.position)
		delta.y=.0
	distance=delta.length()
	return distance<=radius

func sea_bank() -> void:
	sea=SEA.new()
	shore=FORESHORE.new()
	shore.build(stage,sea,.37 if mode=="aftermath_water" else .16)

func on_sand(at:Vector3) -> Vector3:
	return shore.stand(at)

func vessel() -> Node3D:
	var g:=G.new()
	var brass:=SET.BRASS
	var line:=Color("f9dc84")
	var profile:=[Vector2(-.161,.089),Vector2(-.153,.109),Vector2(-.139,.094),
		Vector2(-.114,.12),Vector2(-.072,.148),Vector2(-.036,.16),Vector2(.021,.159),
		Vector2(.058,.145),Vector2(.096,.116),Vector2(.123,.077),Vector2(.136,.072),
		Vector2(.168,.077),Vector2(.177,.092),Vector2(.19,.096),Vector2(.198,.085)]
	for i in range(1,profile.size()):
		var a:Vector2=profile[i-1]
		var b:Vector2=profile[i]
		var band:Color=line if i in [1,9,12,14] else brass.lerp(GOLD,.517+.324*cos(i*.781))
		g.rod(Vector3.UP*a.x,Vector3.UP*b.x,a.y,b.y,band,30)
	for h:float in [-.067,.026]:
		g.rod(Vector3.UP*h,Vector3.UP*(h+.016),.162,.161,line,18)
	for j in 24:
		var u:=TAU*j/24.
		g.oval(Vector3(.157*sin(u),-.012,.157*cos(u)),Vector3(.011,.027,.011),Color("366758") if j%2 else line,7)
	var vessel_mesh:=g.finish(stage)
	vessel_mesh.material_override.roughness=.343
	vessel_mesh.material_override.metallic=.54
	return vessel_mesh

func cup(person,at:Vector3,weight:=1.) -> void:
	offering.position=at
	var arm=person.hands if person==lead else hands
	arm.carry(person,at,.192,weight,.398)

func alternate() -> void:act()
func secondary() -> String:return ""

func press() -> void:
	if mark.is_finite():destination=mark

func report(data:Dictionary) -> void:
	data.walker=step_name
	if walker and mark.is_finite():
		var delta:Vector3=mark-walker.position
		data.gap=[delta.x,delta.z]
