extends Node3D

# The finished hitch is part of the hut. During the pull there are two
# loose lengths at each end which follow the fingers on the visible rig.
const Cord = preload("res://mithila/space/dandaka/carving.gd")
var carriers: Array[Node3D] = []
var lengths: Array[MeshInstance3D] = []
var take := .0

func attach(hitch: Node3D, brothers: Array) -> void:
	name = "LooseEnds"
	process_priority = 78
	hitch.add_child(self)
	for person: Node3D in brothers:
		carriers.append(person.get_node("CampaignCast"))
		for i in 2:
			for tail in 2:
				var thread := Cord.new()
				thread.rod(Vector3.ZERO,Vector3.BACK,.014,.009 if tail else .014,Color("b88241"),9)
				if tail:
					thread.oval(Vector3.BACK,Vector3(.013,.013,.053),Color("d29d5e"),8)
				lengths.append(thread.finish(self))

func stretch(piece: MeshInstance3D, start: Vector3, finish: Vector3) -> void:
	var z := finish-start
	if z.length_squared()<.00001:
		piece.hide()
		return
	var x := Vector3.BACK.cross(z).normalized()
	if x.is_zero_approx(): x = Vector3.RIGHT
	piece.transform = Transform3D(Basis(x,z.normalized().cross(x),z),start)
	piece.show()

func _process(_dt: float) -> void:
	if not is_visible_in_tree(): return
	for i in 2:
		var cast = carriers[i]
		if not cast.motion: continue
		var rig: Skeleton3D = cast.motion.target
		var knot := Vector3(.877 if i else -.877,.0,.0)
		for arm in cast.motion.arms:
			var side := -1. if arm.left else 1.
			var root := knot+Vector3(.106*side,-.112,.116)
			var hand := rig.get_bone_global_pose(arm.wrist)
			var grip := to_local(rig.to_global(hand*Vector3(.0,.078,.017)))
			var end := root+Vector3(.012*side,-.065,.035)
			end = end.lerp(grip,take)
			var tail := maxf(.088,.302-root.distance_to(end))
			var offset := (end-root).normalized().lerp(Vector3.DOWN,.64)
			var j := 4*i+(0 if arm.left else 2)
			stretch(lengths[j],root,end)
			stretch(lengths[j+1],end,end+offset*tail)
