extends RefCounted
# The same four silhouette markers are shared by the actor's exposed skin
# and each layer of cloth. Set them only after the final facial pose.
const Receivers := ["portrait.gdshader","sita_v3_portrait.gdshader","groom.gdshader","diadem.gdshader","mantle.gdshader","skin.gdshader","brocade.gdshader","mala.gdshader","bindings.gdshader"]
var fabrics:Array[ShaderMaterial]=[]
var unit_scale:=1.
var skin:ShaderMaterial
var digits:=PackedInt32Array()
var other:Skeleton3D
var touching:=false

func bind(actor:Node3D) -> void:
	unit_scale=absf(actor.global_basis.x.length())
	for piece:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if not piece.mesh:continue
		for i in piece.mesh.get_surface_count():
			var active:=piece.get_active_material(i) as ShaderMaterial
			if active and active.shader and active.shader.resource_path.get_file() in Receivers and not active in fabrics:
				fabrics.append(active)
				if active.shader.resource_path.get_file()=="skin.gdshader":skin=active

func finger(part:int,scale:float) -> Vector4:
	var base:=other.get_bone_global_pose(digits[part*2]).origin
	var end:=other.get_bone_global_pose(digits[part*2+1]).origin
	var point:=other.to_global(base.lerp(end,.435))
	return Vector4(point.x,point.y,point.z,scale*.0118)

func touch(partner:Skeleton3D) -> void:
	if not skin:return
	if not partner:
		if touching:skin.set_shader_parameter("companion",Projection.IDENTITY)
		touching=false
		return
	if partner!=other:
		other=partner
		digits.clear()
		for key in ["index","middle","ring"]:
			digits.append(partner.find_bone(key+"_03_r"))
			digits.append(partner.find_bone(key+"_04_leaf_r"))
		digits.append(partner.find_bone("hand_r"))
		digits.append(partner.find_bone("middle_01_r"))
		if digits.has(-1):return
	if digits.has(-1):return
	var factor:=partner.global_basis.x.length()
	var palm:=finger(3,factor)
	palm.w=.032*factor
	skin.set_shader_parameter("companion",Projection(finger(0,factor),finger(1,factor),finger(2,factor),palm))
	touching=true

func mark(p:Vector3,r:float) -> Vector4:
	return Vector4(p.x,p.y,p.z,r*unit_scale)

func update(rig:Skeleton3D,index:int,l:Vector3,r:Vector3) -> void:
	var base:=rig.global_transform*rig.get_bone_global_pose(index)
	var spheres:=Projection(mark(base*Vector3(0.,.087,.018),.104),
		mark(base*Vector3(0.,.013,.065),.057),mark(l,.052),mark(r,.052))
	for mat in fabrics:
		mat.set_shader_parameter("occluders",spheres)
