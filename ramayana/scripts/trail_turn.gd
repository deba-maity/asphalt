extends RefCounted

# The same root yaw is used when baking the feet and when the playable tracker turns.
const ANGLES:=[90,135,180]

static func seconds(degrees: int) -> float:
	return .43+.0024*(degrees-90)

static func progress(p: float) -> float:
	return .22*smoothstep(.025,.54,p)+.60*smoothstep(.10,.87,p)+.18*smoothstep(.46,.97,p)

static func take(degrees: int,direction: float) -> String:
	return "chapter/Pivot"+("Left" if direction>0. else "Right")+str(degrees)

static func step_at(side: String,angle: float,p: float) -> Vector3:
	var x:=1. if side=="l" else -1.
	var first:=x*angle<0.
	var start:=Vector3(x*.168,.008,x*.065)
	var step:=smoothstep(.07,.54,p) if first else smoothstep(.48,.95,p)
	var at:=start.rotated(Vector3.UP,angle*step)
	var swing:=sin(step*PI)
	at+=Vector3(at.x,0.,at.z).normalized()*.066*swing
	at.y+=swing*(.080 if first else .060)
	return at.rotated(Vector3.UP,-angle*progress(p))

static func sole_yaw(side: String,angle: float,p: float) -> float:
	var outer:=(1. if side=="l" else -1.)*angle<0.
	# The planted foot can swivel about the ball before its heel unweights.
	var turn:=smoothstep(.06,.55,p) if outer else .32*smoothstep(.19,.50,p)+.68*smoothstep(.48,.92,p)
	return angle*(turn-progress(p))
