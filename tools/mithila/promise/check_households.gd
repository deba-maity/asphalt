extends SceneTree
# Headless regression of the shipped maps and the live pedestrian code.
const PATHS=preload("res://mithila/space/promise/paths.gd")
const WALKER=preload("res://mithila/space/promise/bystander.gd")
var failures:=0

func expect(test:bool,detail:String) -> void:
	if test:return
	if failures<20:printerr(detail)
	failures+=1

func verify_contact() -> void:
	var field:=PATHS.new()
	field.bodies.append(Vector2.ZERO)
	# No tunnelling, even if the end of a long diagonal is clear.
	expect(not field.clear_step(Vector2(-.81,-.81),Vector2(.81,.81)),"Passed through a bystander")
	expect(field.clear_step(Vector2(-.81,.63),Vector2(.81,.63)),"Failed to pass a shoulder")
	# Resuming a save close to a moving person must allow escape.
	expect(field.clear_step(Vector2(.22,0),Vector2(.32,0)),"Trapped beside a bystander")
	expect(not field.clear_step(Vector2(.22,0),Vector2(.18,0)),"Stepped further into a bystander")
	var slide:=field.slide(Vector3(-.65,0,.0),Vector3(-.53,0,.11))
	expect(slide.is_equal_approx(Vector3(-.65,0,.11)),"Failed to slide beside a bystander")

func _initialize() -> void:
	verify_contact()
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	for zone:String in data.maps:
		var field:=PATHS.new()
		field.build(zone,data.maps[zone],5)
		var routes:=0
		var population:Array[WALKER]=[]
		var roles:={}
		var rng:=RandomNumberGenerator.new()
		rng.seed=414
		for place:Array in data.maps[zone].crowd:
			var role:=int(place[3])
			var citizen:=WALKER.new(place,Color(.0,.0,.0,rng.randf_range(.03,.995)),role,rng.randf_range(.86,1.01),1.)
			population.append(citizen)
			roles[role]=true
			if citizen.walking:
				routes+=1
				verify_lane(field,citizen)
		# Time advances even if the camera and player are stationary.
		var previous:={}
		var party:Array[Vector2]=[]
		var spacing:=2.83
		var worst:=0.
		var stride:=0.
		var dt:=1./20.
		for frame in 821:
			var cells:={}
			for person in population:
				person.sample(frame*dt,dt,Vector2(166,0),party,field)
				var pos:=Vector2(person.pose.origin.x,person.pose.origin.z)
				if previous.has(person):
					var step:=pos.distance_to(previous[person])
					worst=maxf(worst,step)
					if person.dye.b>.94:stride+=step
				previous[person]=pos
				expect(field.clear_floor(pos),"Lane touched scenery in "+zone+" "+str(pos))
				var cell:=Vector2i((pos/1.08).floor())
				for dx in [-1,0,1]:
					for dz in [-1,0,1]:
						var index:=cell+Vector2i(dx,dz)
						if cells.has(index):
							for other:Vector2 in cells[index]:spacing=minf(spacing,pos.distance_to(other))
				if not cells.has(cell):cells[cell]=[]
				cells[cell].append(pos)
		print(zone," ",routes,"/",population.size()," travellers, ",roles.size()," tasks, clearance ",spacing," max step ",worst," full strides (m) ",stride)
		expect(roles.size()>=6 and routes>=12,"Missing cast in "+zone)
		expect(worst<.07 and spacing>.983,"Crossing paths or discontinuity in "+zone)
		expect(stride>routes*8.,"Too little activity in "+zone)
	print("HOUSEHOLDS failures=",failures)
	quit(1 if failures else 0)

func verify_lane(field,person:WALKER) -> void:
	# A person in a courier's path should be given room. After the
	# player leaves the original route must be resumed, including a
	# full stride. Check a low frame rate as well as smooth rendering.
	var dt:=1./24.
	var mid:=person.home.lerp(person.there,.5)
	var party:Array[Vector2]=[]
	var closest:=INF
	var step:=.0
	var far:=.0
	var previous:=Vector2.INF
	for frame in 900:
		var observer:=mid if frame<400 else Vector2(114.,0.)
		person.sample(frame*dt,dt,observer,party,field)
		var at:=Vector2(person.pose.origin.x,person.pose.origin.z)
		if frame>0:step=maxf(step,at.distance_to(previous))
		if frame>36 and frame<400:closest=minf(closest,at.distance_to(observer))
		if frame>421:far=maxf(far,at.distance_to(mid))
		previous=at
	expect(closest>.615 and step<.123 and far>.31*person.metres,
		"Yield "+str(person.home)+" clearance "+str(closest)+" max step "+str(step)+" resumed "+str(far))
	# A vacated point cannot remain a solid scenery block.
	field.bodies.clear()
	field.bodies.append(person.there)
	expect(field.can_stand(person.home) and not field.can_stand(person.there),"Stale contact at "+str(person.home))
	field.bodies.clear()
	person.held=.0
	person.offset=Vector2.ZERO
	person.last_sample=-1.
