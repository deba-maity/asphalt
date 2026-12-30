extends "res://mithila/space/company/infantry.gd"

# The attacks are aimed at the chest. Keep that pivot even when a
# captain draws both knees up or the wind blows the company apart.

func assemble(parent: Node3D, count: int) -> void:
	root = parent
	labels.resize(count)

func enter(j: int, key: String, at: Transform3D, clock: float, lean: float) -> bool:
	if labels[j] != key:
		if actors.has(j):
			actors[j].model.hide()
			actors[j].model.queue_free()
			actors.erase(j)
			troops.erase(j)
			grips.erase(j)
			sockets.erase(j)
		labels[j] = key
		if not equip(j,j < 2): return false
	if not actors.has(j): return false
	var actor: Extra = actors[j]
	if at.origin.y < -12.:
		actor.model.hide()
		troops.erase(j)
		return true
	troops[j] = true
	actor.play(at,clock+.93*j)
	if armed(j): grips[j].show()
	if actor.legs.is_empty(): return true
	var wind := .13*sin(clock*1.86+1.27*j)
	for leg in 2:
		var side := 1. if leg else -1.
		var pull := (.352+wind)*side
		var start := 3*leg
		# A raised thigh counterbalances the opposite trailing leg.
		var hip := actor.legs[start]
		var knee := actor.legs[start+1]
		var foot := actor.legs[start+2]
		var rig := actor.rig
		var thigh := Basis(Vector3.BACK,side*.12)*Basis(Vector3.RIGHT,-.39-pull+.13*lean)
		actor.orient(hip,thigh*rig.get_bone_global_pose(hip).basis)
		actor.orient(knee,Basis(Vector3.RIGHT,.991+.55*pull)*rig.get_bone_global_pose(knee).basis)
		actor.orient(foot,Basis(Vector3.RIGHT,.27)*rig.get_bone_global_pose(foot).basis)
	return true

func missile(j: int, grip: Transform3D, reach: float, stone: bool) -> Transform3D:
	var socket := launch_point(j,grip,-reach)
	if stone and troops.has(j):
		# Carry the rock above the curled fingers, away from the bracer.
		socket.origin += Vector3(.0,.083,.097)
	return socket
