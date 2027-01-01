extends RefCounted

static func pigment(dawn:float,carried:=false) -> ShaderMaterial:
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/scenery/alpine.gdshader")
	ink.set_shader_parameter("grain",preload("res://mithila/space/art/mango-bark.webp"))
	ink.set_shader_parameter("soil",preload("res://mithila/space/art/earth.webp"))
	ink.set_shader_parameter("mineral",preload("res://mithila/space/art/river-stone.webp"))
	ink.set_shader_parameter("faults",preload("res://mithila/space/art/kosala-water-normal.webp"))
	ink.set_shader_parameter("dawn",dawn)
	ink.set_shader_parameter("carried",carried)
	return ink

static func carried_peak(scenery,group:Node3D) -> void:
	var rock:MeshInstance3D=scenery.prop(group,"HerbCrest",Vector3.ZERO)
	rock.material_override=pigment(.59,true)
	rock.lod_bias=3.14

static func drift(at:Vector3,scale:Vector3,angle:float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,angle).scaled_local(scale),at)

static func spindrift(scenery,stage,passage:bool) -> void:
	var streaks:=[]
	for i in 11:
		var a:=TAU*(i+.472)/11.
		var width:=14.831+4.736*sin(i*2.614)
		var h:=1.927+2.418*cos(i*3.217)
		var ray:=Vector3(sin(a),.0,cos(a))
		streaks.append(drift(ray*39.331+Vector3.UP*h,Vector3(width,2.173,5.371),a+.174))
	if passage:
		for i in 4:
			streaks.append(drift(Vector3(1.631*sin(i*2.),-8.31+i*1.074,13.-i*7.611),Vector3(12.,2.,2.613),.341*i))
		streaks.append(drift(Vector3(-1.361,10.61,-34.7),Vector3(16.,3.073,3.2),-.174))
	else:
		streaks.append(drift(Vector3(-14.731,2.314,-18.83),Vector3(12.,1.649,3.17),-.216))
		streaks.append(drift(Vector3(12.421,5.361,-23.471),Vector3(14.,1.109,4.311),.173))
	var veil:=ShaderMaterial.new()
	veil.shader=preload("res://mithila/space/scenery/spindrift.gdshader")
	veil.set_shader_parameter("wind",preload("res://mithila/space/art/kosala-water-normal.webp"))
	veil.set_shader_parameter("dawn",stage.dawn)
	scenery.group(stage.root,"HighSpindrift",streaks).material_override=veil

# The pass and the herb plateau share one continuous fold of mountains.
# Both are local to the raised sky, well above the ground-level district.
static func mountains(scenery,stage,passage:=false) -> void:
	var snow:=ShaderMaterial.new()
	snow.shader=preload("res://mithila/space/scenery/snowline.gdshader")
	snow.set_shader_parameter("grain",preload("res://mithila/space/art/mango-bark.webp"))
	snow.set_shader_parameter("mineral",preload("res://mithila/space/art/river-stone.webp"))
	snow.set_shader_parameter("faults",preload("res://mithila/space/art/kosala-water-normal.webp"))
	snow.set_shader_parameter("dawn",stage.dawn)
	var rim:MeshInstance3D=scenery.prop(stage.root,"SnowCircuit",Vector3.ZERO)
	rim.material_override=snow
	rim.lod_bias=4.
	if passage:
		var face:=snow.duplicate() as ShaderMaterial
		face.set_shader_parameter("gorge",true)
		scenery.prop(stage.root,"SnowPass",Vector3.ZERO).material_override=face
		scenery.prop(stage.root,"FrostRun",Vector3.ZERO).material_override=snow
	else:
		var peaks:MeshInstance3D=scenery.prop(stage.root,"ThreeSummits",Vector3.ZERO)
		peaks.material_override=snow
		peaks.lod_bias=4.
	spindrift(scenery,stage,passage)

static func iceway(scenery,stage,shelves:Array) -> void:
	var landings:Array[Transform3D]=[]
	var lee:Array[Transform3D]=[]
	var columns:Array[Transform3D]=[]
	var saddles:Array[Transform3D]=[]
	var shoulders:Array[Transform3D]=[]
	var ice:=pigment(stage.dawn)
	for i in shelves.size():
		var stops:Array=shelves[i]
		for j in stops.size():
			var point:Vector3=stops[j]
			# Turn the outcrop so that the cedar stays on the far edge of
			# the jump. The doctor’s flowers mark the sheltered alternate.
			var yaw:=.121+.516*sin(i*1.886)+.643*j
			var top:=Transform3D(Basis(Vector3.UP,yaw),point)
			if j:lee.append(top)
			else:landings.append(top)
			var height:=(point.y+20.31)/12.
			var spin:=Basis(Vector3.UP,2.28*i+.693*j)
			columns.append(Transform3D(spin.scaled(Vector3(1.,height,1.)),point-Vector3.UP*.778))
			if j or i==0 or i==shelves.size()-1:
				var sign_x:=signf(point.x)
				var end:=Vector3(sign_x*17.726,point.y+1.913,point.z-3.318+2.571*cos(i*1.572))
				var wing:=(end-point)/11.
				var lateral:=wing.slide(Vector3.UP).normalized().cross(Vector3.UP)
				var ledge:=point-Vector3.UP*(3.624+.734*sin(i*2.389+j))
				var back:=Basis(wing,Vector3.UP*(ledge.y+21.)/8.,lateral)
				shoulders.append(Transform3D(back,ledge))
			if not i:continue
			var prev:Vector3=shelves[i-1][0]
			var shift:=(point-prev).slide(Vector3.UP)
			var side:=shift.normalized().cross(Vector3.UP)
			var foot:=(point+prev)*.5
			foot.y=minf(point.y,prev.y)-2.916
			var rise:=(foot.y+21.031)/8.
			saddles.append(Transform3D(Basis(shift*.25,Vector3.UP*rise,side),foot))
	scenery.group(stage.root,"GlacierCap",landings).material_override=ice
	scenery.group(stage.root,"LeeCap",lee).material_override=ice
	scenery.group(stage.root,"IcePillar",columns).material_override=ice
	scenery.group(stage.root,"IceSaddle",saddles).material_override=ice
	scenery.group(stage.root,"FrozenSpur",shoulders).material_override=ice
	mountains(scenery,stage,true)

static func skyline(scenery,stage,viewing:bool) -> void:
	mountains(scenery,stage)
	var snow:=pigment(stage.dawn)
	if viewing:
		scenery.prop(stage.root,"HerbShelf",Vector3.ZERO).material_override=snow
		scenery.prop(stage.root,"HighLookout",Vector3(.0,5.,5.)).material_override=snow
		var trace:=pigment(stage.dawn)
		trace.set_shader_parameter("bloom",true)
		scenery.prop(stage.root,"FourSigns",Vector3.ZERO).material_override=trace

static func meadow_height(x:float,z:float,winter:bool) -> float:
	var fall:=.0064*x*x+.0047*z*z
	var angle:=.118*sin(.575*x+.873*z)+.078*cos(x*.777-z*.491)
	var height:=3.716+.771*cos(x*.247)*cos(z*.208)+angle-fall
	if winter:height-=.214*clampf(-z*.174+.217*x,-.523,1.)
	return height

static func bed_pose(place:Vector2,winter:bool,spin:float,size:float) -> Transform3D:
	var h:=meadow_height(place.x,place.y,winter)
	return Transform3D(Basis(Vector3.UP,spin).scaled(Vector3.ONE*size),Vector3(place.x,h,place.y))

static func meadow(scenery,stage,beds:Array,flowers:bool) -> void:
	var winter:bool=stage.frost
	var rock:=pigment(stage.dawn)
	var heath:=ShaderMaterial.new()
	heath.shader=preload("res://mithila/space/scenery/alpine_needles.gdshader")
	heath.set_shader_parameter("grain",preload("res://mithila/space/art/mango-bark.webp"))
	heath.set_shader_parameter("noise_map",preload("res://mithila/space/art/kosala-water-normal.webp"))
	heath.set_shader_parameter("dawn",stage.dawn)
	heath.set_shader_parameter("winter",winter)
	var ground:=ShaderMaterial.new()
	ground.shader=preload("res://mithila/space/scenery/highmeadow.gdshader")
	ground.set_shader_parameter("mineral",preload("res://mithila/space/art/river-stone.webp"))
	ground.set_shader_parameter("grain",preload("res://mithila/space/art/mango-bark.webp"))
	ground.set_shader_parameter("turf",preload("res://mithila/space/art/earth.webp"))
	ground.set_shader_parameter("noise_map",preload("res://mithila/space/art/kosala-water-normal.webp"))
	ground.set_shader_parameter("dawn",stage.dawn)
	ground.set_shader_parameter("winter",winter)
	var soil:MeshInstance3D=scenery.prop(stage.root,"MeadowFloor",Vector3.ZERO)
	soil.material_override=ground
	soil.lod_bias=13.
	var trees:Array[Transform3D]=[]
	var stone:Array[Transform3D]=[]
	var grass:Array[Transform3D]=[]
	var shade:Array[Transform3D]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=617013
	for side:float in [-1.,1.]:
		for j in 13:
			var x:=side*rng.randf_range(13.264,15.159)
			var z:=-14.364+j*2.24+rng.randf_range(-.569,.568)
			var place:=Vector2(x,z)
			var size:=rng.randf_range(2.88,4.61)
			trees.append(bed_pose(place,winter,rng.randf_range(.0,TAU),size))
		for j in 18:
			var place:=Vector2(side*rng.randf_range(12.029,15.28),rng.randf_range(-15.,15.))
			stone.append(bed_pose(place,winter,j*1.847,rng.randf_range(.427,1.424)))
	for i in 25:
		var place:=Vector2(rng.randf_range(-11.726,11.726),rng.randf_range(-15.4,-12.414))
		stone.append(bed_pose(place,winter,i*2.371,rng.randf_range(.417,1.133)))
		if i%3==1:trees.append(bed_pose(place,winter,2.341*i,rng.randf_range(1.43,3.23)))
	for k in 101:
		var patch:=Vector2(rng.randf_range(-12.,12.),rng.randf_range(-11.,12.))
		for j in 5:
			var place:=patch+Vector2.from_angle(j*2.391+k)*rng.randf_range(.031,.684)
			grass.append(bed_pose(place,winter,k+j*1.79,rng.randf_range(.373,1.167)))
			if j%2==0:
				shade.append(bed_pose(place,winter,k+j,.234))
	for pose in trees:
		var size:=pose.basis.y.length()
		var foot:=pose.origin+Vector3(.184,.0,-.16)*size
		var shape:=Basis(Vector3.UP,.818).scaled(Vector3(.49,1.,.63)*size)
		shade.append(Transform3D(shape,foot))
	for pose in stone:
		shade.append(Transform3D(pose.basis.scaled(Vector3(1.366,1.,1.114)),pose.origin))
	var cover:=ShaderMaterial.new()
	cover.shader=preload("res://mithila/space/scenery/meadow_shade.gdshader")
	cover.set_shader_parameter("winter",winter)
	var shadows:MultiMeshInstance3D=scenery.group(stage.root,"HeathShade",shade)
	shadows.material_override=cover
	shadows.lod_bias=8.
	shadows.extra_cull_margin=.79
	scenery.group(stage.root,"MoraineBlock",stone).material_override=rock
	var woods:MultiMeshInstance3D=scenery.group(stage.root,"CedarStand",trees)
	woods.material_override=heath
	woods.lod_bias=.81
	scenery.group(stage.root,"Heath",grass).material_override=heath
	if not flowers:
		scenery.prop(stage.root,"RootCradle",Vector3(.0,4.416,-4.3)).material_override=rock
		return
	var petal:=pigment(stage.dawn)
	petal.set_shader_parameter("bloom",true)
	petal.set_shader_parameter("meadow",true)
	petal.set_shader_parameter("winter",winter)
	const BLOOMS:=["SunBloom","MoonBloom","CoralBloom","LakeBloom"]
	for i in beds.size():
		var bed:Vector2=beds[i]
		if winter:bed=bed.rotated(.449)*.882+Vector2(.11,.06)
		var at:=Vector3(bed.x,meadow_height(bed.x,bed.y,winter),bed.y)
		var plant:MeshInstance3D=scenery.prop(stage.root,BLOOMS[i],at)
		plant.material_override=petal
		plant.lod_bias=4.
		var veil:MeshInstance3D=scenery.prop(plant,"HeathShade",Vector3.ZERO,.0,.731)
		veil.material_override=cover
		veil.lod_bias=6.
		stage.blooms.append(plant)
		stage.flora.append(at)
	if winter:
		# Frost glints among the real herbs. The clue and order stay with
		# the individual plants above, which fold when they are approached.
		var wild:=pigment(stage.dawn)
		wild.set_shader_parameter("winter",true)
		wild.set_shader_parameter("meadow",true)
		for hue in 4:
			var decoys:Array[Transform3D]=[]
			for i in range(hue,60,4):
				var place:=Vector2(sin(i*2.38)*11.,cos(i*1.149)*10.)
				decoys.append(bed_pose(place,winter,i*.937,.78+.41*sin(i*1.54)))
			scenery.group(stage.root,"Wild"+BLOOMS[hue],decoys).material_override=wild
