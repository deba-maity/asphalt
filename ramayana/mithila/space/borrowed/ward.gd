extends RefCounted

# Buildings in the neighbourhood at the foot of the walls. The same roof,
# shutter, bracket and balcony details frame the public assembly afterwards.
const WALL=preload("res://mithila/space/borrowed/fortress.gd")

static func row(scenery,parent:Node3D,n:int,start:Vector3,angle:float,seed:float,ink:ShaderMaterial,shade:ShaderMaterial) -> void:
	var herbs:=[]
	var roofs:=[]
	var porches:=[]
	var upper:=[]
	var lower:=[]
	var basis:=Basis(Vector3.UP,angle)
	for j in n:
		var h:=1.+.089*sin(j*2.417+seed)
		var p:=start+basis.x*(6.491*j)
		var body:=Transform3D(basis.scaled(Vector3(1.,h,1.)),p)
		if (j+floori(seed))%2==0:upper.append(body)
		else:lower.append(body)
		# Keep the two sign-bearing workshops, the arch returns and the
		# end houses facing the adjoining street clear of new fittings.
		if (n==2 and absf(p.x)>13.) or (absf(p.x)<14. and p.z< -19. and n>2):continue
		if (j+floori(seed))%2==0:
			if (j+roundi(seed*5.))%3!=0:roofs.append(body)
			if (j+floori(seed*4.))%3!=1:herbs.append(body)
		elif (j+roundi(seed*2.))%3!=0:porches.append(body)
		else:herbs.append(body)
	if not porches.is_empty():scenery.group(parent,"WardPorch",porches).material_override=ink
	if not herbs.is_empty():scenery.group(parent,"WardHerbs",herbs).material_override=ink
	if not roofs.is_empty():scenery.group(parent,"WardCanopy",roofs).material_override=ink
	scenery.group(parent,"WardBalcony",upper).material_override=ink
	scenery.group(parent,"WardHouse",lower).material_override=ink
	var contact:MultiMeshInstance3D=scenery.group(parent,"WardHouseShade",upper+lower)
	contact.extra_cull_margin=2.1
	contact.material_override=shade

static func paving(scenery,label:String,centre:Vector3) -> void:
	if scenery.street_floor==null or not scenery.site_maps.has(label):return
	var mat:ShaderMaterial=scenery.street_floor
	mat.set_shader_parameter("site_light",scenery.site_maps[label])
	mat.set_shader_parameter("site_bounds",Vector3(centre.x,centre.z,64.))
	mat.set_shader_parameter("lower_square",true)


static func enclose(scenery,parent:Node3D,centre:Vector3,front:float,back:float,ink:ShaderMaterial) -> void:
	# Keep the archways open. A second, offset gallery can be seen
	# through them from ground height and around the angled roofs.
	var galleries:=[]
	var towers:=[]
	var gates:=[]
	var square:=front>0.
	var trees:=[]
	for side:float in [-1.,1.]:
		# On the neutral side of the workrooms, away from both family
		# routes. At the procession keep trunks outside the lamp rows.
		if square:
			trees.append(Transform3D(Basis(Vector3.UP,side*1.19),centre+Vector3(10.34*side,.0,back+7.3)))
			trees.append(Transform3D(Basis(Vector3.UP,-side*.83),centre+Vector3(10.12*side,.0,front-8.74)))
		else:
			trees.append(Transform3D(Basis(Vector3.UP,side*.247),centre+Vector3(side*3.463,.0,-27.221)))
	for j in trees.size():
		trees[j]=trees[j].scaled_local(Vector3(.918,.95+.167*sin(j*1.733),.918))
	scenery.group(parent,"WardPalm",trees).material_override=ink
	for edge:float in ([back,front] if square else [back]):
		var facing:=PI if edge>0. else .0
		var pose:=Transform3D(Basis(Vector3.UP,facing),centre+Vector3.BACK*edge)
		gates.append(pose)
		var gap:=11.863
		galleries.append(pose.translated_local(Vector3(-1.617,.0,-10.481)))
		for side:float in [-1.,1.]:
			if edge>0.:galleries.append(pose.translated_local(Vector3(side*gap,.0,-.931)))
			var setback:=8.636+1.821*side
			var base:=pose*Transform3D(Basis(Vector3.UP,side*.146),Vector3(side*9.37,.0,-setback))
			var height:=.813+.174*sin(side*3.891+edge)
			towers.append(base.scaled_local(Vector3(.924,height,.924)))
	for side:float in [-1.,1.]:
		var wing:=[]
		var offset:=24.39 if square else 19.43
		var across:=Transform3D(Basis(Vector3.UP,-side*PI*.5),centre+Vector3(side*offset,.0,-.213))
		for j in range(-2,3):
			var place:=across.translated_local(Vector3(float(j)*11.883,.0,-.7*absf(j)))
			wing.append(place.scaled_local(Vector3(1.,1.326+.277*cos(2.46*j+side),1.)))
		scenery.group(parent,"TileCloister",wing).material_override=ink
		for j in range(-1,2):
			var height:=.864+.24*cos(j*1.18+side*2.31)
			towers.append(across.translated_local(Vector3(j*17.316,.0,-6.96)).scaled_local(Vector3(1.,height,1.)))
	for gate in gates:
		scenery.group(parent,"SquareGate",[gate]).material_override=ink
	scenery.group(parent,"TileCloister",galleries).material_override=ink
	scenery.group(parent,"HarbourTower",towers).material_override=ink


static func alley(parent:Node3D,well:Vector3,beam:Vector3,dyer:Vector3,copper:Vector3) -> MeshInstance3D:
	var scenery=parent.get_meta("location_scenery")
	var ink:=WALL.finish(scenery,Color("943727"),false)
	var shade:=ShaderMaterial.new()
	shade.shader=WALL.CONTACT
	for side:float in [-1.,1.]:
		var shop:=dyer if side<.0 else copper
		var z:=-23.131 if side>.0 else -3.658
		row(scenery,parent,4,Vector3(13.921*side,.0,z),-side*PI*.5,1.39+side*.649,ink,shade)
		scenery.prop(parent,"WardShop",shop).material_override=ink
		scenery.prop(parent,"WardDye" if side<.0 else "WardCopper",shop).material_override=ink
		scenery.prop(parent,"WardShopShade",shop).material_override=shade
		var debris:=beam+Vector3(side*7.31,.0,.0)
		scenery.prop(parent,"WardRubble",debris,.0 if side>.0 else PI).material_override=ink
		var under:MeshInstance3D=scenery.prop(parent,"WardWellShade",debris)
		under.scale=Vector3(1.691,.5,1.)
		under.material_override=shade
	scenery.prop(parent,"WardWell",well).material_override=ink
	scenery.prop(parent,"WardWellShade",well).material_override=shade
	var lintel:MeshInstance3D=scenery.prop(parent,"WardBeam",beam+Vector3.UP*.256)
	lintel.material_override=ink
	var cast:MeshInstance3D=scenery.prop(lintel,"WardBeamShade",Vector3.ZERO)
	cast.extra_cull_margin=2.3
	cast.material_override=shade
	paving(scenery,"lower-street",Vector3.FORWARD*11.)
	enclose(scenery,parent,Vector3.ZERO,.0,13.371,ink)
	return lintel

static func assembly(parent:Node3D,centre:Vector3,wide:bool) -> void:
	var scenery=parent.get_meta("location_scenery")
	var ink:=WALL.finish(scenery,Color("943727"),false)
	var shade:=ShaderMaterial.new()
	shade.shader=WALL.CONTACT
	# Remain outside the procession, including the camera's lateral offset.
	var extent:=18.934 if wide else 16.229
	var count:=6 if wide else 4
	paving(scenery,"lower-procession" if wide else "lower-assembly",centre+Vector3.BACK*(4. if wide else .0))
	enclose(scenery,parent,centre,32.846 if wide else 21.371,-21.71 if wide else -15.371,ink)
	for side:float in [-1.,1.]:
		var front:=centre+Vector3(extent*side,.0,3.51-side*3.2455*(count-1))
		row(scenery,parent,count,front,-side*PI*.5,.12+1.05*side,ink,shade)
		var back:=centre+Vector3(side*12.967,.0,-21.71 if wide else -15.371)
		row(scenery,parent,2,back-Vector3.RIGHT*3.2455,.0,.72+2.51*side,ink,shade)
