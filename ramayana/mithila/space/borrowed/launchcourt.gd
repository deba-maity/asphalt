extends RefCounted

# This is the departure garden in Lanka. The same ship lands on the ridge
# later. Keep the ground-level Vatsa layout unchanged outside this courtyard.
const FLY=preload("res://mithila/space/borrowed/pushpaka.gd")
const POOL=preload("res://mithila/space/scenery/hamsa.gdshader")
const LOT:=Rect2(-18.1,-34.77,36.2,40.615)
const WELLS:=[-9.128,-20.594]
const TRACK:=6.987
const SHIP:=Vector3(.0,FLY.DECK_HEIGHT,-20.)

static func reserve(layout:Dictionary) -> void:
	layout.items=layout.items.filter(func(row):return not LOT.has_point(Vector2(row[1],row[2])))
	layout.solids=layout.solids.filter(func(row):return row[2]>80. or not LOT.has_point(Vector2(row[0],row[1])))
	# The direct invitation uses its own movement bounds. Place solid
	# outlines beyond them for the orbital camera and route restores.
	for sign_x:float in [-1.,1.]:
		for z:float in WELLS:layout.solids.append([sign_x*TRACK,z,2.494,8.346,.479])
		layout.solids.append([sign_x*13.72,-13.846,4.06,33.522,5.5])
	layout.solids.append([.0,3.671,21.9,3.704,5.4])
	layout.solids.append([.0,-31.257,22.16,3.832,5.4])

static func pose(x:float,z:float,yaw:=.0,size:=1.) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),Vector3(x,.0,z))

static func court(scenery,root:Node3D,canopy:ShaderMaterial) -> void:
	var curtains:=[]
	var towers:=[]
	var skyline:=[]
	var galleries:=[]
	var trees:=[]
	var lamps:=[]
	var ponds:=[]
	for side:int in [-1,1]:
		var arcades:=[]
		var wings:=[]
		var cloth:=[]
		for j in 6:
			var at:=pose(13.72*side,-27.796+5.58*j,-side*PI*.5)
			at.origin.y=-.032
			arcades.append(at)
			if j%3!=0:cloth.append(at.translated_local(Vector3.BACK*1.873))
			if j%3!=2:
				curtains.append(at.translated_local(Vector3(1.292*side,3.383,-.431)))
			if j!=2:galleries.append(pose(16.93*side,-25.72+5.97*j,-side*PI*.5,.757))
		for j in 2:
			var rear:=pose(side*(5.71+5.58*j),-31.257)
			var near:=pose(side*(5.71+5.58*j),3.671,PI)
			wings.append_array([rear,near])
			cloth.append(rear.translated_local(Vector3.BACK*1.873))
			cloth.append(near.translated_local(Vector3.BACK*1.873))
			curtains.append(rear.translated_local(Vector3(-1.292*side,3.383,-.431)))
			curtains.append(near.translated_local(Vector3(1.292*side,3.383,-.431)))
			# The near and far ponds both empty towards the hull.
			ponds.append(pose(side*TRACK,WELLS[j],PI if j==1 else .0))
		# Keep each six-bay gallery in its own culling volume. The
		# board and over-shoulder views leave either side out of frame.
		var label:="West" if side<0 else "East"
		scenery.group(root,"LaunchBay",arcades).name=label+"Arcade"
		scenery.group(root,"LaunchBay",wings).name=label+"GateWings"
		scenery.group(root,"LaunchSwag",cloth).name=label+"Swags"
		towers.append(pose(14.11*side,-31.274,.12*side,.973))
		towers.append(pose(13.87*side,3.233,-.186*side,.862))
		skyline.append(pose(8.394*side,-33.012,.0,1.114 if side==1 else .883))
		skyline.append(pose(16.859*side,-15.393,-.146*side,1.159 if side==1 else 1.248))
		for j in 6:
			var z:float=[-27.04,-22.12,-16.63,-12.799,-5.601,-.16][j]+.463*sin(1.69*j+side)
			FLY.tree(trees,Vector3((10.076+.279*cos(j*1.43))*side,.0,z),3.759+.42*sin(j*1.75+side),j+side*3)
		FLY.tree(trees,Vector3(6.879*side,.0,-1.477),3.743,side*7)
		for z:float in [-26.96,-14.79,-4.112]:
			lamps.append(pose(5.94*side,z,side*.27,.897))
	scenery.group(root,"LaunchDoor",[pose(.0,-31.257),pose(.0,3.671,PI)])
	scenery.group(root,"LaunchCurtain",curtains)
	scenery.group(root,"LaunchLamp",lamps)
	var copper:=FLY.finish(scenery)
	scenery.group(root,"LankaWatch",towers).material_override=copper
	scenery.group(root,"LankaCitadel",skyline).material_override=copper
	scenery.group(root,"LankaGallery",galleries).material_override=copper
	scenery.group(root,"FruitTree",trees)
	scenery.group(root,"FruitCrown",trees).material_override=canopy
	scenery.group(root,"LaunchPool",ponds).material_override=copper
	scenery.group(root,"LaunchLotus",ponds)
	var water:=ShaderMaterial.new()
	water.shader=POOL
	water.set_shader_parameter("noise_map",scenery.material.get_shader_parameter("mineral"))
	water.set_shader_parameter("sunset",scenery.material.get_shader_parameter("sunset"))
	scenery.group(root,"LaunchJet",ponds).material_override=water

static func light(scenery,ground:ShaderMaterial) -> void:
	ground.set_shader_parameter("landing",true)
	if scenery.site_maps.has("launchcourt"):
		ground.set_shader_parameter("site_light",scenery.site_maps.launchcourt)
		ground.set_shader_parameter("site_bounds",Vector3(.0,-14.,44.))

static func retire(ground:ShaderMaterial) -> void:
	ground.set_shader_parameter("landing",false)
	ground.set_shader_parameter("site_bounds",Vector3.ZERO)
	ground.set_shader_parameter("site_light",null)
