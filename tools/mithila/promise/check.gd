extends SceneTree

const NAV=preload("res://mithila/space/promise/paths.gd")
const SCENE=preload("res://mithila/space/promise/district.gd")

var total_steps:=0
var errors: Array[String]=[]

func _initialize():
	var layout: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	check_channel(layout)
	check_release()
	for zone in layout.routes:
		var data=layout.maps["city" if zone=="vigil" else zone].duplicate(true)
		preload("res://mithila/space/promise/gate_road.gd").open(zone,data,layout.routes[zone],{})
		var field=NAV.new()
		field.build(zone,data,7)
		check_flock(zone,field)
		var prev: Array=[Vector2(0,78) if zone!="vigil" else Vector2(-22,-76)]
		var distance:=0.
		for step in layout.routes[zone]:
			if step.get("task","")=="practice":continue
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

func check_range(field)->void:
	# Project the first climb onto each of the three target planes. Check
	# the range camera directly, including the busiest moments after release.
	var marks:=preload("res://mithila/space/promise/woodwork.gd").MARKS
	var anchor:=Vector3(.0,.0,78.)
	var camera:=anchor+Vector3(1.04,1.73,2.57)
	var source:=anchor+Vector3(.06,1.51,-.43)
	for fps in [15,24,30,50,60,90,120]:
		var habitat:=Node3D.new()
		var birds:=preload("res://mithila/space/promise/doves.gd").new()
		birds.arrive(habitat,"ford",field,true)
		var dt:=1./float(fps)
		birds.tick(anchor,dt,0)
		if not birds.startle(source):errors.append("No response to the first arrow")
		var active:=0
		for bird in birds.flock:
			if bird.elapsed>=-1.:active+=1
		if active<3:errors.append("No range flock")
		var gap:=INF
		for frame in 3*fps:
			birds.tick(anchor,dt,0)
			if frame==fps and birds.startle(source):errors.append("Shot interrupted flight")
			for bird in birds.flock:
				if bird.elapsed<.0:continue
				var ray:Vector3=bird.position-camera
				if not ray.is_finite():errors.append("Broken range flight")
				if ray.z>=-1.:continue
				for mark:Vector3 in marks:
					var where:=camera+ray*((mark.z-camera.z)/ray.z)
					gap=minf(gap,mark.distance_to(where))
		if gap<.817 or not is_finite(gap):errors.append("Flight crosses the bow sight at %d Hz"%fps)
		print("range ",fps," Hz, birds ",active," closest ",snappedf(gap,.001))
		habitat.free()

func check_channel(layout:Dictionary) -> void:
	var paths=NAV.new()
	paths.build("ford",layout.maps.ford,5)
	check_range(paths)
	if not paths.can_stand(Vector2(-33,32)) or not paths.can_stand(Vector2(33,32.8)):
		errors.append("The two crossings must be available on arrival")
	if paths.can_stand(Vector2(31,0)):errors.append("Road open under high water")
	paths.update(7)
	if not paths.can_stand(Vector2(31,0)):errors.append("Road blocked after gate release")

func check_release() -> void:
	var field=SCENE.new()
	field.works=preload("res://mithila/space/ford-works.res").instantiate()
	field.sluice=field.works.get_node("Outlet")
	field.lever=field.works.get_node("Release")
	field.spray=field.works.get_node("Spray")
	field.spray.material_override=ShaderMaterial.new()
	field.middle_channel=MeshInstance3D.new()
	var panel:MeshInstance3D=field.sluice.get_node("Joinery")
	var top:=panel.get_aabb().end.y
	for fps in [15,24,30,50,60,90,120]:
		var last:=.0
		var spray_seen:=false
		for frame in 4*fps:
			var t:float=frame/float(fps)
			field.flow_water(smoothstep(.0,3.66,t))
			var height:float=field.sluice.position.y
			if height>last+.0001 or (height<-.001 and field.lever.rotation.z>-.419):
				errors.append("Gate moves while held at %d Hz"%fps)
				break
			spray_seen=spray_seen or field.spray.visible
			last=height
		if not spray_seen or field.spray.visible:errors.append("Bad spray duration")
		if last+top>field.middle_channel.position.y:errors.append("Gate obstructs outflow")
	# A checkpoint or a skip should jump straight to either endpoint.
	field.flow_water(.0)
	if field.sluice.position.y!=0. or field.lever.rotation.z!=0.:errors.append("Bad gate reset")
	field.flow_water(1.)
	if field.spray.visible or field.sluice.position.y+top>field.middle_channel.position.y:
		errors.append("Bad gate skip")
	print("Gate lip ",snappedf(field.middle_channel.position.y-field.sluice.position.y-top,.001)," m below empty channel")
	for node in [field.middle_channel,field.blocks,field.root,field.works]:node.free()
