## Fit the authored details to the same rectangles that the jump solver reads.
## Origin at the roof lip. All openings face out into the street, local +Z.
extends RefCounted


# Frontage coordinates measured along the eaves of the neighbouring
# street bands. Vector4 is centre X, ledge Y, centre Z, half width.
const ALLEYS := [
	Vector4(-10.143,-.466,7.535,1.519),Vector4(-9.787,-1.451,2.373,2.872),
	Vector4(-8.859,-1.144,-4.31,2.336),Vector4(-8.445,1.057,-14.581,1.555),
	Vector4(-9.864,-.002,-36.441,2.536),Vector4(9.867,-1.511,7.143,2.237),
	Vector4(7.971,.184,-10.357,2.775),Vector4(9.396,-2.126,-17.969,3.206),
	Vector4(9.956,-1.755,-32.511,1.503),Vector4(8.643,-.114,-37.86,2.076)
]


static func neighbours(instances:Dictionary) -> void:
	var anchor:Array[Vector3]=[]
	for i in ALLEYS.size():
		var a:Vector4=ALLEYS[i]
		var facing:float=-signf(a.x)
		var centre:=Vector3(a.x,a.y,a.z)
		var sill:=centre+Vector3(facing*a.w,0.,0.)
		instances.AlleyOriel.append(fit(sill,facing*PI*.5,.943 if i in [4,5,6] else 1.))
		if i in [1,3,4,6,8]:
			var level:=.84 if i in [3,8] else 1.064
			var axes:=Basis(Vector3.UP,facing*.244).scaled(Vector3(.84,level,.84))
			instances.RoofLibrary.append(Transform3D(axes,centre))
		anchor.append(sill+Vector3(facing*.704,-.58,0.))
	# Hang the garlands down the alley, from hood to hood. Match the
	# slope between houses but keep the lamps vertical and outside the run.
	for pair:Vector2i in [Vector2i(0,1),Vector2i(1,2),Vector2i(2,3),Vector2i(6,7),Vector2i(8,9)]:
		var start:=anchor[pair.x]
		var end:=anchor[pair.y]
		var axis:=end-start
		var z:=axis.cross(Vector3.UP).normalized()
		var basis:=Basis(axis/4.734,Vector3.UP,z)
		instances.LightRope.append(Transform3D(basis,(start+end)*.5))


static func fit(point:Vector3,yaw:float,width:float=1.) -> Transform3D:
	var axes:=Basis(Vector3.UP,yaw)
	axes.x*=width
	return Transform3D(axes,point)


static func decorate(parent:Node3D,scenery,roofs:Array,night:ShaderMaterial) -> void:
	var wicks:=[]
	var instances:={"LankaFrieze":[],"LankaRim":[],"LankaBay":[],"LankaBalcony":[],
		"LampHook":[],"BellFrame":[],"SilkAwning":[],"AlleyOriel":[],"RoofLibrary":[],"LightRope":[]}
	neighbours(instances)
	for i in roofs.size():
		var r:Dictionary=roofs[i]
		var centre:=Vector3(r.x,r.y,r.z)
		var w:float=r.w
		var d:float=r.d
		var side_bowl:=1. if i%2 else -1.
		var pos:=centre+Vector3(side_bowl*(w*.5-.4),.385,d*.18)
		wicks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.197,.262,.197)),pos))
		for side:float in [-1.,1.]:
			var yaw:=PI if side<0. else 0.
			var end:=centre+Vector3(0.,0.,side*d*.5)
			var flank:=centre+Vector3(side*w*.5,0.,0.)
			var cross_yaw:=side*PI*.5
			instances.LankaFrieze.append(fit(end,yaw,w))
			instances.LankaFrieze.append(fit(flank,cross_yaw,d))
			instances.LankaRim.append(fit(end,yaw,w-.54))
			instances.LankaRim.append(fit(flank,cross_yaw,d-.54))
			for j in range(-1,2):
				var p:=end+Vector3(j*w*.251,0.,side*d*.004)
				instances.LankaBay.append(fit(p,yaw,minf(1.,w*.251/1.23)))
			instances.LankaBalcony.append(fit(flank+Vector3(side*.70,0.,0.),cross_yaw,d*.4/2.1))
			instances.LampHook.append(fit(end+Vector3(side*(w*.5-.19),0.,0.),yaw))
			# Keep the bell and the drying silk on the dyer's east wall clear.
			if i in [0,4] or (i==3 and side<0.):
				instances.SilkAwning.append(fit(flank,cross_yaw,d*.46/1.847))
		if i==2:
			instances.BellFrame.append(fit(centre+Vector3(-w*.5-.19,0.,.63),0.))
	if not wicks.is_empty():
		var flame:=ShaderMaterial.new()
		flame.shader=preload("res://mithila/space/borrowed/flames.gdshader")
		scenery.group(parent,"ClayWicks",wicks).material_override=flame
	for key in instances:
		if not instances[key].is_empty():
			scenery.group(parent,key,instances[key]).material_override=night
