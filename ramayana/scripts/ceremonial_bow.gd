extends RefCounted

const REST := Vector3(.11,.575,.452)
const LATCH := 1.92
const BREAK := 3.22
const END := 4.96

static func orientation(t: float) -> Basis:
	var roll:=lerpf(-1.49,-.61,smoothstep(.97,1.68,t))
	roll=lerpf(roll,-.11,smoothstep(1.48,2.17,t))
	var pitch:=lerpf(.07,.025,smoothstep(.98,1.92,t))
	return Basis.from_euler(Vector3(pitch,-.07,roll))

static func grip(t: float) -> Vector3:
	var free:=smoothstep(.92,1.72,t)
	var raise:=smoothstep(1.33,2.18,t)
	var load:=smoothstep(2.02,3.18,t)
	var recoil:=smoothstep(3.22,3.35,t)*(1.-smoothstep(3.36,3.91,t))
	var recover:=smoothstep(3.55,4.88,t)
	return REST+Vector3(.01,.40,-.045)*free+Vector3(-.036,.36,.067)*raise+Vector3(-.023,.104,.135)*load+Vector3(.015,-.027,.018)*recoil+Vector3(.105,-.39,-.18)*recover

static func tension(t: float) -> float:
	return smoothstep(1.97,3.19,t)*(1.-smoothstep(BREAK,BREAK+.059,t))

static func draw_hand(t: float) -> Vector3:
	var cant:=orientation(t)
	var brace:=grip(t)+cant*Vector3(0,-.235,-.028)
	var string:=grip(t)+cant*Vector3(-.006,.012,-.244)
	var pinch:=brace.lerp(string,smoothstep(1.33,1.90,t))
	var anchor:=Vector3(-.108,1.514,.079)
	pinch=pinch.lerp(anchor,smoothstep(1.96,3.17,t))
	var recoil:=smoothstep(BREAK,BREAK+.13,t)
	pinch+=Vector3(-.071,.014,-.12)*recoil
	return pinch.lerp(Vector3(-.238,1.143,.154),smoothstep(3.54,4.78,t))
