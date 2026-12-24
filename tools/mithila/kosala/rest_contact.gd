extends RefCounted
# Use the exported skin, not the standing gait's heel marker. Turning the
# sole toward the camera changes the lowest point of the heel.
const PARTS:=["foot_l","foot_r","hand_l","hand_r","lowerarm_l","lowerarm_r","pelvis"]

static func clearance(rama,mat:MeshInstance3D) -> Dictionary:
	var rig:Skeleton3D=rama.rig
	var floor_y:=.0
	var points:PackedVector3Array=mat.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point in points:
		if point.z>.0:floor_y=maxf(floor_y,mat.to_global(point).y)
	var gaps:={}
	for node:MeshInstance3D in rama.find_children("*","MeshInstance3D",true,false):
		if not node.visible or not node.skin or not node.mesh:continue
		var skin:Skin=node.skin
		var names:=[]
		var offsets:Array[Transform3D]=[]
		for x in skin.get_bind_count():
			var j:=skin.get_bind_bone(x)
			if j<0:j=rig.find_bone(skin.get_bind_name(x))
			names.append(rig.get_bone_name(j))
			offsets.append(rig.get_bone_global_pose(j)*skin.get_bind_pose(x))
		for surf in node.mesh.get_surface_count():
			var arrays:=node.mesh.surface_get_arrays(surf)
			if not arrays[Mesh.ARRAY_BONES]:continue
			var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
			var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
			var per:=floori(float(weights.size())/verts.size())
			for x in verts.size():
				var label:String=names[bones[x*per]]
				if label not in PARTS:continue
				var lifted:=Vector3.ZERO
				for n in per:
					var weight:=weights[x*per+n]
					if weight>.000001:lifted+=(offsets[bones[x*per+n]]*verts[x])*weight
				var dist:=rig.to_global(lifted).y-floor_y
				gaps[label]=minf(gaps.get(label,INF),dist)
	return gaps
