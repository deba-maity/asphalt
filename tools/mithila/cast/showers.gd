extends SceneTree
# Read the seeded launch points, batch attributes and the live bloom mesh.
class Capture:
	extends "res://mithila/space/promise/ceremony.gd"
	var launches: Array=[]
	var flowers:=0
	var triangles:=0
	func batch(root:Node3D,mesh:Mesh,ink:ShaderMaterial,items:Array) -> MultiMeshInstance3D:
		if ink.shader==PETAL:
			for item in items:
				var start:Vector3=item[0]
				var seed:Color=item[3]
				launches.append([start.x,start.y,start.z,seed.r,seed.g,seed.b])
		if ink.shader==BLOOM:
			flowers=items.size()
			triangles=mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
		return super.batch(root,mesh,ink,items)

func _initialize() -> void:
	var ceremony:=Capture.new()
	var scene:=Node3D.new()
	ceremony.mount(scene)
	var old:=RandomNumberGenerator.new()
	old.seed=64013
	for i in range(216):old.randf_range(.93,1.28)
	for row:Array in ceremony.launches:
		var prior:=old.randf_range(-3.06,.89)
		if absf(old.randf()-row[3])>.00001 or absf(old.randf()-row[5])>.00001:
			push_error("Flower seeds have changed.")
			quit(1)
			return
		row.append(prior)
	var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_string(JSON.stringify(ceremony.launches))
	f.close()
	print(ceremony.launches.size()," petals; ",ceremony.flowers," flowers, ",ceremony.triangles," triangles each")
	scene.free()
	quit()
