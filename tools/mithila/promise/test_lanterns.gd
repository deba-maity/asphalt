extends SceneTree

const LANTERNS=preload("res://mithila/space/promise/lanterns.gd")
const GROUND=preload("res://mithila/space/promise/avenue.gdshader")
var failures:=0

func _initialize() -> void:call_deferred("exercise")

func verify(condition:bool,context:String) -> void:
	if not condition:
		failures+=1
		printerr("Lantern mismatch ",context)

func exercise() -> void:
	var route:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	var tests:=0
	for area:String in ["court","vigil"]:
		var scene:=Node3D.new()
		root.add_child(scene)
		var lights=route.maps["city" if area=="vigil" else area].lamps
		var ground:=ShaderMaterial.new()
		ground.shader=GROUND
		var display=LANTERNS.new()
		display.set_up(scene,lights,preload("res://mithila/space/promise/bronze.gd").new(),QuadMesh.new(),ShaderMaterial.new())
		verify(lights.size()==60,area)
		for step in [0,1,2,3,4,5,8,9,10,12,0]:
			for wicks:Array in [[],[[25,18],[-41,-6]]]:
				for hero:Vector3 in [Vector3(22,0,5),Vector3(-22,0,-54),Vector3.ZERO,Vector3(43,0,54)]:
					tests+=1
					display.update(area,hero,step,wicks,ground)
					var visible:=[]
					for j in lights.size():
						var x:float=lights[j][0]
						var z:float=lights[j][1]
						var want:bool=step>=5 and x<0.
						if area=="vigil":
							want=step>=10 or (step>=2 and z< -35.) or (step>=4 and x<0.) or (step>=8 and z>0.)
							if not wicks.is_empty() and ((x==25. and z==18.) or (x== -41. and z== -6.)):want=true
						var mask:int=display.lit[j/10]
						var flame:=bool(mask&(1<<(j%10)))
						verify(flame==want,"%s %d %d"%[area,step,j])
						if want and hero.distance_squared_to(Vector3(x,1.35,z))<1200.:visible.append(j)
					verify(display.halo.visible_instance_count==visible.size(),area+" glow")
					verify(display.wick.visible_instance_count==visible.size(),area+" wick")
					for j in visible.size():
						verify(display.previous[j]==visible[j],area+" order")
		if area=="vigil":
			for rate:int in [20, 30, 60, 90]:
				var hero:=Vector3(1.26,0.,-22.79)
				var previous:=PackedInt32Array([0,0,0,0,0,0])
				var growing:=false
				for frame in range(ceili(rate*4.87)+1):
					tests+=1
					var t:=float(frame)/rate
					display.update(area,hero,10,[],ground,t)
					var count:int=display.wick.visible_instance_count
					verify(count==display.halo.visible_instance_count,"paired halo")
					if frame==0:verify(count==0,"street dark at start")
					for row in 6:
						verify((previous[row]&display.lit[row])==previous[row],"light went out")
					previous=display.lit.duplicate()
					for i in count:
						var j:int=display.previous[i]
						verify(bool(previous[j/10]&(1<<(j%10))),"wick without reflection")
						var height:float=display.heights[i]
						verify(height>.01 and height<=1.,"wick height")
						if height<.95:growing=true
				verify(growing,"street lights rise over time")
				var complete:PackedInt32Array=display.lit.duplicate()
				var amount:int=display.wick.visible_instance_count
				verify(complete==PackedInt32Array([1023,1023,1023,1023,1023,1023]),"all rows lit")
				for cut:float in [.0,.8,1.3,2.9,4.4]:
					tests+=1
					display.update(area,hero,10,[],ground,cut)
					display.update(area,hero,10,[],ground)
					verify(display.lit==complete and amount==display.wick.visible_instance_count,"skip state")
					for i in amount:verify(display.heights[i]==1.,"full height after skip")
		scene.free()
	print("Lantern tests ",tests,", failures ",failures)
	quit(1 if failures else 0)
