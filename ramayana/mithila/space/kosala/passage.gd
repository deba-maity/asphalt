extends RefCounted

# Distances are metres, velocities metres per second. Both horses and
# pilots respond to steering orders, with different inertia on water.
var w
var path:=PackedVector2Array()
var index:=1
var mode:=""
var pilot:=Vector2.ZERO
var heading:=.0
var speed:=.0
var rudder:=.0
var acceleration:=.0
var current:=Vector2.ZERO
var carrier:Node3D
var wet:=false
var warnings:=0
var distance:=.0
var notice:=""
var fade:=.0
var furthest:=0
var shore:=Vector2.ZERO
var disembark:=Vector2.ZERO
var control:=Vector2.ZERO
var inactivity:=.0
var elapsed:=.0
var orbit:=.0
var elevation:=.0
var since_look:=.0
var bank:=.0
var driving_time:=.0
var held:=.0
var cool:=.0
var narrows:=false

func start(owner_walk,which:String) -> void:
	w=owner_walk
	mode=which
	wet=mode in ["boat","raft","barge"]
	var data:Array=w.layout.course if wet else w.tracks[mode]
	held=.0
	cool=.0
	narrows=mode=="raft" and w.chosen.get("yamuna_channel","")=="narrows"
	if narrows:data=preload("res://mithila/space/kosala/riverwork.gd").SHORT
	path.clear()
	for p in data:path.append(Vector2(p[0],p[1]))
	carrier=w.props.boat if wet or mode=="haul" else w.props.coach.cart
	index=1
	furthest=0
	pilot=path[0]
	heading=course()
	if wet:
		shore=pilot
		disembark=Vector2(path[-1].x,w.layout.water[0][0]-4.88)
	elif mode=="haul":
		disembark=Vector2(30.988,33.23)
		w.props.builder.start_pull()
	else:
		disembark=Vector2(-26,16) if mode=="drive" else Vector2(21.,-14.7) if mode=="ford" else Vector2(20.,-16.59)
	if mode=="wagon":disembark=Vector2(-32.,-36.)
	if mode=="barge":disembark=Vector2(-36.,-46.)
	carrier.visible=true
	speed=.0
	rudder=.0
	warnings=0
	distance=.0
	inactivity=.0
	elapsed=.0
	orbit=.0
	elevation=.0
	since_look=3.
	bank=.0
	driving_time=.0
	notice=""
	fade=.0
	control=Vector2.ZERO
	for who:String in w.view.actors:
		var riders:=["rama","sita","lakshmana","sumantra","pilot","ferryman","guha"]
		if mode=="wagon":riders=["bharata","shatrughna","sumantra","dipika"]
		if mode=="barge":riders=["bharata","pilot","ferryman","dipika","shatrughna"]
		w.acting.showing(who,who in riders)
		w.view.actors[who].stop()
		w.view.actors[who].travelling=false
		w.view.actors[who].set_meta("waiting_host",false)
	if mode=="decoy":
		for id:String in ["rama","sita","lakshmana"]:
			var person=w.view.actors[id]
			var j:=["rama","sita","lakshmana"].find(id)
			person.position=w.place(Vector2(21.9+.93*j,-14.57-.45*absf(j-1.)))
			person.rotation.y=PI
	if mode in ["wagon","barge"]:w.props.village.load_jars(mode)
	if wet:w.props.crew.start()
	if mode=="boat":
		for id:String in ["sumantra","guha"]:
			var person=w.view.actors[id]
			person.position=w.place(shore+Vector2(-2.6 if id=="sumantra" else 2.6,8.21))
			person.rotation.y=PI
	place(.0,true)

func course() -> float:
	var desired:=path[index]-pilot
	return atan2(desired.x,desired.y)

func way() -> Vector2:
	return Vector2(sin(heading),cos(heading))

func warn(reason:String) -> void:
	if fade<.1:
		warnings+=1
		w.director.audio.effect("promise-tumble" if wet else "stone-step",-16.,.77)
	notice=reason
	fade=1.5

func restart() -> void:
	held=.0
	if w.props.camp and not wet and mode!="haul":w.props.camp.marks.break_trail()
	index=maxi(1,furthest+1)
	pilot=path[index-1]
	heading=course()
	speed=.0
	rudder=.0
	inactivity=.0
	centre_camera()
	warn("Back on course")
	place(.0,true)

func brace() -> void:
	if mode!="raft" or cool>.0 or w.props.crew.praying:return
	held=2.42
	cool=4.817
	speed*=.362
	for i in 2:
		var blade:Node3D=w.props.crew.oars[i]
		var point:=blade.to_global(Vector3(.0,-1.89,.0))
		w.props.ripples.splash(point,-carrier.basis.z*1.46,.968,9)
	w.foley.stroke(.76)

func steer(input:Vector2,dt:float) -> bool:
	control=input
	var desired:=-input.y
	var forward:=way()
	var paddling:=mode=="raft"
	var maximum:=(2.62 if paddling else 3.4) if wet else 1.89 if mode=="haul" else 2.37 if mode=="ford" else 5.85
	var turn:=1.49 if wet else 1.24 if mode=="haul" else 1.72
	var throttle:=desired*maximum*(.47 if desired<0. else 1.)
	var momentum:=(1.41 if wet else 3.85) if desired>=.0 else 5.1
	if paddling and held>.0:
		throttle*=.45
		turn*=1.412
	if mode=="haul":momentum=1.717
	var old:=speed
	rudder=lerpf(rudder,-input.x,1.-exp(-dt*(5.8 if wet else 8.4)))
	heading=wrapf(heading+turn*rudder*dt*(1.15-.43*absf(speed)/maximum),-PI,PI)
	forward=way()
	speed=move_toward(speed,throttle,dt*momentum)
	acceleration=(speed-old)/maxf(.0001,dt)
	current=Vector2.ZERO
	if wet:
		var deep:=1.-smoothstep(17.,27.,absf(pilot.y))
		var reach:=.59+.44*sin(pilot.y*.26+float(index)*.23)
		current=Vector2(reach*(1. if paddling else -.68),.13*cos(.33*pilot.x))*deep
		if narrows:
			var rapid:=1.-smoothstep(1.63,6.83,absf(pilot.y+3.47))
			current+=Vector2(.514*rapid,-.29*rapid)
		if paddling and held>.0:current*=.071
	if mode=="barge":
		var deep:=1.-smoothstep(6.,13.,absf(pilot.y+65.))
		current=Vector2(-.823,.181*sin(.393*pilot.x))*deep
	var next:=pilot+(forward*speed+current)*dt
	if wet:
		var radius:=1.48 if paddling else 1.39
		for shoal in w.layout.shoals:
			var centre:=Vector2(shoal[0],shoal[1])
			var edge:float=shoal[2]+radius
			var gap:=next-centre
			if gap.length()<edge:
				next=centre+gap.normalized()*edge
				if speed>.62:warn("Shoal ahead   ·   Steer towards dark water")
				speed*=.85
		next.x=clampf(next.x,-48.,48.)
		if mode=="barge":next.y=clampf(next.y,-76.62,-53.76)
		else:next.y=clampf(next.y,path[-1].y+.1,path[0].y)
	elif mode=="ford":
		# The chariot goes down a gently sloping shelf in the river bed.
		# Rocks protect each edge. Keep enough room to steer back at a stop.
		var mid:=25.45+clampf(next.y*.25,-1.56,1.56)
		if absf(next.x-mid)>3.68 and absf(next.y)<7.8:
			next.x=mid+clampf(next.x-mid,-3.68,3.68)
			if absf(speed)>.39:warn("Steer between the rocks")
			speed*=.75
		next.x=clampf(next.x,20.,31.)
		next.y=clampf(next.y,-18.,11.4)
	else:
		# The horses need an open strip ahead of the carriage at turns.
		# Reject rock and trunk impacts. Reverse remains available.
		for length:float in [0.,2.,4.]:
			var ahead:=next+forward*length
			if mode=="haul" and length>2.:continue
			if not w.paths.clear_floor(ahead) and w.paths.clear_floor(pilot+forward*length):
				next=pilot
				speed=.0
				warn("Turn clear of the trees or back up")
				break
	if input.length()>.08:
		w.director.played_seconds+=dt
		inactivity=.0 if pilot.distance_squared_to(next)>.000006 else inactivity+dt
	else:inactivity+=dt
	distance+=pilot.distance_to(next)
	pilot=next
	var threshold:=(3.95 if wet else 3.195 if mode in ["ford","haul"] else 5.36) if index+1<path.size() else 2.46
	if pilot.distance_to(path[index])<threshold:
		if index==path.size()-1:return true
		furthest=index
		index+=1
	return false

func tick(dt:float,input:Vector2) -> bool:
	fade-=dt
	held=maxf(.0,held-dt)
	cool=maxf(.0,cool-dt)
	elapsed+=dt
	var arrived:=steer(input,dt)
	place(dt,false)
	if wet and mode!="barge" and index>=5 and not w.props.crew.prayed:w.props.crew.plead()
	return arrived

func place(dt:float,snap:bool) -> void:
	var body:Node3D
	var progress:=absf(speed)
	var ahead:=w.place(way()) as Vector3
	var height:=.0
	carrier.rotation.y=heading
	carrier.position=w.place(pilot)
	var seats:Dictionary
	if mode=="haul":
		w.props.builder.pull(speed,dt)
		chase(dt,snap,ahead)
		return
	if wet:
		height=-.151+.026*sin(elapsed*2.17)
		carrier.position.y=height
		carrier.rotation.z=.027*sin(2.51*elapsed)+.035*rudder
		carrier.rotation.x=.018*cos(elapsed*1.63)
		body=carrier
		w.props.crew.stroke(dt,speed,rudder)
		seats={}
	else:
		if mode=="ford":carrier.position.y=-.39*(1.-smoothstep(2.84,6.91,absf(pilot.y)))
		w.props.coach.motion(speed,dt,rudder)
		body=w.props.coach.carriage
		seats={"rama":Vector3(-.56,.27,-.21),"sita":Vector3(.43,.27,-.92),"lakshmana":Vector3(.64,.27,.32),"sumantra":Vector3(-.14,.27,1.)}
		if mode=="wagon":seats={"bharata":Vector3(-.42,.27,.22),"shatrughna":Vector3(.49,.27,.19),
			"sumantra":Vector3(-.017,.27,1.),"dipika":Vector3(.365,.27,-1.342)}
	for id:String in seats:
		if not w.view.actors.has(id):continue
		if mode=="decoy" and id!="sumantra":
			var member=w.view.actors[id]
			if carrier.position.distance_squared_to(member.position)<160.:
				var look:Vector3=carrier.position+Vector3.UP*1.655
				var off:Vector3=look-member.position
				member.rotation.y=rotate_toward(member.rotation.y,atan2(off.x,off.z),dt*.88)
				member.acting(member.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",look,true)
				w.view.sync_shadow(id)
			continue
		var who=w.view.actors[id]
		who.global_position=body.to_global(seats[id])
		who.rotation.y=heading-.124 if id=="dipika" else heading
		var clip:String=who.rest_clip
		if id=="sumantra":clip="promise/GatherHands"
		elif id=="dipika":clip="promise/GatherHands"
		who.acting(clip,dt,elapsed+.48*float(seats[id].z),w.clock,{},.0,"resolve",who.position+ahead*4.+Vector3.UP*1.24,true)
		if id!="sumantra" and not wet:w.props.coach.brace(w,who,seats[id],1.)
		w.view.shadow_planes[id].hide()
	if mode=="boat":
		for id:String in ["sumantra","guha"]:
			var person=w.view.actors[id]
			person.acting("promise/Salute" if elapsed<4. else person.rest_clip,dt,elapsed,w.clock,{},.0,"concern",w.hero.eye_position(),true)
	if not wet:w.props.coach.guide(w,-.122*rudder,dt)
	chase(dt,snap,ahead)

func centre_camera() -> void:
	orbit=.0
	elevation=.0
	since_look=3.

func look(delta:Vector2) -> void:
	since_look=.0
	orbit=wrapf(orbit-delta.x*.005,-PI,PI)
	elevation=clampf(elevation+delta.y*.017,-3.67,4.9)

func chase(dt:float,snap:bool,ahead:Vector3) -> void:
	# From directly behind, the canopy would mask the team and the turn.
	# Track over a rear wheel. At a bend ease towards its outside edge.
	since_look+=dt
	if absf(speed)>.8:driving_time+=dt
	var along:=float(w.director.profile.held(KEY_L))-float(w.director.profile.held(KEY_J))
	var high:=float(w.director.profile.held(KEY_K))-float(w.director.profile.held(KEY_I))
	if Input.get_connected_joypads().size()>0:
		var pad:=Input.get_connected_joypads()[0]
		var stick:=Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
		if stick.length()>.16:
			along+=stick.x
			high+=stick.y
	if absf(along)+absf(high)>.02:look(Vector2(along*340.,high*218.)*dt)
	if since_look>1.34 and absf(speed)>.14:
		orbit=lerp_angle(orbit,.0,1.-exp(-dt*2.67))
		elevation=lerpf(elevation,.0,1.-exp(-dt*2.67))
	bank=lerpf(bank,rudder,1.-exp(-dt*2.38))
	var distance:=10.52 if wet else 9.75
	var lift:=7.23 if wet else 6.69
	if mode=="haul":
		distance=8.14
		lift=5.019
	var right:=Vector3(-ahead.z,.0,ahead.x)
	var framing:=.173 if wet else .373 if mode=="haul" else .857 if mode=="ford" else .724
	var side:=-.129*bank+framing
	var arm:Vector3=(-ahead*cos(side)+right*sin(side)).rotated(Vector3.UP,orbit)
	var start:=1.-smoothstep(.0,1.84,driving_time)
	if not wet:arm=arm.rotated(Vector3.UP,-.214*start)
	var gain:=1.-smoothstep(.34,2.57,absf(orbit))
	var eye:=carrier.position+arm*distance+Vector3.UP*(lift+elevation-.912*start)
	var focus:=carrier.position+ahead*((3.18 if wet else 3.31)*gain)+Vector3.UP*(.59 if wet else .95)
	var clear:Vector3=w.view.clear_sight(focus,eye)
	if clear.distance_to(focus)<eye.distance_to(focus)-.13:
		for j in range(1,5):
			var alt:=eye+Vector3.UP*(1.39*j)-arm*(.95*j)
			var hit:Vector3=w.view.clear_sight(focus,alt)
			if hit.distance_to(alt)<.16:
				eye=alt
				break
	w.view.frame(eye,focus,47.6 if wet else 48.4,dt,snap,false)

func end() -> void:
	if mode in ["haul","raft"]:w.chosen.erase("riverwork")
	if mode=="haul":w.props.builder.arrive()
	if mode in ["barge","wagon"]:
		w.chosen.supply=mode
		w.props.village.unload(mode)
	if wet:
		w.props.crew.rest()
		carrier.position=w.place(path[-1])+Vector3.DOWN*.154
		carrier.rotation.y=PI
	w.hero.position=w.place(disembark)
	w.hero.rotation=Vector3(.0,PI,.0)
	w.hero.stop()
	w.footpath.clear()
	w.view.yaw=.0
	w.view.pitch=.2
	w.view.has_shown=false
	w.chosen[mode]=warnings
	w.acting.change_cast(true)
