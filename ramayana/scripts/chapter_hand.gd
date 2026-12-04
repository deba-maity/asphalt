extends RefCounted

const FIELD_RADIUS:=.022
const COURT_RADIUS:=.029

static func marker(radius: float) -> Vector3:
	return Vector3(radius+.025,.081,.001)

static func on_handle(cant: Basis) -> Basis:
	# +Z is across the knuckles on this rig. Align it with the handle so the
	# four fingers occupy separate bands as they turn into the palm.
	return cant*Basis(Vector3(-.8503,0.,.5263),Vector3(.5263,0.,.8503),Vector3.UP).orthonormalized()

static func field_cant(raise: float) -> Basis:
	return Basis.from_euler(Vector3(lerpf(.51,.032,raise),0,lerpf(-.42,-.085,raise)))
