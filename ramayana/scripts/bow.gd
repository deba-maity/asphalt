extends Node3D

# The limbs flex through a morph target; the two string segments track the nock.
var ritual := false
var grip := Vector3.ZERO
var nock := Vector3.ZERO
var hook := 0.
# A bow can belong to an actor's scene while someone else holds it.
var hand_weight := 1.
# Released fingers, with the arms still following the grip between bows.
var exchanging := false
var hand_turn := .0
var clip_time := -1.
# Optional drawing-hand mark. During a release the fingers stay beside
# the jaw while the string travels forward on its own.
var draw_hand := Vector3.INF
var broken := false
var wood: Array[MeshInstance3D]=[]
var cord: Array[MeshInstance3D]=[]
var arrow: Node3D
var grip_wrap: MeshInstance3D
var ends: Array[Vector3]=[]
static var field_limbs: Array[ArrayMesh]=[]
var carry_tilt:=Vector2.ZERO
var tilt_speed:=Vector2.ZERO
var last_palm:=Vector3.INF
var last_velocity:=Vector3.ZERO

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
		if ritual:
			limb.mesh=make_limb(sign_y)
		else:
			var i:=0 if sign_y>0 else 1
			if field_limbs.size()<=i: field_limbs.append(make_limb(sign_y))
			limb.mesh=field_limbs[i]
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
	var rings:=49 if ritual else 31
	var sides:=12 if ritual else 8
	var rest:=PackedVector3Array()
	var bent:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var ids:=PackedInt32Array()
	for j in rings:
		var t:=float(j)/(rings-1)
		var width:=lerpf(.030 if ritual else .020,.0048,t)+.010*sin(PI*t)
		if ritual:
			width+=.006*exp(-pow((t-.80)/.064,2.))+.004*exp(-pow((t-.92)/.04,2.))
		for k in sides:
			var phi:=TAU*k/sides
			var radial:=Vector3(cos(phi)*width,0,sin(phi)*width*.52)
			rest.append(curve(t,side,0.)+radial)
			bent.append(curve(t,side,1.)+radial)
			normals.append(Vector3(cos(phi),0,sin(phi)*1.8).normalized())
			uv.append(Vector2(float(k)/sides,t))
	for j in rings-1:
		for k in sides:
			var a:=j*sides+k
			var b:=j*sides+(k+1)%sides
			if side>0: ids.append_array([a,b,a+sides,b,b+sides,a+sides])
			else: ids.append_array([a,a+sides,b,b,a+sides,b+sides])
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

func carried_step(palm: Vector3,dt: float) -> void:
	if not last_palm.is_finite() or dt<=.0001 or dt>.09:
		last_palm=palm
		last_velocity=Vector3.ZERO
		carry_tilt=Vector2.ZERO
		tilt_speed=Vector2.ZERO
		return
	var velocity:=(palm-last_palm)/dt
	var acceleration:=(velocity-last_velocity)/dt
	last_palm=palm
	last_velocity=velocity
	var desired:=Vector2(-acceleration.z,acceleration.x)*.005
	desired=desired.limit_length(.103)
	# The closed-form spring is stable through a missed frame at either frame cap.
	var delta:=carry_tilt-desired
	var term:=tilt_speed+13.*delta
	var decay:=exp(-13.*dt)
	carry_tilt=desired+(delta+term*dt)*decay
	tilt_speed=(tilt_speed-term*13.*dt)*decay

func pose(left: Vector3,right: Vector3,cant: Basis,draw: float,loose: float,carry: Vector3,t: float,resting: Vector3) -> void:
	clip_time=t
	# Once seated, the hand follows the archer through release and
	# recovery. Only the string should spring forward to the grip.
	draw_hand=right if t>=.78 else Vector3.INF
	grip=left
	var after:=maxf(0.,t-1.76)
	var vibration:=sin(after*47.)*exp(-13.*after)*loose
	var flex:=draw*(1.-loose)+.090*vibration
	var recoil:=carry_tilt.x*1.6 if t<0. else 0.
	var neutral:=left+cant*(curve(1.,1.,flex+recoil)+curve(1.,-1.,flex-recoil))*.5
	neutral+=cant*Vector3(.003*vibration,0.,.041*vibration)
	var seated:=smoothstep(.52,.78,t)
	hook=seated*(1.-loose)
	nock=neutral.lerp(right,hook)
	grip_wrap.transform=Transform3D(cant,left)
	for i in 2:
		var side:=1. if i==0 else -1.
		var twist:=cant
		var snap:=Vector3.ZERO
		if broken:
			twist=twist.rotated(Vector3.RIGHT,side*.41)
			snap=Vector3(0,side*.065,-.056)
		wood[i].transform=Transform3D(twist,left+snap)
		var limb_flex:=flex+side*recoil
		wood[i].set_blend_shape_value(0,limb_flex)
		var tip:=left+snap+twist*curve(1.,side,limb_flex)
		cord[i].visible=not broken
		if not broken: link(cord[i],tip,nock)
	arrow.visible=not ritual and t>=0. and loose<.3
	if arrow.visible:
		place_reed(right,carry,t,resting)

# A costume can have a different reach. Slide the flexed wood and keep
# the string attached, leaving grip and nock for gameplay.
func fit_draw(handle: Vector3, serving: Vector3, shaft: Vector3) -> void:
	grip_wrap.position=handle
	for i in 2:
		wood[i].position=handle
		var flex:=wood[i].get_blend_shape_value(0)
		var tip:=wood[i].transform*curve(1.,1. if i==0 else -1.,flex)
		link(cord[i],tip,serving)
	if arrow.visible:arrow.align_from(serving,shaft)

func place_reed(right: Vector3,carry: Vector3,t: float,resting: Vector3) -> void:
	var acquire:=smoothstep(.24,.40,t)
	var handoff:=smoothstep(.39,.78,t)
	var start:=carry.lerp(right,acquire).lerp(nock,handoff)
	var directed:=(grip-nock+Vector3(0,.044,0)).normalized()
	arrow.align_from(start,resting.slerp(directed,handoff).normalized())
