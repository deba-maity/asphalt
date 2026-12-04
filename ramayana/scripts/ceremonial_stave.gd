extends "res://scripts/bow.gd"

const MOTION:=preload("res://scripts/ceremonial_bow.gd")
var broken_at:=Transform3D.IDENTITY
var has_broken:=false
var bands: Array[MeshInstance3D]=[]
var bronze: StandardMaterial3D
var cord_tail: MeshInstance3D
var split_face: MeshInstance3D

func _ready() -> void:
	ritual=true
	super._ready()
	bronze=material(Color("ecc46d"),.52)
	for side in [1.,-1.]:
		for u in [.22,.70,.84]:
			var cuff:=CylinderMesh.new()
			cuff.top_radius=.036*(1.-u*.67)
			cuff.bottom_radius=cuff.top_radius*1.04
			cuff.height=.024 if u<.3 else .017
			cuff.radial_segments=10
			cuff.rings=0
			var ornament:=MeshInstance3D.new()
			ornament.mesh=cuff
			ornament.material_override=bronze
			wood[0 if side>0 else 1].add_child(ornament)
			bands.append(ornament)
			ornament.position=curve(u,side,0.)
	split_face=MeshInstance3D.new()
	var chip:=CylinderMesh.new()
	chip.top_radius=.022
	chip.bottom_radius=.028
	chip.height=.028
	chip.radial_segments=8
	chip.rings=0
	split_face.mesh=chip
	split_face.material_override=material(Color("e3af68"))
	wood[0].add_child(split_face)
	split_face.hide()
	cord_tail=MeshInstance3D.new()
	cord_tail.mesh=cord[0].mesh
	cord_tail.material_override=cord[0].material_override
	add_child(cord_tail)
	cord_tail.hide()
	arrow.hide()

func fragment_at(t: float) -> Transform3D:
	var spin:=Basis(Vector3.BACK,-1.47*t)*Basis(Vector3.RIGHT,.64*t)*broken_at.basis
	var local_centre:=curve(.48,1.,0.)
	var centre:=broken_at*local_centre + Vector3(.43*t, .23*t-4.905*t*t,-.39*t)
	var airborne:=Transform3D(spin,centre-spin*local_centre)
	if t<.41: return airborne
	# The butt of the loose half touches first. Rotate towards the paving about that contact.
	var settle:=smoothstep(.41,1.42,t)
	var flat:=Basis.from_euler(Vector3(.10,-.32,-PI*.5))
	var orientation:=spin.slerp(flat,settle).orthonormalized()
	var bounce:=.050*absf(sin((t-.41)*11.))*exp(-4.4*(t-.41))*settle
	var base:=centre-orientation*local_centre
	var lowest:=0.
	for k in 9:
		lowest=minf(lowest,(orientation*curve(k*.125,1.,0.)).y)
	base.y=maxf(base.y,.017-lowest+bounce)
	return Transform3D(orientation,base)

func pose_with_load(left: Vector3,right: Vector3,t: float) -> void:
	grip=MOTION.REST.lerp(left,smoothstep(.72,.93,t))
	var cant:=MOTION.orientation(t)
	var flex:=MOTION.tension(t)
	var after:=maxf(0.,t-MOTION.BREAK)
	if not broken: has_broken=false
	if broken and not has_broken:
		has_broken=true
		broken_at=Transform3D(MOTION.orientation(MOTION.BREAK),grip)
	var spring:=sin(after*36.)*exp(-9.8*after) if broken else 0.
	var lower:=cant*Basis(Vector3.RIGHT,.097*spring)
	grip_wrap.transform=Transform3D(lower,grip)
	wood[0].transform=fragment_at(after) if broken else Transform3D(cant,grip)
	wood[1].transform=Transform3D(lower,grip)
	var upper_tip:=wood[0].transform*curve(1.,1.,flex)
	var lower_tip:=wood[1].transform*curve(1.,-1.,flex)
	var rest_nock:=(upper_tip+lower_tip)*.5
	nock=rest_nock.lerp(right,smoothstep(1.55,1.94,t))
	for i in 2:
		wood[i].set_blend_shape_value(0,flex)
		for j in 3: bands[i*3+j].position=curve([.22,.70,.84][j],1. if i==0 else -1.,flex)
	split_face.visible=broken
	cord_tail.visible=broken
	if broken:
		var sag:=smoothstep(0.,.36,after)
		var knot:=upper_tip.lerp(lower_tip,.51)+Vector3(-.064*sag,-.43*sag,.060*spring)
		knot.y=maxf(.027,knot.y)
		var split:=upper_tip.lerp(knot,.48)+Vector3(0,-.064*sag,.073*spring)
		link(cord[0],upper_tip,split)
		link(cord_tail,split,knot)
		link(cord[1],lower_tip,knot)
	else:
		link(cord[0],upper_tip,nock)
		link(cord[1],lower_tip,nock)
