extends RefCounted
# The lean-to stands outside the front eave, less than a metre behind the
# five gifts. Keep the camera lane between the stand and the entry open.
const RACK:=Vector3(20.,.0,50.146)
const CANOPY:=Vector3(20.,.0,49.166)
const GATE:=Vector3(33.15,.0,62.11)
const YAW:=.392
const STONE:=Vector3(24.06,.0,48.393)
# x, z, rail angle and scale. Trace the opening in front of each cottage.
const HERB_BEDS:=[
	[28.699,63.542,.133,1.],[25.462,63.49,-.17,.919],
	[36.577,59.212,1.212,.938],[37.37,55.956,1.438,1.061],
	[37.11,52.512,1.878,.99],[14.923,50.983,-2.061,1.112],
	[13.46,54.166,-1.948,.949]]

static func reserve(boxes:Array) -> void:
	boxes.append(Rect2(15.7,48.3,8.61,9.937))
	boxes.append(Rect2(29.1,59.6,8.7,5.34))
	boxes.append(Rect2(35.457,49.772,3.756,10.41))
	boxes.append(Rect2(12.4,48.3,4.16,8.35))

static func clean(point:Vector2) -> bool:
	return Rect2(15.68,48.,8.46,5.28).has_point(point) or Rect2(29.1,59.6,8.7,5.34).has_point(point)

static func landscape(layout:Dictionary) -> void:
	layout.solids.append([RACK.x,RACK.z,2.172,.59,1.373])
	layout.solids.append([STONE.x,STONE.z,1.241,.813,.689])
	for bed:Array in HERB_BEDS:
		var yaw:float=bed[2]
		var size:float=bed[3]
		for u:float in [-1.117,.0,1.117]:
			var post:=Vector2(bed[0],bed[1])+Vector2(u*size,.0).rotated(-yaw)
			layout.solids.append([post.x,post.y,1.089*size,1.056*size,.729*size])
	for side:float in [-1.,1.]:
		var foot:=GATE+Vector3(2.81*side,.0,.15).rotated(Vector3.UP,YAW)
		layout.solids.append([foot.x,foot.z,.517,.73,3.41])
		layout.solids.append([CANOPY.x+side*3.137,CANOPY.z,.959,.57,2.919])

static func build(w,root:Node3D) -> void:
	var site=w.district.scenery
	site.prop(root,"GiftCasket",RACK)
	site.prop(root,"TeakPorch",CANOPY)
	site.prop(root,"ForestEntry",GATE,YAW)
	site.prop(root,"GrindingBowl",STONE,.48)
	var rail:Array[Transform3D]=[]
	for bed:Array in HERB_BEDS:
		var scale:float=bed[3]
		rail.append(Transform3D(Basis(Vector3.UP,bed[2]).scaled(Vector3.ONE*scale),Vector3(bed[0],.0,bed[1])))
	site.group(root,"HerbBed",rail)
