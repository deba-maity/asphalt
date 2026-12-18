extends "res://mithila/space/kosala/offering.gd"

# Ayodhya 103. Sumantra guides Rama into the river. After the water
# offering the brothers lay down a mat on the bank and share their food.
const BANK:=Vector3(5.,.0,40.684)
const SHALLOWS:=Vector3(5.,-.659,43.571)
const PEOPLE:=["rama","sumantra","lakshmana","sita","bharata","shatrughna"]
const WATCH:=[Vector3.ZERO,Vector3(-.794,.0,-.143),Vector3(1.069,.0,-.263),Vector3(1.984,.0,-.557),Vector3(-1.811,.0,-.49),Vector3(-2.666,.0,-.82)]
const SEATED:=[Vector3.ZERO,Vector3(-1.322,.0,-1.467),Vector3(.926,.0,.476),Vector3(1.482,.0,-.967),Vector3(-.945,.0,.05),Vector3(-1.947,.0,-.214)]
const MEAL:=BANK+Vector3(.052,.015,.628)
const PLATE:=BANK+Vector3(.542,.0,.571)
var t
var guided:=false
var received:=false
var laid:=false
var strikes:=0

func build(journey) -> void:
	super.build(journey)
	t=w.props.tribute

func leave(scene:String) -> void:
	if scene!="rites":return
	dry()
	t.tray.hide()
	w.district.water.set_shader_parameter("rings",Vector4.ZERO)

func pose(scene:String,line:int,f:float) -> void:
	if scene=="ford":descent(line,f)
	elif scene=="rites":
		if line==0:pour(f)
		else:tribute(f)
	else:return
	for id in PEOPLE:w.view.sync_shadow(id)

func descent(line:int,f:float) -> void:
	var a=w.view.actors
	var start:=smoothstep(.457,.965,f) if line==0 else 1.
	var down:=smoothstep(.046,.586,f) if line==1 else float(line>1)
	var st:=smoothstep(.0,.274,f) if line==0 else 1.
	var take:=st*(1.-smoothstep(.662,.984,f)) if line==2 else st
	for j in PEOPLE.size():
		var who=a[PEOPLE[j]]
		var at:Vector3=BANK+WATCH[j]
		var final:Vector3=SHALLOWS+WATCH[j]
		# The others are already by the water. Lakshmana keeps the
		# tray level and lets Rama pass on his right.
		if j>=2:
			at.z+=1.216
			var step:=smoothstep(.0,.729,f) if line==0 else 1.
			who.position=at.lerp(final,step)
			who.rotation.y=signf(-WATCH[j].x)*(.19+.724*step)
		else:
			var travel:=.437*start+.563*down
			who.position=at.lerp(final,travel)
			var facing:=1.063 if j==1 else -.676
			who.rotation.y=facing*(1.-start+.92*smoothstep(.638,.916,down))*(1.-smoothstep(.11,1.,f) if line==2 else 1.)
		who.position.y=SHALLOWS.y*smoothstep(41.831,43.326,who.position.z)
	if take>.0:
		centre=a.rama.position.lerp(a.sumantra.position,.5)+Vector3(.0,.896+.078*st+.073*down,.151+.036*sin(w.clock*3.681))
		var holds=w.props.hands
		for step in 3:
			centre+=holds.slot(a.rama,false).correction(centre+Vector3.UP*.027,Vector3.DOWN,Vector3(-.51,-.194,.86))
			centre+=holds.slot(a.sumantra,true).correction(centre-Vector3.UP*.021,Vector3.UP,Vector3(.73,.09,.671))
		reach(a.rama,false,centre+Vector3.UP*.027,Vector3.DOWN,Vector3(-.51,-.194,.86),take,.357)
		reach(a.sumantra,true,centre-Vector3.UP*.021,Vector3.UP,Vector3(.73,.09,.671),take,.493)
		if take>.996:guided=true
	a.rama.bends.sample()
	a.sumantra.bends.sample()
	t.bear()
	if line==1 and down>.32+strikes*.241 and strikes<3:
		var point:Vector3=a.rama.position+Vector3(.179 if strikes%2 else -.163,.0,.259)
		w.props.ripples.splash(point,Vector3.BACK*.39,.638,9)
		w.foley.play("wade",-23.6)
		strikes+=1

func pour(f:float) -> void:
	var a=w.view.actors
	var family=w.props.family
	for j in PEOPLE.size():
		var who=a[PEOPLE[j]]
		who.position=SHALLOWS+WATCH[j]
		who.rotation.y=.0 if j!=1 else .579
		if j>=2:who.position.y+=.032*j
		if j!=0 and j!=2:
			family.body(who).bow(.167+.141*sin(PI*f-.14*j))
			family.namaste(who,smoothstep(.013,.14,f+.022*(j-3)),.046*sin(.79*j))
			who.bends.sample()
	t.bear()
	offer(a.rama,SHALLOWS,f)

func laid_out() -> void:
	t.offering.global_position=MEAL+Vector3.UP*.089
	t.darbha.global_position=MEAL
	t.darbha.global_rotation=Vector3.ZERO
	t.darbha.scale=Vector3.ONE
	t.offering.show()
	t.darbha.show()

func update_leg() -> void:
	if w.leg<2:return
	t.tray.show()
	t.tray.rotation=Vector3.ZERO
	t.tray.position=PLATE
	laid_out()

func tribute(f:float) -> void:
	dry()
	var a=w.view.actors
	var family=w.props.family
	var lower:=smoothstep(.009,.26,f)
	var open:=smoothstep(.315,.418,f)
	var take:=smoothstep(.27,.436,f)
	var pass_food:=smoothstep(.436,.706,f)
	var release:=smoothstep(.715,.818,f)
	var bow:=smoothstep(.785,.957,f)
	for j in PEOPLE.size():
		var who=a[PEOPLE[j]]
		who.position=BANK+SEATED[j]
		var look:Vector3=MEAL-who.position
		who.rotation.y=atan2(look.x,look.z)
		if j==0 or j==2:continue
		var low:=.27*bow if j==3 or j==1 else .0
		if j==1 or j==3:family.body(who).bow(.143+low)
		else:family.body(who).lower(1.,.313+.381*bow,true,false,.026)
		family.namaste(who,1.,.051*sin(.79*j))
		who.bends.sample()

	var brother=a.lakshmana
	var rama=a.rama
	var release_tray:=smoothstep(.221,.317,f)
	var deep:=lower*(1.-smoothstep(.261,.477,f))
	brother.position.x+=.237
	brother.rotation.y=-1.139-.226*lower
	family.body(brother).lower(1.,.287+1.027*deep,true,false,.221*deep)
	family.body(brother).bend("neck_01",-.407*deep)
	var start:Vector3=t.centre(brother)
	var target:=PLATE+Vector3.UP*.044
	var hold:Vector3=w.props.hands.balance(brother,start.lerp(target,lower),.196)
	t.tray.position=hold.lerp(target,release_tray)-Vector3.UP*.044
	t.tray.rotation.y=brother.rotation.y
	if release_tray<1.:
		var miss:float=w.props.hands.carry(brother,hold,.196,1.-release_tray,.16)
		if release_tray<.001:gap=maxf(gap,miss)
	family.namaste(brother,smoothstep(.609,.882,f),.023)
	brother.bends.sample()
	var edge:Vector3=t.tray.position+Vector3.UP*.021
	var mat:Vector3=edge.lerp(MEAL,open)+Vector3.UP*.167*sin(PI*open)
	t.darbha.global_position=mat
	t.darbha.global_rotation=Vector3(.0,brother.rotation.y*(1.-open),.0)
	t.darbha.scale=Vector3(.58,.71,.477).lerp(Vector3.ONE,open)
	var resting:Vector3=t.tray.position+Vector3.UP*.086
	var ball:Vector3=resting.lerp(MEAL+Vector3.UP*.089,pass_food)+Vector3.UP*.197*sin(PI*pass_food)
	t.offering.global_position=ball
	centre=ball
	rama.rotation.y=.69*(1.-pass_food)
	rama.position+=Vector3(.142,.0,.14)*(1.-pass_food)
	var lean:=smoothstep(.207,.347,f)*(1.-release)
	family.body(rama).lower(1.,.251+1.096*lean-.372*sin(PI*pass_food)+.474*bow,true,false,.22*lean)
	family.body(rama).bend("neck_01",-.317*lean)
	family.body(rama).bend("Head",-.179*lean)
	var n:=Vector3.RIGHT.rotated(Vector3.UP,rama.rotation.y)
	var toward:Vector3=rama.global_basis.z.normalized()
	var setting:=smoothstep(.219,.338,f)*(1.-smoothstep(.384,.46,f))
	reach(rama,false,mat+Vector3(-.092,.047,-.096),n,Vector3.DOWN*.96+toward*.38,setting,.31)
	var weight:=take*(1.-release)
	reach(rama,true,ball+Vector3(.047,.042,-.023),n,Vector3.DOWN*.861+toward*.42,weight,.418)
	rama.bends.sample()
	if weight>.99:received=true
	if pass_food>.992:laid=true
	if bow>.0:
		var chest:Vector3=family.bind_point(rama,"spine_03",Vector3(.0,.106,.215))
		for k in 2:
			var side:=1. if k==1 else -1.
			reach(rama,k==1,chest+Vector3.RIGHT*.019*side,Vector3.RIGHT*-side,Vector3.UP+Vector3.BACK*.319,bow,.0)
		rama.bends.sample()

func lens(scene:String,line:int,f:float) -> Array:
	var a=w.view.actors
	if scene=="ford":
		if line==0 and f>.199 and f<.454:
			return [centre+Vector3(.16,.369,.894),centre,29.,1]
		if line==2:
			var at:Vector3=a.sumantra.eye_position()+Vector3(.177,-.127,.0)
			return [at+Vector3(1.16-f*.34,.062,1.127+f*.425),at,25.,5]
		var at:Vector3=a.rama.position+Vector3(-.22,.947,.071)
		if line==1 and f>.635:
			at=a.rama.eye_position()+Vector3(-.276,-.164,.0)
			return [at+Vector3(-.611,.14,2.21-.27*f),at,27.,4]
		if line==1:return [at+Vector3(1.697,.968,4.374-.616*f),at,34.,3]
		return [at+Vector3(-.767+.417*f,.267,3.41),at,35.,2]
	if scene!="rites":return []
	if line==0:
		var at:=SHALLOWS+Vector3(.0,.937,.258)
		if f<.15:return [at+Vector3(2.089,1.573,5.83-.447*f),at,32.,1]
		if f<.357:return [centre+Vector3(-.574,.387,.717),centre+Vector3.UP*.092,29.,2]
		if f<.625:
			at=a.rama.eye_position().lerp(centre,.427)
			return [at+Vector3(.722,.139,1.88-.27*f),at,30.,3]
		if f<.877:
			at=centre.lerp(Vector3(centre.x,RIVER,centre.z+.035),.433)
			return [at+Vector3(-.974,.364,1.621+.295*f),at,31.,4]
		return [at+Vector3(-.382,.657,4.87+f),at,27.,5]
	var at:=MEAL+Vector3.UP*.394
	if f<.114:return [at+Vector3(.271,1.239,3.19),at,31.,6]
	if f<.781:
		at=centre.lerp(MEAL,.409)+Vector3.UP*.082
		return [at+Vector3(-.187,.616,.864+f*.411),at,33.,7]
	at=a.rama.eye_position().lerp(MEAL,.283)
	return [at+Vector3(-.311,.197,1.747+smoothstep(.781,1.,f)*1.966),at,32.,8]
