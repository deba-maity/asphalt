extends RefCounted

# The fruit tree and carved spring remain in the district. Picking
# takes away just the hanging stems. Drawing water tilts the same reed
# visible when walking through the grove.
const FRUIT:=[Vector3(-.79,1.32,-.3),Vector3(-.21,1.79,-.44),Vector3(.37,1.55,-.48),Vector3(.901,1.27,-.39)]
const ORCHARD:=Vector3(15.,.0,-18.)
const SPRING:=Vector3(10.,.0,-39.)
const HANDLE:=Vector3(.0,.516,-.734)
const BASINS:=[Vector3(-.701,.0,-.738),Vector3(.701,.0,-.738)]
const HEARTH:=Vector3(-12.91,.0,-1.13)
const PILLARS:=[Vector3(-15.718,.0,-1.496),Vector3(-10.102,.0,-1.496)]
const FIGS:=[
	Vector4(-16.759,-4.377,.63,1.02),
	Vector4(-6.715,-4.799,-1.922,.963),
	Vector4(13.062,-11.304,-2.814,1.243)]

var reed:MeshInstance3D
var outlet:MeshInstance3D
var flow:=ShaderMaterial.new()
var caught:Array[MeshInstance3D]=[]

static func reserve(clearings:Array) -> void:
	clearings.append(Rect2(3.825,-45.416,12.73,6.679))
	clearings.append(Rect2(-16.033,-3.859,6.237,6.527))
	clearings.append(Rect2(-10.041,-13.117,4.281,3.214))

static func boundary(at:Vector3) -> Vector3:
	# Move two sal trees off the exit through the orchard. The fruit,
	# path markers and camera positions remain at their original marks.
	if at.x==13.:at.z=-21.01
	elif at.x==10.:at.z=-20.62
	return at

static func landscape(layout:Dictionary) -> void:
	layout.solids.append([16.713,-17.465,.682,.689,3.484])
	layout.solids.append([10.,-41.961,10.99,3.892,2.286])
	for side:float in [-1.,1.]:
		layout.solids.append([10.+side*2.394,-40.413,1.711,1.617,.611])
	for p:Vector3 in PILLARS:
		layout.solids.append([p.x,p.z,.728,.728,2.254])
	for fig:Vector4 in FIGS:
		for i in 5:
			var d:=(i-2)*1.118*fig.w
			layout.solids.append([fig.x+d*cos(fig.z),fig.y-d*sin(fig.z),1.216*fig.w,1.414*fig.w,(4.37 if i==2 else .832)*fig.w])

static func build(w,root:Node3D) -> void:
	var scenery=w.district.scenery
	scenery.prop(root,"HostTree",ORCHARD)
	scenery.prop(root,"HostTreeLeaves",ORCHARD).material_override=w.props.leaves_in_view()
	scenery.prop(root,"SpringSteps",SPRING)
	scenery.prop(root,"VigilMandala",HEARTH)
	for p:Vector3 in PILLARS:
		scenery.prop(root,"PrayerPost",p)
	var trees:Array[Transform3D]=[]
	for fig:Vector4 in FIGS:
		var basis:=Basis(Vector3.UP,fig.z).scaled(Vector3.ONE*fig.w)
		trees.append(Transform3D(basis,Vector3(fig.x,.0,fig.y)))
	scenery.group(root,"OfferingTree",trees)
	scenery.group(root,"OfferingTreeLeaves",trees).material_override=w.props.leaves_in_view()

static func meal(w,stage:Node3D,tray:Node3D,p:Vector3) -> void:
	var scenery=w.district.scenery
	scenery.prop(tray,"AutumnFruit",Vector3(-.089,.134,.0),.74,.731)
	scenery.prop(tray,"AutumnFruit",Vector3(.089,.134,.0),-1.976,.731)
	var bowl:MeshInstance3D=scenery.prop(stage,"CatchBowl",p)
	var fill:MeshInstance3D=scenery.prop(bowl,"BowlSurface",Vector3.UP*.126,.0,.18)
	var water:=ShaderMaterial.new()
	water.shader=preload("res://mithila/space/scenery/gathering.gdshader")
	water.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	water.set_shader_parameter("dusk",w.view.pigments.sunset)
	fill.material_override=water

static func ceremony(w,stage:Node3D,p:Vector3,opening:bool,veil:Array) -> void:
	var scenery=w.district.scenery
	scenery.prop(stage,"VigilHearth",p)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/scenery/contact.gdshader")
	ink.set_shader_parameter("floor_height",.013)
	scenery.prop(stage,"VigilShade",p).material_override=ink
	var flames:MeshInstance3D=scenery.prop(stage,"VigilWicks",p)
	var wick:=ShaderMaterial.new()
	wick.shader=preload("res://mithila/space/scenery/lamplight.gdshader")
	flames.material_override=wick
	flames.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		var at:=p+Vector3((i-1)*1.1,.022,.53)
		var flowers:MeshInstance3D=scenery.prop(stage,"VigilGarland",at)
		flowers.lod_bias=4.
		if opening:
			flowers.scale=Vector3.ONE*.078
			veil.append(flowers)

func prepare(w,root:Node3D,at:Vector3) -> void:
	var scenery=w.district.scenery
	flow.shader=preload("res://mithila/space/scenery/gathering.gdshader")
	flow.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	flow.set_shader_parameter("dusk",w.view.pigments.sunset)
	reed=scenery.prop(root,"TiltReed",at+HANDLE)
	var rim:MeshInstance3D=scenery.prop(reed,"WetReed",Vector3.ZERO)
	rim.material_override=flow
	rim.lod_bias=8.
	var jets:MeshInstance3D=scenery.prop(root,"SevenStreams",at)
	jets.material_override=flow
	jets.extra_cull_margin=.23
	jets.lod_bias=12.
	outlet=scenery.prop(root,"ReedSpill",at)
	outlet.material_override=flow
	outlet.extra_cull_margin=1.821
	outlet.lod_bias=12.
	for loc:Vector3 in BASINS:
		var bowl:MeshInstance3D=scenery.prop(root,"CatchBowl",at+loc,.0,1.53)
		var water:MeshInstance3D=scenery.prop(bowl,"BowlSurface",Vector3.UP*.073)
		water.material_override=flow
		caught.append(water)
	rest()

func rest() -> void:
	if not is_instance_valid(reed):return
	reed.rotation.z=.0
	pour(.0,[1.,1.])

func pour(angle:float,levels:Array) -> void:
	flow.set_shader_parameter("lean",reed.rotation.z)
	for i in 2:
		var water:=caught[i]
		water.visible=levels[i]>.0
		water.position.y=.073+levels[i]*.062
		var r:float=.132+levels[i]*.057
		water.scale=Vector3(r,1.,r)
	outlet.visible=absf(angle)>.061
	if not outlet.visible:return
	var side:=0 if angle<.0 else 1
	var mouth:=Vector3(-.725 if side==0 else .725,.087,.0)
	flow.set_shader_parameter("outlet",HANDLE+reed.basis*mouth)
	flow.set_shader_parameter("level",1.53*caught[side].position.y-.006)
