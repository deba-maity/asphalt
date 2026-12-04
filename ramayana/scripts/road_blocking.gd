extends RefCounted

const SPEED:=1.015
const CYCLE_METRES:=1.3011
const CYCLE:=CYCLE_METRES/SPEED
const STAFF_GRIP:=1.155
const BEATS:=[5.1,6.4,3.6,4.6]
const DIRECTION:=Vector3(.7880,0.,.6157)
const PLACES:={"vishvamitra":Vector2(1.07,.02),"rama":Vector2(-.10,.53),"lakshmana":Vector2(-1.18,-.31)}
const PHASE:={"vishvamitra":.12,"rama":.63,"lakshmana":.37}
const LEADS:=["RoadQuestion","PointToMithila","AskAboutTheBow","SmileAtTheBoys"]

static func centre(line: int,t: float) -> Vector3:
	var follow:=clampf(t-BEATS[line]*.5,-BEATS[line]*.5,BEATS[line]*.5+.8)
	return Vector3(-.05,0.,-5.52)+DIRECTION*(follow*SPEED)

static func place(id: String,line: int,t: float) -> Transform3D:
	var mark: Vector2=PLACES[id]
	var at:=centre(line,t)+Vector3(mark.x,0.,mark.y)
	return Transform3D(Basis(Vector3.UP,atan2(DIRECTION.x,DIRECTION.z)),at)

static func phase(t: float,id: String) -> float:
	return fposmod(t/CYCLE+float(PHASE[id]),1.)

static func staff(t: float) -> Transform3D:
	var gait:=phase(t,"vishvamitra")
	var stance:=.516
	var swing:=clampf((gait-stance)/(1.-stance),0.,1.)
	var reach:=.415-CYCLE_METRES*gait+CYCLE_METRES*smoothstep(0.,1.,swing)
	var arc:=sin(swing*PI)
	var toe:=Vector3(.343+.041*arc,-.009+.144*arc*arc,reach)
	var angle:=atan2(.144-reach,STAFF_GRIP)*.72
	var lean:=Basis.from_euler(Vector3(angle,0.,.045+.021*arc))
	return Transform3D(lean,toe)
