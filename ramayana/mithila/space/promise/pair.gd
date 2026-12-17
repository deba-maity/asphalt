extends RefCounted
# Preserve the radius and walking distance around the fire. A wider mark
# gives the groom room to raise his forearm clear of the wedding garland.
const ORIGINAL=preload("res://scripts/paired_performance.gd")
const CENTRE=Vector3(0.,0.,-1.25)
const ARC:=.051

static func mark(identity:String,wedding:bool) -> Transform3D:
	var start:=ORIGINAL.mark(identity,wedding)
	if wedding and identity=="rama":
		start.origin=CENTRE+Basis(Vector3.UP,ARC)*(start.origin-CENTRE)
	return start

static func wrist_offset() -> Vector3:
	# Used by the offline arm baker so the original hand contact stays put.
	var start:=ORIGINAL.mark("rama",true)
	return start.affine_inverse()*(start.origin*2.-mark("rama",true).origin)
