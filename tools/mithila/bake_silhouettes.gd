extends SceneTree

const ASSETS:=preload("res://mithila/space/assets.gd")
const ROOT:="res://mithila/space/art/"
const CAST:=[["rama","road"],["rama","lift"],["rama","wedding"],["lakshmana","road"],["vishvamitra","road"],["janaka","janaka"],["dasharatha","wedding"],["ketu","janaka"],["malini","malini"],["sita","janaka"],["sita","wedding"]]

func _initialize() -> void: call_deferred("bake")

func bake() -> void:
	var cast: Array = [["rama","road"]] if "--road-rama" in OS.get_cmdline_user_args() else CAST
	var identity:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):identity=arg.trim_prefix("--role=")
	for role in cast:
		if not identity.is_empty() and identity!=role[0]:continue
		if "--rama-only" in OS.get_cmdline_user_args() and role[0] != "rama": continue
		var path: String=ASSETS.files(role[0],role[1])[0]
		var body: Node3D=load(path).instantiate()
		root.add_child(body)
		var rig: Skeleton3D=body.find_children("*","Skeleton3D",true,false)[0]
		for source: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
			if not source.skin: continue
			var proxy:=cluster(source,rig,path.get_file() in ["road-rama-body.glb","promise-rama.glb"],role[0] in ["sita","malini"])
			var dest:=ROOT+"shadow-"+path.get_file().get_basename()+".res"
			var error:=ResourceSaver.save(proxy,dest,ResourceSaver.FLAG_COMPRESS)
			if error!=OK:
				push_error("Could not write "+dest)
				quit(1)
				return
			print(dest," ",proxy.surface_get_array_index_len(0)/3," triangles")
			break
		body.free()
	quit()

func cluster(source: MeshInstance3D,rig: Skeleton3D,road_rama:=false,veil:=false) -> ArrayMesh:
	var voxels: Dictionary={}
	var seen_faces: Dictionary={}
	var vertices:=PackedVector3Array()
	var counts:=PackedInt32Array()
	var bindings:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	var triangles:=PackedInt32Array()
	var body:=source.mesh
	var cell_size:=.036 if road_rama else .031
	for surf in body.get_surface_count():
		if veil:
			var item:=body.surface_get_material(surf)
			if item and item.resource_name in ["Jewellery","TiedFlowers","VeilGold","WeddingGold","Pearl","Lac","Glass"]:
				continue
		if road_rama:
			# Beads, thread and arm bands fall inside the clothed body's shadow.
			# The visible hair, hands, fabric hem and quiver still cast their silhouettes.
			var material:=body.surface_get_material(surf)
			if material and material.resource_name in ["MalaThread","Rudraksha","BraidedBindings"]:
				continue
		var data:=body.surface_get_arrays(surf)
		var pts: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var original_bones: PackedInt32Array=data[Mesh.ARRAY_BONES]
		var original_weights: PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
		var old_faces: PackedInt32Array=data[Mesh.ARRAY_INDEX]
		var remap:=PackedInt32Array()
		for i in pts.size():
			var p:=pts[i]
			# A three-centimetre cell is approximately one shadow texel at the HD light's range.
			var cell:=Vector3i((p/cell_size).round())
			if voxels.has(cell):
				var idx: int=voxels[cell]
				vertices[idx]+=p
				counts[idx]+=1
				remap.append(idx)
			else:
				voxels[cell]=vertices.size()
				remap.append(vertices.size())
				vertices.append(p);counts.append(1)
				for k in 4:
					bindings.append(original_bones[4*i+k])
					weights.append(original_weights[4*i+k])
		for j in range(0,old_faces.size(),3):
			var a:=remap[old_faces[j]]
			var b:=remap[old_faces[j+1]]
			var c:=remap[old_faces[j+2]]
			if a==b or b==c or a==c: continue
			var lo:=mini(a,mini(b,c));var hi:=maxi(a,maxi(b,c))
			var face:=Vector3i(lo,a+b+c-lo-hi,hi)
			if seen_faces.has(face): continue
			seen_faces[face]=true
			triangles.append_array(PackedInt32Array([a,b,c]))
	for i in vertices.size(): vertices[i]/=counts[i]
	var skull:=rig.find_bone("Head")
	var head_bind:=-1
	for i in source.skin.get_bind_count():
		if source.skin.get_bind_name(i)==&"Head" or source.skin.get_bind_bone(i)==skull:
			head_bind=i
			break
	if head_bind>=0:
		var base:=vertices.size()
		var head:=rig.get_bone_global_rest(skull).origin+Vector3(0,.075,.009)
		for ring in 9:
			var lat: float=-PI*.5+PI*ring/8.
			for side in 14:
				var angle:=TAU*side/14.
				vertices.append(head+Vector3(.103*cos(lat)*sin(angle),.144*sin(lat),.106*cos(lat)*cos(angle)))
				bindings.append_array(PackedInt32Array([head_bind,0,0,0]))
				weights.append_array(PackedFloat32Array([1.,0.,0.,0.]))
				if ring:
					var a:=base+(ring-1)*14+side
					var b:=base+(ring-1)*14+(side+1)%14
					triangles.append_array(PackedInt32Array([a,b,a+14,b,b+14,a+14]))
	var data: Array=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices;data[Mesh.ARRAY_INDEX]=triangles
	data[Mesh.ARRAY_BONES]=bindings;data[Mesh.ARRAY_WEIGHTS]=weights
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
