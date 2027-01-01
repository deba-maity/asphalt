extends RefCounted

const BRANCH=preload("res://mithila/space/dandaka/roost.gd")
const WILLOW:=Vector3(-23.214,.0,-54.033)
const CROTCH:=Vector3(.0,1.346,.0)

# The uprooted roof is 6 m downstream of its timber frame. Keep both
# possible crossings, the party's walk and Venu's line of sight free.
const FRAME:=Vector3(25.,.0,39.)
const POOL:=Rect2(17.264,31.382,15.83,15.013)
const HOME:=Rect2(-37.46,-77.7,33.27,24.43)
const RACK:=Vector3(-22.381,.0,-63.378)
const STOVE:=Vector3(-31.64,.0,-56.957)
const BANKS:=[
	Vector4(25.146,29.622,.276,.954),Vector4(36.661,38.088,-1.219,1.113),
	Vector4(6.991,-33.77,-.281,1.013),Vector4(-27.941,-69.912,.373,.971),
	Vector4(-13.294,-74.383,-.241,1.22),Vector4(-36.215,-58.971,1.34,.881)]
const RUNS:=[
	Vector4(8.38,45.914,.261,1.416),Vector4(16.313,38.81,-1.361,.914),
	Vector4(33.381,47.667,-1.173,1.271),Vector4(-14.711,25.581,.516,1.343),
	Vector4(26.144,19.288,.127,1.242),Vector4(-15.777,-28.963,.311,.784),
	Vector4(8.778,-29.491,.098,.982),Vector4(-5.32,-51.691,1.261,1.124),
	Vector4(-32.479,-54.674,-1.124,.937),Vector4(-9.667,-61.161,1.452,1.146)]
const CANE:=[
	Vector4(16.124,40.12,.761,1.437),Vector4(16.741,37.89,-.446,2.083),
	Vector4(32.941,46.734,1.369,1.971),Vector4(31.466,32.411,2.433,2.711),
	Vector4(-15.173,25.033,2.11,1.671),Vector4(25.128,18.948,1.14,1.367),
	Vector4(2.891,-32.146,2.319,1.419),Vector4(-15.767,-28.991,1.184,1.776),
	Vector4(-32.667,-59.17,-1.184,2.093),Vector4(-22.659,-65.134,1.713,1.759),
	Vector4(-12.871,-63.258,2.471,1.677),Vector4(-11.589,-62.867,1.11,2.071)]

static func reserve(boxes:Array) -> void:
	boxes.append(POOL)
	boxes.append(HOME)
	# Keep the wet slope out of the grove, and open the trail from
	# the far end of the footbridge to the fallen tree.
	boxes.append(Rect2(3.44,43.91,8.11,4.02))
	boxes.append(Rect2(-20.61,-13.71,7.89,4.27))
	boxes.append(Rect2(-20.93,-47.82,2.76,2.61))
	for v:Vector4 in BANKS:
		var half:=Vector2(8.62*absf(cos(v.z))+3.84*absf(sin(v.z)),8.62*absf(sin(v.z))+3.84*absf(cos(v.z)))*v.w
		boxes.append(Rect2(Vector2(v.x,v.y)-half,2.*half))

static func bare(p:Vector2) -> bool:
	return POOL.has_point(p) or HOME.has_point(p)

static func landscape(layout:Dictionary) -> void:
	# The downstream roof and the two broken high-water posts are
	# separate from the frame and the water plane.
	layout.solids.append([21.864,45.632,3.478,1.761,.66])
	layout.solids.append([-7.946,21.19,.438,.428,1.14])
	layout.solids.append([-1.622,18.53,.447,.454,.81])
	layout.solids.append([FRAME.x,FRAME.z,5.24,3.481,2.641])
	layout.solids.append([FRAME.x+2.7,FRAME.z+1.761,2.143,.591,.817])
	layout.solids.append([FRAME.x-3.351,FRAME.z-.869,2.044,1.139,.817])
	layout.solids.append([WILLOW.x,WILLOW.z,.781,.829,3.271])
	layout.solids.append([RACK.x,RACK.z,2.98,1.081,2.097])
	layout.solids.append([STOVE.x,STOVE.z,1.47,1.994,1.04])
	for v:Vector4 in BANKS:
		for i in 4:
			var p:=Vector2(v.x,v.y)+Vector2((i-1.5)*3.881,-.711).rotated(-v.z)*v.w
			layout.solids.append([p.x,p.y,4.043*v.w,4.128*v.w,3.727*v.w])
	for v:Vector4 in RUNS:
		for side:float in [-1.,1.]:
			var p:=Vector2(v.x,v.y)+Vector2(side*1.422,.0).rotated(-v.z)*v.w
			layout.solids.append([p.x,p.y,2.715*v.w,2.171*v.w,.731*v.w])
	# Other cane stands grow on the blocked earthen ledges above.
	for i in [3,6,8,9,10,11]:
		var cane:Vector4=CANE[i]
		layout.solids.append([cane.x,cane.y,.639*cane.w,.639*cane.w,2.416*cane.w])

static func rain(dusk:float,wreckage:=false) -> ShaderMaterial:
	var wet:=ShaderMaterial.new()
	wet.shader=preload("res://mithila/space/scenery/rill.gdshader")
	wet.set_shader_parameter("swell",preload("res://mithila/space/art/kosala-water-normal.webp"))
	wet.set_shader_parameter("mud",preload("res://mithila/space/art/earth.webp"))
	wet.set_shader_parameter("late",clampf(dusk*1.256,.0,1.))
	wet.set_shader_parameter("wreckage",wreckage)
	return wet

static func build(w,root:Node3D) -> void:
	var site=w.district.scenery
	site.on_ground(root,"DrySpur",BANKS)
	site.on_ground(root,"StormRun",RUNS)
	site.on_ground(root,"Bamboo",CANE)
	site.prop(root,"DrownedFrame",FRAME)
	site.prop(root,"RillVerge",FRAME)
	var pool:MeshInstance3D=site.prop(root,"RillWater",FRAME)
	pool.material_override=rain(w.view.pigments.sunset,true)
	pool.lod_bias=14.
	site.prop(root,"WillowBed",WILLOW)
	site.prop(root,"WaterWillow",WILLOW).material_override=BRANCH.bark(w)
	site.prop(root,"WaterWillowLeaves",WILLOW).material_override=w.props.leaves_in_view()
	site.prop(root,"RainRack",RACK,.127)
	site.prop(root,"CampKettle",STOVE,1.11)

static func landing(w,root:Node3D) -> MeshInstance3D:
	var site=w.district.scenery
	var fork:MeshInstance3D=site.prop(root,"WillowLimb",WILLOW+CROTCH)
	fork.material_override=BRANCH.bark(w)
	site.prop(fork,"WillowLimbLeaves",Vector3.ZERO).material_override=w.props.leaves_in_view()
	return fork

static func lifted(age:float) -> Basis:
	# The flexible fork returns over the path when the bird departs,
	# clearing the shortest walk from Mala to Sutikshna's door.
	var arc:=.467*smoothstep(.0,.39,age)
	var settle:=maxf(.0,age-.39)
	arc+=.041*sin(17.71*settle)*exp(-6.11*settle)
	return Basis(Vector3(3.027,.0,-1.977).normalized(),arc)
