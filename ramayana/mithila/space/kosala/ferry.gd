extends RefCounted

# Two pilots face aft in Guha's boat. On the Yamuna the brothers paddle
# facing the bow. Each grip follows an actual point on a wooden shaft.
const CREW:=["pilot","ferryman"]
const BROTHERS:=["rama","lakshmana"]
var w
var craft:Node3D
var raft:=false
var oars:Array[MeshInstance3D]=[]
var loads:Node3D
var fittings:Node3D
var seat:Node3D
var blades:=[false,false]
var cycle:=.0
var strength:=.0
var steering:=.0
var elapsed:=.0
var error:=.0
var hold:={}
var strokes:=0
var bow_storage:Array[MeshInstance3D]=[]
var praying:=false
var prayed:=false

func setup(journey) -> void:
	w=journey
	raft=w.area=="prayaga"
	var props=w.props
	craft=props.boat
	fittings=props.bundle(craft,Vector3.ZERO)
	loads=props.bundle(craft,Vector3.ZERO)
	seat=props.bundle(craft,Vector3(.0,.179 if raft else .106,-.248 if raft else -1.818))
	var stool:MeshInstance3D=props.part("river_seat",seat,Vector3.ZERO,.0,false)
	stool.scale=Vector3(.805,1.,.728)
	stool.position.z=-.064
	if raft:
		props.part("reeds",fittings,Vector3.ZERO,.0,false)
		props.part("basket",loads,Vector3(.351,.203,-1.068),1.38,false)
		for j in 2:
			var bow:MeshInstance3D=props.part(props.armoury.BOWS[j],loads,Vector3(.851+.184*j,.277+.038*j,.31),.0,false)
			bow.rotation.x=PI*.5
			bow_storage.append(bow)
	for k in 2:
		var side:=1. if k else -1.
		var oar:MeshInstance3D=props.part("paddle" if raft else "oar",craft,Vector3(1.22*side,.83,.094),side*PI*.5,false)
		oars.append(oar)
	rest()

func rest() -> void:
	if w.props.armoury:
		for b in w.props.armoury.carried:b.show()
	for oar in oars:oar.visible=not raft
	loads.hide()
	fittings.show()
	seat.show()
	praying=false

func start() -> void:
	prayed=false
	praying=false
	strength=.0
	steering=.0
	elapsed=.0
	cycle=.0
	strokes=0
	for oar in oars:oar.show()
	if raft:
		loads.show()
		for b in w.props.armoury.carried:b.hide()

func bind(actor,left:bool,point:Vector3,across:Vector3,forward:Vector3) -> void:
	var miss:float=w.props.hands.touch(actor,left,point,across,forward,1.,.87)
	error=maxf(error,miss)
	var key:String=actor.name+("_l" if left else "_r")
	hold[key]=maxf(float(hold.get(key,.0)),miss)

func dip(k:int,tip:Vector3,amount:float) -> void:
	var deep:=tip.y<-.12
	if deep and not blades[k] and amount>.114:
		w.props.ripples.splash(tip,-craft.basis.z*(.673+amount*.79),.71+amount*.28,16)
		w.foley.stroke(amount)
		strokes+=1
	blades[k]=deep

func row(k:int,dt:float,angle:float,power:float) -> void:
	var side:=1. if k else -1.
	var oar:=oars[k]
	var person=w.view.actors[CREW[k]]
	var draw:=cos(angle)*power
	var depth:=.5+.5*sin(angle)
	oar.rotation=Vector3(.274+(.168*depth-.029)*power,side*(PI*.5-.415*draw),.0)
	var position:=Vector3(side*.582,.049,.431-.147*draw)
	person.position=craft.to_global(position)
	person.rotation.y=craft.rotation.y+PI
	person.show()
	person.acting(person.rest_clip,dt,elapsed+.4*k,w.clock,{},.0,"resolve",craft.to_global(Vector3(1.32*side,.49,-2.63)),true)
	w.props.family.body(person).lower(1.,.094+.212*draw,false,true)
	for left in [true,false]:
		var handle:=.706+(.161 if left else -.161)*side
		var palm:=oar.to_global(Vector3(.0,.0,-handle))
		var axis:Vector3=oar.global_basis.z*-side
		bind(person,left,palm,axis,person.global_basis.z-Vector3.UP*.142)
	person.bends.sample()
	w.view.shadow_planes[CREW[k]].hide()
	dip(k,oar.to_global(Vector3(.0,.0,2.03)),power)

func paddle(k:int,dt:float,angle:float,power:float) -> void:
	var side:=1. if k else -1.
	var oar:=oars[k]
	var person=w.view.actors[BROTHERS[k]]
	var draw:=cos(angle)*power
	var inward:=maxf(.0,-sin(angle))*power
	var position:=Vector3(side*.844,.19,1.113 if k else -1.337)
	person.position=craft.to_global(position)
	person.rotation.y=craft.rotation.y+side*.155
	person.acting("promise/Balance",dt,elapsed+.4*k,w.clock,{},.0,"resolve",craft.to_global(Vector3(2.2*side,.332,4.17)),true)
	w.props.family.body(person).bow(.127+.102*draw)
	# The top hand steers the blade while the lower one supplies the pull.
	var top:=position+Vector3(side*.045,1.357+inward*.084,.296+.07*draw)
	oar.position=top
	oar.rotation=Vector3(-.366*draw,.0,side*(.617+.196*inward))
	var axis:Vector3=oar.global_basis.x
	var ahead:Vector3=craft.global_basis.z
	var high:=Vector3(.0,-.006,.0)
	var low:=Vector3(.0,-.393,.0)
	var top_wrist:=ahead-Vector3.UP*.36
	var low_wrist:=ahead+craft.global_basis.x*side*.44
	# A paddle can slide relative to the shoulders. First bring its two
	# grips inside both reach spheres, then close the fingers on the shaft.
	var top_arm=w.props.hands.slot(person,side<.0)
	var low_arm=w.props.hands.slot(person,side>.0)
	for i in 3:
		var a:Vector3=top_arm.correction(oar.to_global(high),axis,top_wrist)
		oar.global_position+=a
		var b:Vector3=low_arm.correction(oar.to_global(low),oar.global_basis.y,low_wrist)
		oar.global_position+=b
		if a.length_squared()+b.length_squared()<.00000001:break
	bind(person,side<.0,oar.to_global(high),axis,top_wrist)
	bind(person,side>.0,oar.to_global(low),oar.global_basis.y,low_wrist)
	person.bends.sample()
	w.view.shadow_planes[BROTHERS[k]].hide()
	dip(k,oar.to_global(Vector3(.0,-1.89,.0)),power)

func passengers(dt:float) -> void:
	var passenger:bool=w.area=="nandigrama"
	var lady:="dipika" if passenger else "sita"
	var sita=w.view.actors[lady]
	sita.global_position=seat.to_global(Vector3(.0,.017,.129))
	sita.rotation.y=craft.rotation.y
	var data:Dictionary=w.director.audio.take(w.lines[w.line][2]) if praying else {}
	var speech_time:float=w.director.audio.dialogue_seconds(w.line_clock) if praying else w.line_clock
	var focus:=seat.to_global(Vector3(1.44,.453,.93))
	if praying:focus=seat.to_global(Vector3(.167,.448,1.56))
	sita.acting("promise/Salute" if praying else "promise/GatherHands",dt,w.line_clock if praying else elapsed,w.clock,data,speech_time,"tender",focus,true)
	w.props.family.body(sita).lower(1.,.063+(.164*sin(PI*w.line_clock/w.line_time) if praying else .0),false,true)
	if sita.sari:sita.sari.tick(.0)
	w.view.shadow_planes[lady].hide()
	if raft:return
	for j in 2:
		var name:String=["bharata","shatrughna"][j] if passenger else BROTHERS[j]
		var person=w.view.actors[name]
		person.position=craft.to_global(Vector3(.451 if j else -.46,.155,1.926 if j else 1.691))
		person.rotation.y=craft.rotation.y+(.218 if j else -.23)
		person.acting("promise/Balance",dt,elapsed+.36*j,w.clock,{},.0,"resolve",craft.to_global(Vector3(1.47 if j else -2.166,.679,4.8)),true)
		w.view.shadow_planes[name].hide()

func stroke(dt:float,speed:float,rudder:float) -> void:
	elapsed+=dt
	strength=move_toward(strength,maxf(smoothstep(.0,1.2,absf(speed)),absf(rudder)*.86),dt*3.74)
	steering=move_toward(steering,rudder,dt*2.54)
	var direction:=-1. if speed<-.062 else 1.
	cycle=fposmod(cycle+dt*direction*(1.131+absf(speed)*1.023),TAU)
	for k in 2:
		var side:=1. if k else -1.
		var power:=strength*(1.-.531*maxf(.0,steering*side))
		if raft and w.tasks.ride.held>.0:paddle(k,dt,PI*.5+steering*side*.366,.984)
		elif raft:paddle(k,dt,cycle+k*.368,power)
		else:row(k,dt,cycle+k*.112,power)
	passengers(dt)

func plead() -> void:
	prayed=true
	praying=true
	w.tasks.release()
	w.steer_to.clear()
	w.passage="yamuna" if raft else "prayer"
	w.phase="scene"
	w.lines=w.book[w.passage]
	w.line=0
	w.line_clock=.0
	w.acting_clock=.0
	w.voiced_last_frame=false
	var cue:String=w.lines[0][2]
	w.director.audio.speak(cue)
	w.line_time=w.director.audio.line_seconds(cue,float(w.lines[0][3])+.528)
	w.interact_lock=.235
	w.view.actors.sita.face_acting.cue()
	w.view.has_shown=false
	w.guide.refresh()

func frame_prayer(dt:float) -> void:
	var f:float=clampf(w.line_clock/w.line_time,.0,1.)
	craft.position.y=-.151+.017*sin(elapsed*2.17)
	craft.rotation.z=.017*sin(2.51*elapsed)
	craft.rotation.x=.008*cos(elapsed*1.63)
	stroke(dt,.0,.0)
	var face:Vector3=w.view.actors.sita.eye_position()
	var focus:=face-Vector3.UP*.285+craft.basis.z*.034
	var eye:=seat.to_global(Vector3(1.422+.405*f,1.611-.401*f,1.974-.254*f))
	if raft:eye=seat.to_global(Vector3(-1.785-.233*f,1.563-.171*f,2.32-.481*f))
	w.view.frame(eye,focus,32.43+f*3.,dt,false)

func resume() -> void:
	praying=false
	w.director.audio.finish_line()
	w.passage=""
	w.phase="activity"
	w.view.has_shown=false
	var ride=w.tasks.ride
	ride.speed=.0
	ride.rudder=.0
	ride.inactivity=.0
	ride.control=Vector2.ZERO
	if raft and w.chosen.has("riverwork"):
		ride.held=.0
		ride.cool=.0
		w.chosen.riverwork={"mode":"raft","state":"afloat","station":5}
		w.checkpoint()
	w.interact_lock=.341
	w.tasks.release()
	w.guide.refresh()

func berth(dt:float) -> void:
	if craft.position.distance_squared_to(w.hero.position)>1232.:return
	elapsed+=dt
	for j in 2:
		row(j,dt,elapsed*1.169+j,.0)
