extends "res://scripts/bow.gd"

# Keep the bow's origin on its handle for objectives which let the
# player strike a limb or the archer's hand. Geometry is in bow space.
const Hand = preload("res://scripts/chapter_hand.gd")
const Shot = preload("res://mithila/space/archery.res")
var armoured := false
var released := -1.
var last_pull := 0.

func fit(body, props, prince: bool) -> void:
	if not body.player.has_animation_library("range"):
		body.player.add_animation_library("range", Shot)
	armoured = prince
	body.rig.add_child(self)
	props.dress_bow(self)
	hide()

# The prince's raised chest plate extends into a conventional draw.
# Approach the corner of the jaw from outside the lip of the plate.
static func clear_plate(body, cant: Basis, point: Vector3, pull: float) -> Vector3:
	var head: Vector3 = body.rig.get_bone_global_pose(body.head_index).origin
	return point.lerp(head + cant * Vector3(-.124,-.012,.130),smoothstep(.36,.987,pull))

func aim(body, target: Vector3, dt: float, clock: float, pull: float) -> void:
	show()
	if pull < last_pull-.01 and pull < .43: released = -1.
	last_pull = pull
	if released >= .0: released += dt
	var release := smoothstep(.0,.063,released)
	var t := 1.04 + pull*.68 if released < .0 else 1.763 + minf(.431,released)
	var delta: Vector3 = target-body.position
	body.rotation.y = rotate_toward(body.rotation.y, atan2(delta.x,delta.z),dt*5.73)
	body.acting("range/Shoot",dt,t,clock,{},.0,"resolve",target)
	var wrist: Transform3D = body.rig.get_bone_global_pose(body.wrist_l)
	var cant := wrist.basis.orthonormalized()*Hand.on_handle(Basis.IDENTITY).transposed()
	var left := wrist*Hand.marker(Hand.FIELD_RADIUS)
	var right: Vector3 = body.rig.get_bone_global_pose(body.wrist_r)*Vector3(.0,.084,.018)
	if armoured: right = clear_plate(body,cant,right,pull)
	transform = Transform3D(cant,left)
	var point := cant.transposed()*(right-left)
	pose(Vector3.ZERO, point, Basis.IDENTITY, pull, release, point, t, Vector3.BACK)

func loose_arrow() -> Vector3:
	released = .0
	arrow.hide()
	return global_position
