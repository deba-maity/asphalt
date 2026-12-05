extends RefCounted

const MOTION:=preload("../../scripts/ceremonial_bow.gd")

static func lowering(t: float) -> float:
	return smoothstep(.20,1.69,t)

static func cant(t: float) -> Basis:
	return MOTION.orientation(MOTION.END).slerp(MOTION.orientation(0.),lowering(t))

static func grip(t: float) -> Vector3:
	return MOTION.grip(MOTION.END).lerp(MOTION.REST,lowering(t))+Vector3(-.022,.049,.039)*sin(PI*lowering(t))
