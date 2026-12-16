extends SceneTree
# Exercise the same time budget as live play at both a fixed and a varying cadence.
const VIEW=preload("res://mithila/space/world.gd")

func _initialize() -> void:
	call_deferred("simulate")

func simulate() -> void:
	var view:=VIEW.new()
	root.add_child(view)
	view.make({"profile":{"quality":1}},"road")
	var listener:=Node3D.new()
	view.world.add_child(listener)
	view.actors["listener"]=listener
	view.has_shown=true
	view.camera.position=Vector3(0.,1.32,0.)
	view.viewport.size=Vector2i(1440,810)
	var failed:=false
	for spec in [["close",2.83,47.,0.],["following",4.68,48.,0.],["instrument",6.43,48.,0.],["torso",2.11,27.,-.242],["portrait",7.25,23.,0.],["far",14.81,47.,0.],["away",-11.37,47.,0.]]:
		view.camera.rotation.x=spec[3]
		view.camera.fov=spec[2]
		listener.position=Vector3(0.,0.,-spec[1])
		var near:bool=not spec[0] in ["far","away"]
		var totals: Array=[]
		for fps:int in [24,30,48,60]:
			view.animation_age.clear()
			var count:=0
			var frames:=fps*6
			var maximum:=0.
			var duration:=0.
			var spent:=0.
			for i in frames:
				var delta:float=(1.+.047*sin(i*1.84))/fps
				var step:=view.performance_delta("listener",delta,false)
				spent+=delta
				if step>0.:
					count+=1
					duration+=step
					maximum=maxf(maximum,step)
			totals.append("%2.1f fps / %2.1f ms"%[count/6.,maximum*1000.])
			if near and count<frames:failed=true
			if absf(spent-duration-float(view.animation_age.get("listener",0.)))>.0001:failed=true
		print(spec[0]," ",totals)
	view.free()
	quit(1 if failed else 0)
