extends RefCounted

const BARK=preload("res://mithila/space/dandaka/roost.gd")
const BROOK=preload("res://mithila/space/scenery/brook.gd")
const GAP:=Vector3(10.,.0,44.)
const TREES:=[
	# Position on the scarp, heading and scale. Frame the clear sky above Kabandha.
	Vector4(-18.11,17.34,.671,.864),Vector4(-7.14,18.316,.089,1.038),
	Vector4(-2.236,19.009,.576,1.214),Vector4(13.287,19.11,-2.44,1.261),
	Vector4(19.039,22.13,-1.617,.781),Vector4(18.792,33.566,-2.388,1.042),
	Vector4(-13.91,32.981,1.682,.997),Vector4(-1.47,35.378,-1.793,.813)]
const OUTCROPS:=[
	Vector4(-3.012,36.66,-.34,1.289),Vector4(1.127,36.443,.517,1.43),
	Vector4(-6.43,33.431,-2.85,1.037),Vector4(-11.423,34.472,-.243,.83),
	Vector4(-3.889,21.216,-2.31,.931),Vector4(-1.623,21.172,1.857,.617),
	Vector4(5.677,19.817,-.316,.821),Vector4(12.428,20.17,2.941,.971),
	Vector4(16.872,20.739,1.99,1.183),Vector4(17.141,25.618,-1.67,1.562),
	Vector4(17.631,32.497,1.347,.947),Vector4(15.239,36.176,1.041,1.361),
	Vector4(15.871,39.281,-1.41,.854),Vector4(3.917,39.418,.931,.947)]

static func reserve(boxes:Array) -> void:
	boxes.append(Rect2(4.34,37.29,11.418,7.574))
	boxes.append(Rect2(-21.91,7.36,44.46,13.857))
	boxes.append(Rect2(-15.27,16.1,7.36,18.118))

static func landscape(layout:Dictionary) -> void:
	for side:float in [-1.,1.]:
		layout.solids.append([GAP.x+side*4.401,41.267,1.439,2.677,3.232])
	layout.solids.append([GAP.x,40.124,1.566,3.917,.981])
	# Follow the lip in six sections. The path swings west through
	# the gap between the cascade's plunge pool and its lower rocks.
	for box:Array in [[-19.93,12.58,4.47,8.49,6.311],[-13.873,13.41,7.84,10.138,7.12],
		[-4.031,13.764,12.059,9.094,8.998],[5.31,14.71,6.76,10.431,6.46],
		[13.324,13.524,9.471,10.167,8.124],[20.046,15.264,4.124,10.691,5.234],
		[-12.17,32.359,4.026,2.164,1.371]]:
		layout.solids.append(box)
	for tree:Vector4 in TREES:
		layout.solids.append([tree.x,tree.y,1.47*tree.w,1.521*tree.w,6.41*tree.w])
	for rock:Vector4 in OUTCROPS:
		layout.solids.append([rock.x,rock.y,1.627*rock.w,1.631*rock.w,.91*rock.w])

static func build(w,parent:Node3D) -> void:
	var site=w.district.scenery
	site.prop(parent,"BriarRoots",GAP).material_override=BARK.bark(w)
	site.prop(parent,"BriarLeaves",GAP).material_override=w.props.leaves_in_view()
	site.prop(parent,"BriarStone",GAP)
	site.prop(parent,"BriarBanks",GAP)
	site.prop(parent,"RainGorge",Vector3.ZERO)
	site.on_ground(parent,"RustSlope",OUTCROPS)
	site.prop(parent,"SerpentRoots",Vector3.ZERO).material_override=BARK.bark(w)
	site.prop(parent,"SerpentLeaves",Vector3.ZERO).material_override=w.props.leaves_in_view()
	var trees:Array[Transform3D]=[]
	for tree:Vector4 in TREES:
		var basis:=Basis(Vector3.UP,tree.z).scaled(Vector3.ONE*tree.w)
		trees.append(Transform3D(basis,Vector3(tree.x,.0,tree.y)))
	site.group(parent,"RavineRib",trees).material_override=BARK.bark(w)
	site.group(parent,"RavineRibLeaves",trees).material_override=w.props.leaves_in_view()
	site.prop(parent,"FaultBanks",Vector3.ZERO)
	site.prop(parent,"FaultBrook",Vector3.ZERO).material_override=BROOK.water(w.view.pigments.sunset)
	var drop:=ShaderMaterial.new()
	drop.shader=preload("res://mithila/space/scenery/cascade.gdshader")
	drop.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	drop.set_shader_parameter("grain",w.district.ground.get_shader_parameter("courtyard"))
	drop.set_shader_parameter("evening",clampf(w.view.pigments.sunset*1.256,.0,1.))
	site.prop(parent,"FaultSpray",Vector3.ZERO).material_override=drop

static func bough(w,stage:Node3D,at:Vector3,side:float) -> Node3D:
	# Both parts move about the original pivot, independent of wind on the leaves.
	var site=w.district.scenery
	var key:="WestBriar" if side<.0 else "EastBriar"
	var arm:MeshInstance3D=site.prop(stage,key,at)
	arm.material_override=BARK.bark(w)
	site.prop(arm,key+"Leaves",Vector3.ZERO).material_override=w.props.leaves_in_view()
	return arm

static func clearance(traveller:Vector3,pivot:Vector3) -> float:
	# A shoulder near the hinge lifts the branch higher than a shoulder
	# at its flexible tip. Let it fall after both travellers clear the fork.
	var along:=absf(traveller.z-pivot.z)
	var near_root:=1.-smoothstep(.424,1.41,absf(traveller.x-pivot.x))
	return (.741+.795*near_root)*(1.-smoothstep(.406,.841,along))

static func fall_site(x:float) -> Vector3:
	return Vector3(.483,.0,32.745) if x<6. else Vector3(13.59,.0,33.137)

static func fallen(w,piece:Node3D) -> void:
	# Keep the fallen timber beside the rush and the retreat lanes.
	piece.position=fall_site(piece.position.x)
	var site=w.district.scenery
	site.prop(piece,"FallenSprig",Vector3.ZERO).material_override=BARK.bark(w)
	site.prop(piece,"FallenSprigLeaves",Vector3.ZERO).material_override=w.props.leaves_in_view()
