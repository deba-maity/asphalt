extends RefCounted
# The streets between Dasharatha's last request and Sumantra's first
# line on the road. A tight turn is easier on foot. Holding the inside
# rein takes it at speed. At each crossing there is a way to give way.
const GOODS=preload("res://mithila/space/kosala/households.gd")
const START:=42.
const RADIUS:=8.
const ENTRY:=START-RADIUS
const TURN:=ENTRY+PI*RADIUS*.5
const ZERO:=TURN+24.-RADIUS
const CROSS:=[20.,ZERO,ZERO+24.]
const END:=ZERO+50.23
const SAVES:=[.0,26.,TURN+.4,ZERO+7.,ZERO+30.]
var w
var e
var cart:Node3D
var parcel:Node3D
var helper:=""
var flowers:=false
var side:=1.
var mark:=0
var metres:=.0
var speed:=.0
var age:=.0
var choice:=""
var passed:Array=[]
var change:=.0
var slow:=.0
var wave:=.0
var turning:=false
var floor_gap:=INF

static func stop_at(w) -> Vector3:
	return Vector3(START if w.chosen.get("road","")=="flowers" else -START,.0,-24.)

static func parked(w) -> void:
	var spot:=stop_at(w)
	var cart:Node3D=w.props.coach.cart
	cart.position=spot
	cart.rotation.y=-signf(spot.x)*PI*.5

func begin(journey) -> void:
	w=journey
	e=w.props.exile
	cart=e.cart
	flowers=w.chosen.get("road","")=="flowers"
	side=1. if flowers else -1.
	helper="dyer" if flowers else "miller"
	if helper not in w.view.actors:helper="potter"
	var saved:Dictionary=w.chosen.reins
	mark=clampi(int(saved.get("mark",0)),0,SAVES.size()-1)
	metres=SAVES[mark]
	passed=saved.get("help",[]).duplicate()
	for id in w.view.actors:w.acting.showing(id,id in e.RIDERS or id==helper and mark==0)
	if mark==0:
		parcel=w.props.bundle(w.props.root,Vector3(side*22,.0,-24.))
		parcel.rotation.y=PI*.5
		w.props.part("pushcart",parcel)
		GOODS.goods(parcel,flowers,Vector3(.0,.755,.0),.0,.74)
		parcel.scale=Vector3.ONE*.86
	cart.show()
	e.crowd.hide()
	w.interact_lock=.27
	frame(.0,true)
	if not saved.has("mark"):save()

func save() -> void:
	w.chosen.reins={"mark":mark,"help":passed.duplicate()}
	w.checkpoint_pos=Vector2(cart.position.x,cart.position.z)
	w.return_heading=cart.rotation.y
	w.checkpoint()

func state() -> String:
	return ["cart","corner","crossing","gather","gate"][mark]

func remaining() -> float:
	match mark:
		1:return ENTRY-metres
		4:return END-metres
		_:return float(CROSS[maxi(0,mark-1)])-metres

func verb() -> String:
	if choice!="":return ""
	if mark==1:return "Walk the team" if remaining()<6.5 else ""
	if mark==4 or remaining()>14.5:return ""
	return "Signal a halt" if mark==2 else "Ask for room" if mark==3 else "Call them back"

func act() -> void:
	if verb()=="":return
	commit(["called","walk","called","split"][mark])

func commit(which:String) -> void:
	choice=which
	wave=1.36 if which in ["called","split"] else .0
	w.interact_lock=.28
	if mark==0:
		var called:=choice=="called"
		var voice:="Dyer" if helper=="dyer" else "Miller" if helper=="miller" else "Potter"
		w.message_for(voice+("   ·   Back to the doorway, quickly!" if called else "   ·   Go on now. The last cart is across."),2.57)
	elif mark==2 and choice=="called":
		w.message_for("Rama   ·   Leave a space between the families.",2.81)
	elif mark==3:
		w.message_for("Sumantra   ·   Even the old ones are running after us.",3.1)

func clearance(dt:float,raw:Vector2) -> float:
	# A moving obstacle never intersects the team. If the player runs
	# out of stopping distance Sumantra takes up the slack in the reins.
	if mark==4:return 4.2
	var distance:=remaining()
	var safe:=4.78
	if mark==1:
		if distance<6.5 and choice=="" and -side*raw.x>.24:
			turning=true
			if distance<.86:commit("rein")
		if choice=="walk":return 1.69
		if choice=="rein" or turning and -side*raw.x>.24:
			return 3.42
		return minf(4.2,sqrt(8.2*maxf(.0,distance)))
	if distance>=14.5:return safe
	if choice=="":
		if mark==3 and absf(raw.x)>.31:commit("left" if raw.x<.0 else "right")
		if speed<.42 or raw.y>.34 or distance<8.39:
			slow+=dt
			if slow>=(.93 if mark!=2 else 1.23):commit("yield" if mark!=3 else "split")
		else:slow=.0
	if choice!="":
		var duration:=1.6
		if mark==0:duration=1.97 if choice=="called" else 3.75
		if mark==2:duration=2.38 if choice=="called" else 5.38
		if mark==3:duration=2.32 if choice=="split" else 1.91
		change=minf(1.,change+dt/duration)
		if change>=1.:return 3.41 if distance>-.9 else safe
	floor_gap=minf(floor_gap,distance)
	return minf(safe,sqrt(9.*maxf(.0,distance-8.19)))

func tick(dt:float,raw:Vector2) -> bool:
	age+=dt
	wave=maxf(.0,wave-dt)
	var limit:=clearance(dt,raw)
	var ask:=clampf(-raw.y,.0,1.)*4.83
	if mark==1 and raw.x*-side>.33 and raw.y<.33:ask=maxf(ask,3.62)
	speed=move_toward(speed,minf(ask,limit),dt*(6.8 if raw.y>.23 else 4.8 if speed>ask or speed>limit else 2.67))
	if limit<=.001:speed=.0
	if choice=="" and mark!=4 and remaining()<=((.18 if mark==1 else 8.24)+speed*dt):
		speed=.0
	if mark!=1 and mark!=4 and change<1.:speed=minf(speed,maxf(.0,remaining()-8.19)/maxf(dt,.0001))
	metres=minf(END,metres+dt*speed)
	var step:=mark<SAVES.size()-1 and metres>=float(SAVES[mark+1])
	if step:
		passed.append(choice)
		mark+=1
		choice=""
		change=.0
		slow=.0
		if mark==1 and parcel:
			parcel.hide()
			w.acting.showing(helper,false)
	frame(dt,false)
	if step:save()
	if metres<END:return false
	w.chosen.street_crossings=passed.duplicate()
	w.chosen.erase("reins")
	e.crowd.hide()
	if parcel:parcel.queue_free()
	w.view.has_shown=false
	w.toast_clock=.0
	return true

func pose(d:float) -> Transform3D:
	var alpha:=clampf((d-ENTRY)/RADIUS,.0,PI*.5)
	var point:=Vector3(side*(START-d),.0,-24.)
	if d>=ENTRY:
		point=Vector3(side*RADIUS*(1.-sin(alpha)),.0,-24.+RADIUS*(1.-cos(alpha)))
	if d>TURN:point=Vector3(.0,.0,d-ZERO)
	return Transform3D(Basis(Vector3.UP,side*(alpha-PI*.5)),point)

func frame(dt:float,snap:bool) -> void:
	var placement:=pose(metres)
	cart.transform=placement
	var yaw:=cart.rotation.y
	var steering:=side*speed/(1.55*RADIUS) if metres>=ENTRY and metres<=TURN else .0
	w.props.coach.motion(speed,dt,steering)
	if speed>.37:w.foley.carriage(dt)
	for id:String in e.RIDERS:
		var actor=w.view.actors[id]
		actor.global_position=w.props.coach.carriage.to_global(e.RIDERS[id])
		var clip:String="promise/GatherHands" if id=="sumantra" else actor.rest_clip
		if id=="rama" and wave>.0:clip="promise/Indicate"
		actor.rotation.y=yaw+{"rama":-.19,"sita":1.36,"lakshmana":-.23,"sumantra":.0}[id]
		var look:Vector3=cart.to_global(Vector3(5.4,1.67,1.53) if id=="sita" else Vector3(.0,1.4,9.))
		actor.acting(clip,dt,1.36-wave if clip=="promise/Indicate" else age+.179*float(id.length()),w.clock,{},.0,"loss" if id!="sumantra" else "resolve",look,true)
		w.view.shadow_planes[id].hide()
	w.props.coach.guide(w,steering*.221,dt)
	if parcel and mark==0:merchant(dt)
	if mark in [2,3]:crossing()
	else:e.crowd.hide()
	var eye:=placement*Vector3(-1.31*side,6.44,-6.34)
	var focus:=pose(metres+5.48).origin+Vector3.UP*1.48
	w.view.frame(eye,focus,51.6,dt,snap,false)

func merchant(dt:float) -> void:
	var shift:=1.19+(-5.51 if choice=="yield" else 2.96)*smoothstep(.0,1.,change)
	parcel.position.z=-24.+shift
	var guest=w.view.actors[helper]
	var hand:=parcel.position+Vector3(.0,.0,1.64)
	var dir:Vector3=hand-guest.position
	if dt>.0 and dir.length()>.002 and dir.length()<.65:
		guest.rotation.y=PI
		guest.velocity=dir/dt
		guest.walk(guest.velocity,dt,w.paths.LIMITS,w.clock)
	else:
		guest.position=hand
		guest.rotation.y=PI
		guest.acting("promise/Indicate" if wave>.34 else guest.rest_clip,dt,age,w.clock,{},.0,"resolve",w.hero.eye_position(),true)
	w.view.sync_shadow(helper)

func crossing() -> void:
	# Same twelve townspeople and gait phases as the original chase.
	# The first line can finish crossing. At the last turn they fall in
	# behind the family on the side chosen by the player.
	e.crowd.show()
	var pct:=smoothstep(.0,1.,change)
	var z:=.0 if mark==2 else 24.
	for j in 4:
		var row:MultiMesh=e.ranks[j]
		for i in 3:
			var n:=i+j*3
			var k:=n%4
			var seed:=fposmod(.37+.527*n,1.)
			var h:=.863+.197*seed
			var from:=(-1.5+k)*1.05
			var toward:=signf(from)*(2.3+float(k%2)*.797)
			if mark==2 and choice=="yield":toward=from+6.424*side
			if choice=="left":toward=.96*from+4.396
			if choice=="right":toward=.96*from-4.396
			var x:=lerpf(from,toward,pct)
			var lane:=floorf(n/4.)-1.
			var spot:=Vector3(x,.0,z+lane*.986+seed*.121)
			var yaw:=PI*.5*signf(toward-from)
			var pace:=sin(change*PI)
			if mark==3 and remaining()<.0:
				var chase:=clampf(-remaining()*.12,.0,1.)
				var tail:Vector2=e.LEAD[i] if j<2 else e.TRAIL[(i+j)%3]
				var dest:=Vector3(tail.x,.0,cart.position.z+tail.y-2.67*(j%2))
				spot=spot.lerp(dest,smoothstep(.0,1.,chase))
				yaw=lerp_angle(yaw,.0,chase)
				pace=clampf(speed/3.1,.0,1.)*chase
			var cycle:=fposmod((spot.z+spot.x)/h*.73+seed,1.)
			var body:=Basis(Vector3.UP,yaw).scaled_local(Vector3(.95,h,h))
			row.set_instance_transform(i,Transform3D(body,spot))
			row.set_instance_color(i,Color.WHITE)
			row.set_instance_custom_data(i,Color(float((n*7+j*3)%15)/14.,cycle,pace,seed))
			e.feet.set_instance_transform(n,Transform3D(body,spot+Vector3.UP*.023))
			e.feet.set_instance_color(n,Color(cycle,pace,.0))
			e.feet.set_instance_custom_data(n,Color(.0,float(e.TYPES[j])/7.,seed,h))

func sample() -> Dictionary:
	return {"mode":state(),"age":age,"mark":mark,"metres":metres,"verb":verb(),"pace":speed,
		"choice":choice,"turn":-side,"space":remaining(),"yielded":change}

func draw(ui) -> void:
	var title:="Sumantra   ·   "+("Flower market" if flowers else "River quarter")
	var forward:String="Move forward" if w.touch else w.key_label(KEY_W)+"   Drive"
	var tip:=forward+"   ·   Ease off to slow the team"
	if mark==0 and remaining()<14.5:tip="Rein in to let the cart cross, or call it back."
	if mark==1:
		title="Sumantra   ·   The turn into the great road"
		var direction:="left" if flowers else "right"
		if not w.touch:direction+="   ["+w.key_label(KEY_A if flowers else KEY_D)+"]"
		tip="Hold "+direction+" into the bend, or walk the team."
		if choice!="":tip=forward+"   ·   Keep clear of the lamp posts"
	if mark==2:
		title="The people of Ayodhya   ·   The crossing"
		tip=forward+"   ·   Stop for them or signal a halt."
	if mark==3:
		title="The road to the south gate"
		tip="Guide the crowd left or right, or ask them to part."
	if choice!="" and mark!=1:
		tip=forward+"   ·   The road is open" if change>=1. else "Give them a moment to clear the wheels."
	if mark==4:
		title="The road to the south gate"
		tip=forward+"   ·   Take the family out of Ayodhya"
	ui.header(title,tip)
	if mark==1 and choice=="":ui.arrow(Vector2(-side,.0),31.,Vector2(ui.size.x*.5,ui.size.y*.57),ui.GOLD)
	if w.touch:ui.piloting()
