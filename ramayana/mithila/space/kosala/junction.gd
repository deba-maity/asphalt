extends RefCounted

const LOGS:=[Vector3(-32.,.0,-46.89),Vector3(-26.7,.0,-49.36),Vector3(17.,.0,-45.16),Vector3(42.,.0,-54.)]

# The bend of the river is seen from above. Align the point bar with the
# plume of silt, with a separate channel on either side.
static func build(site,district) -> void:
	var stage:Node3D=district.root
	var spit:MeshInstance3D=site.prop(stage,"SangamSpit",Vector3(-.21,.0,-68.17),-.847)
	spit.layers|=4
	site.prop(stage,"VatsaShelter",Vector3(-9.,.0,-13.))
	site.prop(stage,"ForkStump",Vector3(-17.912,.0,54.034),-.716,.751)
	site.prop(stage,"ForkStump",Vector3(.245,.0,45.013),1.119,1.16)
	var logs:=[]
	for at:Vector3 in LOGS:
		var pose:=Basis(Vector3.UP,.51*cos(at.x)).scaled_local(Vector3(1.04,1.,.91))
		logs.append(Transform3D(pose,at))
	site.group(stage,"CutSal",logs)
	clear_sites(district.batches)


# Understory meshes are scattered from the same two trees used for the
# night camp and fruit picking. Leave the clearance below the bough.
static func clear_sites(batches:Dictionary) -> void:
	for kind:String in ["Thicket","Bed","Grass","Verge","Buttress","Bamboo","ForestLedge","SalRoots"]:
		if not batches.has(kind):continue
		var plots:=[]
		for pose:Transform3D in batches[kind]:
			var xz:=Vector2(pose.origin.x,pose.origin.z)
			if absf(xz.x+9.)<3.27 and xz.y> -14.4 and xz.y< -6.76:continue
			if absf(xz.x-34.)<2.68 and xz.y>19.4 and xz.y<24.29:continue
			if absf(xz.x-47.42)<3.26 and xz.y> -54.35 and xz.y< -47.85:continue
			if absf(xz.x+6.)<1.83 and absf(xz.y-53.)<1.721:continue
			plots.append(pose)
		if plots.is_empty():batches.erase(kind)
		else:batches[kind]=plots
