extends RefCounted

# Bharadvaja's hermitage stands in the same place on both visits. The
# cottage and outbuildings stay fixed as fruit ripens on the return road.
const ART=preload("res://mithila/space/borrowed/pushpaka.gd")
const HARVEST=preload("res://mithila/space/scenery/harvest.gdshader")
const COTTAGE:=Vector3(26.,.0,57.)
const CRAFT:=["frame","walls","roof","lintel","ties","last_leaves"]
const ASHRAM:=Vector3(27.,.0,64.)
const TREES:=[Vector3(22.673,.0,64.18),Vector3(15.1,.0,65.377),Vector3(7.,.0,66.)]
const PICK:=Vector3(.0,1.39,1.031)
const OFFSET:=Vector3(.0,.0,-1.664)
const BUILDINGS:=[
	["TeacherHall",4.37,56.54,.163],
	["AshramThreshold",26.,60.781,.0],
	["FoodStore",32.16,56.83,-.339],
	["WellSweep",18.27,56.08,.0],
	["BambooRill",14.25,56.08,.0],
	["RemedyBeds",11.16,54.31,.0]]
const BASES:=[
	[4.37,56.64,5.417,4.296,2.674],
	[23.883,60.781,.355,1.034,2.834],[28.117,60.781,.355,1.034,2.834],
	[32.16,56.83,4.037,3.265,2.531],
	[18.27,56.08,2.688,2.579,1.134],[20.803,56.08,2.419,.94,2.791],
	[14.25,56.08,6.591,.861,.693],[11.16,54.31,5.886,2.677,.627]]
const ORCHARD:=[
	Vector3(2.281,5.113,61.827),Vector3(11.26,5.264,60.639),Vector3(19.681,4.734,60.327),Vector3(32.883,5.66,61.272),
	Vector3(-1.39,6.211,66.381),Vector3(34.943,4.644,67.73),Vector3(.172,5.612,51.118),Vector3(6.437,6.687,48.817),
	Vector3(13.148,4.368,50.183),Vector3(17.664,5.491,48.962),Vector3(23.671,5.441,50.118),
	Vector3(29.835,6.983,47.673),Vector3(34.529,5.723,51.126),Vector3(3.611,5.93,74.112),
	Vector3(9.618,4.728,75.103),Vector3(24.393,6.11,74.473),Vector3(30.579,5.487,73.947)]
const TRAYS:=[Vector4(11.381,62.231,.597,.91),Vector4(19.251,62.062,-.683,1.088),Vector4(32.739,59.14,.084,.949)]
const BOWLS:=[Vector4(24.347,60.972,-.873,.776),Vector4(27.541,61.042,.269,.736),Vector4(6.429,59.417,-.649,.89)]
const REST:=Vector3(34.11,.0,64.94)

static func reserve_shared(layout:Dictionary) -> void:
	layout.items=layout.items.filter(func(row):
		if row[0] not in ["Grass","Bed","Pad"]:return true
		for b:Array in BASES:
			if absf(row[1]-b[0])<.5*b[2]+.529 and absf(row[2]-b[1])<.5*b[3]+.53:return false
		return true)
	layout.solids.append_array(BASES)

static func shared(scenery,root:Node3D) -> void:
	for b:Array in BUILDINGS:
		var part:MeshInstance3D=scenery.prop(root,b[0],Vector3(b[1],.0,b[2]),b[3])
		if b[0]=="TeacherHall":scenery.prop(part,"TeacherDesk",Vector3(.0,.432,-.238))

# The second congregation faces the previous cottage across the grove.
# Use the original doorway and wall clearances, including the way in.
static func reserve(layout:Dictionary) -> void:
	reserve_shared(layout)
	layout.solids.append([COTTAGE.x,COTTAGE.z-1.89,5.36,.219,2.471])
	for side:float in [-1.,1.]:
		layout.solids.append([COTTAGE.x+side*2.589,COTTAGE.z,.244,3.817,2.471])
		layout.solids.append([COTTAGE.x+side*1.786,COTTAGE.z+1.89,1.816,.226,2.471])
	for t:Vector3 in TREES:
		var p:=t+OFFSET
		layout.solids.append([p.x,p.z,.703,.704,3.666])
	for p:Vector3 in ORCHARD:
		layout.solids.append([p.x,p.z,.183*p.y,.183*p.y,p.y])
	for pos:Vector4 in TRAYS+BOWLS:
		layout.solids.append([pos.x+.147,pos.y,1.437*pos.w,1.19*pos.w,.983*pos.w])
	layout.solids.append([REST.x,REST.z,2.266,4.317,2.69])
	layout.items=layout.items.filter(func(row):
		if row[0] not in ["Grass","Bed","Pad"]:return true
		if absf(row[1]-COTTAGE.x)<3.36 and absf(row[2]-COTTAGE.z)<3.71:return false
		if row[1]<2.791 or row[1]>30.937:return true
		var lane:float=66.31-.117*(row[1]-7.)
		return absf(row[2]-lane)>1.819)

static func mark(key:String) -> Vector3:
	return Vector3(.0,2.155,2.) if key in ["lintel","ties"] else Vector3.ZERO

static func build(w,root:Node3D) -> void:
	var hut:Node3D=w.props.bundle(root,COTTAGE)
	for key:String in CRAFT:w.props.part(key,hut,mark(key),.0,false)
	var kit=w.district.scenery
	shared(kit,root)
	plant(kit,root,w.district.terraces.grove.canopy)

static func picking() -> Array:
	var poses:=[]
	for j in TREES.size():
		ART.tree(poses,TREES[j]+OFFSET,3.673+.237*j,j)
		# Leave the lower fruit in reach. The heavier crop on the
		# upper limbs has to clear the party on the westward turn.
		var t:Transform3D=poses[j]
		t.basis.y*=1.257-.071*j
		poses[j]=t
	return poses

static func orchard() -> Array:
	var poses:=[]
	for j in ORCHARD.size():
		var p:Vector3=ORCHARD[j]
		ART.tree(poses,Vector3(p.x,.0,p.z),p.y,17+j)
	return poses

static func plant(scenery,root:Node3D,canopy:ShaderMaterial) -> void:
	var entries:=orchard()
	var trees:=picking()
	var branches:=[]
	for pose:Transform3D in trees:branches.append(Transform3D(Basis.IDENTITY,pose.origin))
	trees.append_array(entries.slice(0,6))
	# Keep the nearby interactive boughs separate from the taller
	# orchard. Do not draw the whole canopy when passing a single tree.
	scenery.group(root,"FruitTree",trees)
	scenery.group(root,"FruitCrown",trees).material_override=canopy
	scenery.group(root,"FruitTree",entries.slice(6)).name="RidgeTrees"
	var leaves:MultiMeshInstance3D=scenery.group(root,"FruitCrown",entries.slice(6))
	leaves.material_override=canopy
	leaves.name="RidgeLeaves"
	scenery.group(root,"GatherSprig",branches)
	scenery.prop(root,"PilgrimShade",REST,-PI*.5)
	scenery.on_ground(root,"RoadTrays",TRAYS)
	scenery.on_ground(root,"TempleBowl",BOWLS)
	for side:int in [-1,1]:
		var beds:=[]
		for j in 10:
			var x:=2.58+3.311*j+.617*sin(j*3.774+side)
			if side<0 and x>22.2 and x<28.9:continue
			var z:=66.31-.117*(x-7.)+side*(2.331+.437*cos(4.169*j))
			beds.append(Vector4(x,z,.541*sin(j*1.447+side),.831+.274*cos(j*2.478)))
		scenery.on_ground(root,"RoadBlooms",beds)

static func ripen(scenery,stage:Node3D) -> void:
	var peel:=finish(scenery,true)
	scenery.group(stage,"Mangoes",picking()).material_override=peel
	var near:MultiMeshInstance3D=scenery.group(stage,"Mangoes",orchard().slice(0,4))
	near.material_override=peel
	near.name="OrchardFruit"

static func finish(scenery,crown:bool) -> ShaderMaterial:
	var peel:=ShaderMaterial.new()
	peel.shader=HARVEST
	peel.set_shader_parameter("crown",crown)
	peel.set_shader_parameter("skin",scenery.material.get_shader_parameter("stone"))
	peel.set_shader_parameter("dusk",scenery.material.get_shader_parameter("sunset"))
	return peel

static func fruit(scenery,stage:Node3D,harvest:Array[Node3D]) -> void:
	var peel:=finish(scenery,false)
	for j in TREES.size():
		var bunch:MeshInstance3D=scenery.prop(stage,"GatherFruit",TREES[j]+OFFSET+PICK,1.742*j)
		bunch.material_override=peel
		bunch.scale*=.613
		harvest.append(bunch)
