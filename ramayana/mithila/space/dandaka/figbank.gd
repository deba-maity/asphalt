extends RefCounted

# Three landmarks recur across the two chapters. The west and east
# branches are visible together, whichever way the player approached.
const WEST:=Vector3(-34.,.0,-58.)
const EAST:=Vector3(35.,.0,-58.)
const REACHES:=[
	Vector3(-38.522,-67.884,.803),Vector3(-15.123,-76.617,1.376),
	Vector3(6.414,-69.447,1.081),Vector3(39.128,-64.937,.726)]
const CLEAR:=[
	Rect2(-41.747,-59.12,13.94,11.86),
	Rect2(30.627,-59.12,8.993,9.957),
	Rect2(-5.461,-59.12,10.891,12.813)]

static func reserve(boxes:Array) -> void:
	for zone:Rect2 in CLEAR:boxes.append(zone)

static func bare(point:Vector2) -> bool:
	for zone:Rect2 in CLEAR:
		if zone.has_point(point):return true
	return false

static func landscape(layout:Dictionary) -> void:
	# The opening between the pendant roots stays passable. The jambs
	# and the raised portions of each buttress have separate footprints.
	for box:Vector4 in [
			Vector4(-4.589,3.611,2.711,2.537),Vector4(-2.665,3.34,1.756,1.076),
			Vector4(-2.118,2.236,.43,.514),Vector4(1.761,2.026,.489,.489),
			Vector4(2.893,2.415,.519,.478)]:
		layout.solids.append([WEST.x+box.x,WEST.z+box.y,box.z,box.w,4.11])
	layout.solids.append([EAST.x+1.987,EAST.z+3.927,1.383,1.087,.787])

static func land(w,root:Node3D) -> void:
	var site=w.district.scenery
	site.prop(root,"FloodFig",WEST).material_override=preload("res://mithila/space/dandaka/roost.gd").bark(w)
	site.prop(root,"FloodLeaves",WEST).material_override=w.props.leaves_in_view()
	site.prop(root,"RootTreads",WEST)
	site.prop(root,"SunlitSlabs",EAST)
	# Two curved fringes framing Bharata's river, crossed by fine
	# windswept plumes. Leave the central camera and walking lane open.
	var stems:Array[Transform3D]=[]
	for side:float in [-1.,1.]:
		for i in 12:
			var yaw:=i*2.399+side*2.833
			var height:=.726+.187*cos(2.517*yaw)
			var x:=side*(2.712+.317*i+.409*sin(yaw))
			var z:=-56.775+.274*i+.848*sin(yaw-.414)
			var shape:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*height)
			stems.append(Transform3D(shape,Vector3(x,.0,z)))
	var frost:=ShaderMaterial.new()
	frost.shader=preload("res://mithila/space/scenery/dew.gdshader")
	frost.set_shader_parameter("dusk",w.view.pigments.sunset)
	var grass:MultiMeshInstance3D=site.group(root,"WinterPlumes",stems)
	grass.material_override=frost
	grass.visibility_range_end=69.

static func build(w,root:Node3D) -> ShaderMaterial:
	land(w,root)
	var site=w.district.scenery
	var poses:Array[Transform3D]=[]
	var wakes:Array[Transform3D]=[]
	for row:Vector3 in REACHES:
		var p:=Vector3(row.x,-.18,row.y)
		poses.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*row.z),p))
		# Vary the footprint but keep the tide displacement in metres.
		wakes.append(Transform3D(Basis.IDENTITY.scaled(Vector3(row.z,1.,row.z)),p))
	site.group(root,"BasaltRun",poses)
	var spray:=ShaderMaterial.new()
	spray.shader=preload("res://mithila/space/scenery/watchwater.gdshader")
	spray.set_shader_parameter("swell",w.district.water.get_shader_parameter("swell"))
	spray.set_shader_parameter("dusk",w.view.pigments.sunset)
	var foam:MultiMeshInstance3D=site.group(root,"NarrowsWake",wakes)
	foam.material_override=spray
	foam.lod_bias=128.
	foam.visibility_range_end=83.
	return spray
