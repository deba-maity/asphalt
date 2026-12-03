extends Node3D

# The limbs flex through a morph target; the two string segments track the nock.
var ritual := false
var grip := Vector3.ZERO
var nock := Vector3.ZERO
var broken := false
var wood: Array[MeshInstance3D]=[]
var cord: Array[MeshInstance3D]=[]
var arrow: Node3D
var grip_wrap: MeshInstance3D
var ends: Array[Vector3]=[]

func material(color: Color,metal: float=0.) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=.41 if metal>.1 else .76
	return m

func _ready() -> void:
	var stave:=material(Color.WHITE,.22 if ritual else .075)
	stave.albedo_texture=preload("res://actors/bow-laminate.webp")
	stave.roughness=.54 if ritual else .70
	var string_mat:=material(Color("cbae78"))
	var bronze:=material(Color("c7a373") if ritual else Color("6e4731"),.24 if ritual else .04)
	bronze.albedo_texture=preload("res://actors/bow-grip.webp")
	for sign_y in [1.,-1.]:
		var limb:=MeshInstance3D.new()
		limb.mesh=make_limb(sign_y)
		limb.material_override=stave
		add_child(limb)
		wood.append(limb)
		var line:=MeshInstance3D.new()
		var cy:=CylinderMesh.new()
		cy.top_radius=.0032 if not ritual else .006
		cy.bottom_radius=cy.top_radius
		cy.height=1.
		cy.radial_segments=5
		cy.rings=0
		line.mesh=cy
		line.material_override=string_mat
		add_child(line)
		cord.append(line)
	var wrap:=CylinderMesh.new()
	wrap.top_radius=.022 if not ritual else .029
	wrap.bottom_radius=wrap.top_radius*.86
	wrap.height=.149
	wrap.radial_segments=12
	wrap.rings=2
	grip_wrap=MeshInstance3D.new()
	grip_wrap.mesh=wrap
	grip_wrap.material_override=bronze
	add_child(grip_wrap)
	arrow=preload("res://scripts/arrow.gd").new()
	add_child(arrow)

func curve(t: float,side: float,flex: float) -> Vector3:
	var height:=1.04 if ritual else .73
	var sweep:=.31 if ritual else .205
	return Vector3(.014*sin(t*PI),side*height*(t-.12*flex*t*t),
			-sweep*(t*t+.25*sin(PI*t))-.17*flex*pow(t,1.7)+.066*smoothstep(.83,1.,t))

func make_limb(side: float) -> ArrayMesh:
	const RINGS:=49
	const SIDES:=12
	var rest:=PackedVector3Array()
	var bent:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var ids:=PackedInt32Array()
	for j in RINGS:
		var t:=float(j)/(RINGS-1)
		var width:=lerpf(.030 if ritual else .020,.0048,t)+.010*sin(PI*t)
		if ritual:
			width+=.006*exp(-pow((t-.80)/.064,2.))+.004*exp(-pow((t-.92)/.04,2.))
		for k in SIDES:
			var phi:=TAU*k/SIDES
			var radial:=Vector3(cos(phi)*width,0,sin(phi)*width*.52)
			rest.append(curve(t,side,0.)+radial)
			bent.append(curve(t,side,1.)+radial)
			normals.append(Vector3(cos(phi),0,sin(phi)*1.8).normalized())
			uv.append(Vector2(float(k)/SIDES,t))
	for j in RINGS-1:
		for k in SIDES:
			var a:=j*SIDES+k
			var b:=j*SIDES+(k+1)%SIDES
			if side>0: ids.append_array([a,b,a+SIDES,b,b+SIDES,a+SIDES])
			else: ids.append_array([a,a+SIDES,b,b,a+SIDES,b+SIDES])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=rest
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=ids
	var morph:=[]
	morph.resize(Mesh.ARRAY_MAX)
	morph[Mesh.ARRAY_VERTEX]=bent
	morph[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape("Loaded")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[morph])
	return mesh

func link(piece: Node3D,a: Vector3,b: Vector3) -> void:
	var ray:=b-a
	var d:=maxf(.001,ray.length())
	var y:=ray/d
	var x:=Vector3.RIGHT.cross(y)
	if x.length_squared()<.001: x=Vector3.FORWARD.cross(y)
	x=x.normalized()
	piece.transform=Transform3D(Basis(x,y*d,x.cross(y).normalized()),(a+b)*.5)

func pose(left: Vector3,right: Vector3,raised: float,draw: float,loose: float,carry: Vector3,t: float,inspecting: float=0.) -> void:
	grip=left
	var cant:=Basis.from_euler(Vector3(lerpf(.51,.032,raised),0,lerpf(-.42,-.085,raised)))
	if inspecting>0.:
		cant=cant.slerp(Basis.from_euler(Vector3(1.29,-.14,-.15)),inspecting)
	var flex:=draw*(1.-loose)
	var neutral:=left+cant*Vector3(0,0,curve(1.,1.,flex).z)
	var seated:=raised if ritual else smoothstep(.52,.78,t)
	nock=neutral.lerp(right,seated*(1.-loose))
	grip_wrap.transform=Transform3D(cant,left)
	for i in 2:
		var side:=1. if i==0 else -1.
		var twist:=cant
		var snap:=Vector3.ZERO
		if broken:
			twist=twist.rotated(Vector3.RIGHT,side*.41)
			snap=Vector3(0,side*.065,-.056)
		wood[i].transform=Transform3D(twist,left+snap)
		wood[i].set_blend_shape_value(0,flex)
		var tip:=left+snap+twist*curve(1.,side,flex)
		cord[i].visible=not broken
		if not broken: link(cord[i],tip,nock)
	arrow.visible=not ritual and t>=0. and loose<.3
	if arrow.visible:
		var acquire:=smoothstep(.24,.40,t)
		var handoff:=smoothstep(.39,.78,t)
		var start:=carry.lerp(right,acquire).lerp(nock,handoff)
		var resting:=Vector3(.54,-.84,.012)
		var directed:=(left-nock+Vector3(0,.044,0)).normalized()
		var direction:=resting.slerp(directed,handoff).normalized()
		arrow.align_from(start,direction)
