extends RefCounted

# The ledges, flight targets and return landing all use these centres.
const PEAK:=Vector3(.0,8.347,-21.602)
const CLIFF:=[Vector3(-3.311,2.328,-14.894),Vector3(-3.75,5.443,-18.33),PEAK]
const STEPS:=[Vector3(2.763,1.132,-13.162),Vector3(5.717,2.683,-14.637),Vector3(6.171,4.272,-17.668),Vector3(4.884,5.727,-20.473),Vector3(2.557,7.192,-22.74),PEAK]
const TOP:=.719
const CREST_WIDTH:=.722
const SHADOW=preload("res://mithila/space/scenery/contact.gdshader")
const CRAG=preload("res://mithila/space/scenery/suvela.gdshader")
const ARMY=preload("res://mithila/space/borrowed/fortress.gd")

static func grow(stage:Node3D) -> Node3D:
	var scenery=stage.get_meta("location_scenery")
	var hill:=Node3D.new()
	hill.name="Suvela"
	stage.add_child(hill)
	# The return flight looks out over the army behind the council.
	# Move the forward pickets back from the base of both climbing paths.
	var tents:=ARMY.camp(scenery,stage)
	tents.position.z=11.436
	var foot:=PEAK*Vector3(1.,.0,1.)
	scenery.prop(hill,"SuvelaBed",foot)
	scenery.prop(hill,"SuvelaCleft",foot)
	scenery.group(hill,"SuvelaFoot",[
		Transform3D(Basis(Vector3.UP,.342),Vector3(-12.67,.0,-24.397)),
		Transform3D(Basis(Vector3.UP,-.611),Vector3(13.183,.0,-24.773))])
	var brush:=[]
	for side:float in [-1.,1.]:
		for j in 4:
			var plant:=Basis(Vector3.UP,j*1.612+side).scaled(Vector3.ONE*(1.267+.213*sin(2.417*j)))
			var p:=Vector3(side*(8.71+3.521*j),.0,-15.883-1.46*sin(j*2.391+side))
			brush.append(Transform3D(plant,p))
	scenery.group(hill,"SuvelaBrush",brush)
	var shade:=ShaderMaterial.new()
	shade.shader=SHADOW
	if ARMY.projected(scenery):scenery.prop(hill,"SuvelaShade",foot).material_override=shade
	var figs:=[]
	var rubble:=[]
	var vines:=[]
	for path:Array in [CLIFF,STEPS]:
		var east:=path==STEPS
		var rock:=[]
		var cap:=[]
		for i in path.size()-1:
			var p:Vector3=path[i]
			var turn:=.314*sin(2.541*i)
			var ledge:=Basis(Vector3.UP,turn)
			var neck:=ledge.scaled(Vector3(1.,p.y-TOP+.427,1.))
			rock.append(Transform3D(neck,Vector3(p.x,-.316,p.z)))
			cap.append(Transform3D(ledge,p-Vector3.UP*TOP))
			if east and i>0:
				# Each fig leans away from the line of the next jump.
				var size:=.813+.118*cos(p.z)
				var yaw:=1.339 if i==4 else turn+.139
				var root:=Vector3(.261,-.116,-1.219) if i==4 else Vector3(1.262,-.116,.0)
				var leaf:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size)
				figs.append(Transform3D(leaf,p+root))
			elif not east:
				rubble.append(Transform3D(ledge,p+Vector3(-1.232,-.059,.0)))
			var angle:=.769 if east else -.667
			var edge:=Basis(Vector3.UP,angle+.287*sin(i*2.317))
			vines.append(Transform3D(edge,p+edge.z*(1.476 if east else 1.212)))
		scenery.group(hill,"SuvelaClimb" if east else "SuvelaSteep",rock)
		scenery.group(hill,"SuvelaTrail" if east else "SuvelaFace",cap)
	var crown:MeshInstance3D=scenery.prop(hill,"SuvelaCore",foot-Vector3.UP*.316)
	# The fig path meets the summit from the side. Cut back that edge
	# enough for both the crouch and the beginning of the jumping arc.
	crown.scale=Vector3(CREST_WIDTH,PEAK.y-TOP+.427,1.)
	var capstone:MeshInstance3D=scenery.prop(hill,"SuvelaPeak",PEAK-Vector3.UP*TOP)
	capstone.scale.x=CREST_WIDTH
	vines.append(Transform3D(Basis.IDENTITY,PEAK+Vector3(0.,0.,1.967)))
	scenery.group(hill,"SuvelaVines",vines)
	scenery.group(hill,"SuvelaSpur",rubble)
	scenery.group(hill,"SuvelaFig",figs)
	var stone:=ShaderMaterial.new()
	stone.shader=CRAG
	stone.set_shader_parameter("mineral",scenery.material.get_shader_parameter("mineral"))
	stone.set_shader_parameter("clay",preload("res://mithila/space/art/earth.webp"))
	stone.set_shader_parameter("detail",scenery.material.get_shader_parameter("timber"))
	stone.set_shader_parameter("dusk",minf(1.,1.36*float(scenery.material.get_shader_parameter("sunset"))))
	for part:GeometryInstance3D in hill.get_children():
		if part.material_override!=shade:part.material_override=stone
	return hill
