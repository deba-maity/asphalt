extends RefCounted

# Approach Atri's covered seat along the western path. Anasuya's work
# is set off to the east, clear of the silk handover in front of the door.
const DESK:=Vector3(23.079,.0,12.016)
const ANGLE:=.722
const LOOM:=Vector3(37.309,.0,21.261)
const TURN:=-.287
const SILK:=Vector3(40.612,.0,21.919)
const YARD:=-1.347
const BATH:=Vector3(38.44,.0,24.814)
const CASSIA:=[
	[44.56,19.013,-.931,1.164],[24.217,6.113,1.736,.968],
	[18.046,11.158,.119,1.171],[-28.951,29.15,.413,1.317],
	[-38.783,29.95,2.713,1.159],[-42.49,38.946,-.319,.822],
	[-12.43,28.33,.789,.826],[12.863,24.731,2.433,.947]]
const INDIGO:=[
	[43.611,22.973,-1.402,1.171],[41.956,26.083,-2.429,.992],
	[38.438,27.646,-2.992,.974],[40.61,15.491,-.641,.791],
	[35.821,11.469,-1.179,.988],[25.358,7.613,1.643,.89]]
const SNAG:=Vector3(-37.296,.0,26.451)
const LEDGES:=[
	[-40.166,25.93,.248,1.115],[-39.316,21.48,1.64,1.243],
	[-28.021,27.862,-.822,.833],[-23.89,27.632,.216,1.13],
	[-31.144,17.351,1.419,.846],[-22.16,20.297,-.388,1.03]]

static func reserve(boxes:Array) -> void:
	boxes.append(Rect2(21.083,9.037,5.627,6.192))
	boxes.append(Rect2(31.431,15.307,10.637,6.68))
	boxes.append(Rect2(31.662,21.987,10.382,4.092))
	for row:Array in CASSIA:boxes.append(Rect2(row[0]-1.,row[1]-1.,2.,2.))
	boxes.append(Rect2(SNAG.x-1.,SNAG.z-1.,2.,2.))

static func landscape(layout:Dictionary) -> void:
	# Follow the alignment of the rafters without blocking the open apron.
	for x:float in [-1.933,-.971,.0,.971,1.933]:
		var p:=DESK+Vector3(x,.0,-.26).rotated(Vector3.UP,ANGLE)
		for s:float in [-.376,.376]:
			var q:=p+Vector3(.0,.0,s).rotated(Vector3.UP,ANGLE)
			layout.solids.append([q.x,q.z,1.046,.99,2.644])
	for x:float in [-2.027,2.027]:
		var post:=DESK+Vector3(x,.0,.913).rotated(Vector3.UP,ANGLE)
		layout.solids.append([post.x,post.z,.414,.414,2.513])
	for x:float in [-2.61,-1.741,-.877,.0,.877,1.741,2.61]:
		var support:=SILK+Vector3(x,.0,.03).rotated(Vector3.UP,YARD)
		layout.solids.append([support.x,support.z,.674,.928,2.317])
	layout.solids.append([LOOM.x,LOOM.z+.144,1.727,2.017,1.632])
	layout.solids.append([BATH.x,BATH.z,1.541,.877,.721])
	layout.solids.append([SNAG.x,SNAG.z,1.791,1.652,4.652])
	for row:Array in LEDGES:
		for x:float in [-1.831,-.742,.0,.894,1.71]:
			var p:Vector2=Vector2(row[0],row[1])+Vector2(x,.0).rotated(-row[2])*row[3]
			var width:float=1.249*row[3]
			layout.solids.append([p.x,p.y,width*1.129,width*1.18,(1.536-.412*absf(x))*row[3]])
	for row:Array in CASSIA:
		layout.solids.append([row[0],row[1],1.267*row[3],1.244*row[3],4.817])
	for row:Array in INDIGO:
		for x:float in [-1.171,-.392,.392,1.171]:
			var p:Vector2=Vector2(row[0],row[1])+Vector2(x,-.091).rotated(-row[2])*row[3]
			layout.solids.append([p.x,p.y,.774*row[3],.612*row[3],.827*row[3]])

static func plants(rows:Array) -> Array[Transform3D]:
	var poses:Array[Transform3D]=[]
	for row:Array in rows:
		var basis:=Basis(Vector3.UP,row[2]).scaled(Vector3.ONE*row[3])
		poses.append(Transform3D(basis,Vector3(row[0],.0,row[1])))
	return poses

static func build(w,root:Node3D) -> void:
	var site=w.district.scenery
	site.prop(root,"ReadingRoof",DESK,ANGLE)
	site.prop(root,"PitLoom",LOOM,TURN)
	site.prop(root,"DyeBath",BATH,.23)
	site.prop(root,"DryingRack",SILK,YARD)
	var cloth:MeshInstance3D=site.prop(root,"PatolaSilk",SILK,YARD)
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://mithila/space/scenery/threads.gdshader")
	paint.set_shader_parameter("dusk",w.view.pigments.sunset)
	cloth.material_override=paint
	cloth.extra_cull_margin=.221
	site.group(root,"IndigoBeds",plants(INDIGO))
	var trees:=plants(CASSIA)
	var bark:=preload("res://mithila/space/dandaka/roost.gd").bark(w)
	site.group(root,"CassiaTrunk",trees).material_override=bark
	site.group(root,"CassiaFlowers",trees).material_override=w.props.leaves_in_view()
	site.prop(root,"HollowSal",SNAG,-.247).material_override=bark
	site.group(root,"ForestSchist",plants(LEDGES))
