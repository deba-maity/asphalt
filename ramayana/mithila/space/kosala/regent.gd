extends RefCounted
# Bharata holds court beneath the trees. The last shot returns to the
# same royal audience chamber in which the coronation was announced.
const FIELD:=Vector3(.0,.0,11.47)
const PAIR:=FIELD+Vector3(.0,.506,.053)
var w
var seat:MeshInstance3D
var canopy:MeshInstance3D
var whisk:MeshInstance3D
var petition:MeshInstance3D
var court:Node3D
var placed:=false
var at_seat:=.0
var duty:=false
var departed:=false

func build(walk) -> void:
	w=walk
	var p=w.props
	court=p.bundle(p.root,FIELD)
	var kit=w.district.scenery
	seat=kit.prop(court,"RegentSeat",Vector3.ZERO)
	w.view.silhouette.cast_mesh(seat)
	kit.prop(court,"Kovidara",Vector3.ZERO)
	canopy=p.part("chhatra",court)
	whisk=p.part("chauri",court)
	petition=p.part("petition",court)
	kit.prop(court,"RegentWeave",Vector3(.0,.006,1.477))
	for k in 2:
		var banner:MeshInstance3D=p.part("kovidara",court,Vector3(2.693 if k else -2.693,.0,-1.929),.48 if k else -.662,false)
		banner.scale=Vector3.ONE*1.343
	cushion_contact(p.sandals)
	update_leg()


static func cushion_contact(pair:Node3D) -> void:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://mithila/space/kosala/cushion.gdshader")
	material.set_shader_parameter("rest",PAIR)
	var receiver:=PlaneMesh.new()
	receiver.size=Vector2(.526,.476)
	var patch:=MeshInstance3D.new()
	patch.mesh=receiver
	patch.material_override=material
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pair.add_child(patch)


func settle() -> void:
	w.props.sandals.position=PAIR
	w.props.sandals.rotation=Vector3.ZERO

func update_leg() -> void:
	var ready:bool=w.leg>=2
	var pair=w.props.sandals
	court.show()
	pair.visible=ready
	petition.visible=ready
	canopy.visible=ready
	whisk.visible=ready
	if ready:
		settle()
		canopy.position=Vector3(-.695,.821,-.438)
		canopy.rotation=Vector3(.133,.0,-.267)
		whisk.position=Vector3(.663,.151,.117)
		whisk.rotation=Vector3(.171,.0,-1.324)
		petition.position=Vector3(.0,.088,.59)
		petition.rotation=Vector3.ZERO

func stage(scene:String) -> Vector3:
	if scene=="empty":
		departed=true
		w.props.sandals.hide()
		court.hide()
		w.props.palace.enter("regent")
		return w.props.CHAMBER
	court.show()
	w.props.sandals.show()
	settle()
	petition.visible=scene!="consecrate"
	canopy.show()
	whisk.visible=scene!="consecrate"
	return FIELD

func dedicate(line:int,f:float) -> void:
	var a=w.view.actors
	var brother=a.bharata
	var b=w.props.family
	var p=w.props
	var shoes=p.sandals
	var lower:=smoothstep(.067,.387,f) if line==0 else 1.
	var kneel:=smoothstep(.285,.712,f) if line==0 else 1.
	var set_down:=smoothstep(.461,.739,f) if line==0 else 1.
	var release:=smoothstep(.718,.808,f) if line==0 else 1.
	var rise:=smoothstep(.391,.951,f) if line==1 else .0
	var hold:=1.-release
	brother.rotation.y=PI
	brother.position=FIELD+Vector3(.0,.0,.741)
	b.body(brother).lower(kneel*(1.-rise),.093+.58*set_down-.418*release,true,false)
	if lower<.99:
		p.trust.raise_to_head(brother,1.-lower)
	else:
		var hand:Vector3=b.bind_point(brother,"spine_03",Vector3(.0,-.109,.399))
		var point:Vector3=(hand-Vector3.UP*.031).lerp(PAIR,set_down)
		var fit:Vector3=p.hands.balance(brother,point+Vector3.UP*.031,.163)
		shoes.position=fit.lerp(point+Vector3.UP*.031,release)-Vector3.UP*.031
		shoes.rotation=Vector3.ZERO
		var d:float=p.hands.carry(brother,shoes.position+Vector3.UP*.031,.163,hold,.237)
		if set_down>.991 and release<.01:at_seat=maxf(at_seat,shoes.position.distance_to(PAIR)+d)
		if release>.999:
			placed=true
			b.namaste(brother,1.,.068)
	var elder=a.sumantra
	var forward:Vector3=elder.global_basis.z
	var position:Vector3=b.bind_point(elder,"upperarm_l",Vector3(.073,-.192,.314))
	canopy.global_position=position
	canopy.rotation=Vector3(.063,.0,-.477*set_down)
	p.hands.touch(elder,true,position,elder.global_basis.x,forward,1.,.74)
	brother.bends.sample()
	elder.bends.sample()

func pose(scene:String,line:int,f:float) -> void:
	var a=w.view.actors
	var b=w.props.family
	var elder=a.sumantra
	var brother=a.bharata
	var final:=scene=="report"
	var retainer=a.shatrughna if final else elder
	elder.position=FIELD+Vector3(-1.084,.0,.311)
	elder.rotation.y=1.84
	brother.position=FIELD+Vector3(.893,.0,-.29)
	brother.rotation.y=-1.112
	a.shatrughna.position=FIELD+Vector3(-1.739,.0,-1.119)
	a.shatrughna.rotation.y=.873
	a.vasishtha.position=FIELD+Vector3(2.144,.0,-1.344)
	a.vasishtha.rotation.y=-.886
	b.namaste(a.vasishtha,1.,.041)
	if final:
		var old:Vector3=elder.position
		elder.position=a.shatrughna.position
		a.shatrughna.position=old
		elder.rotation.y=.873
		a.shatrughna.rotation.y=1.856
		b.namaste(elder,1.,-.069)
	else:b.namaste(a.shatrughna,1.,-.069)
	if scene=="consecrate":dedicate(line,f)
	else:
		settle()
		var nod:=sin(PI*smoothstep(.0,.819,f)) if line==1 else .0
		b.body(brother).bow(.047+.164*nod)
		b.body(retainer).lower(1.,.237+.184*nod,false,false)
		var palm:Vector3=b.bind_point(brother,"upperarm_r",Vector3(-.104,-.213,.361))
		canopy.global_position=palm
		canopy.rotation=Vector3(.047,.0,.312+.017*sin(w.acting_clock*1.66))
		b.raise_hand(brother,false,palm,1.,.84)
		var guard:Vector3=b.bind_point(brother,"upperarm_l",Vector3(.054,-.36,.278))
		whisk.global_position=guard
		whisk.rotation=Vector3(.35+.283*sin(w.acting_clock*1.67),-.81-.391*sin(w.acting_clock*1.47),.601)
		b.raise_hand(brother,true,guard,1.,.84)
		var offer:Vector3=b.bind_point(retainer,"spine_03",Vector3(.0,-.182,.41))
		petition.global_position=offer
		petition.rotation.y=retainer.rotation.y
		for side:float in [-1.,1.]:
			var hand:Vector3=offer+retainer.global_basis.x.normalized()*.126*side-Vector3.UP*.039
			b.raise_hand(retainer,side>0.,hand,1.,.39)
		if final:duty=true
	for id in ["bharata","shatrughna","vasishtha","sumantra"]:w.view.sync_shadow(id)

func lens(scene:String,line:int,f:float) -> Array:
	if scene=="empty":
		var focus:Vector3=w.props.CHAMBER+Vector3(0.,1.034,-2.31)
		var dolly:=lerpf(3.414,7.219,f)
		return [focus+Vector3(.19*(1.-f),.23+.711*f,dolly),focus,33.,12]
	if scene=="consecrate":
		if line==0:
			var mark:Vector3=w.props.sandals.position
			if f<.52:
				var at:=mark.lerp(PAIR,.493)
				return [at+Vector3(3.239,.534,.833),at,32.,15]
			var at:=mark.lerp(PAIR,.36)+Vector3.UP*.055
			return [at+Vector3(1.32,.384,.388),at,26.,16]
		var at:=FIELD+Vector3(-.42,1.25,.0)
		return [at+Vector3(-.67,.174,4.517-.434*f),at,34.,17]
	if scene=="report":
		if line==0:
			var heir=w.view.actors.shatrughna
			var at:Vector3=heir.eye_position()+Vector3(.248,-.124,.0)
			return [at+Vector3(1.173,.281,1.933),at,29.,19]
		var at:Vector3=w.view.actors.bharata.eye_position()
		at=at.lerp(PAIR,.06+.882*smoothstep(.254,1.,f))
		return [at+Vector3(-.924+.748*f,.318,2.139-.54*f),at,30.,20]
	if line==0:
		var focus:=FIELD+Vector3(.0,.563,.087)
		var pan:=smoothstep(.16,.951,f)
		var pull:=1.142+4.927*pan
		return [focus+Vector3(-.071+.28*pan,.436+.56*pan,pull),focus+Vector3.UP*.603*pan,26.+7.*pan,10]
	var centre:=FIELD+Vector3(.074,1.192,.0)
	return [centre+Vector3(-.258+.695*f,.237,4.858-.376*f),centre,32.,11]
