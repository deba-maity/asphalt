extends SceneTree
# Reproduce close posts, building faces and a sudden 180-degree recenter.
const WORLD:=preload("res://mithila/space/world.gd")
var view

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	view=WORLD.new()
	root.add_child(view)
	view.make({"profile":{"quality":0}},"road")
	view.has_camera_solids=true
	view.distance=3.81
	var obstacle:=StaticBody3D.new()
	obstacle.collision_layer=16
	var block:=BoxShape3D.new()
	block.size=Vector3(6.,5.,1.)
	var shape:=CollisionShape3D.new()
	shape.shape=block
	obstacle.add_child(shape)
	view.world.add_child(obstacle)
	obstacle.position=Vector3(0,2.5,1.)
	await physics_frame
	await physics_frame
	var focus:=Vector3.UP*1.19
	if view.clear_sight(focus,focus+Vector3.BACK*3.81).distance_to(focus)>.6:
		printerr("The camera probe missed the wall")
		quit(1)
		return
	var shortest:=INF
	for hz in [20.,30.,60.]:
		for frame in 120:
			view.yaw=0. if frame<20 else (PI if frame<50 else .054*(frame-50))
			view.frame_orbit(Vector3.ZERO,1./hz,frame==0)
			var eye:Vector3=view.camera.position
			shortest=minf(shortest,focus.distance_to(eye))
			if eye.z>.49 and absf(eye.x)<3. and eye.y<5.:
				printerr("Intersected building at ",eye)
				quit(1)
				return
	print("ORBIT_CHECK minimum=",shortest," m across 360 frames")
	quit(0 if shortest>=2.59 else 1)
