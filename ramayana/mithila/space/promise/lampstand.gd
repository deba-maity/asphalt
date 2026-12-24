extends RefCounted

# Suspended brass oil lamps hang from the side arches, clear of the
# families. A single batch carries all of the metalwork, another the
# wicks, and a third the soft light scattered in the air around them.
var stations:Array=[]
var wicks:Array=[]
var air:Array=[]

func suspension(tool:SurfaceTool,a:Vector3,b:Vector3,width:float)->void:
	var axis:=(b-a).normalized()
	var left:=axis.cross(Vector3.FORWARD).normalized()*width
	for i in 4:
		var u:=left.rotated(axis,i*PI*.5)
		var v:=left.rotated(axis,(i+1)*PI*.5)
		tool.set_normal((u+v).normalized())
		tool.set_uv(Vector2(.875,-1.))
		for p:Vector3 in [a+u,a+v,b+u,b+u,a+v,b+v]:tool.add_vertex(p)

func metal(ceremony)->ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot:=[Vector2(.003,-.142),Vector2(.036,-.097),Vector2(.023,-.068),
		Vector2(.094,-.043),Vector2(.111,-.037),Vector2(.142,-.019),Vector2(.149,.0),
		Vector2(.138,.007),Vector2(.128,-.005),Vector2(.043,-.026),Vector2(.018,.064),
		Vector2(.009,.091),Vector2(.001,.113)]
	ceremony.profile(tool,foot,-1.,false)
	for k in 3:
		var tip:=Vector3(.136,-.016,.0).rotated(Vector3.UP,TAU*k/3.)
		var middle:=tip.lerp(Vector3.UP*.49,.42)+tip*.117
		suspension(tool,tip,middle,.0074)
		suspension(tool,middle,Vector3.UP*.49,.0071)
	# The suspension rod stretches to the arch in the vertex shader.
	suspension(tool,Vector3.UP*.486,Vector3.UP,.0077)
	ceremony.profile(tool,[Vector2(.007,.433),Vector2(.034,.473),Vector2(.045,.484),
		Vector2(.021,.513),Vector2(.006,.56)],-1.,false)
	tool.index()
	return tool.commit()

func flames(ceremony)->ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	ceremony.profile(tool,[Vector2(.007,.039),Vector2(.018,.049),Vector2(.022,.066),Vector2(.021,.077),
		Vector2(.016,.095),Vector2(.01,.11),Vector2(.003,.133)],1.,false)
	tool.index()
	return tool.commit()

func light(at:Vector3,radius:float,count:int,height:float)->void:
	for i in count:
		var wick:=Vector3(radius,-.04*height,.0).rotated(Vector3.UP,float(i)*TAU/count+.61)
		wicks.append([at+wick,height,Color.WHITE])
		air.append([at+wick+Vector3.UP*.086*height,.54*height,Color(1.,.53,.113)])

func row(origin:Vector3,horizontal:Vector3)->void:
	for bay in range(-2,3):
		for side in [-1.,1.]:
			# Columns are on a 3.5 m spacing. Keep the opening through the
			# centre and both leaves of each arch visible between lamps.
			var x:float=bay*3.5+side*1.132
			var y:=1.593+.214*cos(1.71*bay+side*.94)
			var point:=origin+horizontal*x+Vector3.UP*y
			stations.append([point,1.,Color.WHITE,Color(4.143-y,.0,.0,1.)])
			light(point,.108,3,.892)

func mount(ceremony,world:Node3D)->void:
	row(Vector3(.0,.0,-8.6),Vector3.RIGHT)
	row(Vector3(-9.,.0,.85),Vector3.BACK)
	row(Vector3(9.,.0,.85),Vector3.BACK)
	# The two standing lamps on the palace dais have a turned bowl at
	# 1.25 m. Place each flame in the oil, just inside its rolled lip.
	for x in [-2.50,2.50]:light(Vector3(x,1.248,-4.62),.166,6,1.035)
	var gold:=ShaderMaterial.new()
	gold.shader=preload("res://mithila/space/promise/diyas.gdshader")
	ceremony.batch(world,metal(ceremony),gold,stations).extra_cull_margin=2.3
	ceremony.batch(world,flames(ceremony),gold,wicks)
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://mithila/space/promise/lamp_air.gdshader")
	glass.render_priority=-97
	var shape:=QuadMesh.new()
	shape.size=Vector2.ONE
	ceremony.batch(world,shape,glass,air)
