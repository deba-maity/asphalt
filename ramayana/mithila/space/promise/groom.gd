extends RefCounted
# The short hairs follow lip, cheek and brow controls. The long beard
# responds to the jaw and settles under gravity independently of speech.
var source:PackedVector3Array
var marks:=PackedVector3Array()
var fibre:=ShaderMaterial.new()
var head:MeshInstance3D
var prior:=Quaternion.IDENTITY
var primed:=false
var trail:=Vector3.ZERO
var velocity:=Vector3.ZERO

func bind(owner:MeshInstance3D,groom:ArrayMesh,strands:Texture2D)->void:
	head=owner
	source=groom.get_meta("anchors")
	marks.resize(10)
	var node:=MeshInstance3D.new()
	node.mesh=groom
	node.name="Silver"
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fibre.shader=preload("res://mithila/space/promise/groom.gdshader")
	fibre.set_shader_parameter("strands",strands)
	node.material_override=fibre
	owner.add_child(node)

func follow(weights:PackedFloat32Array,dt:float)->void:
	marks.fill(Vector3.ZERO)
	for i in mini(28,weights.size()):
		var a:=weights[i]
		if a<.00001:continue
		for k in range(1,10):marks[k]+=source[i*10+k]*a
	fibre.set_shader_parameter("anchors",marks)
	if dt<=.0001 or not head.is_inside_tree():return
	var rot:=head.global_basis.orthonormalized().get_rotation_quaternion()
	var shift:=Vector3.ZERO
	if primed:
		shift=rot.inverse()*(prior*Vector3(.0,-.104,.115))-Vector3(.0,-.104,.115)
	primed=true
	prior=rot
	var gravity:=rot.inverse()*Vector3.DOWN
	var target:=Vector3(gravity.x*.038,.0,clampf(gravity.z*.025,-.005,.016))
	target+=shift.limit_length(.009)*.039/maxf(.01,dt)
	var step:=minf(.066,dt)
	while step>.00001:
		var h:=minf(step,1./120.)
		velocity+=((target-trail)*246.-velocity*23.)*h
		trail=(trail+velocity*h).limit_length(.024)
		step-=h
	fibre.set_shader_parameter("trail",trail)
