extends "res://mithila/space/company/extra.gd"

# The bank defenders' Watch clip begins its draw at 1.26 and reaches
# the anchor at 2.38 (archers.py). The encounter controls the release.
const CENTRE := Vector3(.073,-.0365,-.005)
var wrist := -1
var mount: Node3D
var arrow: Node3D
var previous := .0
var reload_at := -.5
var stagger := .0
var size := 1.

func station(root: Node3D, index: int) -> bool:
	if not fit(root, "RakshasaArcher"): return false
	wrist = rig.find_bone("hand_l")
	mount = model.find_child("hand_lFitting",true,false)
	if mount: arrow = mount.get_node_or_null("The arrow")
	if not arrow or wrist < 0:
		model.queue_free()
		return false
	stagger = float(index)*1.727
	size = (.985+.043*sin(stagger))/stature
	return true

func at_draw(marker: Node3D, clock: float, tension: float, retreat: float) -> void:
	var pull := clampf(tension,.0,1.)
	if previous > .86 and pull < previous-.003: reload_at = clock+.544
	previous = pull
	var take := 1.26+1.12*pull
	take += .187*minf(pull,1.-pull)*sin(.977*clock+stagger)
	var fleeing := smoothstep(.0,.325,retreat)
	player.seek(lerpf(take,.673+.254*sin(2.4*clock+stagger),fleeing),true)
	arrow.visible = clock >= reload_at and retreat <= .0
	var phase := retreat*3.7/1.39+stagger
	if retreat > .0:
		plant(0,fposmod(phase,1.),fleeing)
		plant(3,fposmod(phase+.5,1.),fleeing)
	var shoulder := .012*sin(stagger+clock*2.51)
	var yaw := lerpf(deg_to_rad(-51.),-.567,fleeing)+shoulder*(1.-pull)
	model.basis = Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size)
	# The existing aim/hit and projectile code uses this invisible marker.
	# Read the live wrist before the BoneAttachment update for this frame.
	var palm := rig.global_transform * rig.get_bone_global_pose(wrist) * mount.transform
	marker.global_position = palm * CENTRE
