extends RefCounted

# At the ford, Kausalya sees what her son could offer his father.
# The visit to the cottage and Bharata's request follow (Ayodhya 104).
const RUSHES:=Vector3(5.052,.0,41.312)
const YARD:=Vector3(.0,.0,-21.259)
const MOTHERS:=["kausalya","kaikeyi","vasishtha"]
const FAMILY:=["rama","lakshmana","sita","kausalya","kaikeyi","vasishtha"]
const COUNCIL:=["rama","bharata","lakshmana","sita","shatrughna","vasishtha"]
var w
var b
var grief:=false
var met:=[false,false,false]
var together:=false
var contact:=.0
var at_feet:=.0

func build(journey) -> void:
	w=journey
	b=w.props.family

func pose(scene:String,line:int,f:float) -> void:
	var members:=FAMILY
	match scene:
		"widows":
			ford(line,f)
			members=MOTHERS
		"welcome":greeting(line,f)
		"plea","counselors":
			council(scene,line,f)
			members=COUNCIL
		_:return
	for id in members:
		var who=w.view.actors[id]
		if not who.visible:continue
		who.bends.sample()
		if who.sari:who.sari.tick(.0)
		w.view.sync_shadow(id)

func ford(line:int,f:float) -> void:
	var a=w.view.actors
	var arrive:=smoothstep(.0,.645,f) if line==0 else 1.
	var survey:=smoothstep(.41,.964,f) if line==0 else 1.
	var see:=sin(PI*smoothstep(.063,.892,f)) if line==1 else .0
	var turn:=smoothstep(.366,1.,f) if line==2 else .0
	for j in 3:
		var who=a[MOTHERS[j]]
		var end:Vector3=[Vector3(.0,.0,-1.057),Vector3(-1.087,.0,-1.212),Vector3(.593,.0,-1.354)][j]
		who.position=RUSHES+end+Vector3(.217*(j-1),.0,-1.896)*(1.-arrive)
		who.rotation.y=[.0,.516,-1.211][j]*arrive
		b.body(who).bow(.054*survey+.093*see)
	a.kausalya.rotation.y+=.784*turn
	b.body(a.kausalya).bow(.1*survey-.067*turn+.043*see)
	if survey>.799:grief=true
	b.namaste(a.kaikeyi,survey,.017)
	var take:=smoothstep(.0,.272,f) if line==2 else .0
	var hand:Vector3=b.bind_point(a.kausalya,"spine_03",Vector3(.191,.044,-.022))
	b.raise_hand(a.vasishtha,true,hand,take,.241)
	var heart:Vector3=b.bind_point(a.kausalya,"spine_03",Vector3(-.011,-.071,.234))
	b.raise_hand(a.kausalya,false,heart,survey,.027)

func bow(person,mother,amount:float,index:int) -> void:
	person.rotation.y=1.571
	var low:=smoothstep(.0,.867,amount)
	var bend:=smoothstep(.27,.978,amount)
	var reach:=smoothstep(.426,.958,amount)
	var feet:=[Vector3.ZERO,Vector3.ZERO]
	if person.sari:
		for j in 2:
			var ankle:int=person.rig.find_bone("foot_l" if j==0 else "foot_r")
			feet[j]=person.rig.get_bone_global_pose(ankle).origin
	b.body(person).lower(low,.116+1.32*bend,true,false,.216*bend)
	if person.sari:
		# The silk pools around the heels during Sita's bow.
		for j in 2:
			var heel:=Vector3(.099 if j==0 else -.099,.089,-.181)
			b.body(person).leg(j==0,feet[j],.294,heel,low)
	b.body(person).bend("neck_01",-.29*bend)
	b.body(person).bend("Head",-.13*bend)
	for side:float in [-1.,1.]:
		var spot:Vector3=mother.position+Vector3(-.162,.108,-.123*side)
		var normal:=Vector3.FORWARD
		var direction:=Vector3(.723,-.698,.0)
		var gap:float=w.props.hands.touch(person,side>.0,spot,normal,direction,reach,.086)
		if reach>.995:
			at_feet=maxf(at_feet,gap)
			met[index]=true
	var on_head:Vector3=b.bind_point(person,"Head",Vector3(.0,.117,.049))
	var put:=smoothstep(.077,.674,amount)
	var steady:Vector3=b.bind_point(mother,"upperarm_l",Vector3(.0,-.176,.246))
	var dest:=steady.lerp(on_head,put)
	var shoulder=w.props.hands.slot(mother,true)
	var offset:Vector3=shoulder.correction(dest,Vector3.UP,Vector3(-.79,-.601,.0))
	w.props.hands.touch(mother,true,dest+offset,Vector3.UP,Vector3(-.79,-.601,.0),put,.095)

func greeting(line:int,f:float) -> void:
	var a=w.view.actors
	var mother=a.kausalya
	var woman=a.sita
	var queen=a.kaikeyi
	var waiting:=line==0
	var reach:=smoothstep(.157,.733,f) if line==1 else 1. if line>1 else .0
	var closer:=smoothstep(.641,.986,f) if line==1 else 1. if line>1 else .0
	var release:=smoothstep(.565,.966,f) if line==3 else .0
	var hug:=closer*(1.-release)
	mother.position=YARD+Vector3(.362,.0,.134)
	mother.rotation.y=-1.57
	queen.position=YARD+Vector3(.39,.0,-1.585)
	queen.rotation.y=-1.567
	a.vasishtha.position=YARD+Vector3(1.704,.0,-.883)
	a.vasishtha.rotation.y=-1.227
	b.namaste(a.vasishtha,.92,.092)
	var low:=sin(PI*smoothstep(.02,.978,f)) if waiting else .0
	var brother:=sin(PI*smoothstep(.155,1.03,f)) if waiting else .0
	var greeting:=sin(PI*smoothstep(-.167,.751,f)) if line==1 else .0
	b.body(mother).bow(.036+.244*(low+greeting)+.068*hug)
	b.body(queen).bow(.079+.196*brother)
	if waiting:
		a.rama.position=YARD+Vector3(-.408,.0,.148)
		a.lakshmana.position=YARD+Vector3(-.374,.0,-1.56)
		bow(a.rama,mother,low,0)
		bow(a.lakshmana,queen,brother,1)
		woman.position=YARD+Vector3(-1.846,.0,.256)
		woman.rotation.y=1.538
		b.namaste(woman,1.)
		return

	a.rama.position=YARD+Vector3(-1.524,.0,-.557)
	a.rama.rotation.y=1.154
	a.lakshmana.position=YARD+Vector3(-.48,.0,-1.639)
	a.lakshmana.rotation.y=1.292-.577*reach
	b.namaste(a.lakshmana,1.-reach,.031)
	b.namaste(queen,.966,-.079)
	woman.position=YARD+Vector3(-.361+.366*hug,.0,.13+.176*hug)
	woman.rotation.y=1.57
	mother.rotation.y=-1.57+.12*hug
	if greeting>.0:bow(woman,mother,greeting,2)
	if hug>.0:
		var meet:=smoothstep(.0,.984,hug)
		b.body(woman).bow(.134*hug)
		b.body(woman).bend("Head",-.129*hug)
		for i in 2:
			var person=mother if i==0 else woman
			var other=woman if i==0 else mother
			var axis:Vector3=person.global_basis.x.normalized()
			var face:Vector3=person.global_basis.z.normalized()
			for k in 2:
				var s:=1. if k else -1.
				var high:bool=k==1
				# Cup the nearer shoulder blade. A fully extended arm leaves
				# the hand tangent to the back and points past the silhouette.
				var height:=.036 if i==0 else .019
				var chest:Vector3=b.bind_point(other,"spine_03",Vector3(-s*(.157 if high else .163),height if high else -.143,-.105 if high else .034))
				var normal:Vector3=(-face*.931-axis*.364*s) if high else (-axis*.961*s+face*.276)
				var point:Vector3=(Vector3.UP*.112+face*.364-axis*s*.931) if high else (face*.591-axis*s*.803)
				var offset:Vector3=w.props.hands.slot(person,k==1).correction(chest,normal,point)
				var residual:float=w.props.hands.touch(person,k==1,chest+offset,normal,point,meet,.319 if high else .181)
				if meet>.99:
					together=true
					contact=maxf(contact,offset.length()+residual)

func council(scene:String,line:int,f:float) -> void:
	var a=w.view.actors
	var answer:=scene=="counselors"
	var positions:=[Vector3(.721,.0,.091),Vector3(-.526,.0,.252),Vector3(1.82,.0,-1.162),Vector3(.941,.0,-1.3),Vector3(-1.904,.0,-.529),Vector3(-.59,.0,-1.61)]
	for j in COUNCIL.size():
		var person=a[COUNCIL[j]]
		if not person.visible:continue
		person.position=YARD+positions[j]
		var head:Vector3=YARD+positions[1 if j==0 or j==5 else 0]
		var ray:Vector3=head-person.position
		person.rotation.y=atan2(ray.x,ray.z)
		if j==5:continue
		if j==1 or j==0:continue
		var listen:=.069+.09*sin(2.4*f+j*1.8+line*.57)
		if j==3:
			b.namaste(person,.987,-.064)
			b.body(person).bow(listen)
		else:b.body(person).lower(1.,listen+.162,true,false)
	var kneel:=smoothstep(.061,.498,f) if line==2 else 1. if line>2 or answer else .0
	var give:=smoothstep(.0,.606,f) if line==3 and not answer else float(answer)
	var leave:=smoothstep(.513,.986,f) if answer and line==1 else .0
	var wish:=sin(PI*smoothstep(.29,1.15,f)) if not answer and line==2 else .0
	var approach:=kneel*(1.-leave)
	a.bharata.position.x+=.531*approach
	a.rama.position.x-=.127*give*(1.-leave)
	a.rama.rotation.y=-1.434
	a.bharata.rotation.y=1.594
	var advice:=smoothstep(.0,.427,f) if line==0 and answer else 1. if answer else .0
	a.bharata.rotation.y+=1.947*advice*(1.-leave)
	b.body(a.bharata).lower(approach,.093+.682*wish+.191*advice,true,false)
	b.body(a.rama).lower(give*(1.-leave),.299,true,false)
	if wish>.0:b.namaste(a.bharata,smoothstep(.0,.576,wish),.063)
	if not answer and line==3:
		var hand:Vector3=b.bind_point(a.bharata,"upperarm_r",Vector3(.0,.054,-.037))
		var comfort:=smoothstep(.143,.612,f)*(1.-smoothstep(.789,1.,f))
		b.raise_hand(a.rama,true,hand,comfort,.141)

func lens(scene:String,line:int,f:float) -> Array:
	var a=w.view.actors
	if scene=="widows":
		if line==0:
			if f<.426:
				var at:=RUSHES+Vector3(.0,.217,.0)
				return [at+Vector3(-.312+.364*f,.227,1.172),at,28.,1]
			var at:=RUSHES+Vector3(.0,.769,-.532)
			return [at+Vector3(.71-.441*f,.273,3.948),at,33.,2]
		var at:Vector3=a.kausalya.eye_position()-Vector3.UP*.144
		if line==1:return [at+Vector3(-.546+.428*f,.073,1.523-.282*f),at,27.,3]
		at=at.lerp(a.vasishtha.eye_position(),.467)
		return [at+Vector3(-.28,.049,3.01),at,29.,4]
	if scene=="welcome":
		if line==0:
			var at:=YARD+Vector3(.0,.838,-.546)
			return [at+Vector3(-2.211,1.196,3.911-.538*f),at,34.,1]
		var eye:Vector3=a.sita.eye_position()
		var frame:Vector3=a.kausalya.eye_position().lerp(eye,.564)-Vector3.UP*.122
		if line==1:
			if f<.543:
				var at:=YARD+Vector3(.132,.852,.146)
				return [at+Vector3(-.746,.277,3.129),at,35.7,2]
			return [frame+Vector3(.231,.147,2.871-.432*f),frame,32.,3]
		if line==2:
			var at:=eye+Vector3(.051,-.073,.0)
			return [at+Vector3(.724,.117,1.629-.247*f),at,28.,4]
		return [frame+Vector3(-.493,.085,1.72+smoothstep(.471,.992,f)*1.741),frame,29.,5]
	if scene=="plea":
		if line==0:
			var at:=YARD+Vector3(.0,1.203,-.186)
			return [at+Vector3(-.041+.457*f,.245,4.797-1.317*f),at,32.,1]
		var target:Vector3=a.rama.eye_position() if line==1 else a.bharata.eye_position()
		target.y-=.117
		if line==1:return [target+Vector3(-1.284,.271,1.068),target,28.,2]
		if line==2:
			if f<.631:return [YARD+Vector3(.213,1.357,3.641),YARD+Vector3(.0,1.135,.0),30.,3]
			return [target+Vector3(1.398,.283,1.28),target,27.,4]
		var at:Vector3=(a.rama.eye_position()+a.bharata.eye_position())*.5-Vector3.UP*.177
		return [at+Vector3(-.712+.496*f,.137,2.333+.142*f),at,30.,5]
	if scene=="counselors":
		if line==0:
			var at:Vector3=a.vasishtha.eye_position()-Vector3.UP*.19
			return [at+Vector3(1.624-.859*f,.168,1.587),at,26.,6]
		var at:Vector3=a.bharata.eye_position().lerp(a.vasishtha.eye_position(),.226)-Vector3.UP*.091
		return [at+Vector3(-1.641,-.14+f*.426,2.083+f*1.413),at,30.,7]
	return []
