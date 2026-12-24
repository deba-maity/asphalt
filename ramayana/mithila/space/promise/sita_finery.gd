extends "res://mithila/space/promise/silk.gd"

# The veil is pinned to the crown and both shoulders. Only the two long
# panels below the shoulders and the bells under the ear can swing freely.
var head:int
var neck:int
var ribs:int
var waist:int
var hips:int
var flowers:int
var upper_rest:Transform3D
var waist_rest:Transform3D
var hip_rest:Transform3D
var joint_anchors:=PackedVector3Array()
var flower_anchor:=Vector3.ZERO
var flower_offset:=.0
var lift:=Vector2.ZERO
var lift_rate:=Vector2.ZERO
var hem_angle:=Vector2.ZERO
var panel_clearance:=.0

func bind(skeleton:Skeleton3D)->void:
	super.bind(skeleton)
	head=rig.find_bone("Head")
	neck=rig.find_bone("neck_01")
	ribs=rig.find_bone("spine_03")
	waist=rig.find_bone("spine_02")
	hips=rig.find_bone("pelvis")
	flowers=rig.find_bone("GarlandEnd")
	if flowers>=0:flower_anchor=rig.get_bone_global_rest(flowers).origin
	upper_rest=rig.get_bone_global_rest(ribs)
	waist_rest=rig.get_bone_global_rest(waist)
	hip_rest=rig.get_bone_global_rest(hips)
	for id in joints:joint_anchors.append(rig.get_bone_global_rest(id).origin)

func bell(i:int,skull:Transform3D,root:Vector3)->void:
	var id:=joints[i]
	var side:=1. if labels[i]=="BellL" else -1.
	var base:=rig.get_bone_rest(id)
	var target:=skull*base
	var shift:=sway[i]
	var limit:=clampf(side*shift.y,-.16,.285)
	# Test the inside of the bell rim against the moving neck capsule.
	var axis:=Basis.from_euler(Vector3(shift.x,.0,limit*side))
	var rim:=target*(axis*Vector3(-side*.005,-.023,.002))
	var gap:=.058-rim.distance_to(Geometry3D.get_closest_point_to_segment(rim,root,skull.origin))
	if gap>.0:limit=minf(.32,limit+gap/.023)
	if limit!=side*shift.y:
		shift.y=limit*side
		speed[i].y=.0
	sway[i]=shift
	rig.set_bone_pose_rotation(id,(base.basis*Basis.from_euler(Vector3(shift.x,.0,shift.y))).get_rotation_quaternion())

# Motion is evaluated in the bind coordinates of the chest. The outer pleat
# sweeps a smaller arc than the middle of the fabric. Let it follow the
# waist with a delay and project it out of the skirt when Sita steps back.
func panel(i:int,low:Transform3D,dt:float,fresh:bool)->void:
	var id:=joints[i]
	var left:=labels[i]=="VeilL"
	var sign_x:=1. if left else -1.
	var index:=0 if left else 1
	var base:=rig.get_bone_rest(id)
	var anchor:=joint_anchors[i]
	var pleat:=Vector3(sign_x*.126,.953,-.182)
	var hip_point:=low*Vector3(sign_x*.123,.964,-.128)
	var roll:=clampf((hip_point.x-sign_x*.123)*.82,-.105,.105)
	# The spine rotates from the modelling stance when the vow starts.
	# Measure the skirt in the animated frame, where it hangs directly
	# underneath the shoulders. Using its bind offset pins both panels.
	var target:=clampf(-hip_point.z*1.23,-.057,.115)
	# An exact critically damped step is stable across changes in frame rate.
	var delta:=lift[index]-target
	var k:=8.7 if left else 8.1
	var step:=lift_rate[index]+delta*k
	var decay:=exp(-dt*k)
	lift[index]=target if fresh else target+(delta+dt*step)*decay
	lift_rate[index]=.0 if fresh else (lift_rate[index]-dt*step*k)*decay
	var fold:=sway[i]
	fold.y=clampf(fold.y+roll,-.145,.145)
	fold.x=clampf(fold.x+lift[index],-.062,.214)
	var corner:=anchor+Basis.from_euler(Vector3(fold.x,fold.y*.32,fold.y))*(pleat-anchor)
	var contact:=corner.z-(hip_point.z-.008)
	if contact>.0:
		fold.x=minf(.26,fold.x+contact/(anchor.y-pleat.y))
		speed[i].x=maxf(.0,speed[i].x)
	hem_angle[index]=fold.x
	var rot:=Basis.from_euler(Vector3(fold.x,fold.y*.32,fold.y))
	panel_clearance=minf(panel_clearance,hip_point.z-(anchor+rot*(pleat-anchor)).z)
	rig.set_bone_pose_rotation(id,(base.basis*rot).get_rotation_quaternion())

func tick(dt:float)->void:
	var fresh:=not warm or dt<.001 or dt>.14
	super.tick(dt)
	var skull:=rig.get_bone_global_pose(head)
	var collar:=rig.get_bone_global_pose(neck).origin
	var back:=upper_rest*rig.get_bone_global_pose(ribs).affine_inverse()
	var low:=back*rig.get_bone_global_pose(hips)*hip_rest.affine_inverse()
	panel_clearance=1.
	for i in joints.size():
		if labels[i].begins_with("Bell"):bell(i,skull,collar)
		elif labels[i].begins_with("Veil"):panel(i,low,dt,fresh)
	if flowers<0:return
	# Drive the bottom of the existing garland spring away from the sash
	# as the upper spine bends. Keep both shoulder attachments untouched.
	var base:=rig.get_bone_rest(flowers)
	var bend:=base.basis.inverse()*Basis(rig.get_bone_pose_rotation(flowers))
	var lower:=back*rig.get_bone_global_pose(waist)*waist_rest.affine_inverse()
	var blossom:=flower_anchor+bend*(Vector3(.0,1.257,.169)-flower_anchor)
	var chest_edge:=lower*Vector3(.0,1.257,.154)
	var offset:=clampf(chest_edge.z+.011-blossom.z,.0,.022)
	flower_offset=offset if fresh else maxf(offset,flower_offset*exp(-dt*16.))
	rig.set_bone_pose_position(flowers,base.origin+upper_rest.basis.inverse()*Vector3(.0,.0,flower_offset))
