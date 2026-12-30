extends RefCounted

# Bring the legs under the weight first. The back, elbows and tail reach
# the earth in sequence. All targets are in skeleton space.
var body := preload("res://mithila/space/kosala/family.gd").Body.new()
var amount := .0

func bind(rig: Skeleton3D) -> void:
	body.bind(rig)

func restore() -> void:
	body.restore()
	amount = .0

func settle(sink: float) -> void:
	amount = sink
	if sink <= .0001: return
	var rig := body.rig
	var hip := body.preserve("pelvis")
	var origin := rig.get_bone_global_pose(hip).origin
	var left := rig.get_bone_global_pose(rig.find_bone("foot_l")).origin
	var right := rig.get_bone_global_pose(rig.find_bone("foot_r")).origin
	var hips := smoothstep(.0,.72,sink)
	var lean := smoothstep(.193,.937,sink)
	var rest := smoothstep(.366,1.,sink)
	var at := origin.lerp(Vector3(.0,.201,-.094),hips)
	at.z -= sin(PI*hips)*.097
	var axes := rig.get_bone_global_pose(rig.get_bone_parent(hip))
	rig.set_bone_pose_position(hip,axes.affine_inverse()*at)
	body.rotation("pelvis",Basis(Vector3.RIGHT,-1.309*lean)*body.rest.pelvis.basis,hips)
	var knees := smoothstep(.0,.872,sink)
	body.leg(true,left,-.971,Vector3(.217,.106,.678),knees,rest)
	body.leg(false,right,-.897,Vector3(-.197,.102,.706),knees,rest)
	body.bow(-.263*lean+.147*sin(PI*hips))
	for joint in ["spine_01", "spine_02", "spine_03", "neck_01", "Head"]:
		var angle := -1.475 if joint=="Head" else -1.704
		var settle_basis: Basis = Basis(Vector3.RIGHT,angle)*body.rest[joint].basis
		if joint == "Head": settle_basis = Basis(Vector3.BACK,-.212)*settle_basis
		body.rotation(joint,settle_basis,rest)
	for side: float in [-1.,1.]:
		body.resting_arm(side,lean)
	var base := rig.find_bone("Tail00")
	if base < 0 or rig.get_bone_pose_scale(base).x < .01: return
	var tail := smoothstep(.12,.891,sink)
	for j in 7:
		var joint := body.preserve("Tail%02d"%j)
		var tip := rig.find_bone("Tail%02d"%(j+1))
		if joint < 0 or tip < 0: break
		var from := rig.get_bone_global_rest(joint)
		var delta := rig.get_bone_global_rest(tip).origin-from.origin
		var angle := -.324+.26*j
		var draw := Vector3(-cos(angle),0.,sin(angle))
		var floor_y := .071+.016*cos(j*1.31)
		draw.y = clampf((floor_y-rig.get_bone_global_pose(joint).origin.y)/delta.length(),-.64,.49)
		body.rotation("Tail%02d"%j,Basis(Quaternion(delta.normalized(),draw.normalized()))*from.basis,tail)
