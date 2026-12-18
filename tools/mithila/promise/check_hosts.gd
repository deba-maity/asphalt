extends SceneTree

const PERFORMER=preload("res://mithila/space/performer.gd")
const FILES=preload("res://mithila/space/assets.gd")
const BLOCKING=preload("res://mithila/space/promise/blocking.gd")
const HOST=preload("res://mithila/space/promise/duties.gd")
const NAV=preload("res://mithila/space/promise/paths.gd")
var issues:=0

func check(ok:bool,message:String) -> void:
	if ok:return
	printerr(message)
	issues+=1

func _initialize() -> void:
	call_deferred("run")

func dress(id:String):
	var resources:={}
	for path in FILES.files(id,FILES.costume(id))+[FILES.MOTION,FILES.DIALOGUE,FILES.ROAD_STRIDE,FILES.ROAD_QUESTION]:
		resources[path]=load(path)
	var person:=PERFORMER.new()
	root.add_child(person)
	person.assemble(id,FILES.costume(id),resources)
	if id=="vishvamitra":
		var stick=load(FILES.STAFF).instantiate()
		person.add_child(stick)
		person.pilgrim.walking_stick=stick
	return person

func arrivals(maps:Dictionary) -> void:
	for area:String in ["ford","city","vigil"]:
		var field:=NAV.new()
		var zone:="city" if area=="vigil" else area
		field.build(zone,maps.maps[zone],7)
		for target:Dictionary in maps.routes[area]:
			if target.get("scene","") not in ["threshold","city","palace","father","household"]:continue
			var at:=BLOCKING.host_mark(field,target)
			var mark:=Vector2(at.x,at.z)
			var centre:=Vector2(target.x,target.z)
			check(field.can_stand(mark) and mark.distance_to(centre)>1.,"Hidden host "+target.scene)
			for lane in field.lanes:
				check(lane.distance_to(mark)>.84,"Pedestrian crossing "+target.scene)
			field.bodies.append(mark)
			check(BLOCKING.host_mark(field,target)==at,"Host moved on repeat visit "+target.scene)

func run() -> void:
	var maps:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	arrivals(maps)
	var hero=dress("rama")
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(0,1.55,71.)
	var paths:=NAV.new()
	paths.build("city",maps.maps.city,7)
	for name_:String in HOST.WORK:
		var subject=dress(name_)
		subject.walk_clearance=paths
		var duty:=HOST.new()
		duty.arrive(subject,Vector3(-1.13,0.,62.),.0)
		var jobs:={}
		var min_y:=INF
		var max_y:=-INF
		var dt:=1./24.
		for frame in 728:
			var time:=frame*dt
			var visit:=time>=8. and time<17. or time>=21. and time<26.
			hero.position=Vector3(.0,.0,64. if visit else 76.)
			hero.velocity=Vector3.FORWARD*5.3 if time>20.9 and time<21.5 else Vector3.ZERO
			duty.work(subject,hero,dt,time,camera)
			if frame==510:check(duty.surprised and subject.motion=="promise/HearCall","No fast arrival response "+name_)
			if frame==215:check(subject.motion==HOST.ANSWER[name_],"No greeting "+name_)
			if frame==309:check(subject.motion!=HOST.ANSWER[name_],"Did not resume "+name_)
			jobs[subject.motion]=true
			min_y=minf(min_y,subject.palm(name_!="vishvamitra").y)
			max_y=maxf(max_y,subject.palm(name_!="vishvamitra").y)
		check(duty.visits==2 and jobs.size()>=3,"Waiting performance "+name_)
		check(max_y-min_y>.1,"Hand motion "+name_)
		if name_=="malini":
			duty.relocate=Vector3(-20.78,0.,-72.21)
			hero.position=Vector3(0,0,57)
			for step in 150:duty.work(subject,hero,dt,31.+step*dt,camera)
			check(subject.position.distance_to(duty.mark)>.59 and subject.position.z>55.,"Did not walk to the verge")
			hero.position=Vector3(.0,.0,20.)
			duty.work(subject,hero,dt,39.,camera)
			check(subject.position.z < -71. and not duty.relocate.is_finite(),"Did not reach later gate")
		print(name_," ",jobs.keys()," hand range (m) ",max_y-min_y)
		subject.free()
	camera.free()
	hero.free()
	print("HOST_CHECK failures=",issues)
	quit(0 if not issues else 1)
