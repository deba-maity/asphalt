## Mount the court additions on the original arcade and pavilion axes.
## Keep the three-bay gate and the five-bay assembly on separate load paths.
extends RefCounted
const SETTING=preload("res://mithila/space/scenery/setting.gd")
const ART:="res://mithila/space/art/"
const COURT:=[
	[Vector3(0.,0.,-8.6),0.],
	[Vector3(0.,0.,10.3),PI],
	[Vector3(9.,0.,.85),-PI*.5],
	[Vector3(-9.,0.,.85),PI*.5]]
const SURFACES:={"stone":"sandstone","carving":"lotus-frieze","pierced":"lotus-screen",
	"timber":"mango-bark","mineral":"sandstone","weave":"pomegranate","tiles":"sandstone"}


static func place(at:Vector3,yaw:=.0,size:=1.) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),at)


# Roof and arcade ornaments for the original elevated pavilions. Width
# follows the four individual buildings, height follows the stone flagstaff.
const HOUSES:=[[-9.,-16.,.22,5.4],[10.,-15.,-.19,4.5],[19.,1.,-.95,4.],[-18.,9.,.79,4.65]]
const LODGES:=[[-7.6,-14.5,.14,4.3],[7.2,-15.,-.20,5.1],[-15.,-21.,.3,4.],[14.,-20.,-.3,4.3]]


static func balconies(root:Node3D,kit,sites:Array) -> void:
	var copper:=[]
	var enamel:=[]
	for i in sites.size():
		var site:Array=sites[i]
		var pose:=place(Vector3(site[0],.0,site[1]),site[2])
		pose.basis=pose.basis.scaled_local(Vector3(site[3],1.,site[3]))
		if i==1 or i==2:copper.append(pose)
		else:enamel.append(pose)
	kit.group(root,"EnamelChhatri",enamel)
	kit.group(root,"CopperChhatri",copper)


static func arcade(root:Node3D,kit,frame:Transform3D,bays:int,span:float) -> void:
	var piers:=[]
	var arches:=[]
	var banners:=[]
	# Batch each side independently so the arcade behind the camera can be culled.
	for i in range(bays+1):
		var axis:=frame.translated_local(Vector3((i-bays*.5)*span,0.,0.))
		piers.append(axis)
		if i==1 or i==bays-1:
			banners.append(axis.translated_local(Vector3(0.,0.,.919)))
		if i==bays:continue
		var bay:=axis.translated_local(Vector3(span*.5,0.,0.))
		bay.basis.x*=span/3.5
		arches.append(bay)
	kit.group(root,"VidehaCusp",arches)
	kit.group(root,"VidehaPier",piers)
	kit.group(root,"VidehaSilk",banners)


# The wedding-pavilion carries its own lotus, centred on the altar.
# Keep the original court resource intact for the bow and throne scenes.
static func wedding_paving(court:MeshInstance3D) -> void:
	var tile:=court.mesh.duplicate() as ArrayMesh
	for i in tile.get_surface_count():
		if tile.surface_get_material(i).resource_name=="inlay":
			tile.surface_remove(i)
			court.mesh=tile
			return


static func avenue(root:Node3D,kit,road_light:Texture2D) -> void:
	arcade(root,kit,place(Vector3(0.,0.,-9.)),3,3.25)
	var walls:=[]
	var towers:=[]
	# Let the traveller see the main palace on the far side of the road.
	for sign_x:float in [-1.,1.]:
		for i in range(3):
			walls.append(place(Vector3(sign_x*(8.+7.*i),-.087,-24.)))
		towers.append(place(Vector3(sign_x*4.919,-.071,-23.69),.0,.866))
		towers.append(place(Vector3(sign_x*15.318,-.123,-23.77),.0,1.238))
	kit.group(root,"VidehaWall",walls)
	kit.group(root,"VidehaPavilion",towers)
	# Fit the inner doors to the turn beyond the water, where the
	# town changes axes in groves/videha.gd.
	kit.prop(root,"RiverEntry",Vector3(.0,.0,-48.),.025)
	var road:MeshInstance3D=kit.prop(root,"StoneApproach",Vector3.ZERO)
	if road_light:
		var light:=kit.material.duplicate() as ShaderMaterial
		light.set_shader_parameter("on_causeway",true)
		light.set_shader_parameter("road_light",road_light)
		road.material_override=light
	var pair:=[]
	for side:float in [-1.,1.]:
		pair.append(place(Vector3(3.409*side,.0,-14.836),-.308*side))
	kit.group(root,"WaterElephant",pair)
	var beds:=[]
	for side:float in [-1.,1.]:
		for i in 3:
			beds.append(place(Vector3(2.933*side,.5855,-17.239-1.52*i),PI if i==1 else .0))
	kit.group(root,"GateFlowers",beds)


# The high roofs sit behind the retained foreground houses in skyline.gd.
# Arrange them in sightlines between the pavilions. The gap above the
# main throne is deliberate, leaving the central court as the high point.
static func high_roofs(root:Node3D,kit) -> void:
	var tiles:=[]
	var domes:=[]
	for row in [[-16.8,-49.2,1.068,0],[-28.7,-44.4,.828,1],[18.2,-51.7,.906,1],
			[30.68,-42.7,1.11,0],[49.8,-24.71,1.26,1],[55.13,-8.41,.726,0],
			[53.21,8.371,1.163,0],[46.2,27.13,.873,1],[23.02,49.63,1.04,0],
			[14.61,52.38,.782,1],[-17.36,51.8,1.11,1],[-28.68,46.91,.854,0],
			[-43.2,31.03,1.037,1],[-52.43,13.67,.8,0],[-51.817,-3.65,1.101,1],
			[-48.273,-20.44,.974,0]]:
		var p:=Vector3(row[0],-.617,row[1])
		var yaw:=atan2(-p.x,-p.z)+.221*sin(p.z*.743)
		var frame:=place(p,yaw,row[2])
		if row[3]==0:tiles.append(frame)
		else:domes.append(frame)
	kit.group(root,"TiledHall",tiles)
	kit.group(root,"PearlDome",domes)


static func hall(root:Node3D,kit) -> void:
	high_roofs(root,kit)
	for i in COURT.size():
		var frame:=place(COURT[i][0],COURT[i][1])
		arcade(root,kit,frame,5,3.5)
		var walls:=[]
		for bay in range(-3,4):
			walls.append(frame.translated_local(Vector3(7.*bay,0.,-14.58)))
		kit.group(root,"VidehaWall",walls)
		# Vary the silhouette across the four reverses of the same garden.
		var palace:="LotusCourt" if i==0 else ("LotusPeak" if i==1 else "LotusWing")
		var size:float=[.97,.72,.764,.886][i]
		kit.prop(root,palace,frame*Vector3(0.,.0,-16.466),COURT[i][1],size)
		var pavilions:=[]
		for end:float in [-1.,1.]:
			var site:=frame*Vector3(end*14.564,0.,-14.701)
			pavilions.append(place(site,COURT[i][1],.987+.154*end))
		kit.group(root,"VidehaPavilion",pavilions)
	var rear:=COURT[1]
	var landing:=place(rear[0],rear[1])*Vector3(0.,.0,-16.466)
	kit.prop(root,"SouthDoor",landing,rear[1],.72)
	kit.prop(root,"PeacockStep",Vector3(0.,0.,-5.8))
	var lamps:=[]
	for end:float in [-1.,1.]:
		for z:float in [-7.392,5.724,9.384]:
			lamps.append(place(Vector3(end*6.946,0.,z),end*z,.83))
		lamps.append(place(Vector3(end*1.96,.434,-6.07),.0,.794))
	kit.group(root,"CourtDiya",lamps)


static func mandapa(root:Node3D,kit) -> void:
	var twists:=[]
	var garlands:=[]
	for x:float in [-2.52,2.52]:
		for z:float in [-2.65,2.05]:
			for i in 5:
				twists.append(place(Vector3(x,.469+i*.5058,z)))
	for row in [[2.05,0.],[-2.65,PI],[-2.52,-PI*.5],[2.52,PI*.5]]:
		var side:bool=absf(row[1])==PI*.5
		var width:=4.70 if side else 5.04
		var origin:=Vector3(row[0],0.,-.30) if side else Vector3(0.,0.,row[0])
		for i in 4:
			var swag:=place(origin,row[1]).translated_local(Vector3((i-1.5)*width*.25,0.,.042))
			swag.basis.x*=width/5.04
			garlands.append(swag)
	kit.group(root,"MarigoldTwist",twists)
	kit.group(root,"FlowerSwag",garlands)
	kit.prop(root,"LotusCeiling",Vector3(0.,0.,-.3))


static func assemble(root:Node3D,cache:Dictionary,location:String,sunset:float) -> void:
	var kit:=SETTING.new()
	for path in SETTING.files_for(location):
		kit.unpack(cache[path])
	kit.material.shader=SETTING.FINISH
	# All of these textures are already resident in both original sets.
	for slot in SURFACES:
		kit.material.set_shader_parameter(slot,load(ART+SURFACES[slot]+".webp"))
	kit.material.set_shader_parameter("sunset",sunset)
	kit.material.set_shader_parameter("wedding_fire",location=="wedding")
	balconies(root,kit,LODGES if location=="road" else HOUSES)
	if location=="road":
		avenue(root,kit,cache.get(ART+"road-light.webp"))
	else:
		hall(root,kit)
		if location=="wedding":mandapa(root,kit)
