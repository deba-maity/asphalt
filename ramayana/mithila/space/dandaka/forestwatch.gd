extends RefCounted

const TREE:=Vector3(-36.,.0,19.)
const MANGO:=Vector3(20.,.0,-44.23)
# Same stalk endpoint as the hermit's hand trajectory in the parable.
const PICK:=Vector3(.234989,1.360077,.217526)
const ROOT:=preload("res://mithila/space/dandaka/roost.gd")
const HEARTH:=Vector3(-7.,.0,48.)
const WATER:=Vector3(-30.251,.0,-20.247)
const HARVEST:=Vector3(30.,.0,3.)
const STORAGE:=Vector3(31.412,.0,15.391)
const SNARE:=Vector3(-23.,.0,-42.)
const STACKS:=[
	Vector4(-34.74,-51.591,-1.91,.9),Vector4(-29.24,-54.763,.574,.74),
	Vector4(-26.636,-51.197,.651,1.161),Vector4(-19.319,-53.956,-1.41,.936),
	Vector4(-13.284,-52.741,-2.42,.71),Vector4(-8.572,-50.493,1.71,1.221),
	Vector4(-4.097,-53.948,.234,.863),Vector4(4.277,-54.109,-.77,1.066),
	Vector4(12.157,-52.916,1.697,.791),Vector4(16.619,-51.214,-1.992,1.072)]
const RUSHES:=[
	Vector4(-33.186,-52.128,1.738,1.091),Vector4(-29.031,-52.336,2.31,.731),
	Vector4(-27.926,-54.551,.833,1.281),Vector4(-25.471,-51.171,-1.213,.716),
	Vector4(-24.647,-53.763,.863,1.011),Vector4(-21.176,-53.833,.129,.873),
	Vector4(-19.875,-51.181,.637,.97),Vector4(-16.783,-54.113,2.516,1.013),
	Vector4(-15.476,-53.341,-.914,.7),Vector4(-11.272,-51.274,.471,.771),
	Vector4(-7.019,-51.442,2.23,.932),Vector4(-6.348,-53.781,-.617,1.277),
	Vector4(-2.926,-53.247,-.73,1.147),Vector4(-1.413,-49.637,1.083,.65),
	Vector4(3.185,-50.093,.637,.718),Vector4(4.956,-53.911,.667,1.09),
	Vector4(5.749,-54.316,-.573,.991),Vector4(7.671,-51.626,-1.116,.879),
	Vector4(10.177,-53.673,.413,1.143),Vector4(13.336,-50.269,.764,.734),
	Vector4(15.229,-51.347,1.74,1.129)]
const LOTUS:=[
	Vector3(-32.016,-52.963,.181),Vector3(-28.128,-52.837,.208),
	Vector3(-24.619,-51.079,.163),Vector3(-22.384,-52.739,.133),
	Vector3(-20.762,-51.931,.191),Vector3(-16.661,-53.253,.207),
	Vector3(-10.289,-52.081,.226),Vector3(-7.044,-52.574,.129),
	Vector3(-3.487,-50.641,.233),Vector3(1.713,-51.471,.17),
	Vector3(5.773,-51.684,.176),Vector3(8.314,-53.464,.137),
	Vector3(11.224,-51.724,.231),Vector3(14.832,-51.928,.195)]
const OPEN:=[
	Rect2(21.489,-47.638,4.626,4.317),Rect2(-14.94,45.7,13.421,6.82),
	Rect2(-38.719,-24.13,15.78,7.11),Rect2(21.414,-7.773,17.35,13.121),
	Rect2(29.179,13.608,12.476,4.745),Rect2(-36.76,-56.94,55.671,8.511)]

static func reserve(zones:Array) -> void:
	zones.append_array(OPEN)

static func bare(point:Vector2) -> bool:
	for area:Rect2 in OPEN:
		if area.has_point(point):return true
	return false

static func landscape(layout:Dictionary) -> void:
	layout.solids.append([23.941,-45.922,1.563,1.584,6.612])
	layout.solids.append([-12.51,47.96,3.184,1.714,1.83])
	for loc:Vector2 in [Vector2(-2.481,49.426),Vector2(-11.788,50.213)]:
		layout.solids.append([loc.x,loc.y,.464,.457,4.712])
	layout.solids.append([WATER.x,WATER.z,2.579,1.327,2.481])
	layout.solids.append([STORAGE.x,STORAGE.z+.161,2.391,2.664,3.716])
	layout.solids.append([40.96,16.751,1.368,1.361,1.281])
	layout.solids.append([22.454,1.483,.464,4.041,.977])
	layout.solids.append([37.181,1.46,.391,5.412,.979])
	layout.solids.append([30.872,-6.938,9.491,.651,.883])
	for side:float in [-1.,1.]:
		layout.solids.append([30.+side*7.841,-3.741,1.177,1.083,1.43])
	for r:Vector4 in STACKS:
		layout.solids.append([r.x,r.y,2.319*r.w,1.979*r.w,1.356*r.w])

static func tree(w,parent:Node3D) -> void:
	var site=w.district.scenery
	site.prop(parent,"RescueWood",TREE).material_override=ROOT.bark(w)
	site.prop(parent,"RescueLeaves",TREE).material_override=w.props.leaves_in_view()
	site.prop(parent,"RopeMarker",TREE)
	site.prop(parent,"FigBed",TREE)
	site.prop(parent,"HindWood",SNARE).material_override=ROOT.bark(w)
	site.prop(parent,"HindLeaves",SNARE).material_override=w.props.leaves_in_view()
	site.prop(parent,"FawnCover",SNARE)

static func oxbows(w,parent:Node3D) -> void:
	var site=w.district.scenery
	site.prop(parent,"OxbowShore",Vector3.ZERO)
	var water:MeshInstance3D=site.prop(parent,"OxbowWater",Vector3.ZERO)
	water.material_override=preload("res://mithila/space/scenery/brook.gd").water(w.view.pigments.sunset)
	water.lod_bias=8.
	site.on_ground(parent,"OxbowStack",STACKS)
	site.on_ground(parent,"OxbowRush",RUSHES)
	var pads:=[]
	var flowers:=[]
	for place:Vector3 in LOTUS:
		var offset:=Vector3(place.x,.036,place.y)
		flowers.append(Transform3D(Basis(Vector3.UP,place.x).scaled(Vector3.ONE*place.z),offset))
		for j in 4:
			var yaw:=place.x*3.191+2.413*j
			var r:=place.z*(1.127+.113*j)
			var p:=offset+Vector3(sin(yaw),.0,cos(yaw))*r*(1.147+.274*j)
			p.y+=.0021*j
			pads.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*r),p))
	site.group(parent,"OxbowFlower",flowers)
	site.group(parent,"OxbowPad",pads)

static func build(w,parent:Node3D) -> void:
	tree(w,parent)
	oxbows(w,parent)
	var site=w.district.scenery
	site.prop(parent,"MangoStump",MANGO).material_override=ROOT.bark(w)
	site.prop(parent,"MangoLeaves",MANGO).material_override=w.props.leaves_in_view()
	site.prop(parent,"MangoBed",MANGO)
	site.prop(parent,"RishiFire",HEARTH+Vector3(2.,.0,3.11))
	var poles:MeshInstance3D=site.prop(parent,"FirePoles",HEARTH)
	var cloth:=site.material.duplicate() as ShaderMaterial
	cloth.set_shader_parameter("standard",true)
	poles.material_override=cloth
	site.prop(parent,"WoodGift",Vector3(-12.821,.0,47.88),.112)
	site.prop(parent,"WatchRetreat",WATER,-.119)
	site.prop(parent,"FordDoor",Vector3(-36.,.0,-21.))
	site.prop(parent,"MilletStore",STORAGE,.271)
	site.prop(parent,"WinterCane",Vector3(40.96,.0,16.751),-.089)
	site.prop(parent,"MilletLand",HARVEST)
	site.prop(parent,"MilletBanks",HARVEST)

static func crop(w,orchard:Node3D,pick:Vector3) -> MeshInstance3D:
	var site=w.district.scenery
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://mithila/space/scenery/mango.gdshader")
	skin.set_shader_parameter("dusk",w.view.pigments.sunset)
	site.prop(orchard,"MangoBough",Vector3.ZERO).material_override=skin
	var fruit:MeshInstance3D=site.prop(orchard,"PickedFruit",pick)
	fruit.material_override=skin
	return fruit
