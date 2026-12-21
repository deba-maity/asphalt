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
	if actors.size()*2>batch.instance_count:batch.instance_count=actors.size()*2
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
			var lift:=maxf(.0,minf(heel.y,toe.y))
			if lift>.76:continue
			var join:=(heel+toe)*.5
			join.y=.013
			var d:=Vector2(toe.x-heel.x,toe.z-heel.z)
			var t:=Transform3D(Basis(Vector3.UP,atan2(d.x,d.y)),join)
			var packet:=Color(d.length(),clampf(heel.y-.004,0.,1.),clampf(toe.y-.004,0.,1.),amount*(1.-smoothstep(.39,.76,lift)))
			batch.set_instance_transform(count,t)
			batch.set_instance_custom_data(count,packet)
			count+=1
	if batch.visible_instance_count!=count:batch.visible_instance_count=count
