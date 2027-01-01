extends RefCounted
# The moving branch has the same pivot as the descent. Its leafy pad and
# the pad caught on the river log yield as the claws curl around them.
const TURN:=-.69
const SAL:=Vector3(-30.,.0,-21.)
const WASH:=Vector3(-16.8,.0,-32.4)
var bough:MeshInstance3D
var perch:Node3D
var cradle:MeshInstance3D
var riverside:MeshInstance3D
var offset:=Transform3D.IDENTITY
var fitted:=false

static func reserve(boxes:Array) -> void:
	# From the airborne entrance to the over-the-shoulder lens.
	boxes.append(Rect2(-37.91,-22.61,10.11,12.32))
	boxes.append(Rect2(-22.14,-35.89,8.84,7.3))

static func bare(p:Vector2) -> bool:
	return Rect2(-37.24,-20.92,5.97,8.).has_point(p) or Rect2(-21.063,-32.166,3.838,3.013).has_point(p)

static func landscape(layout:Dictionary) -> void:
	layout.solids.append([SAL.x,SAL.z,1.935,1.91,4.691])
	layout.solids.append([SAL.x+3.224,SAL.z+.21,3.368,2.672,1.511])
	layout.solids.append([WASH.x+.29,WASH.z,1.574,1.326,.555])

static func bark(w) -> ShaderMaterial:
	if not w.view.stage_branches:
		w.view.stage_branches=w.props.material.duplicate()
		w.view.stage_branches.set_shader_parameter("garden_wood",true)
	return w.view.stage_branches

static func trees(w,root:Node3D) -> void:
	var site=w.district.scenery
	site.prop(root,"SentrySal",SAL).material_override=bark(w)
	site.prop(root,"SentryLeaves",SAL).material_override=w.props.leaves_in_view()
	site.prop(root,"WashedStump",WASH,TURN).material_override=bark(w)
	site.prop(root,"SentryRidge",SAL)
	site.prop(root,"StrandGravel",WASH)

func landings(p,bird:Node3D,fork:Vector3,tip:Vector3,river:Vector3) -> MeshInstance3D:
	# The presentation pedestal cannot move through the air with its model.
	# Use the two local supports on this route, including the fallback asset.
	for label in ["Weathered basalt","Perch"]:
		var plinth:=bird.find_child(label,true,false) as Node3D
		if plinth:plinth.hide()
	fitted=p.raptor.plumage.fitted
	if not fitted:offset=Transform3D(Basis(Vector3.BACK,.003),Vector3(.0,.0175,.042))
	trees(p.w,p.root)
	var site=p.w.district.scenery
	bough=site.prop(p.root,"SentryBough",fork)
	bough.material_override=bark(p.w)
	perch=p.bundle(bough,tip-fork)
	cradle=site.prop(perch,"PerchKnot",Vector3.ZERO)
	var log_end:Node3D=p.bundle(p.root,river)
	log_end.rotation.y=TURN
	riverside=site.prop(log_end,"PerchKnot",Vector3.ZERO)
	for pad:MeshInstance3D in [cradle,riverside]:pad.material_override=bark(p.w)
	branch(.0,.0)
	bank(.0)
	return bough

func moss(pad:MeshInstance3D,drop:float) -> void:
	# Hold the underside against the branch, 1.332 m under the chest mark.
	var squash:=drop/.546
	var scale:=Basis.from_scale(Vector3(1.,1.-squash,1.))
	pad.transform=Transform3D(scale,Vector3.DOWN*(1.332*squash))*offset

func branch(flex:float,curl:float) -> void:
	perch.basis=Basis(Vector3.BACK,-flex)*Basis(Vector3.UP,TURN)
	var weight:=minf(1.,curl*5.05)*(1.-smoothstep(.585,.893,curl))
	moss(cradle,(.257 if fitted else .172)*weight)

func bank(curl:float) -> void:
	var weight:=minf(1.,curl*5.61)*(1.-smoothstep(.763,1.172,curl))
	moss(riverside,(.291 if fitted else .199)*weight)
