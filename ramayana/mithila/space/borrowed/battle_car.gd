extends RefCounted

# The Panchavati carriage viewed from the ground. A detached wheel keeps
# its own world transform, even while the axle pivots towards the earth.
const CART=preload("res://actors/panchavati-chariot.glb")
const G=preload("res://mithila/space/dandaka/carving.gd")
var node:Node3D
var frame:Node3D
var stage:Node3D
var wheels:=[]
var cloth:=[]
var flags:=[]
var loose:=[]
var gone:=[]
var angle:=.0
var contact:=.0
var staff:Node3D
var staff_top:Node3D
var tone:=Color("b94f39")
var base_y:=.0
var previous:=Vector3.ZERO

# The carriage source contains four canopy posts in the same mesh as
# the rails. On open war chariots finish them below the driver's elbows.
# Keep the authored carriage intact for covered and destructible carts.
static var low_sides:ArrayMesh

static func open_carriage(hull:MeshInstance3D) -> void:
	if not low_sides:
		low_sides=ArrayMesh.new()
		for i in hull.mesh.get_surface_count():
			var data:=hull.mesh.surface_get_arrays(i)
			var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			for j in verts.size():
				var p:=verts[j]
				if absf(absf(p.z)-.82)<.06 and p.y>.48:
					p.y=.48+(p.y-.48)*.17
					verts[j]=p
			data[Mesh.ARRAY_VERTEX]=verts
			low_sides.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			low_sides.surface_set_material(i,hull.mesh.surface_get_material(i))
	hull.mesh=low_sides

func build(parent:Node3D,at:Vector3,palette:Color=Color("b94f39"),posts:=true) -> void:
	tone=palette
	stage=parent
	node=Node3D.new()
	node.position=at
	previous=at
	base_y=at.y
	stage.add_child(node)
	frame=CART.instantiate()
	node.add_child(frame)
	for part:MeshInstance3D in frame.find_children("*","MeshInstance3D",true,false):
		if not posts and part.name=="Carriage":open_carriage(part)
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var mat:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:
				var local:=mat.duplicate() as StandardMaterial3D
				local.vertex_color_use_as_albedo=true
				if "Canopy" in part.name or "Pennant" in part.name:local.albedo_color=tone.lightened(.28)
				part.set_surface_override_material(i,local)
	for letter in ["L","R"]:
		var awning:Node3D=frame.find_child("Canopy"+letter,true,false)
		var pennant:Node3D=frame.find_child("Pennant"+letter,true,false)
		awning.position.y+=.26
		pennant.position.y+=.26
		cloth.append(awning)
		flags.append(pennant)
		wheels.append(frame.find_child("Wheel"+letter,true,false))
	if posts:
		var wood:=G.new()
		for x in [-.696,.696]:
			for z in [-.86,.86]:
				wood.rod(Vector3(x,1.825,z),Vector3(x,2.225,z),.026,.022,Color("f4c366"))
		wood.finish(frame)
	staff=Node3D.new()
	frame.add_child(staff)
	staff.position=Vector3(-.724,.0,.796)
	var pole:=G.new()
	pole.rod(Vector3.ZERO,Vector3.UP*3.673,.029,.019,Color("deae62"))
	pole.oval(Vector3.UP*3.621,Vector3(.091,.196,.091),Color("ffd886"),8)
	pole.finish(staff)
	staff_top=Node3D.new()
	staff.add_child(staff_top)
	staff_top.position.y=3.427
	var banner:=G.new()
	for j in 8:
		var edge:=Vector3(-.071*j,-.333+.018*j,.126*j)
		banner.rod(edge,edge+Vector3.UP*(.323-.017*j),.076,.076,tone if j!=4 else Color("ffd383"),5)
	banner.finish(staff_top)

func aim(id:String) -> Vector3:
	match id:
		"flag":return staff_top.global_position-Vector3.UP*.362
		"left":return wheels[0].global_position
		"right":return wheels[1].global_position
		"roof":return frame.to_global(Vector3(0,2.121,0))
		"rail":return frame.to_global(Vector3(0,.633,-.753))
	return frame.to_global(Vector3(0,.16,.0))

# Debris leaves the carriage hierarchy. Release its local palette
# while the renderer can still read the original mesh materials.
static func release_palette(piece:MeshInstance3D) -> void:
	for i in piece.get_surface_override_material_count():
		piece.set_surface_override_material(i,null)

func drop(piece:Node3D,kick:Vector3,turn:Vector3,low:float) -> void:
	piece.reparent(stage,true)
	if piece is MeshInstance3D:
		piece.tree_exiting.connect(release_palette.bind(piece),CONNECT_ONE_SHOT)
	loose.append({"mesh":piece,"velocity":kick,"spin":turn,"floor":base_y+low,"bounce":true})

func damage(id:String) -> void:
	if id in gone:return
	gone.append(id)
	match id:
		"flag":drop(staff,Vector3(-1.163,2.461,.983),Vector3(.308,-.109,1.847),.067)
		"left","right":
			var sign_x:float=1. if id=="right" else -1.
			drop(wheels[int(id=="right")],Vector3(sign_x*2.48,1.731,.757),Vector3(2.73,.381,1.054*sign_x),.253)
		"roof":
			for i in 2:
				var direction:=1. if i else -1.
				drop(cloth[i],Vector3(direction*1.133,2.288,.0),Vector3(.271,1.61,.49),.061)
				drop(flags[i],Vector3(direction*.877,2.173,-1.501),Vector3(1.261,.247,.641),.043)

func run_to(p:Vector3,yaw:float,t:float,dt:float) -> void:
	angle+=previous.distance_to(p)*2.71
	previous=p
	node.position=p
	node.rotation.y=yaw
	var lean:=.0
	if "left" in gone:lean+=.328
	if "right" in gone:lean-=.328
	var fallen:bool="right" in gone and "left" in gone
	frame.rotation.z=move_toward(frame.rotation.z,lean,dt*1.186)
	frame.rotation.x=move_toward(frame.rotation.x,-.312 if fallen else .0,dt*.641)
	frame.position.y=move_toward(frame.position.y,-.367 if fallen else -.216 if absf(lean)>.1 else .0,dt*.957)
	for i in 2:
		if flags[i].get_parent()!=stage:
			flags[i].rotation.z=sin(t*6.73+i)*.163
			cloth[i].rotation.x=sin(t*3.733+i)*.034
		if wheels[i].get_parent()!=stage:wheels[i].rotation.x=-angle
	staff_top.rotation.y=.807+.213*sin(t*6.19)
	for j in range(loose.size()-1,-1,-1):
		var item:Dictionary=loose[j]
		var part:Node3D=item.mesh
		part.position+=item.velocity*dt
		part.rotation+=item.spin*dt
		item.velocity.y-=dt*9.8
		if part.position.y<=item.floor:
			part.position.y=item.floor
			if item.bounce:
				item.bounce=false
				item.velocity*=.442
				item.velocity.y=absf(item.velocity.y)
				item.spin*=.6
			else:loose.remove_at(j)
