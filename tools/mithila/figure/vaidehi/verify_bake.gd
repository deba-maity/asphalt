extends SceneTree

# Read back the two formats from the same staged project. A stale expressions
# scene would otherwise let a new Windows GLB ship alongside an older Web head.
const Files := preload("res://mithila/space/assets.gd")
const Web := "res://mithila/space/art/sita-expressions.scn"

func _initialize() -> void:
	var rig: Node3D = load(Files.files("sita", "wedding")[1]).instantiate()
	var browser: Node3D = load(Web).instantiate()
	var desktop: ArrayMesh = rig.find_children("*", "MeshInstance3D", true, false)[0].mesh
	var web: ArrayMesh = browser.find_children("*", "MeshInstance3D", true, false)[0].mesh
	var problem := compare(desktop, web)
	rig.free()
	browser.free()
	if not problem.is_empty():
		push_error(problem)
		quit(1)
		return
	quit(0)

func compare(desktop: ArrayMesh, web: ArrayMesh) -> String:
	var a := desktop.surface_get_arrays(0)
	var b := web.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n := p.size()
	if n != 23614 or b[Mesh.ARRAY_VERTEX] != p or a[Mesh.ARRAY_INDEX] != b[Mesh.ARRAY_INDEX]:
		return "The Web and Windows rest meshes do not match the Vaidehi head"
	if a[Mesh.ARRAY_TEX_UV] != b[Mesh.ARRAY_TEX_UV]:
		return "The Web head has a different UV atlas"
	var names: PackedStringArray = web.get_meta("channels")
	var poses := desktop.surface_get_blend_shape_arrays(0)
	if names.size() != 28 or poses.size() != names.size():
		return "Missing Sita channels"
	for i in names.size():
		if desktop.get_blend_shape_name(i) != names[i]:
			return "Expression order differs at " + names[i]
	var image: Image = web.get_meta("deltas").duplicate()
	image.convert(Image.FORMAT_RGBAF)
	var records := image.get_data().to_float32_array()
	var scale: float = web.get_meta("delta_scale")
	var ranges: PackedVector2Array = b[Mesh.ARRAY_TEX_UV2]
	var worst := 0.0
	var count := 0
	var displacement := PackedVector3Array()
	displacement.resize(poses.size())
	for i in n:
		displacement.fill(Vector3.ZERO)
		var first := int(ranges[i].x)
		var size := int(ranges[i].y)
		if first != count or (first + size)*12 > records.size():
			return "Broken Web expression table at vertex %d" % i
		for j in range(first, first + size):
			var start := 12*j
			var channel := int(records[start + 3])
			if channel < 0 or channel >= names.size():
				return "Unknown speech channel %d" % channel
			displacement[channel] = Vector3(records[start], records[start+1], records[start+2])/scale
		for k in poses.size():
			var expected: Vector3 = poses[k][Mesh.ARRAY_VERTEX][i]
			worst = maxf(worst, expected.distance_to(p[i]+displacement[k]))
		count += size
	print("Vaidehi ", n, " matching vertices and UVs, ", names.size(), " expressions, ", count,
		" Web records. Maximum displacement error in mm ", worst*1000.0)
	if worst > .00002:
		return "Web expression error exceeded 0.02 mm"
	return ""
