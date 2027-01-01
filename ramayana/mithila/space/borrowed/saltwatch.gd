extends RefCounted

# The southbound march reaches the sea here. Between Mahendra and the
# bridge yard the eastern side of the arch stays visible across the bay.
# The incoming party, the water offering and the engineers need a wider,
# uninterrupted strand than the narrow path used in the earlier chapter.
const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const RECEPTION:=Vector3(1.137,.0,17.)
const NEW_SHELTERS:=[Vector3(-6.,.0,-3.),Vector3(5.812,.0,-3.262)]
const DYES:=[Vector3(.89,.517,.319),Vector3(.173,.618,.632)]
const SHOULDER:=[
	[-45.24,19.34,.46,1.367],[-37.639,19.382,-.714,1.079],
	[-31.684,9.779,1.697,.972],[4.184,35.798,1.361,1.243],
	[17.149,38.636,1.17,.871],[-46.112,37.646,-.611,1.38]]
const PALMS:=[
	[-39.687,28.151,1.978,1.767],[-37.713,25.366,-1.691,1.329],
	[-27.191,25.646,-.28,.983],[-28.634,39.492,3.113,1.344],
	[-26.971,37.863,-1.44,1.102],[-2.329,39.139,.33,1.461],
	[-.173,40.233,1.91,.934],[8.718,31.284,.513,1.083],
	[16.414,29.679,-.536,1.491],[19.731,17.241,-1.484,1.316],
	[18.191,9.432,.636,1.271],[-26.236,14.76,-1.441,1.17]]
const OFFSHORE:=[
	[-7.71,54.8,.358,1.981],[-35.46,47.39,.122,.823],[-54.21,49.48,.7,1.131],
	[11.31,62.63,-1.349,2.407],[-63.66,77.318,-.372,1.776],[-23.163,59.738,-1.417,.811],
	[-42.87,43.14,.3,.606],[-27.63,76.941,1.041,.731],[25.12,49.654,-1.343,1.26]]
const DEBRIS:=[
	[-32.184,39.933,.387,.834],[-24.862,41.046,-.529,.616],
	[-6.184,41.171,.763,.753],[-2.829,32.187,1.939,.784],
	[2.391,40.731,-1.134,1.394],[9.542,37.183,1.341,.884]]
const SHELLS:=[
	[-22.683,39.868,-.247,1.147],[-17.642,39.367,.26,.823],
	[-14.181,39.528,-.379,.896],[-9.97,40.037,.197,1.134]]
const BELLS:=[[-30.957,33.186,-.414,1.],[22.587,19.061,.619,.826]]
const TENTS:=[
	[-31.167,26.114,1.269,.956],[-31.877,19.666,1.681,1.139],
	[15.891,33.674,-1.417,1.081],[22.139,26.137,-1.116,.853]]

static func reserve(clearings:Array) -> void:
	# Eliminate only the random woodland within camping and survey plots.
	for row:Array in SHOULDER+PALMS+BELLS+TENTS:
		var r:float=4.828*row[3]
		clearings.append(Rect2(row[0]-r,row[1]-r,r*2.,r*2.))
	clearings.append(Rect2(-29.4,28.3,28.4,14.1))
	clearings.append(Rect2(-8.3,10.,18.61,7.3))

static func landscape(data:Dictionary) -> void:
	data.open_coast=true
	data.water[0][1]=82.
	data.items=data.items.filter(func(item):
		if item[2]>41.8:return false
		return item[2]<33.7 or item[0] not in ["Bed","Grass","Pad","Rushes"])
	data.solids.append([.0,72.,110.,20.,.15])
	for row:Array in SHOULDER:
		data.solids.append([row[0],row[1],7.72*row[3],5.813*row[3],5.42*row[3]])
	for row:Array in PALMS:
		data.solids.append([row[0],row[1],.53*row[3],.53*row[3],4.48*row[3]])
	for row:Array in BELLS+TENTS:
		data.solids.append([row[0],row[1],3.912*row[3],3.921*row[3],2.681*row[3]])

static func contact() -> ShaderMaterial:
	var shade:=ShaderMaterial.new()
	shade.shader=FORT.CONTACT
	shade.set_shader_parameter("edge",42.)
	return shade

static func awning_ink(scenery,i:int) -> ShaderMaterial:
	var ink:=FORT.finish(scenery,Color("9c3127"),false)
	ink.set_shader_parameter("cloth_tint",DYES[i])
	return ink

static func batch(scenery,root:Node3D,name:String,rows:Array,shade:ShaderMaterial,ink:ShaderMaterial=null) -> void:
	var poses:Array[Transform3D]=[]
	for row:Array in rows:
		var basis:=Basis(Vector3.UP,row[2]).scaled(Vector3.ONE*row[3])
		poses.append(Transform3D(basis,Vector3(row[0],.0,row[1])))
	# The west and east palm stands are outside one another's view in
	# conversation. Allow the renderer to cull whole stands and shadows.
	var per_draw:=4 if name in ["SeaPalm","WindTor"] else poses.size()
	for i in range(0,poses.size(),per_draw):
		var group:=poses.slice(i,i+per_draw)
		var parts:=scenery.group(root,name,group) as MultiMeshInstance3D
		if ink:parts.material_override=ink
		if name=="Skerry":parts.layers|=4
		if shade:
			var penumbra:=scenery.group(root,name+"Shade",group) as MultiMeshInstance3D
			penumbra.extra_cull_margin=9.
			penumbra.material_override=shade

static func coast(scenery,parent:Node3D,ground:ShaderMaterial) -> Node3D:
	var root:=Node3D.new()
	root.name="SaltWatch"
	parent.add_child(root)
	scenery.prop(root,"SaltApron",Vector3.ZERO).material_override=ground
	var arch:=scenery.prop(root,"TideArch",Vector3(-41.3,.0,65.48),-.32) as MeshInstance3D
	arch.layers|=4
	var mantle:MeshInstance3D=scenery.prop(arch,"BreakerGarden",Vector3.ZERO)
	mantle.layers|=4
	var shade:=contact()
	batch(scenery,root,"Skerry",OFFSHORE,null)
	batch(scenery,root,"SeaPalm",PALMS,shade)
	batch(scenery,root,"WindTor",SHOULDER,shade)
	batch(scenery,root,"Shingle",DEBRIS,shade)
	batch(scenery,root,"WatchShells",SHELLS,shade)
	batch(scenery,root,"WatchBell",BELLS,shade,FORT.finish(scenery,Color("b24529"),false))
	for i in 2:
		batch(scenery,root,"WatchAwning",[TENTS[i],TENTS[i+2]],shade,awning_ink(scenery,i))
	return root

static func shelter(scenery,parent:Node3D,p:Vector3,i:int) -> Node3D:
	var roof:=scenery.prop(parent,"WatchAwning",p) as MeshInstance3D
	roof.material_override=awning_ink(scenery,i)
	var shadow:=scenery.prop(roof,"WatchAwningShade",Vector3.ZERO) as MeshInstance3D
	shadow.material_override=contact()
	shadow.extra_cull_margin=4.
	return roof

static func reception(scenery,parent:Node3D) -> void:
	for i in 2:shelter(scenery,parent,RECEPTION+NEW_SHELTERS[i],i)

static func plans(scenery,parent:Node3D) -> void:
	var rows:=[[-12.464,41.063,-2.661,1.],[-19.786,33.214,.731,.871]]
	batch(scenery,parent,"WatchMeasure",rows,contact(),FORT.finish(scenery,Color("b24529"),false))

static func notch(scenery,parent:Node3D,goal:Vector3) -> void:
	var p:=Vector3(goal.x,.0,goal.z)
	scenery.prop(parent,"WatchNotch",p)
	scenery.prop(parent,"WatchNotchShade",p).material_override=contact()

static func spindrift(scenery,parent:Node3D,at:Vector3) -> ShaderMaterial:
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/scenery/breaker.gdshader")
	ink.set_shader_parameter("dusk",minf(1.,1.256*float(scenery.material.get_shader_parameter("sunset"))))
	var mist:=scenery.prop(parent,"WatchMist",at) as MeshInstance3D
	mist.material_override=ink
	mist.custom_aabb=AABB(Vector3(-2.392,-.11,-2.392),Vector3(4.784,1.111,4.784))
	return ink
