extends RefCounted

# The offline IK baker and the runtime blocking use the same stage coordinates.
static func mark(identity: String, wedding: bool) -> Transform3D:
	var left:=identity!="rama"
	var yaw: float=(1.08 if wedding else .95) if left else (-1.04 if wedding else -1.16)
	var place:=Vector3(-.292,0.,.015) if left else Vector3(.323,0.,.165)
	if not wedding and left: place.x=-.338
	var size:=.934 if identity=="sita" else 1.
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),place)

static func vow(t: float) -> Vector3:
	var raise:=smoothstep(1.62,2.73,t)
	var settle:=smoothstep(2.87,3.53,t)
	return Vector3(.006,1.095+.105*raise-.014*settle,.205-.015*raise+.010*settle)

static func offering(t: float,side: String) -> Vector3:
	var extend:=smoothstep(.48,2.19,t)
	var breath:=.003*sin(1.4*t)
	var left:=side=="l"
	return Vector3(.087 if left else -.087,1.206+.092*extend+breath+(.003 if left else -.003),.209+.095*extend+(0. if left else .007))

static func teak(t: float) -> Vector3:
	var a:=offering(t,"l")
	var b:=offering(t,"r")
	var x:=(a-b).normalized()
	var z:=x.cross(Vector3.UP).normalized()
	var socket:=Transform3D(Basis(x,z.cross(x),z),(a+b)*.5+Vector3.UP*.040)
	# Contact the near sandal at its carved rim, clear of the brass toe post.
	return mark("bharata",false)*(socket*Vector3(.081,.010,-.023))
