extends RefCounted
# Sky contact is attached to the floor, independent of the sun projection.
# Batch two small patches per nearby performer into a single draw.
var batch:=MultiMesh.new()
const RANGE:=16.
const INK:=preload("res://mithila/space/promise/sole.gdshader")

func setup(root:Node3D)->void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.46,1.73)
	batch.mesh=plane
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.instance_count=16
	batch.visible_instance_count=0
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	var paint:=ShaderMaterial.new()
	paint.shader=INK
	paint.render_priority=-5
	node.material_override=paint
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

func update(actors:Dictionary,camera:Camera3D,quality:int,wedding:bool)->void:
	var count:=0
	var tree:=camera.get_tree()
	var cast:=tree.get_nodes_in_group("campaign_cast")
	var extras:=tree.get_nodes_in_group("campaign_extra")
	var needed:=(actors.size()+cast.size()+extras.size())*2
	if needed>batch.instance_count:batch.instance_count=needed+16
	for actor in actors.values():
		if not actor.visible:continue
		var position:Vector3=actor.global_position
		if camera.global_position.distance_squared_to(position)>RANGE*RANGE:continue
		if camera.is_position_behind(position):continue
		var amount:=1.-smoothstep(9.,RANGE,camera.global_position.distance_to(position))
		if quality==0:amount*=.62
		if wedding and actor.actor in ["rama","sita"]:amount*=.48
		for i in 2:
			var heel:Vector3=actor.feet.mark(i,true)
			var toe:Vector3=actor.feet.mark(i,false)
			count=put(count,heel,toe,amount)
	for person in cast:
		if not person.forest or not person.motion or not person.is_visible_in_tree():continue
		count=contact(count,person.motion.target,camera,quality)
	for extra in extras:
		# Mounted keepers do not cast foot shadows on the road below.
		if not extra.is_visible_in_tree() or not extra.has_meta(&"foot_rig"):continue
		var rig:Skeleton3D=extra.get_meta(&"foot_rig")
		if rig:count=contact(count,rig,camera,quality)
	if batch.visible_instance_count!=count:batch.visible_instance_count=count

func contact(count:int,rig:Skeleton3D,camera:Camera3D,quality:int)->int:
	if rig.get_viewport()!=camera.get_viewport():return count
	var distance:=camera.global_position.distance_to(rig.global_position)
	if distance>RANGE or camera.is_position_behind(rig.global_position):return count
	var amount:=(1.-smoothstep(9.,RANGE,distance))*(.62 if quality==0 else 1.)
	for side in ["_l","_r"]:
		var ankle:=rig.find_bone("foot"+side)
		var ball:=rig.find_bone("ball"+side)
		if ankle<0 or ball<0:continue
		var a:=rig.to_global(rig.get_bone_global_pose(ankle).origin)
		var b:=rig.to_global(rig.get_bone_global_pose(ball).origin)
		var heel:=a.lerp(b,-.24)
		var toe:=a.lerp(b,1.36)
		heel.y=a.y-.074
		toe.y=b.y-.021
		count=put(count,heel,toe,amount)
	return count

func put(count:int,heel:Vector3,toe:Vector3,amount:float)->int:
	var lift:=maxf(.0,minf(heel.y,toe.y))
	if lift>.76:return count
	var join:=(heel+toe)*.5
	# Carpets and their inlaid borders stand up to 21 mm above the tiles.
	join.y=.026
	var d:=Vector2(toe.x-heel.x,toe.z-heel.z)
	var t:=Transform3D(Basis(Vector3.UP,atan2(d.x,d.y)),join)
	var packet:=Color(d.length(),clampf(heel.y-.004,0.,1.),clampf(toe.y-.004,0.,1.),amount*(1.-smoothstep(.39,.76,lift)))
	batch.set_instance_transform(count,t)
	batch.set_instance_custom_data(count,packet)
	return count+1
