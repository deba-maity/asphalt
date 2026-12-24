extends "res://mithila/space/promise/silk.gd"

# Rama's existing earrings and bead strings use the driven springs in silk.gd.
# Constrain their free ends in anatomical space after the final acting pose.
var neck: int
var chest: int
var head: int
var flowers: int
var lower: int
var rib_rest: Transform3D
var waist_rest: Transform3D
var corrections:=PackedFloat32Array()
var flower_offset:=.0

func bind(skeleton: Skeleton3D) -> void:
	super.bind(skeleton)
	neck=rig.find_bone("neck_01")
	chest=rig.find_bone("spine_03")
	lower=rig.find_bone("spine_02")
	head=rig.find_bone("Head")
	flowers=rig.find_bone("GarlandEnd")
	rib_rest=rig.get_bone_global_rest(chest)
	waist_rest=rig.get_bone_global_rest(lower)
	corrections.resize(joints.size())

# The edge of the hoop is 31 mm below the pierced lobe. Test its inner
# rim against the upper neck capsule, letting the head rotate freely.
func guard_hoop(i:int,parent:Transform3D,a:Vector3,b:Vector3)->void:
	var id:=joints[i]
	var side:=1. if labels[i].ends_with("L") else -1.
	var pin:=parent*rig.get_bone_rest(id)
	var lateral:=pin.basis.x.normalized()*side
	var swing:=sway[i]
	var hit:=false
	for edge:float in [-.012,.0,.012]:
		var rotation:=Basis.from_euler(Vector3(swing.x,.0,swing.y))
		var point:=pin*(rotation*Vector3(side*.003,-.029,edge))
		var nearest:=Geometry3D.get_closest_point_to_segment(point,a,b)
		var away:=point-nearest
		var gap:=.065-away.length()
		if gap>.0 and away.dot(lateral)>.0:
			swing.y=side*minf(.28,side*swing.y+gap/.029)
			hit=true
	if hit:
		sway[i]=swing
		speed[i].y=side*maxf(.0,side*speed[i].y)
		var axis:=Basis.from_euler(Vector3(swing.x,.0,swing.y))
		rig.set_bone_pose_rotation(id,(rig.get_bone_rest(id).basis*axis).get_rotation_quaternion())

# The sternum and rib surfaces are measured in metres in the bind pose.
# Use the nearer of the upper chest and bent lower rib cage as a stop.
static func rib_surface(p:Vector3)->float:
	var xx:=absf(p.x)
	var depth:=.151-.46*xx*xx
	var cleft:=(1.-smoothstep(.004,.073,xx))*.024*smoothstep(1.385,1.468,p.y)
	return depth-cleft-.062*smoothstep(1.401,1.53,p.y)

func guard_beads(i:int,relative:Transform3D,relax:float)->void:
	var id:=joints[i]
	var base:=rig.get_bone_rest(id)
	var shift:=rib_rest.basis*(rig.get_bone_pose_position(id)-base.origin)
	var outer:=labels[i]=="MalaOuter"
	var gap:=.0
	for side:float in [-1.,1.]:
		var knot:=(Vector3(.063*side,1.354,.161) if outer else Vector3(.024*side,1.444,.122))+shift
		var probe:=relative*knot if outer else knot
		gap=maxf(gap,rib_surface(probe)+.005-probe.z)
	# Contact is immediate, release is damped. Moving the weighted low arc
	# leaves the pins on the collarbones in place.
	corrections[i]=minf(.019,maxf(gap,corrections[i]*relax))
	if corrections[i]>.00001:
		shift.z+=corrections[i]
		rig.set_bone_pose_position(id,base.origin+rib_rest.basis.inverse()*shift)

func tick(dt:float)->void:
	super.tick(dt)
	var skull:=rig.get_bone_global_pose(head)
	var cervical:=rig.get_bone_global_pose(neck)
	var ribs:=rig.get_bone_global_pose(chest)*rib_rest.affine_inverse()
	var waist:=rig.get_bone_global_pose(lower)*waist_rest.affine_inverse()
	var relative:=waist.affine_inverse()*ribs
	var relax:=exp(-dt*14.) if dt>.001 and dt<.14 else .0
	for i in joints.size():
		if labels[i].begins_with("Kundala"):
			guard_hoop(i,skull,cervical.origin,skull.origin)
		elif labels[i].begins_with("Mala"):
			guard_beads(i,relative,relax)
	if flowers<0:return
	var base:=rig.get_bone_rest(flowers)
	var delta:=base.basis.inverse()*Basis(rig.get_bone_pose_rotation(flowers))
	var anchor:=rig.get_bone_global_rest(flowers).origin
	var blossom:=relative*(anchor+delta*(Vector3(.0,1.27,.178)-anchor))
	var correction:=clampf(rib_surface(blossom)+.013-blossom.z,.0,.025)
	flower_offset=maxf(correction,flower_offset*relax)
	rig.set_bone_pose_position(flowers,base.origin+rib_rest.basis.inverse()*Vector3(.0,.0,flower_offset))
