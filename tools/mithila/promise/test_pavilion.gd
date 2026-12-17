extends SceneTree

# The headless renderer discards MultiMesh transforms. Collect the same
# transforms passed to the renderer and inspect the committed ground mesh.
class Capture:
	extends "res://mithila/space/promise/ceremony.gd"
	var poses:Array[Transform3D]=[]
	func batch(root:Node3D,mesh:Mesh,ink:ShaderMaterial,items:Array) -> MultiMeshInstance3D:
		if ink.shader==WICK:
			for item:Array in items:
				poses.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*item[1]),item[0]))
		return super.batch(root,mesh,ink,items)

func triangles(group:MultiMesh) -> int:
	var indices:PackedInt32Array=group.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	return int(indices.size()/3)*group.instance_count

func _initialize() -> void:
	var staging:=Node3D.new()
	var reading:=Capture.new()
	reading.mount(staging)
	var lamps:MultiMesh=staging.get_child(0).multimesh
	var light:Array=staging.get_child(1).mesh.surface_get_arrays(0)
	var points:PackedVector3Array=light[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=light[Mesh.ARRAY_INDEX]
	var minimum_gap:=100.
	var deduced_planes:Dictionary={}
	var faults:PackedStringArray=[]
	if lamps.instance_count!=52:faults.append("Lamp count")
	var mesh_a:=lamps.mesh
	var mesh_b:=reading.bloom_batch.mesh
	var triangles_hd:=triangles(lamps)+triangles(reading.bloom_batch)
	var triangles_mobile:=0
	for level:int in [0,1,0,2,1,2,0,2]:
		reading.quality(level)
		if reading.bloom_batch.instance_count!=554 or lamps.instance_count!=52:
			faults.append("Level change lost instances")
		if level==0:
			triangles_mobile=triangles(lamps)+triangles(reading.bloom_batch)
			if triangles_mobile*2>=triangles_hd:faults.append("Insufficient reduction")
		elif lamps.mesh!=mesh_a or reading.bloom_batch.mesh!=mesh_b:
			faults.append("HD did not reuse the original mesh")
	print("Lamps and flowers, triangles in HD and Smooth ",triangles_hd," ",triangles_mobile)
	var footprint:Dictionary={}
	for i in lamps.instance_count:
		var here:=reading.poses[i]
		var p:=here.origin
		var size:=here.basis.x.length()
		var radius:=size*.035
		var y:float= -.012
		if absf(p.x)-radius<2.25 and p.z+radius>=-1.90 and p.z-radius<=2.60:y= -.006
		if absf(p.x)-radius<2.12 and p.z+radius>=-2.42 and p.z-radius<=1.82:y=.007
		if absf(p.y-y)>.0001:faults.append("Floating lamp "+str(i))
		var key:=roundi(y*1000.)
		footprint[key]=footprint.get(key,0)+1
		for j in i:
			var other:=reading.poses[j]
			var e:=other.origin-p
			e.y=0.
			minimum_gap=minf(minimum_gap,e.length()-.079*(other.basis.x.length()+size))
		for x:float in [-2.52,2.52]:
			for z:float in [-2.65,2.05]:
				minimum_gap=minf(minimum_gap,Vector2(p.x-x,p.z-z).length()-.238-.079*size)
	if minimum_gap<.002:faults.append("Bowl collision")
	# Sample both the interior and points close to each triangle corner.
	for i in range(0,faces.size(),3):
		var a:=points[faces[i]]
		var b:=points[faces[i+1]]
		var c:=points[faces[i+2]]
		var centre:=(a+b+c)/3.
		for p:Vector3 in [centre,centre.lerp(a,.95),centre.lerp(b,.95),centre.lerp(c,.95)]:
			var height:float= -.012
			if absf(p.x)<2.25 and p.z> -1.90 and p.z<2.60:height= -.006
			if absf(p.x)<2.12 and p.z> -2.42 and p.z<1.82:height=.007
			if absf(p.y-height-.00094)>.0001:faults.append("Light under surface "+str(p))
			deduced_planes[roundi(height*1000.)]=true
	if footprint.size()!=3 or deduced_planes.size()!=3:faults.append("Missing plane")
	print("Footprints ",footprint,". Minimum rim gap (m) ",minimum_gap,". Floor triangles ",faces.size()/3,". Faults ",faults.size())
	for i in mini(faults.size(),6):push_error(faults[i])
	staging.free()
	quit(0 if faults.is_empty() else 1)
