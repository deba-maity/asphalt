extends RefCounted

# Near ranks use the same individual costumes as the cast, including
# the shield on the off hand. Distant ranks share the old instanced mesh.
const Extra = preload("res://mithila/space/company/extra.gd")
const HIDDEN := Transform3D(Basis(Vector3(.0001,0,0),Vector3(0,.0001,0),Vector3(0,0,.0001)),Vector3(0,-8.,0))
var labels: PackedStringArray
var troops := {}
var actors := {}
var grips := {}
var sockets := {}
var torsos: Array[Transform3D] = []
var root: Node3D
var eye := Vector3.ZERO
var named := false
var distance := 18.
var limit := 18
var live := 0

func bind(parent: Node3D, roles: PackedStringArray, quality: int, commanders := false) -> void:
	root = parent
	labels = roles
	torsos.resize(roles.size())
	named = commanders
	if quality == 0 and not named:
		distance = 12.
		limit = 8
	if named: distance = 32.
	elif labels.size() <= 14: distance = 25.

func begin(camera: Camera3D) -> void:
	if not root: return
	eye = root.to_local(camera.global_position) if camera else Vector3.ZERO
	live = 0

func equip(j: int, full := false) -> bool:
	var actor := Extra.new()
	if not actor.fit(root,labels[j],full): return false
	actors[j] = actor
	var fitting := actor.model.find_child("hand_rFitting*",true,false) as Node3D
	if fitting and fitting.get_child_count():
		var part := fitting.get_child(0) as Node3D
		grips[j] = fitting
		sockets[j] = fitting.transform*part.transform
	return true

func place(j: int, at: Transform3D, torso: Transform3D, clock: float, phase: float, pace: float) -> bool:
	torsos[j] = torso
	var bound := distance+(1.75 if troops.has(j) else .0)
	var close := eye.distance_squared_to(at.origin)<bound*bound
	var priority := named or (j < 14 and labels.size() <= 21)
	if not close or (live >= limit and not priority):
		if troops.erase(j): actors[j].model.hide()
		return false
	if not actors.has(j) and not equip(j): return false
	var actor: Extra = actors[j]
	troops[j] = true
	live += 1
	# Keep infantry of the same unit at different heights. Captains
	# retain their designed stature and equipment even when wings swap.
	var size := actor.stature if named else lerpf(1.,actor.stature,.72)
	actor.play(at.scaled_local(Vector3.ONE*size),clock+.941*j,phase,pace)
	if grips.has(j): grips[j].show()
	return true

func armed(j: int) -> bool:
	return troops.has(j) and grips.has(j)

func launch_point(j: int, fallback: Transform3D, lift: float) -> Transform3D:
	if not armed(j): return fallback
	# A flying lance takes over from the authored handpiece at the
	# actual palm. Keep the bend and grip intact as the upper arm lifts.
	var actor: Extra = actors[j]
	var rig := actor.rig
	var upper := rig.find_bone("upperarm_r")
	var joint := rig.find_bone("hand_r")
	if upper < 0 or joint < 0: return fallback
	var frame := root.global_transform.affine_inverse()*rig.global_transform
	var palm: Transform3D = frame*rig.get_bone_global_pose(joint)*sockets[j]
	if not is_zero_approx(lift):
		var shoulder := rig.get_bone_global_pose(upper)
		var turn := Basis(Vector3.RIGHT,-.53*lift)
		actor.orient(upper,turn*shoulder.basis)
		palm = frame*rig.get_bone_global_pose(joint)*sockets[j]
	grips[j].hide()
	fallback.origin = palm.origin
	return fallback
