extends RefCounted

# Ayodhya 7–8. Manthara comes down from the decorated roof to tell the
# queen. Kaikeyi rewards the messenger. The nurse drops the ornament.
const BED:=Vector3(164.,.0,-1.971)
const TOSS:=Vector3(164.129,1.254,-.972)
const THROW:=Vector3(-.741,-.67,1.407)
const FALL:=Vector3(.0,-4.905,.0)
const CENTRE:=Vector3(163.96,1.179,-1.101)
var w
var ornament:MeshInstance3D
var shade:MeshInstance3D
var surface:=ShaderMaterial.new()
var offering:=false
var taken:=false
var sounded:=false
var solid:=false
var gap:=.0
var flight:=.0

func build(journey) -> void:
	w=journey
	ornament=w.props.part("reward",w.props.root)
	ornament.hide()
	shade=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(.236,.19)
	surface.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	shade.mesh=plane
	shade.material_override=surface
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.hide()
	w.props.root.add_child(shade)
	flight=(sqrt(THROW.y*THROW.y+19.62*(TOSS.y-.067))+THROW.y)/9.81

func on_roof(line:int,f:float) -> bool:
	return line==0 and f<.597

func pose(line:int,f:float) -> void:
	var queen=w.view.actors.kaikeyi
	var maid=w.view.actors.manthara
	var b=w.props.family
	var hands=w.props.hands
	var first:=smoothstep(.614,.997,f) if line==0 else 1.
	var rise:=smoothstep(.0,.489,f) if line==1 else 1. if line>=2 else .0
	var exchange:=smoothstep(.311,.781,f) if line==1 else 1. if line>=2 else .0
	var accept:=smoothstep(.431,.817,f) if line==1 else 1. if line>=2 else .0
	var withdraw:=smoothstep(.826,.991,f) if line==1 else 1. if line>=2 else .0
	var reject:=smoothstep(.0,.191,f) if line==2 else 1. if line==3 else .0
	var recoil:=smoothstep(.194,.372,f) if line==2 else 1. if line==3 else .0
	var alert:=smoothstep(.091,.723,f) if line==3 else .0
	queen.position=BED+Vector3(-.421-.057*recoil,.0,.024+.39*rise)
	queen.rotation.y=lerp_angle(.437+.49*first,1.348,rise)-.98*alert
	b.body(queen).lower(1.-rise,.224+.441*sin(PI*rise),false,true)
	b.body(queen).bow(.094*exchange-.142*recoil+.267*alert)
	if on_roof(line,f):
		var deck:Vector3=w.props.street.roof.DECK
		maid.position=deck+Vector3(.524,.0,-1.209)
		maid.rotation.y=3.046-.172*f
		b.body(maid).bow(.235+.123*f)
		hands.touch(maid,true,deck+Vector3(.303,1.018,-1.496),Vector3.DOWN,Vector3.FORWARD,1.,.317)
		hands.touch(maid,false,deck+Vector3(.832,1.018,-1.496),Vector3.DOWN,Vector3.FORWARD,1.,.308)
		w.district.grade.set_shader_parameter("gold",.198)
	else:
		w.district.grade.set_shader_parameter("gold",.0)
		maid.position=BED+Vector3(.438+.218*(1.-first),.0,.941-.579*first+.083*recoil)
		maid.rotation.y=-1.721+.466*reject-.359*recoil
		b.body(maid).bow(.193+.089*exchange-.116*reject+.27*recoil)
		var shoulder:Vector3=b.bind_point(queen,"upperarm_r",Vector3.ZERO)
		var palm:Vector3=shoulder+queen.global_basis*Vector3(.097,-.235,.399)
		var pos:=palm.lerp(CENTRE,exchange).lerp(TOSS,reject)
		# Offer the left lip of the bangle on Kaikeyi's upturned fingers.
		# Manthara takes the opposite edge with her palm facing down.
		ornament.rotation=Vector3(.21+.686*exchange,.0,.417*reject)
		var near:=ornament.basis*Vector3(-.087,-.041,.002)
		var far:=ornament.basis*Vector3(.083,.025,-.020)
		var up:=Vector3.UP.lerp(ornament.basis.y,.768).normalized()
		# Roll the thumb under the gold rim, with the first knuckle on
		# top. Pitch the palm toward the elbow as she turns to drop it.
		var pinch:=Basis(-up,-ornament.basis.x,up.cross(ornament.basis.x))
		pinch=pinch*Basis(Vector3.RIGHT,.21)*Basis(Vector3.BACK,.79)
		var forward:Vector3=queen.global_basis.z.normalized().lerp(Vector3.RIGHT,exchange).normalized()
		if line==0 or (line==1 and f<.67):
			var correction:Vector3=hands.slot(queen,false).correction(pos+near,up,forward)
			pos+=correction
		var seen:=smoothstep(.618,.968,f) if line==0 else 1.
		var one:float=hands.touch(queen,false,pos+near,up,forward,seen*(1.-withdraw),.296)
		var two:float=hands.touch(maid,true,pos+far,pinch.x,pinch.y,accept*(1.-recoil),.845)
		if accept>.991 and withdraw<.027:gap=maxf(gap,maxf(one,two))
		if exchange>.951:offering=true
		if accept>.978:taken=true
		ornament.visible=seen>.1
		ornament.position=pos
		if seen<.999:ornament.position=hands.slot(queen,false).position-near
		if line==2 and f>=.191:cast_down((f-.191)*w.line_time)
		if line==3:cast_down(2.)
		if line==2:
			var warn:=sin(PI*smoothstep(.336,.923,f))
			var arm:Vector3=b.bind_point(maid,"upperarm_r",Vector3.ZERO)
			hands.touch(maid,false,arm+Vector3(-.392,.077,.241),Vector3.UP,Vector3.LEFT,warn,.197)
	for person in [queen,maid]:
		person.bends.sample()
		if person.sari:person.sari.tick(.0)
	for id in ["kaikeyi","manthara"]:w.view.sync_shadow(id)

func cast_down(seconds:float) -> void:
	var t:=minf(seconds,flight)
	var hit:=TOSS+THROW*t+FALL*t*t
	ornament.position=hit
	shade.visible=hit.y<.284
	shade.position=Vector3(hit.x,.009,hit.z)
	surface.set_shader_parameter("strength",.63*(1.-smoothstep(.061,.29,hit.y)))
	ornament.rotation=Vector3(.896+9.3*t,.441*t,.417+1.34*t)
	if seconds<flight:return
	if not sounded:
		w.foley.play("bangle",-12.)
		sounded=true
	# Shortening bounces, with rolling friction after the last impact.
	var elapsed:=seconds-flight
	var hop:=elapsed
	var interval:=.19
	for i in 4:
		if hop<interval:break
		hop-=interval
		interval*=.489
	var roll:=1.-exp(-5.91*elapsed)
	ornament.position+=Vector3(-.137,.0,.234)*roll
	ornament.rotation=Vector3(-.761*(1.-roll),1.17*roll,.934*(1.-roll)*cos(25.*elapsed))
	ornament.position.y=.017+.052*(1.-roll)+4.905*maxf(.0,hop*(interval-hop))
	shade.position=Vector3(ornament.position.x,.009,ornament.position.z)
	solid=elapsed>.75

func lens(line:int,f:float) -> Array:
	var queen:Vector3=w.view.actors.kaikeyi.eye_position()
	var maid:Vector3=w.view.actors.manthara.eye_position()
	var at:=queen.lerp(maid,.5)-Vector3.UP*.211
	if on_roof(line,f):
		var deck:Vector3=w.props.street.roof.DECK
		var eye:=deck+Vector3(1.151-1.329*f,2.241-.414*f,.728-.36*f)
		return [eye,deck+Vector3(-.261,1.19,-2.87),45.,1]
	if line==0:
		return [at+Vector3(.576-.317*f,.43,3.697-.713*f),at,34.,2]
	if line==1 and f<.621:
		at=queen+Vector3(.113,-.149,.0)
		return [at+Vector3(1.18-.284*f,.071,1.431+.164*f),at,32.,3]
	if line==1 or (line==2 and f<.221):
		at=CENTRE.lerp(ornament.position,.784)+Vector3(.0,.011,-.036)
		return [at+Vector3(-.307,.163,1.25),at,27.,4]
	if line==2 and f<.424:
		at=TOSS+THROW*flight+FALL*flight*flight+Vector3(-.078,-.013,.138)
		var approach:=smoothstep(.221,.455,f)
		return [at+Vector3(-.197+.112*approach,.382,.984-.154*approach),at,26.,7]
	if line==2:
		at=maid+Vector3(-.093,-.136,.0)
		return [at+Vector3(-.847-.426*f,.123,1.793-.297*f),at,31.,5]
	at=queen+Vector3(.126,-.151,.0)
	return [at+Vector3(1.023-.572*f,.141,1.817-.244*f),at,30.,6]

func leave() -> void:
	ornament.hide()
	shade.hide()
	w.district.grade.set_shader_parameter("gold",.0)
