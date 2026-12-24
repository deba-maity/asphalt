extends RefCounted
# The gold-clad paduka. A single pair from the presentation through
# the transfer, then carried on Bharata's head to the chariot.
const MARK:=Vector3(.217,.002,-20.743)
const SPAN:=.119
const WIDTH:=.163
const HEIGHT:=.047
const STEP:=.411
const PEOPLE:=["rama","bharata","shatrughna","lakshmana","sita","vasishtha"]
var w
var shoes:MeshInstance3D
var foot_error:=.0
var on:=[false,false]
var off:=[false,false]
var contact:=.0
var given:=false
var lifted:=false
var atop:=false
var sound:=[false,false,false,false]

func build(journey) -> void:
	w=journey
	shoes=w.props.sandals

func pose(scene:String,line:int,f:float) -> void:
	if scene not in ["sandals","parting"]:return
	var a=w.view.actors
	var b=w.props.family
	var people:=[a.shatrughna,a.lakshmana,a.sita,a.vasishtha]
	for k in 4:
		var person=people[k]
		person.position=MARK+Vector3(-1.818 if k%2==0 else 1.784,.0,.204 if k<2 else -1.137)
		if k==1:person.position=MARK+Vector3(2.376,.0,1.718)
		if k==2:person.position=MARK+Vector3(-1.203,.0,-1.74)
		if k==3:person.position=MARK+Vector3(.917,.0,-1.817)
		person.rotation.y=atan2(MARK.x-person.position.x,MARK.z-person.position.z)
		b.body(person).bow(.058+.052*sin(w.clock*1.26+.94*k))
		var held:float=.036*w.acting_clock+.021*k
		if k>=2 or line>=1:b.namaste(person,1.,.037*sin(.671*k+held))
	shoes.show()
	shoes.rotation=Vector3.ZERO
	shoes.position=MARK
	a.rama.position=MARK+Vector3(.0,.0,-STEP)
	a.rama.rotation.y=.0
	a.bharata.position=MARK+Vector3(.0,.0,.623)
	a.bharata.rotation.y=PI
	if scene=="sandals":
		match line:
			0:offer(f if w.phase=="activity" else f*.261)
			1:step(f)
			2:give(f)
	else:farewell(line,f)
	for id in PEOPLE:
		var actor=a[id]
		actor.bends.sample()
		if actor.sari:actor.sari.sleeves()
		w.view.sync_shadow(id)

func carry(person,at:Vector3,strength:float) -> void:
	var point:=at+Vector3.UP*.031
	var fit:Vector3=w.props.hands.balance(person,point,WIDTH)
	var error:float=w.props.hands.carry(person,fit,WIDTH,strength,.26)
	if strength>.999:
		contact=maxf(contact,error+point.distance_to(fit))

func offer(f:float) -> void:
	var a=w.view.actors
	var brother=a.bharata
	var b=w.props.family
	var lean:=smoothstep(.212,.711,f)
	var let_go:=smoothstep(.686,.821,f)
	var rise:=smoothstep(.731,1.,f)
	var sink:=lean*(1.-rise)
	var kneel:=smoothstep(.029,.416,f)
	b.body(brother).lower(kneel,.266+1.074*sink,true,false,.221*sink)
	b.body(brother).bend("neck_01",-.386*sink)
	var top:Vector3=b.bind_point(brother,"spine_03",Vector3(.0,-.088,.403))
	var point:Vector3=top.lerp(MARK+Vector3.UP*.031,lean)
	var fit:Vector3=w.props.hands.balance(brother,point,WIDTH)
	shoes.position=fit.lerp(point,let_go)-Vector3.UP*.031
	carry(brother,shoes.position,1.-let_go)
	b.namaste(brother,rise,.072)
	b.body(a.rama).bow(.057+.13*lean)
	if lean>.998 and not sound[0]:
		w.foley.play("timber",-25.)
		sound[0]=true

func step(f:float) -> void:
	var a=w.view.actors
	var b=w.props.family
	var body=b.body(a.rama)
	b.body(a.bharata).lower(1.,.253+.283*sin(f*PI),true,false)
	b.namaste(a.bharata,1.,.083)
	var weight:=smoothstep(.094,.379,f)*(1.-smoothstep(.629,.946,f))
	var advance:=[smoothstep(.046,.224,f),smoothstep(.22,.416,f)]
	var back:=[smoothstep(.774,.964,f),smoothstep(.584,.78,f)]
	var press:float=advance[0]-advance[1]-back[0]+back[1]
	a.rama.position=MARK+Vector3(-.079*press,.044*weight-.032-.038*absf(press),-STEP*(1.-weight)+.048*weight)
	body.bow(.067+.048*absf(press))
	for j in 2:
		var s:=1. if j==0 else -1.
		var travel:float=advance[j]-back[j]
		var rise:=sin(travel*PI)
		var floor_point:=MARK+Vector3(s*.146,.0,-STEP)
		var sandal:=MARK+Vector3(s*SPAN,HEIGHT,.048)
		var mark:=floor_point.lerp(sandal,travel)+Vector3.UP*rise*.161
		var lean:=rise*(.184-.428*travel)
		var miss:float=body.plant(a.rama,j,mark,lean)
		if travel>.999:
			on[j]=true
			foot_error=maxf(foot_error,miss)
			for heel in [false,true]:
				var tap:Vector3=a.rama.feet.mark(j,heel)
				foot_error=maxf(foot_error,absf(tap.y-sandal.y))
			if not sound[1+j]:
				w.foley.play("timber",-24.47)
				sound[1+j]=true
		if back[j]>.999 and on[j]:off[j]=true

func give(f:float) -> void:
	var a=w.view.actors
	var b=w.props.family
	var hero=a.rama
	var brother=a.bharata
	var kneel:=smoothstep(.0,.239,f)
	var low:=smoothstep(.033,.247,f)
	var lift:=smoothstep(.269,.53,f)
	var let_go:=smoothstep(.613,.746,f)
	var take:=smoothstep(.389,.601,f)
	var rise:=smoothstep(.713,.989,f)
	var to_heart:=smoothstep(.651,.869,f)
	var deep:=low*(1.-lift)
	var down:=kneel*(1.-rise)
	hero.position.z-=.086*kneel
	brother.position.z-=.079*take
	b.body(hero).lower(down,.217+1.286*deep,true,false,.231*deep)
	b.body(hero).bend("neck_01",-.475*deep)
	b.body(brother).lower(1.-rise,.153+.097*sin(f*PI),true,false)
	var hands:=smoothstep(.034,.257,f)*(1.-let_go)
	var receive:Vector3=b.bind_point(brother,"spine_03",Vector3(.0,-.076,.399))
	var mid:=MARK+Vector3(.0,.813,.0)
	var point:=MARK.lerp(mid,lift).lerp(receive-Vector3.UP*.031,to_heart)
	shoes.position=point
	if hands>.0:carry(hero,point-Vector3.BACK*.067*lift,hands)
	if take>.0:carry(brother,point+Vector3.BACK*.065*(1.-to_heart),take)
	else:b.namaste(brother,1.-smoothstep(.181,.384,f),.056)
	if take>.984 and hands>.984:given=true
	if to_heart>.99:lifted=true
	if let_go>.99:
		b.namaste(hero,smoothstep(.754,.883,f),-.043)

func raise_to_head(brother,k:float) -> void:
	var b=w.props.family
	var hand:Vector3=b.bind_point(brother,"spine_03",Vector3(.0,-.109,.399))
	var head:Vector3=brother.portrait.to_global(Vector3(.0,.227,.0))
	var up:=smoothstep(.0,.734,k)
	var settle:=smoothstep(.693,1.,k)
	var place:Vector3=hand.lerp(head,up)
	var face:Vector3=brother.global_basis.z.normalized()
	place+=face*.216*sin(PI*up)
	place.y+=.057*(up-settle)
	shoes.position=place
	shoes.rotation.y=brother.rotation.y-PI
	var palms=w.props.hands
	var axis:Vector3=brother.global_basis.x.normalized()
	var distance:=.0
	for s:float in [-1.,1.]:
		var at:=place+axis*s*WIDTH+Vector3.UP*.031
		var normal:Vector3=-axis*s+Vector3.UP*.071
		var direction:=face*(1.-up*1.57)+Vector3.UP*(.217+.676*up)
		var residual:float=palms.touch(brother,s>.0,at,normal,direction,1.,.248)
		distance=maxf(distance,residual)
	contact=maxf(contact,distance)
	if settle>.998:atop=true

func farewell(line:int,f:float) -> void:
	var a=w.view.actors
	var b=w.props.family
	var brother=a.bharata
	var up:=smoothstep(.092,.939,f) if line==0 else 1.
	var leave:=smoothstep(.0,.341,f) if line==1 else .0
	var depart:=smoothstep(.211,1.,f) if line==1 else .0
	a.rama.position.z-=.086
	brother.position.z-=.079
	brother.rotation.y=PI-2.997*leave
	brother.position+=Vector3(.361,.0,3.866)*depart
	if line==1:
		a.shatrughna.rotation.y=lerp_angle(1.653,.204,leave)
		a.shatrughna.position+=Vector3(.991,.0,3.18)*depart
		a.rama.rotation.y=.176*depart
	else:
		var bless:=sin(PI*smoothstep(.013,.96,f))
		var palm:Vector3=b.bind_point(a.rama,"upperarm_r",Vector3(.047,.12,.356))
		w.props.hands.touch(a.rama,false,palm,Vector3.BACK,Vector3.UP,bless,.026)
	b.body(brother).bow(.036+.076*sin(up*PI))
	raise_to_head(brother,up)

func lens(scene:String,line:int,f:float) -> Array:
	var a=w.view.actors
	var p:=shoes.position
	if scene=="parting":
		if line==0:
			var at:Vector3=a.bharata.eye_position().lerp(p,.51)-Vector3.UP*.039
			return [at+Vector3(2.09,.251,-.711-.231*f),at,27.,1]
		var at:Vector3=a.bharata.position+Vector3(-.216,1.292,.0)
		return [at+Vector3(1.006+.637*f,.384,4.29+1.262*f),at,30.,2]
	if line==0:
		if f<.431:
			var at:=MARK+Vector3(.0,1.173,.244)
			return [at+Vector3(4.532-f,.327,-.264),at,32.,3]
		var at:=p+Vector3.UP*(.126+.176*(1.-f))
		return [at+Vector3(1.369,.473,-.077),at,29.,4]
	if line==1:
		if f<.518:
			var at:=MARK+Vector3(.0,.107,-.008)
			return [at+Vector3(1.122-.418*f,.254,.719),at,25.,5]
		if f>.782:
			var at:=MARK+Vector3(.0,.141,-.047)
			return [at+Vector3(1.141,.194,.696),at,29.,7]
		var at:Vector3=a.rama.eye_position()-Vector3.UP*.133
		return [at+Vector3(.596,.123,1.768),at,27.,6]
	if f<.355:
		var at:=p+Vector3.UP*.223
		return [at+Vector3(1.819,.718,.213),at,33.,8]
	if f<.702:
		var at:=p+Vector3.UP*.086
		return [at+Vector3(1.174,.237,.232-.447*f),at,26.,9]
	var at:Vector3=a.bharata.eye_position().lerp(p,.396)
	return [at+Vector3(2.318+.66*f,.249,-.246),at,32.,10]
