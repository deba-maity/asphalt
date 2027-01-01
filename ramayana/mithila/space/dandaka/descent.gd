extends RefCounted
# Before Jatayu names himself, let the family see a single shadow cross
# all three of them. His feet and the end of the branch share one point.
const SHADE=preload("res://mithila/space/dandaka/flightshadow.gdshader")
const FORK:=Vector3(-30.,2.523,-21.)
const PERCH:=Vector3(-31.7,2.366,-19.921)
const RIVER:=Vector3(-16.8,1.34,-32.4)
const TRACK:=Vector3(-34.484,.056,-17.276)
const LAND:=2.037
var perches:=preload("res://mithila/space/dandaka/roost.gd").new()
var limb:MeshInstance3D
var shade:MeshInstance3D
var bow:MeshInstance3D
var rush:=false
var landed:=false
var lowered:=false
var flex:=.0
var shadowed:={}
var error:=.0
var high:=.0

func dress(p,bird:Node3D) -> void:
	limb=perches.landings(p,bird,FORK,PERCH,RIVER)

func build(p) -> void:
	shade=MeshInstance3D.new()
	p.root.add_child(shade)
	shade.mesh=PlaneMesh.new()
	shade.scale=Vector3(3.763,1.,2.95)
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dark:=ShaderMaterial.new()
	dark.shader=SHADE
	dark.set_shader_parameter("strength",1.739)
	shade.material_override=dark
	shade.hide()
	bow=p.part("surya_bow",p.root,Vector3.ZERO,.0,false)
	bow.hide()

func remain(w,bird:Node3D) -> void:
	bird.visible=w.leg>=3
	if bird.visible:
		bird.position=RIVER
		bird.rotation=Vector3(.0,-.69,.0)
	shade.hide()
	limb.rotation.z=.0
	perches.branch(.0,.0)

func leave(w) -> void:
	shade.hide()
	bow.hide()
	w.props.armoury.carried[0].show()
	limb.rotation.z=.0
	perches.branch(.0,.0)

func approach(w,bird:Node3D) -> float:
	bird.show()
	var t:float=w.acting_clock if w.line==0 else maxf(2.975,w.acting_clock)
	var u:=clampf(t/LAND,.0,1.)
	var pos:=Vector3(-35.841,7.734,-11.753).bezier_interpolate(
		Vector3(-34.772,6.781,-17.54),Vector3(-31.374,4.19,-20.414),PERCH,u)
	var tip:=PERCH-FORK
	var touch:=maxf(.0,t-LAND)
	var weight:=smoothstep(.0,.179,touch)
	flex=weight*.067+sin(17.46*touch)*exp(-4.475*touch)*.081
	limb.rotation.z=flex
	var seat:Vector3=limb.to_global(tip)
	high=maxf(high,PERCH.y-seat.y)
	bird.position=pos+seat-PERCH
	var turn:=smoothstep(.291,.951,u)
	bird.rotation=Vector3(.17*sin(PI*u)-.125*weight*exp(-4.84*touch),
		lerp_angle(2.738,-.69,turn),-.279*sin(turn*PI))
	if not rush and t>.139:
		rush=true
		w.impact("wings",-10.,.932)
	if not landed and t>=LAND:
		landed=true
		w.foley.play("leaves",-9.)
	shade.visible=t<1.783
	if shade.visible:
		var progress:=clampf((t-.051)/1.64,.0,1.)
		shade.position=TRACK+Vector3(1.14*(progress-.5),.0,3.263-6.516*progress)
		shade.material_override.set_shader_parameter("lift",.76-.413*progress)
		shade.material_override.set_shader_parameter("beating",.564*absf(sin(t*4.39)))
		for id in ["rama","sita","lakshmana"]:
			var feet:Vector3=w.view.actors[id].position-shade.position
			if absf(feet.z)<.367 and absf(feet.x)<2.763:shadowed[id]=true
	var spread:=1.-smoothstep(1.797,2.994,t)
	perches.branch(flex,1.1*spread)
	return spread

func hold(w,tilt:=.0) -> void:
	var rama=w.view.actors.rama
	if tilt>.976:lowered=true
	var side:Vector3=rama.global_basis.x.normalized()
	var front:Vector3=rama.global_basis.z.normalized()
	var shaft:Vector3=(Vector3.UP+side*(.183+.87*tilt)+front*(.016+.391*tilt)).normalized()
	var cross:Vector3=(-side).slide(shaft).normalized()
	var palm:Vector3=rama.position+side*.236+front*(.429-.183*tilt)+Vector3.UP*(1.256-.402*tilt)
	palm+=w.props.hands.slot(rama,true).correction(palm,cross,shaft)
	error=maxf(error,w.props.hands.touch(rama,true,palm,cross,shaft,1.,.756))
	bow.show()
	bow.position=palm
	var arc:=front.slide(shaft).normalized()
	bow.global_basis=Basis(arc,shaft,arc.cross(shaft))
	w.props.armoury.carried[0].hide()
	rama.bends.sample()
	w.view.sync_shadow("rama")

func lens(w,line:int,f:float) -> Array:
	if line==0:
		if w.line_clock<1.269:
			var eye:=TRACK+Vector3(-1.317,4.486,3.876)
			return [eye,TRACK+Vector3(.0,.517,-.138),45.,12]
		var point:Vector3=w.props.eagle.position.lerp(PERCH,.37)+Vector3.UP*.612
		return [point+Vector3(-3.17,.62,5.166),point,43.,13]
	if line==2 and f<=.433:
		var face:Vector3=w.props.raptor.head.global_position-Vector3.UP*.127
		return [face+Vector3(-2.371+.239*f,-.129,.523+.316*f),face,32.76,15]
	if line==2 and f>.433:
		var actor=w.view.actors.rama
		var eye:Vector3=actor.eye_position()
		var middle:Vector3=eye+Vector3(.225,-.386,-.197)
		return [middle+Vector3(.913,.376,-3.023),middle,41.42,14]
	return []
