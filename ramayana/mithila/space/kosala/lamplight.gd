extends RefCounted

# A single pinched lip and wick. The same clay light leaves the potters'
# kiln, returns to the procession road and guides Bharata through the city.
static func make(p,parent:Node3D,shadow:=true) -> MeshInstance3D:
	var lamp:MeshInstance3D=p.part("dipika",parent,Vector3.ZERO,.0,shadow)
	var light:=MeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE*.741
	light.mesh=mesh
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position=Vector3(.0,.136,.186)
	var halo:=ShaderMaterial.new()
	halo.shader=preload("res://mithila/space/kosala/wick.gdshader")
	halo.set_shader_parameter("strength",1.51)
	light.material_override=halo
	lamp.add_child(light)
	lamp.hide()
	return lamp

static func hold(p,lamp:MeshInstance3D,person) -> float:
	lamp.show()
	var focus:Vector3=p.family.bind_point(person,"spine_03",Vector3(.0,-.152,.396))
	var place:Vector3=p.hands.balance(person,focus,.108)
	lamp.global_position=place-Vector3.UP*.037
	lamp.rotation.y=person.rotation.y
	var error:float=p.hands.carry(person,place,.108,1.,.231)
	person.bends.sample()
	return error
