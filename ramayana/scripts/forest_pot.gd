extends RefCounted

# Sita lifts the clay vessel against her hip. The bake and the live prop share
# these marks, so the fingers stay on the same clay rings through the lift.
static func jar_pose(t: float) -> Transform3D:
	var rise:=smoothstep(.36,1.72,t)
	var shift:=smoothstep(1.43,2.27,t)
	var settle:=smoothstep(2.10,3.12,t)
	var breath:=sin((t-2.2)*1.52)*smoothstep(2.2,3.2,t)
	var centre:=Vector3(.117+.031*shift,.930+.119*rise-.024*settle+.003*breath,.315+.030*rise-.016*settle)
	var angle:=Vector3(-.09+.115*rise-.037*settle,.082*shift,-.11+.18*rise-.047*settle)
	return Transform3D(Basis.from_euler(angle),centre)

static func hand_mark(left: bool) -> Vector3:
	# Mark the centre of the supporting palm and the heel of the rim hand.
	# The mark sits outside the clay to leave room for the thickness of the skin.
	return Vector3(.08831,-.01145,.08993) if left else Vector3(-.09076,.31443,.05742)
