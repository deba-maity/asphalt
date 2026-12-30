extends Node3D

# The coils on the chest move with the ribs. The second pair follows
# the two visible wrists after the carrier pose and finger corrections.
const Cord = preload("res://mithila/space/dandaka/carving.gd")
const HEMP = Color("ba8344")
# Radii in metres every 15 degrees from the breastbone to the back.
const ARC := [.15,.155,.163,.177,.197,.212,.212,.21,.203,.183,.166,.152,.146]
var torso: MeshInstance3D
var cuffs: MeshInstance3D
var fit
var rig: Skeleton3D
var spine: int
var unbind: Transform3D
var left: int
var right: int

func attach(person: Node3D) -> void:
	name = "Binding"
	process_priority = 78
	person.add_child(self)
	fit = person.get_node("CampaignCast")
	var thread := Cord.new()
	for layer in 3:
		coil(thread,layer-1,false)
	torso = thread.finish(self)
	thread = Cord.new()
	for layer in [-1,1]:
		coil(thread,layer,true)
	# Tuck the loose end through the two turns, just above the thumbs.
	for j in 3:
		var p := Vector3(.009*(j-1),.053,.0)
		thread.rod(p+Vector3.FORWARD*.022,p+Vector3.BACK*.022,.005,.005,HEMP,8)
	cuffs = thread.finish(self)

func radius(i: int) -> float:
	return ARC[12-abs(12-posmod(i,24))]

func centre(angle: float, layer: int, small: bool) -> Vector3:
	if small:
		var end := sin(angle)
		var round_end := clampf(end*4.,-1.,1.)
		return Vector3(.093*round_end+.049*end,.052*cos(angle),.012*layer)
	var abscissa := angle*24./TAU
	var i := floori(abscissa)
	var r := cubic_interpolate(radius(i),radius(i+1),radius(i-1),radius(i+2),abscissa-i)
	r += .004*layer
	return Vector3(sin(angle)*r,1.214+.026*layer+.005*sin(angle),.043+cos(angle)*r)

func coil(thread, layer: int, small: bool) -> void:
	var count := 64 if small else 108
	var normal := Vector3.BACK if small else Vector3.UP
	var radius_m := .0107 if small else .0127
	var last := PackedVector3Array()
	for i in count+1:
		var a := TAU*i/count
		var p := centre(a,layer,small)
		var axis := centre(a+.014,layer,small)-centre(a-.014,layer,small)
		var across := axis.cross(normal).normalized()
		var row := PackedVector3Array()
		for j in 9:
			var theta := TAU*j/8.
			var twist := cos(3.*theta+a*(23. if small else 51.))
			var offset := (across*cos(theta)+normal*sin(theta))*radius_m
			row.append(p+offset*(1.+.064*twist))
			if j>0 and i>0:
				var tint := HEMP.lightened(.078+.065*twist)
				thread.section(last[j-1],last[j],row[j],row[j-1],tint,tint.darkened(.23))
		last = row

func _process(_dt: float) -> void:
	if not is_visible_in_tree(): return
	var current: Skeleton3D = fit.motion.target if fit.motion else fit.source
	if rig != current:
		rig = current
		spine = rig.find_bone("spine_02")
		unbind = rig.get_bone_global_rest(spine).affine_inverse()
		left = rig.find_bone("hand_l")
		right = rig.find_bone("hand_r")
	torso.global_transform = rig.global_transform*rig.get_bone_global_pose(spine)*unbind
	var a := rig.get_bone_global_pose(left)
	var b := rig.get_bone_global_pose(right)
	var side := b.origin.direction_to(a.origin)
	var out := (a.basis.y+b.basis.y).slide(side).normalized()
	if out.is_zero_approx(): return
	var span := clampf((.5*a.origin.distance_to(b.origin)+.049)/.142,.9,1.16)
	var axes := Basis(side*span,out.cross(side),out)
	cuffs.global_transform = rig.global_transform*Transform3D(axes,a.origin.lerp(b.origin,.5))
