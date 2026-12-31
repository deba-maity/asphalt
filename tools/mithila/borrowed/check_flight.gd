extends SceneTree

# Run against a prepared project using borrowed/check.ps1 -Case flight.
# Use the real obstacle meshes, steering, wind and chase camera. Supply a
# silent stand-in for Hanuman and never open a game or player profile.
const COURSE=preload("res://mithila/space/borrowed/ocean_current.gd")
const SCENERY=preload("res://mithila/space/scenery/setting.gd")
const POINTS:=[Vector3.ZERO,Vector3.LEFT*.47,Vector3.RIGHT*.47,Vector3.UP*.51,Vector3.DOWN*.47]

class Pilot:
	extends Node3D
	func play(_phase,_dt,_move,_target):pass

var tasks
var district
var view
var chosen:={}
var scenery:=SCENERY.new()
var eye:Vector3
var shapes:={}
var samples:=0
var faults:=0

func impact(_sound,_gain,_pitch):pass
func complete():pass

func frame(at:Vector3,_look,_lens,dt:float,cut:bool) -> void:
	var local:=at-COURSE.SEA.HIGH
	eye=local if cut else eye.lerp(local,1.-exp(-12.*dt))

func _initialize() -> void:
	tasks=self
	district=self
	view=self
	for kit in ["crossing","tempest","vapour"]:
		scenery.unpack(load(SCENERY.DIRECTORY+kit+".glb"))
	for part in ["Waterspout","WindwardCrag"]:
		shapes[scenery.meshes[part]]=scenery.meshes[part].generate_triangle_mesh()
	for fps in [15,30,60]:
		for side in [1.,-1.]:
			for route in ["backs","squall","homewind"]:
				for turn in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
					fly(route,side,1./fps,turn)
	if faults or not samples:
		push_error("%d failed routes in %d camera samples"%[faults,samples])
		quit(1)
		return
	print("PASS Ocean flight clearance in %d camera samples"%samples)
	quit()

func fly(route:String,side:float,dt:float,turn:Vector2) -> void:
	var flight=COURSE.new()
	flight.w=self
	flight.mode=route
	flight.sign=side
	flight.north=route=="homewind"
	flight.course=(COURSE.NORTH if flight.north else COURSE.SQUALL if route=="squall" else COURSE.SOUND).duplicate(true)
	flight.sea.root=Node3D.new()
	flight.sea.water.shader=COURSE.SEA.SEA
	flight.sea.sky.shader=COURSE.SEA.SKY
	flight.hero=Pilot.new()
	flight.sea.root.add_child(flight.hero)
	flight.build_course()
	flight.leave_from=flight.position
	flight.bend("ready")
	var last:=0
	var start:=0
	for i in int(145./dt):
		if flight.state in ["ready","reset"] and i*dt>.67:flight.decide()
		elif flight.state=="fly" and not flight.guided:flight.alternate()
		var axis:=turn if last>0 and (i-start)*dt<1.25 else Vector2.ZERO
		flight.tick(dt,axis)
		if flight.end_of_story:break
		if not flight.point_at:continue
		if last!=flight.point_at:
			last=flight.point_at
			start=i
		var obstacle:Node3D=flight.obstacles[last-1]
		if not obstacle.visible:continue
		var row:Array=flight.course[last-1]
		var target:=Vector3(-flight.position.x,flight.position.y,.0)
		if blocked(obstacle,row,target):break
	if not flight.end_of_story:
		print("Failed ",route," at ",last," side ",side," fps ",roundi(1./dt)," steering ",turn)
		faults+=1
	flight.sea.root.free()

func blocked(obstacle:Node3D,row:Array,target:Vector3) -> bool:
	var tested:=false
	for part:MeshInstance3D in obstacle.get_children():
		if part.mesh==scenery.meshes["CloudBank"]:continue # Translucent mist.
		var mesh:TriangleMesh=wave(row[2],row[0]) if part.mesh==scenery.meshes["Breaker"] else shapes[part.mesh]
		if not tested:
			samples+=1
			tested=true
		var inverse:=(obstacle.transform*part.transform).affine_inverse()
		for offset:Vector3 in POINTS:
			if not mesh.intersect_segment(inverse*eye,inverse*(target+offset)).is_empty():return true
	return false

# The GPU displaces the GLB's 10 m reference wave. Use the same clearance
# envelope without the time-varying flecks of foam at its lip.
func wave(height:float,kind:String) -> TriangleMesh:
	var key:=[height,kind]
	if not shapes.has(key):
		var faces:PackedVector3Array=scenery.meshes["Breaker"].get_faces()
		for i in faces.size():
			var p:=faces[i]
			if p.y<.0:continue
			var top:=height-.431*sin(p.x*.615) if kind=="crest" else lerpf(2.047,height,smoothstep(1.27,8.43,absf(p.x)))
			p.y*=top*.1
			faces[i]=p
		var mesh:=TriangleMesh.new()
		mesh.create_from_faces(faces)
		shapes[key]=mesh
	return shapes[key]
