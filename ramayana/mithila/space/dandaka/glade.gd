extends RefCounted
# Keep a clear weapon arc surrounded by actual walkable forest. The nearby
# growth and rocky shelves occlude the large river at different depths.
const GROVES:={
	"viradha":[
		[-8.8,6.4,1.58],[8.7,3.6,1.849],[-5.7,-2.4,1.11],[4.61,-5.34,1.34],
		[-11.1,-9.31,1.618],[-2.87,-11.34,2.147],[10.1,-12.06,1.52],[1.163,-15.8,1.16],
		[-9.4,-20.4,1.317],[7.73,-19.32,2.1],[-1.9,-24.78,1.857],[12.74,-26.2,1.34]],
	"dandaka":[[-7.6,17.12,1.41],[8.26,19.71,1.87],[-4.83,12.93,1.143],[3.91,8.65,1.479]],
	"battle":[[-15.32,2.7,1.73],[15.97,-4.5,1.54],[-12.98,-10.81,1.67],[12.01,-16.72,1.271],
		[-18.9,-19.53,1.556],[18.45,-21.594,1.74],[-22.74,-28.351,2.15],[22.2,-30.41,1.872]]}
const RIDGES:={
	"viradha":[[-7.54,4.37,1.575],[7.13,2.87,1.694],[-4.14,-4.14,1.637],[1.947,-8.31,1.476],
		[-9.83,-8.4,2.01],[5.21,-10.85,2.315],[-5.62,-14.71,3.18],[8.91,-16.16,2.84]],
	"dandaka":[[-6.73,13.64,1.482],[7.91,16.479,1.853]],
	"battle":[[-12.247,-5.7,1.834],[13.971,-10.82,1.815],[-14.63,-15.11,1.37],
		[10.82,-19.061,1.443],[-17.11,-20.92,2.041],[17.911,-24.11,2.473]]}
var rng:=RandomNumberGenerator.new()
var w
var mode:=""
var haze:ShaderMaterial
var phase:=.0

func terrain(journey) -> void:
	w=journey
	mode="battle" if w.area in ["janasthana","trishira","khara"] else w.area
	if not mode in GROVES:return
	rng.seed=3117 if mode=="viradha" else 85564
	for node in GROVES[mode]:tree(node[0],node[1],node[2])
	for group in RIDGES[mode]:stone(group[0],group[1],group[2])
	if mode in ["viradha","battle"]:
		for i in range(-9,10):
			var x:=2.717*i+rng.randf_range(-.573,.576)
			var z:=rng.randf_range(-35.02,-33.93)
			if i%2==0 or rng.randf()<.64:tree(x,z,rng.randf_range(1.14,2.1))
			stone(x-.773,z-.613,rng.randf_range(.794,1.711))
		for i in range(14):
			var x:=rng.randf_range(-16.,16.)
			var z:=rng.randf_range(-33.52,-31.461)
			w.layout.items.append(["Rushes",x,z,rng.randf_range(-.43,.426),rng.randf_range(.916,1.387),.0])

	if mode=="viradha":preload("res://mithila/space/dandaka/hollow.gd").landscape(w.layout)
	if mode=="battle":preload("res://mithila/space/dandaka/janasthana.gd").landscape(w.layout)

func fringe(x:float,z:float,size:float) -> void:
	for i in 4:
		var angle:=rng.randf_range(-2.583,2.739)
		var r:=size*rng.randf_range(.552,1.097)
		var p:=Vector2(x+r*sin(angle),z+r*cos(angle))
		var scale:=rng.randf_range(.97,1.32)
		if i<2:w.layout.items.append(["Bed",p.x,p.y,angle,scale,.0])
		else:w.layout.items.append(["Grass",p.x,p.y,angle,1.34,.0])

func tree(x:float,z:float,size:float) -> void:
	var kind:="Fig" if size>1.46 else "Mango"
	w.layout.items.append([kind,x,z,rng.randf()*TAU,size,.0])
	w.layout.solids.append([x,z,size*.87,size*.87,3.63])
	fringe(x,z,size)

func stone(x:float,z:float,size:float) -> void:
	w.layout.items.append(["Rock",x,z,rng.randf()*TAU,size,-.301*size])
	w.layout.solids.append([x,z,size*1.99,size*1.495,1.37*size])
	for j in 3:
		var side:=1. if j%2==0 else -1.
		w.layout.items.append(["Rock",x+side*size*.91,z+(.28+.314*j)*size,rng.randf()*TAU,size*(.24+.09*j),-.191*size])
	fringe(x,z,size*1.23)

func build(p) -> void:
	if mode!="viradha":return
	for j in 3:
		var roots:MeshInstance3D=p.part("shyama",p.root,Vector3.ZERO,.0,false)
		var node:Array=GROVES.viradha[[0,1,5][j]]
		roots.position=Vector3(node[0],.0,node[1])
		roots.scale=Vector3.ONE*(float(node[2])/2.51)
		roots.rotation.y=1.31*j
	# A dry branch and abandoned bows mark the spot where the trail ends.
	for node in [[-4.78,1.34,.61],[5.631,-.82,1.2],[-7.3,6.5,-.83]]:
		var bow:MeshInstance3D=p.part("river_bow",p.root,Vector3(node[0],.217,node[1]),node[2],false)
		bow.rotation.z=1.34
		var stake:MeshInstance3D=p.part("cut_pole",p.root,bow.position+Vector3(.24,-.43,.16),node[2],false)
		stake.rotation.z=.74
		stake.scale=Vector3(.823,.43,.823)
	for point:Vector3 in [Vector3(-3.82,.0,-1.39),Vector3(4.796,.0,-4.14),Vector3(-7.126,.0,2.33)]:
		p.part("woodpile",p.root,point,rng.randf()*TAU,false)
	var dust:=MultiMeshInstance3D.new()
	p.root.add_child(dust)
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haze=ShaderMaterial.new()
	haze.shader=preload("res://mithila/space/dandaka/dust.gdshader")
	haze.set_shader_parameter("depth",.191)
	haze.set_shader_parameter("shade",Vector3(.273,.371,.38))
	haze.set_shader_parameter("tint",Vector3(.693,.779,.667))
	dust.material_override=haze
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=23
	mm.mesh=QuadMesh.new()
	for j in mm.instance_count:
		var at:=Vector3(rng.randf_range(-14.,14.),rng.randf_range(.62,1.512),rng.randf_range(-22.74,-4.637))
		mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,at))
		mm.set_instance_custom_data(j,Color(rng.randf_range(7.46,11.81),rng.randf_range(.264,.477),rng.randf_range(.571,.943),rng.randf()))
	dust.multimesh=mm
	dust.custom_aabb=AABB(Vector3(-24.,-.3,-34.),Vector3(48.,8.,46.))

func tick(dt:float) -> void:
	if not haze:return
	phase+=dt
	haze.set_shader_parameter("drift",phase*.47)
