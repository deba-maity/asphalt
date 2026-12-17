extends SceneTree

const NAV=preload("res://mithila/space/promise/paths.gd")
const SCENE=preload("res://mithila/space/promise/district.gd")

var total_steps:=0
var errors: Array[String]=[]

func _initialize():
	var layout: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	check_channel(layout)
	for zone in layout.routes:
		var data=layout.maps["city" if zone=="vigil" else zone]
		var field=NAV.new()
		field.build(zone,data,7)
		check_flock(zone,field)
		var prev: Array=[Vector2(0,78) if zone!="vigil" else Vector2(-22,-76)]
		var distance:=0.
		for step in layout.routes[zone]:
			var next: Array=[]
			var leg:=INF
			for target in step.get("options",[step]):
				var point:=Vector2(target.x,target.z)
				next.append(point)
				for origin in prev:
					var path=field.route(origin,point)
					if path.is_empty(): errors.append("Bad route "+str(target.title))
					var length:=0.
					for i in range(1,path.size()): length+=path[i].distance_to(path[i-1])
					leg=minf(leg,length)
				if target.task not in ["","practice","bridge","stones","sluice"]:
					errors.append("Unexpected task "+target.task)
				if target.task!="":total_steps+=1
			prev=next
			distance+=leg
		print(zone," shortest route in metres ",distance)
	for error in errors: printerr(error)
	print("PROMISE_CHECK exercises=",total_steps," errors=",errors.size())
	quit(0 if errors.is_empty() else 1)

func check_flock(area: String,field) -> void:
	var habitat:=Node3D.new()
	var birds:=preload("res://mithila/space/promise/doves.gd").new()
	birds.arrive(habitat,area,field)
	if birds.flock.size()<10:errors.append("No flock in "+area)
	var here: Vector3=birds.flock[0].home
	birds.tick(here,.0,0)
	var last:=here
	var high:=.0
	for frame in 960:
		var viewer: Vector3=here if frame<430 else here+Vector3(14.,0.,0.)
		birds.tick(viewer,1./30.,0)
		var at: Vector3=birds.flock[0].position
		if not at.is_finite() or at.distance_to(last)>.68:
			errors.append("Discontinuous flight in "+area+" at frame "+str(frame))
			break
		high=maxf(at.y,high)
		last=at
	if high<7. or last.distance_to(here)>.04:errors.append("Bad landing in "+area)
	print(area," birds ",birds.flock.size()," return error ",last.distance_to(here))
	habitat.free()

func check_channel(layout:Dictionary) -> void:
	var paths=NAV.new()
	paths.build("ford",layout.maps.ford,5)
	if not paths.can_stand(Vector2(-33,32)) or not paths.can_stand(Vector2(33,32.8)):
		errors.append("The two crossings must be available on arrival")
	if paths.can_stand(Vector2(31,0)):errors.append("Road open under high water")
	paths.update(7)
	if not paths.can_stand(Vector2(31,0)):errors.append("Road blocked after gate release")
