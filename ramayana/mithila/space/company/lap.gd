extends RefCounted

# Fit the queen's own silk to the seated pose. The three rings remain
# continuous with her waist, so the woven pattern follows the bend.
var bones := PackedInt32Array()
var seated: Array[Transform3D] = []

func bind(rig: Skeleton3D) -> void:
	for row in ["SariHem", "SariCalf", "SariKnee"]:
		for i in 8:
			var bone := rig.find_bone(row+str(i))
			if bone < 0: continue
			var ray := Vector3(sin(PI*.25*i), .0, cos(PI*.25*i))
			var front := smoothstep(-.591,.75,ray.z)
			var side := ray.x
			var place := rig.get_bone_global_rest(bone)
			var turn := .0
			match row:
				"SariHem":
					place.origin = Vector3(.298*side,.112+.015*front,.327+.176*ray.z)
				"SariCalf":
					place.origin = Vector3(.285*side,.418+.034*front,.339+.104*ray.z)
				"SariKnee":
					# Spread the front over the kneecaps and take up the
					# shorter return inside the bend behind the calves.
					place.origin = Vector3(.29*side,.485+.122*front,.168+.275*ray.z)
					turn = -.814*front
			place.basis = Basis(Vector3.RIGHT,turn)*place.basis
			bones.append(bone)
			seated.append(place)

func fit(rig: Skeleton3D, amount: float) -> void:
	if amount <= .0: return
	for j in bones.size():
		var id := bones[j]
		var pose := rig.get_bone_global_pose(id)
		rig.set_bone_global_pose(id,pose.interpolate_with(seated[j],amount))
