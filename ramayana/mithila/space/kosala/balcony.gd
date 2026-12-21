extends RefCounted
# The southern gate is the same arch that stands behind Rama after the
# opening. The lamps, awnings and floral ropes stay there during play.
const DECK:=Vector3(.0,6.887,78.)
const ROOF:=Vector3(10.677,7.56,64.69)
const RAIL:=1.018
const STONE:=[Vector3(-.641,.0,-1.182),Vector3(.548,.0,-1.097),Vector3(-1.883,.0,-.34),Vector3(9.695,.063,-13.628),Vector3(10.827,.063,-13.615)]
var w
var p:
	get:return w.props
var a:Dictionary:
	get:return w.view.actors
var deck:Node3D
var silk:ShaderMaterial
var rail_error:=.0
var pointed:=false
var looked:=false
var finished:=false

func build(journey) -> void:
	w=journey
	deck=p.bundle(p.root,DECK)
	p.part("gate_gallery",deck,Vector3.ZERO,.0,false)
	var cloth:MeshInstance3D=p.part("gate_drapes",deck,Vector3.ZERO,.0,false)
	silk=p.material.duplicate()
	silk.set_shader_parameter("curtains",true)
	cloth.material_override=silk
	for side in [-1.,1.]:
		for z in [-1.352,2.169]:
			p.part("court_pillar",deck,Vector3(4.298*side,.0,z),.0,false)
		p.part("court_pillar",deck,Vector3(1.427*side,.0,2.192),.0,false)
		p.part("courtyard_lamp",deck,Vector3(2.493*side,.0,1.329),.0,false)
		p.part("flower_bowl",deck,Vector3(3.334*side,.0,-.618),.0,false)
		p.part("stone_screen",deck,Vector3(4.861*side,.0,.547),-side*PI*.5,false)
		if w.area=="ayodhya":
			for y in [6.823,6.127]:
				var front=p.part("roof_flowers",p.root,Vector3(11.*side,y,65.392),.0,false)
				front.scale.x=.869
				var west=p.part("roof_flowers",p.root,Vector3(7.179*side,y,60.),side*PI*.5,false)
				west.scale.x=1.215
			p.part("flower_bowl",p.root,Vector3(11.736*side,6.941,64.722),.0,false)

func sight(id:String,line:int,f:float) -> Vector3:
	if id=="potter":return a.dipika.eye_position() if line==0 else DECK+Vector3.UP*1.453
	if id=="dipika":return ROOF if line==0 else DECK+Vector3.UP*1.665
	var fore:=ROOF if line!=2 else Vector3(-10.817,6.42,64.241)
	var faces:=line==3 or (line==2 and (id=="sita" or f>.574))
	if id=="lakshmana":return a.rama.eye_position() if faces else fore
	if line<3 and not faces:return fore
	return a.sita.eye_position() if id=="rama" else a.rama.eye_position()

func rest(who,left:bool,x:float,t:float) -> void:
	if t<.001:return
	var at:=DECK+Vector3(x,RAIL,-1.497)
	var axis:=Vector3(.032,-.066,-1.)
	var miss:float=p.hands.touch(who,left,at,Vector3.DOWN,axis,t,.318)
	if t>.999:rail_error=maxf(rail_error,miss)

func pose(line:int,f:float) -> void:
	var rama=a.rama
	var sita=a.sita
	var brother=a.lakshmana
	var point:=sin(PI*smoothstep(.056,.956,f)) if line==1 else .0
	var turn:=smoothstep(.122,.93,f) if line==2 else 1. if line==3 else .0
	var listen:=smoothstep(.0,.612,f) if line==2 else 1. if line==3 else .0
	var lean:=sin(PI*smoothstep(.084,.864,f)) if line==3 else .0
	for j in STONE.size():
		var id:String=["rama","sita","lakshmana","dipika","potter"][j]
		a[id].position=DECK+STONE[j]
	rama.rotation.y=lerp_angle(3.039,1.852,turn)
	sita.rotation.y=lerp_angle(2.782,-1.928,listen)
	a.potter.rotation.y=-.482
	a.dipika.rotation.y=.214
	var greeting:=smoothstep(.037,.683,f) if line==1 else 1. if line>1 else .0
	p.family.body(a.potter).bow(.143+.253*greeting)
	p.family.namaste(a.potter,greeting,.0)
	p.family.body(a.dipika).bow(.444-.33*greeting)
	p.family.namaste(a.dipika,greeting,.0)
	for id in ["potter","dipika"]:
		a[id].bends.sample()
		if a[id].sari:a[id].sari.tick(.0)
		w.view.sync_shadow(id)
	brother.rotation.y=lerp_angle(2.589,2.112,listen)
	p.family.body(sita).bow(.14*(1.-listen)+.116*lean)
	p.family.body(rama).bow(.186*(1.-turn))
	var ease:=1.-smoothstep(.113,.649,turn)
	rest(rama,true,-.956,ease)
	rest(rama,false,-.392,ease)
	rest(sita,true,.281,1.-listen)
	if line==1:
		var shoulder:Vector3=p.family.bind_point(sita,"upperarm_r",Vector3.ZERO)
		var hand:=shoulder+(ROOF-shoulder).normalized()*.465
		p.hands.touch(sita,false,hand,Vector3.UP,Vector3(.575,-.14,-.82),point,.154)
		if point>.52:pointed=true
	if line==2:
		var hand:Vector3=p.family.bind_point(rama,"upperarm_l",Vector3.ZERO)
		var up:=sin(PI*smoothstep(.083,.791,f))
		p.hands.touch(rama,true,hand+Vector3(-.071,.105,-.472),Vector3.UP,Vector3(-.584,.226,-.974),up,.176)
	if line==3:
		var end:Vector3=p.family.bind_point(sita,"upperarm_l",Vector3.ZERO)
		p.hands.touch(sita,true,end+Vector3(-.379,-.035,-.196),Vector3.UP,Vector3.LEFT,lean,.21)
	for id in ["sita","rama","lakshmana"]:
		a[id].bends.sample()
		w.view.sync_shadow(id)
	if sita.sari:sita.sari.tick(.0)
	if line==0:w.district.grade.set_shader_parameter("gold",.416+.126*sin(f*PI))
	if line==3 and f>.781:
		w.district.grade.set_shader_parameter("cut",smoothstep(.821,1.,f))
		finished=true

func leave() -> void:
	w.district.grade.set_shader_parameter("gold",.0)
	w.district.grade.set_shader_parameter("cut",.0)

func lens(line:int,f:float) -> Array:
	var king:Vector3=a.rama.eye_position()
	var queen:Vector3=a.sita.eye_position()
	var mid:=king.lerp(queen,.54)-Vector3.UP*.169
	if line==0:
		if f<.629:
			var glide:=smoothstep(.0,.772,f)
			var eye:=DECK+Vector3(.936-1.171*glide,3.017-.663*glide,1.33-.674*glide)
			var at:=DECK+Vector3(.0,1.327+.193*glide,-2.166)
			return [eye,at,43.5,1]
		var closeness:=smoothstep(.489,1.1,f)
		return [mid+Vector3(1.731-.641*closeness,.142,-5.896+1.073*closeness),mid,30.,2]
	if line==1:
		if f<.416:
			var at:=queen+Vector3(.142,-.144,.0)
			return [at+Vector3(-.128+.374*f,.124,-1.876),at,29.,3]
		looked=true
		var eye:=DECK+Vector3(-.183,.0,.871)+Vector3.UP*1.85
		if f<.691:return [eye,ROOF-Vector3.UP*.591,26.,4]
		var at:=ROOF+Vector3(-.394,.216,.074)
		return [at+Vector3(-2.152+.236*f,.523,4.773),at,27.,11]
	if line==2:
		var at:=king+Vector3(.127,-.151,.0)
		return [at+Vector3(.955+.472*f,.138-.064*f,-1.948+.131*f),at,27.,5]
	if f<.61:
		# Sita turns from the rooftops to Rama. Look along his side of the
		# rail so the lamps clear her profile until the cut to both of them.
		var lean:=smoothstep(.0,.61,f)
		var at:=queen+Vector3(-.008,-.039,.032)
		var eye:=queen+Vector3(-.891+.019*lean,.024,-.201)
		return [eye,at,23.66,6]
	return [mid+Vector3(.294+.32*f,.082,-3.897+.301*f),mid,29.,7]
