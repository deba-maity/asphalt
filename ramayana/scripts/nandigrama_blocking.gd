extends RefCounted

const ORIGIN:=Vector3(.0,0.,-3.77)
const SEAT:=Vector3(.0,0.,.565)
const REST:=Vector3(.0,.788,.565)
const LAND:=2.52
const FREE:=2.92

static func offering(t: float) -> Vector3:
	var u:=smoothstep(.34,LAND,t)
	var path:=Vector3(.0,1.19,.235).lerp(REST,u)
	path.y+=.078*sin(PI*u)
	path.z+=.048*sin(PI*u)
	return path

static func support(t: float,left: bool) -> Vector3:
	var side:=1. if left else -1.
	var slip:=smoothstep(LAND+.09,3.32,t)
	var away:=smoothstep(3.15,4.70,t)
	return offering(t)+Vector3(side*(.084+.12*slip),-.040-.011*slip,.002-.27*away)+Vector3(.012*side,.245,.0)*away
