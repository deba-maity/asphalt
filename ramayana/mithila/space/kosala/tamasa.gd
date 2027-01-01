extends RefCounted

# The four lamps follow the curve of the ford. Dry branches stop short of
# both the wheel channel and the narrow path between the sleeping families.
static func build(site,district) -> void:
	var stage:Node3D=district.root
	var lamps:=[]
	var wicks:=[]
	for z:float in [-3.93,3.76]:
		for sign_x:float in [-1.,1.]:
			var x:=25.45+.25*z+sign_x*6.823
			var height:=1.03+.093*sin(z*.737+sign_x*1.25)
			var pose:=Transform3D(Basis(Vector3.UP,sign_x*.43).scaled(Vector3.ONE*height),Vector3(x,0.,z))
			lamps.append(pose)
			wicks.append(pose.translated_local(Vector3(0.,1.609,.0)))
	site.group(stage,"FordLamp",lamps).layers|=4
	var oil:=ShaderMaterial.new()
	oil.shader=preload("res://mithila/space/promise/diyas.gdshader")
	var tapers:MultiMeshInstance3D=site.group(stage,"FordWicks",wicks)
	tapers.material_override=oil
	tapers.layers|=4
	var halo:=MultiMeshInstance3D.new()
	halo.name="LampHalos"
	halo.multimesh=MultiMesh.new()
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(2.43,1.94)
	halo.multimesh.mesh=mesh
	halo.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	halo.multimesh.instance_count=wicks.size()
	for i in wicks.size():
		halo.multimesh.set_instance_transform(i,wicks[i].translated_local(Vector3(.0,.131,.0)))
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://mithila/space/kosala/wick.gdshader")
	halo.material_override=glow
	halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.layers|=4
	stage.add_child(halo)
	# Positive model Z points uphill. Distinct broken trunks and bars
	# interrupt the long straight lines along the two shores.
	var drift:=[]
	var shingle:=[]
	for row:Vector4 in [Vector4(-39.6,3.68,.18,1.29),Vector4(-25.17,-3.88,-.139,.88),
		Vector4(-16.17,3.69,-.11,1.14),Vector4(-2.16,-3.31,.32,1.29),Vector4(12.44,3.66,.27,.96),
		Vector4(39.64,-3.82,.21,1.02),Vector4(49.39,3.57,-.247,1.12)]:
		var yaw:=row.z+(.0 if row.y>.0 else PI)
		var pose:=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*row.w),Vector3(row.x,.0,row.y))
		drift.append(pose)
		var ledge:=pose.translated_local(Vector3(-3.39,.0,-.281)).rotated_local(Vector3.UP,.228)
		shingle.append(ledge)
	site.group(stage,"RiverSnag",drift).layers|=4
	site.group(stage,"SiltBar",shingle).layers|=4


# Stow provisions on the side of each mat away from the escort path.
# Remove them with their blankets when the camp empties.
static func unpack(site,camp:Node3D,beds:Array) -> void:
	var baskets:=[]
	var timber:=[]
	for i in [0,2,4,6,9,11,12,14,17]:
		var roll:Array=beds[i]
		var pose:=Transform3D(Basis(Vector3.UP,roll[2]),Vector3(roll[0],.0,roll[1]))
		var side:=1. if i in [2,4,6,9,11] else -1.
		var bag:=pose.translated_local(Vector3(.729*side,.0,.513))
		if i in [2,6,11,14]:
			timber.append(bag.scaled_local(Vector3.ONE*.904))
		else:
			baskets.append(bag.rotated_local(Vector3.UP,-PI*.5).scaled_local(Vector3.ONE*.664))
	site.group(camp,"Bedside",baskets)
	site.group(camp,"FireBundle",timber)
