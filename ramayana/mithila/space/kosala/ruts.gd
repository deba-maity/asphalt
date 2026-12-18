extends RefCounted

# Wheel positions, not the middle of the chariot, describe the two arcs
# in a turn. Keep a bounded history in one draw call across stops.
const SEGMENTS:=1232
const GAUGE:=1.414
var layer:=MultiMesh.new()
var surface:=ShaderMaterial.new()
var previous:=[Vector3.INF,Vector3.INF]
var laid:=0
var at:=0

func build(parent:Node3D) -> void:
	var road:=MultiMeshInstance3D.new()
	road.name="ChariotTracks"
	var piece:=PlaneMesh.new()
	piece.size=Vector2(.31,1.)
	layer.transform_format=MultiMesh.TRANSFORM_3D
	layer.use_colors=true
	layer.mesh=piece
	layer.instance_count=SEGMENTS
	layer.visible_instance_count=0
	layer.custom_aabb=AABB(Vector3(-54.,-.2,-84.),Vector3(108.,.6,168.))
	road.multimesh=layer
	surface.shader=preload("res://mithila/space/kosala/ruts.gdshader")
	road.material_override=surface
	road.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(road)

func break_trail() -> void:
	previous[0]=Vector3.INF
	previous[1]=Vector3.INF

func draw(cart:Node3D,mode:String,index:int) -> void:
	if not mode in ["drive","quiet","ford","decoy","rejoin"]:
		break_trail()
		return
	var pebbles:=mode=="rejoin" or (mode=="decoy" and index>4)
	var depth:=.051 if pebbles else .931 if mode=="decoy" else .524
	if absf(cart.position.z)<5.1:
		break_trail()
		return
	for j in 2:
		var point:=cart.position+cart.basis.x*GAUGE*(1. if j else -1.)
		point.y=.022
		var prior:Vector3=previous[j]
		var length:=prior.distance_to(point)
		if length<.374:continue
		previous[j]=point
		if not prior.is_finite() or length>1.75:continue
		var delta:=point-prior
		var orientation:=Basis(Vector3.UP,atan2(delta.x,delta.z))
		var basis:=orientation.scaled_local(Vector3(1.,1.,length+.034))
		layer.set_instance_transform(at,Transform3D(basis,prior.lerp(point,.5)))
		layer.set_instance_color(at,Color(1.,1.,1.,depth))
		at=(at+1)%SEGMENTS
		if laid<SEGMENTS:
			laid+=1
			layer.visible_instance_count=laid
