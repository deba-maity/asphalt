extends RefCounted

# The landward crags leave the walking rectangle and both of Sampati's
# paths clear. Climbing routes start at (-37, 37) and face the gap between
# the two arms of this same headland.
const RIDGE:=[
	[-48.14,20.24,.366,1.334],[-37.51,13.64,-.443,1.051],
	[-21.24,11.33,.13,1.47],[-7.82,23.44,-.276,.841],
	[-6.74,36.446,-.213,1.14],[-55.45,39.235,.674,1.43]]
const PALMS:=[
	[-45.74,29.55,2.48,1.371],[-43.49,24.76,.41,1.531],
	[-39.61,19.04,-.831,1.261],[-27.78,17.55,1.22,1.473],
	[-16.1,16.19,-1.681,1.637],[-12.04,28.04,.11,1.152],
	[-43.515,40.41,-2.41,1.376],[-11.11,40.09,-.837,1.181],
	[-43.73,38.84,.38,.917],[-12.431,38.56,-2.731,.847]]
const REEFS:=[
	[-7.71,54.8,.358,1.981],[-35.46,47.39,.122,.823],[-54.21,49.48,.7,1.131],
	[11.31,62.63,-1.349,2.407],[-63.66,77.318,-.372,1.776],[-14.641,42.643,.34,.868],
	[-42.87,43.14,.3,.606],[-27.63,76.941,1.041,.731],[25.12,49.654,-1.343,1.26]]
const DEBRIS:=[
	[-40.63,39.83,.321,.749],[-33.63,40.62,-.572,.678],
	[-17.169,40.84,.887,.627],[-12.764,36.197,-1.24,.971],
	[-13.71,30.794,-1.063,.637],[-42.424,34.779,-1.618,.771],
	[-42.51,25.167,.37,1.395],[-24.52,19.13,-.42,1.177]]

static func landscape(data:Dictionary) -> void:
	data.open_coast=true
	data.water[0][1]=82.
	data.items=data.items.filter(func(item):
		if item[2]>41.8:return false
		return item[2]<33.7 or item[0] not in ["Bed","Grass","Pad","Rushes"])
	# The sea already has an unbroken blocker across the map. Cover its
	# old far bank so a resumed checkpoint can never stand on open water.
	data.solids.append([.0,72.,110.,20.,.15])
	for ridge in RIDGE:
		var size:float=ridge[3]
		data.solids.append([ridge[0],ridge[1],size*7.462,size*5.684,size*5.471])
	for palm in PALMS:
		data.solids.append([palm[0],palm[1],palm[3]*.53,palm[3]*.53,palm[3]*4.46])

static func build(props) -> void:
	var scenery=props.w.district.scenery
	var root:Node3D=props.root
	var apron:MeshInstance3D=scenery.prop(root,"SaltApron",Vector3.ZERO)
	apron.material_override=props.w.district.ground
	var arch:MeshInstance3D=scenery.prop(root,"TideArch",Vector3(-41.3,.0,65.48),-.32)
	arch.layers|=4
	var mantle:MeshInstance3D=scenery.prop(arch,"BreakerGarden",Vector3.ZERO)
	mantle.layers|=4
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	shade.set_shader_parameter("edge",42.)
	var layout:={"WindTor":RIDGE,"SeaPalm":PALMS,"Skerry":REEFS,"Shingle":DEBRIS}
	for key in layout:
		var poses:Array[Transform3D]=[]
		for row in layout[key]:
			# The waiting party has cleared this patch for the reed mat.
			if key=="Shingle" and scenery.meshes.has("SpentHearth"):
				if Vector3(row[0],.0,row[1]).distance_squared_to(HEARTH)<6.25:continue
			var basis:=Basis(Vector3.UP,row[2]).scaled(Vector3.ONE*row[3])
			poses.append(Transform3D(basis,Vector3(row[0],.0,row[1])))
		var batch:MultiMeshInstance3D=scenery.group(root,key,poses)
		if key=="Skerry":batch.layers|=4
		if key in ["WindTor","SeaPalm","Shingle"]:
			var penumbra:MultiMeshInstance3D=scenery.group(root,key+"Shade",poses)
			penumbra.extra_cull_margin=9.
			penumbra.material_override=shade

# Angada and Jambavan wait at the foot of the original climb. The landside
# camera looks through their shoulders. The middle is left entirely open for
# Hanuman's descent and for the handover of Sita's crest.
const SAND_POCKETS:=[
	[-44.679,36.424,-.792,.811],[-43.411,32.386,.44,.869],[-38.283,40.729,.18,.614],
	[-32.584,40.194,-2.841,.919],[-31.53,37.46,1.978,1.251],[-39.16,32.91,.514,1.326]]
const WRACK:=[
	[-40.336,40.773,-.187,.553],[-37.461,41.418,.41,.643],[-35.137,41.626,-2.817,.717],
	[-36.673,39.437,.147,.651],[-33.641,36.517,-.73,.774],[-38.778,34.331,.837,.613]]
const HEARTH:=Vector3(-41.174,.0,36.213)

static func watch(props) -> void:
	var scenery=props.w.district.scenery
	var root:Node3D=props.root
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	shade.set_shader_parameter("edge",42.)
	var place:=Vector3(-34.511,.0,38.644)
	var mast:MeshInstance3D=scenery.prop(root,"WindStandard",place,2.855)
	var cloth:MeshInstance3D=scenery.prop(mast,"SearchPennon",Vector3.ZERO)
	var wind:=ShaderMaterial.new()
	wind.shader=preload("res://mithila/space/scenery/pennon.gdshader")
	wind.set_shader_parameter("silk",scenery.material.get_shader_parameter("weave"))
	wind.set_shader_parameter("sunset",props.w.view.pigments.sunset)
	cloth.material_override=wind
	cloth.extra_cull_margin=.413
	var hearth:MeshInstance3D=scenery.prop(root,"SpentHearth",HEARTH,1.927)
	for item:MeshInstance3D in [mast,hearth]:
		var penumbra:MeshInstance3D=scenery.prop(item,str(item.name)+"Shade",Vector3.ZERO)
		penumbra.material_override=shade
		penumbra.extra_cull_margin=4.
	var pockets:Array[Transform3D]=[]
	var wrack:Array[Transform3D]=[]
	for row in SAND_POCKETS:
		var basis:=Basis(Vector3.UP,row[2]).scaled(Vector3.ONE*row[3])
		pockets.append(Transform3D(basis,Vector3(row[0],.0,row[1])))
	for row in WRACK:
		var basis:=Basis(Vector3.UP,row[2]).scaled(Vector3.ONE*row[3])
		wrack.append(Transform3D(basis,Vector3(row[0],.0,row[1])))
	scenery.group(root,"SeaDrift",pockets).material_override=props.w.district.ground
	scenery.group(root,"SeaDriftTops",pockets)
	scenery.group(root,"WrackLine",wrack)
	scenery.group(root,"WrackLineShade",wrack).material_override=shade
