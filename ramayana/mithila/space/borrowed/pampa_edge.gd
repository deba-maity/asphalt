extends RefCounted

# The two crossings, bank and blue lotuses are part of the district,
# so the separation of the paths is already visible on the walk in.
const TREES:=[
	Vector4(-1.094,32.483,.57,1.193),
	Vector4(-13.928,33.446,-.163,.994),
	Vector4(-23.523,29.686,.471,1.187),
	Vector4(-39.996,31.481,-.815,.941)]
const STONE:=[
	Vector4(-41.381,25.617,.613,1.537),
	Vector4(-25.914,22.267,-.363,1.043),
	Vector4(-15.151,23.983,.639,.867)]
const TRACK:=Vector3(-13.53,.0,39.6)

static func lily(i:int) -> Vector3:
	return TRACK+Vector3(-3.21-i*.34,.013,1.43+sin(i*2.4)*.17)

static func sal(at:Vector3) -> Vector3:
	# The former hanging roots cut the high route and its companion
	# camera. The two trunks now stand on the north side of the path.
	return at+Vector3(-1.728 if at.x< -33. else .0,.0,-4.44)

static func rocks(row:Vector4) -> Transform3D:
	var basis:=Basis(Vector3.UP,row.z).scaled(Vector3.ONE*row.w)
	return Transform3D(basis,Vector3(row.x,.0,row.y))

static func reserve(clearings:Array) -> void:
	for patch:Vector4 in STONE:
		clearings.append(Rect2(patch.x-4.33,patch.y-2.14,8.66,4.77))
	for tree:Vector4 in TREES:
		clearings.append(Rect2(tree.x-3.,tree.y-1.413,6.,2.917))
	clearings.append(Rect2(-37.94,25.027,8.441,5.421))

static func landscape(layout:Dictionary,trail:Array) -> void:
	# Collision is only for permanent trunks, rock piles and the stone
	# divider. Both walking routes and the held handoff remain clear.
	for row:Vector4 in TREES+STONE:
		var cliff:=row in STONE
		var at:=rocks(row)
		var size:=(2.374 if cliff else 1.368)*row.w
		for k in 5:
			var p:=at*Vector3((k-2)*(1.64 if cliff else 1.068),.0,.193)
			var height:=(3.123 if cliff else 4.38 if k==2 else 1.144)
			layout.solids.append([p.x,p.z,size,size,height*row.w])
	for item:Array in trail:
		if item[0]=="sal":
			var p:=sal(Vector3(item[1],.0,item[2]))
			layout.solids.append([p.x,p.z,2.317,2.317,5.38])
	layout.solids.append([-30.338,36.412,2.683,1.438,.878])
	layout.solids.append([-30.737,32.622,4.409,.658,1.043])

static func land(w,stage:Node3D) -> void:
	var scenery=w.district.scenery
	var wood:Array[Transform3D]=[]
	for row:Vector4 in TREES:wood.append(rocks(row))
	scenery.group(stage,"FloweringRock",wood)
	scenery.group(stage,"FloweringLeaves",wood).material_override=w.props.leaves_in_view()
	var granite:Array[Transform3D]=[]
	for row:Vector4 in STONE:granite.append(rocks(row))
	scenery.group(stage,"RishyaTor",granite)
	scenery.prop(stage,"ThornBank",Vector3.ZERO)
	scenery.prop(stage,"WetCrossing",Vector3.ZERO)

static func build(w,stage:Node3D) -> void:
	land(w,stage)
	var scenery=w.district.scenery
	var pools:MeshInstance3D=scenery.prop(stage,"PampaOverflow",Vector3.ZERO)
	pools.lod_bias=3.
	var wet:=ShaderMaterial.new()
	wet.shader=preload("res://mithila/space/scenery/pampa_shallows.gdshader")
	wet.set_shader_parameter("surface",preload("res://mithila/space/art/kosala-water-normal.webp"))
	wet.set_shader_parameter("gravel",w.district.ground.get_shader_parameter("road"))
	wet.set_shader_parameter("dusk",w.view.pigments.sunset)
	pools.material_override=wet
	var flowers:Array[Transform3D]=[]
	var pads:Array[Transform3D]=[]
	for i in 8:
		var p:=lily(i)
		var height:=1.147 if i==3 else .867+.118*cos(2.1*i)
		flowers.append(Transform3D(Basis(Vector3.UP,2.344*i).scaled(Vector3.ONE*height),p+Vector3.UP*.014))
		var node:=p+Vector3(.08*sin(2.314*i),.016,.071*cos(3.277*i))
		pads.append(Transform3D(Basis(Vector3.UP,.566*i).scaled(Vector3.ONE*(.164+.023*sin(1.41*i))),node))
	scenery.group(stage,"BlueWaterlily",flowers)
	scenery.group(stage,"PadJade",pads)
