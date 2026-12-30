extends RefCounted

# The track, hoof sounds and hit query use the same four contacts as
# the rendered animal. The hind leg has one extra joint above the hoof.
const Library = preload("res://mithila/space/company/library.gd")
const COAT = preload("res://mithila/space/company/chital.gdshader")
var rig: Skeleton3D
var parts := {}
var legs := []
var coats: Array[ShaderMaterial] = []
var lids: MeshInstance3D
var to_local_rig := Transform3D.IDENTITY

func establish(deer, identity: String) -> bool:
	var model := Library.create(Library.resolve(identity))
	if not model: return false
	var frame := model.find_child("Chital", true, false) as Node3D
	rig = model.find_children("*", "Skeleton3D", true, false).front()
	lids = model.find_child("Blink and lashes", true, false)
	# The controller already sizes each animal, including the fawn.
	model.scale = Vector3.ONE * (.822 / frame.scale.y)
	deer.deer.add_child(model)
	model.add_to_group("campaign_creature")
	to_local_rig = rig.global_transform.affine_inverse() * deer.deer.global_transform
	for i in rig.get_bone_count(): parts[rig.get_bone_name(i)] = i
	for limb in ["ForeR","ForeL","HindR","HindL"]:
		var chain := PackedInt32Array()
		for j in (5 if limb.begins_with("Hind") else 4): chain.append(parts[limb + str(j)])
		legs.append(chain)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.get_surface_override_material_count():
			var mat := mesh.get_surface_override_material(i) as ShaderMaterial
			if mat and mat.shader == COAT: coats.append(mat)
	for part in [deer.body,deer.neck,deer.head,deer.tail,deer.horns]+deer.ears+deer.legs+deer.shins+deer.soles:
		if part: part.layers = 0
	return true

func reveal(amount: float) -> void:
	for mat in coats: mat.set_shader_parameter("reveal", amount)
	if lids: lids.get_parent().visible = amount < .48

static func fold(a: Vector3, b: Vector3, first: float, second: float, sign_z: float) -> Vector3:
	var delta := b - a
	var axis := delta.normalized()
	var pole := Vector3.BACK.slide(axis).normalized() * sign_z
	var along := (first * first - second * second + delta.length_squared()) / maxf(.001,2.*delta.length())
	return a + along * axis + sqrt(maxf(.0, first * first - along * along)) * pole

func segment(id: int, next: int, a: Vector3, b: Vector3) -> void:
	var original := rig.get_bone_rest(next).origin
	var rotation := Quaternion(original.normalized(), (b-a).normalized())
	rig.set_bone_global_pose(id, Transform3D(Basis(rotation),a))

func plant(deer, i: int) -> void:
	var chain: PackedInt32Array = legs[i]
	var last := chain[chain.size()-1]
	var toe: Node3D = deer.soles[i]
	var local: Transform3D = deer.legs[i].transform * deer.shins[i].transform * toe.transform
	var pivot := Basis(Vector3.RIGHT,local.basis.get_euler().x)
	var end := to_local_rig * local.origin + pivot * Vector3.UP * rig.get_bone_global_rest(last).origin.y
	var joint := end - pivot * rig.get_bone_rest(last).origin
	var root := rig.get_bone_global_pose(rig.get_bone_parent(chain[0])) * rig.get_bone_rest(chain[0]).origin
	var a := rig.get_bone_rest(chain[1]).origin.length()
	var b := rig.get_bone_rest(chain[2]).origin.length()
	# Allow the shoulder blade to glide when the hoof reaches forward.
	root.z += .18 * (joint.z - root.z)
	if i < 2:
		root = joint + (root-joint).limit_length(a+b-.002)
		var knee := fold(root,joint,a,b,-1.)
		segment(chain[0],chain[1],root,knee)
		segment(chain[1],chain[2],knee,joint)
	else:
		var c := rig.get_bone_rest(chain[3]).origin.length()
		root = joint + (root-joint).limit_length(a+b+c-.006)
		var reach := root.distance_to(joint)
		var shin := clampf(.552 + .47*(reach-.896), absf(reach-a)+.002, minf(b+c-.001,reach+a-.001))
		var stifle := fold(root,joint,a,shin,1.)
		var hock := fold(stifle,joint,b,c,-1.)
		segment(chain[0],chain[1],root,stifle)
		segment(chain[1],chain[2],stifle,hock)
		segment(chain[2],chain[3],hock,joint)
	rig.set_bone_global_pose(chain[chain.size()-2], Transform3D(pivot,joint))
	rig.set_bone_pose(last,rig.get_bone_rest(last))

func pose(deer) -> void:
	var spine := rig.get_bone_rest(parts.Spine)
	var frame: Transform3D = deer.body.transform
	frame.origin = to_local_rig.basis * frame.origin
	rig.set_bone_pose(parts.Spine, frame * spine)
	for pair in [[parts.Neck,deer.neck],[parts.Poll,deer.head],[parts.Tail,deer.tail]]:
		rig.set_bone_pose_rotation(pair[0], pair[1].quaternion)
	for i in 2:
		var angle: Vector3 = deer.ears[i].rotation
		angle.z += .81 if i else -.81
		rig.set_bone_pose_rotation(parts.EarL if i else parts.EarR,Quaternion.from_euler(angle))
	var t := fposmod(float(deer.time) + .733 * float(deer.size), 3.71)
	if lids: lids.set_blend_shape_value(0,smoothstep(.0,.07,t)*(1.-smoothstep(.08,.19,t)))
	rig.set_bone_pose_rotation(parts.Jaw,Quaternion(Vector3.RIGHT, deer.dipping * (.062+.058*sin(deer.time*8.2))))
	for i in 4: plant(deer,i)
