extends "res://mithila/space/company/hand_prop.gd"

var daughter:Node3D
var elder:Node3D
var received:=.0

func corner(person:Node3D,left:bool) -> Vector3:
	var side:=1. if left else -1.
	var point:=Vector3(.051*side,.084,.026)
	var wrist:=palm(person,left)
	# The normal weapon grip leaves a gap the width of a sword handle.
	# Close the last two joints around the fabric, in the final wrist frame.
	var cast=person.get_node_or_null("CampaignCast")
	if cast and cast.motion and cast.motion.arms.size()==2:
		var weight:float=person.rig.get_meta(&"handle_l" if left else &"handle_r",.0)
		if weight>.01:
			var rig:Skeleton3D=cast.motion.target
			var arm=cast.motion.arms[0 if left else 1]
			var local:=rig.global_transform.affine_inverse()*wrist
			var suffix:="_l" if left else "_r"
			for is_thumb in [false,true]:
				var joint:=rig.find_bone(("thumb_01" if is_thumb else "index_02")+suffix)
				var tip:=rig.find_bone(("thumb_03" if is_thumb else "index_03")+suffix)
				if mini(joint,tip)<0:continue
				var pivot:=rig.get_bone_global_pose(joint).origin
				var current:=rig.get_bone_global_pose(tip).origin-pivot
				var aim:=local*(point+Vector3(.005*side,-.011 if is_thumb else .012,.0))-pivot
				arm.aim(joint,current,current.lerp(aim,smoothstep(.2,.98,weight)))
	return to_local(wrist*point)

func _process(_dt:float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(daughter) or not is_instance_valid(elder):return
	var shade:=get('material_override') as ShaderMaterial
	shade.set_shader_parameter("near_hand",corner(daughter,false))
	shade.set_shader_parameter("far_hand",corner(elder,true).lerp(corner(daughter,true),received))
