extends RefCounted

# Lifting tackle on both sides of the well. TOWERS and WIDTH are shared
# with the playable crossing. The planks include a 174 mm lashing margin.
const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const TOWERS:=[Vector3(.0,9.,-34.36),Vector3(.0,11.1,-47.),Vector3(.0,8.27,-59.64)]
const YARD_END:=Vector3(.0,8.27,-63.16)
const WIDTH:=[1.42,.98]
const HOOK:=1.64
const RAIL:=4.94
const SHEAVE:=.313
const COLUMNS:=[Vector3(-3.991,7.931,-18.239),Vector3(4.21,7.931,-18.239),Vector3(.0,7.931,-22.409)]
const HIGH:=Vector3(.0,8.,-8.43)
const LOW:=Vector3(.0,.0,10.23)
var baskets:Array[MeshInstance3D]=[]
var doors:Array[MeshInstance3D]=[]
var ropes:Array[MeshInstance3D]=[]
var wheels:Array[MeshInstance3D]=[]
var roots:Array[Vector3]=[]

func build(stage:Node3D) -> void:
	var scenery=stage.get_meta("location_scenery")
	var ink:=FORT.finish(scenery,Color("3b77af"),false)
	var entrance:=Vector3(.0,.0,TOWERS[0].z)
	var gate:MeshInstance3D=scenery.prop(stage,"SiegeGate",entrance)
	gate.scale.z=4.76/4.7
	gate.material_override=ink
	var joins:=[]
	var arcades:=[]
	var towers:=[]
	for side:float in [-1.,1.]:
		for j in 3:
			joins.append(FORT.pose(side*(7.363+6.*j),entrance.z))
			arcades.append(FORT.pose(side*(16.341+1.77*sin(j*1.113+side)),-42.86-12.14*j,.816+.113*sin(j*2.31),-side*PI*.5))
		for j in 2:
			joins.append(FORT.pose(side*(9.432+6.*j),-67.712,.782))
		for i in 5:
			var height:=.617+.112*sin(2.369*i+side)
			towers.append(FORT.pose(side*(22.115+1.671*cos(1.321*i)),-40.003-7.981*i,height,.175*side))
		var door:MeshInstance3D=scenery.prop(stage,"HoistLeaf",YARD_END+Vector3.FORWARD)
		door.scale.x=side
		door.material_override=ink
		doors.append(door)
	scenery.group(stage,"SiegeCurtain",joins).material_override=ink
	scenery.group(stage,"SiegeGallery",arcades).material_override=ink
	scenery.group(stage,"SiegeWatch",towers).material_override=ink
	scenery.prop(stage,"HoistCistern",Vector3(.0,.0,TOWERS[1].z)).material_override=ink
	scenery.prop(stage,"HoistTerrace",Vector3(.0,.0,TOWERS[1].z)).material_override=ink
	scenery.prop(stage,"HoistLanding",Vector3(.0,.0,TOWERS[2].z-3.32)).material_override=ink
	scenery.prop(stage,"HoistPortico",YARD_END+Vector3.FORWARD).material_override=ink
	var jibs:=[]
	for row in 2:
		for side in 2:
			var d:=side*2.-1.
			var p:Vector3=TOWERS[row].lerp(TOWERS[row+1],.5)+Vector3.RIGHT*d*4.86
			roots.append(p)
			var support:=p+Vector3(d*5.22,5.42,.0)
			jibs.append(Transform3D(Basis(Vector3.UP,.0 if side else PI),support))
			var carrier:MeshInstance3D=scenery.prop(stage,"HoistNarrow" if side else "HoistBroad",p)
			carrier.material_override=ink
			baskets.append(carrier)
			var joint:=Vector3.RIGHT*(d*.743*(float(WIDTH[side])+.174))
			var sling:MeshInstance3D=scenery.prop(carrier,"HoistCables",joint+Vector3.UP*HOOK)
			sling.material_override=ink
			ropes.append(sling)
			var carriage:MeshInstance3D=scenery.prop(carrier,"HoistTrolley",joint)
			carriage.material_override=ink
			wheels.append(carriage)
			move_carrier(roots.size()-1,p)
	scenery.group(stage,"HoistJib",jibs).material_override=ink

func move_carrier(i:int,at:Vector3) -> void:
	# The carriage always sits on the beam. Only the cable pays in/out
	# when the basket rises or falls on its existing prescribed arc.
	baskets[i].position=at
	var length:=RAIL+roots[i].y-at.y
	wheels[i].position.y=length
	ropes[i].scale.y=length-HOOK-SHEAVE

static func rooftop(stage:Node3D,flight:bool,supports:Array) -> Node3D:
	var scenery=stage.get_meta("location_scenery")
	var ink:=FORT.finish(scenery,Color("3b77af"),false)
	var roof:=Node3D.new()
	roof.name="ReceptionHallRoof"
	stage.add_child(roof)
	scenery.prop(roof,"EnvoyRoof",Vector3(.0,.0,-17.047)).material_override=ink
	if flight:
		# Three landings on the existing four arcs of the descent. Support
		# the elevated roofs down to ground level without altering their tops.
		var plinths:=[]
		var shelves:=[]
		for i in range(1,4):
			var at:=HIGH.lerp(LOW,i*.25)
			shelves.append(Transform3D(Basis.IDENTITY,at))
			for k in 3-i:
				plinths.append(Transform3D(Basis.IDENTITY,at-Vector3.UP*(k+1)*2.))
		scenery.group(roof,"EnvoyStep",shelves).material_override=ink
		scenery.group(roof,"EnvoyPier",plinths).material_override=ink
		scenery.prop(roof,"EnvoyCourt",Vector3(.0,.0,3.)).material_override=ink
	else:
		for seat:Vector3 in COLUMNS:
			var timber:MeshInstance3D=scenery.prop(roof,"EnvoyRafter",seat)
			timber.material_override=ink
			supports.append(timber)
	var arcades:=[]
	var towers:=[]
	for side:float in [-1.,1.]:
		for i in (3 if flight else 2):
			arcades.append(FORT.pose(side*(15.527-1.392*i),-20.631+12.17*i,1.-.23*i,side*PI*.5))
		for i in (5 if flight else 3):
			var height:=.72+.192*sin(i*4.141+side)
			towers.append(FORT.pose(side*(20.991+.81*sin(1.415*i)),-24.312+7.852*i,height,side*.162))
	scenery.group(roof,"SiegeGallery",arcades).material_override=ink
	scenery.group(roof,"SiegeWatch",towers).material_override=ink
	return roof

static func shard(roof:Node3D,at:Vector3,i:int) -> MeshInstance3D:
	var scenery=roof.get_parent().get_meta("location_scenery")
	var piece:MeshInstance3D=scenery.prop(roof,"EnvoyWood" if i%3 else "EnvoyCopper",at,i*2.41)
	piece.material_override=roof.get_node("EnvoyRoof").material_override
	return piece
