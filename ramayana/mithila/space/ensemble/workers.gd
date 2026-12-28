extends RefCounted
const LOOM=preload("res://mithila/space/ensemble/workers.gdshader")
const ROLES=["vanaraworker","vanarascout","vanarawarrior"]
var material:ShaderMaterial

func gather(deck)->void:
	material=ShaderMaterial.new()
	material.shader=LOOM
	var companies:=[[],[],[]]
	for cell:Vector2i in deck.states:
		if cell.y<2 or cell.y>deck.end.y-1 or cell.x==2 or deck.states[cell]=="L":continue
		companies[(cell.x+cell.y*2)%3].append(cell)
	var feet=MultiMesh.new()
	feet.transform_format=MultiMesh.TRANSFORM_3D
	var plane=PlaneMesh.new()
	plane.size=Vector2(1.027,1.134)
	feet.mesh=plane
	feet.instance_count=companies[0].size()+companies[1].size()+companies[2].size()
	var number=0
	for i in ROLES.size():
		if companies[i].is_empty():continue
		var group=MultiMesh.new()
		group.transform_format=MultiMesh.TRANSFORM_3D
		group.use_custom_data=true
		group.use_colors=true
		group.mesh=load("res://mithila/space/ensemble/"+ROLES[i]+".res")
		group.instance_count=companies[i].size()
		for j in companies[i].size():
			var cell:Vector2i=companies[i][j]
			var at:Vector3=deck.at(cell)
			var seed:=float(cell.x*37+cell.y*71)
			var angle:float=(-1. if cell.x>2 else 1.)*(1.123+.27*sin(seed*3.349))
			var size:float=.974+.052*sin(seed*1.647)
			group.set_instance_transform(j,Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*size),at))
			feet.set_instance_transform(number,Transform3D(Basis.IDENTITY,at+Vector3.UP*.023))
			number+=1
			group.set_instance_color(j,Color.WHITE)
			group.set_instance_custom_data(j,Color(fposmod(seed*.0175,6.283),1.22+.16*cos(seed),fposmod(seed*.725,1.),1.))
		var unit:=MultiMeshInstance3D.new()
		unit.name="Causeway_"+ROLES[i]
		unit.multimesh=group
		unit.material_override=material
		unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		deck.root.add_child(unit)
	if number==0:return
	var shadows=MultiMeshInstance3D.new()
	var ink=ShaderMaterial.new()
	ink.shader=preload("res://sets/contact.gdshader")
	ink.set_shader_parameter("density",.57)
	shadows.material_override=ink
	shadows.multimesh=feet
	shadows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.root.add_child(shadows)

func tick(time:float)->void:
	if material:material.set_shader_parameter("clock",time)
