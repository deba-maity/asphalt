extends RefCounted

# Shared physical bow and movement in the later duels. The second press
# commits the shot, while a held mouse can be released over the target.
# An opening belongs to the instant of release. A travelling arrow keeps
# the opening it earned even if an opponent moves to a new guard meanwhile.
const STRINGS=preload("res://mithila/space/borrowed/quiver.gd")
const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
var exchange:=CHALLENGE.new()
const RIVAL=preload("res://mithila/space/borrowed/rival.gd")
const PLAYERS=preload("res://mithila/space/borrowed/vanara.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const GUARD=preload("res://mithila/space/borrowed/warband.gd")
const CAR=preload("res://mithila/space/borrowed/battle_car.gd")
const SET=preload("res://mithila/space/borrowed/nik_set.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const DRESS=preload("res://mithila/space/borrowed/court_costume.gd")
var w
var stage:Node3D
var hero
var mode:=""
var key:=""
var base:=Vector3.ZERO
var start_pos:=Vector3.ZERO
var quiver:=STRINGS.new()
var rival:=RIVAL.new()
var kit:=SIGN.new()
var army:=GUARD.new()
var guests:=[]
var elapsed:=.0
var turn:=.0
var beat:=.0
var phase_age:=.0
var course:=0
var rounds:=0
var count:=0
var saved:=0
var total:=0
var retries:=0
var failures:=0
var misses:=0
var effort:=0
var focus:=Vector3.ZERO
var red:=Vector3.ZERO
var lead:=Vector3.ZERO
var predicted:=Vector3.ZERO
var ready:=false
var cut:=true
var dodging:=.0
var ease:=.0
var turning:=.0
var cancel_lock:=.0
var stun:=.0
var crouch:=.0
var run_speed:=5.081
var radius:=.082
var aim_speed:=1.
var user_axis:=Vector2.ZERO
var wind:=Vector3.ZERO
var pad:=-1
var primary:=false
var queued:=false
var shot_pending:=false
var outcomes:=[]
var good:=false
var hurt:=false
var grace:=.0
var stagger:=.0
var fire_lock:=.0
var notice:=.0
var note:=""
var tip:=""
var intent:=""
var warning:=.0
var chance:=.0
var blocked:=false
var shift:=.0
var side:=.0
var goal_x:=.0
var roll_origin:=.0
var roll_time:=.413
var guard_time:=.661
var roll_length:=2.417
var turn_speed:=.0
var span:=Vector2(-5.481,5.481)
var free:=true
var current:=Vector3.ZERO
var recent_shot:={}
var ending:=false
var hold_until:=.0
var effects:=[]
var custom_camera:=false
var echo:=""
var arrow_count:=0
var release_age:=-1.
var flame:MeshInstance3D

func begin(journey,which:String) -> void:
	w=journey
	stage=w.tasks.stage
	mode=which.get_slice("_",1)
	key=which
	base=w.tasks.base
	start_pos=base
	hero=w.hero
	for who in w.view.actors.values():who.hide()
	hero.show()
	hero.walk_clearance=null
	hero.position=base
	hero.rotation.y=PI
	equip()
	hero.position=start_pos
	current=start_pos
	quiver.mount(w,hero,w.archery)
	set_pass()
	tick(.0,Vector2.ZERO)

func equip() -> void:pass
func begin_pass() -> void:pass
func action(_dt:float) -> void:pass
func connect_hit(_hit:Dictionary) -> void:advance()
func leave() -> void:pass
func after_update(_dt:float) -> void:pass
func on_incoming(_item:Dictionary) -> void:pass
func draw_more(_g) -> void:pass
func rolled() -> void:pass
func releasing() -> void:pass
func opening() -> bool:return ready

func human(id:String,where:Vector3,wardrobe:=""):
	var player=w.view.actors[id]
	player.show()
	player.walk_clearance=null
	player.position=where
	if not wardrobe.is_empty():
		var garment:=DRESS.new()
		garment.fit(player,wardrobe)
		guests.append(garment)
	return player

func ally(id:String,where:Vector3):
	var friend=PLAYERS.spawn(stage,id)
	friend.position=where
	friend.rotation.y=PI
	return friend

func set_pass() -> void:
	beat=.0
	turn=.0
	ready=false
	good=false
	hurt=false
	queued=false
	shot_pending=false
	radius=.082
	lead=Vector3.ZERO
	predicted=Vector3.ZERO
	chance=.0
	intent=""
	tip=""
	cancel_lock=.0
	warning=.0
	quiver.focus()
	outcomes.clear()
	begin_pass()

func give_tip(label:String,seconds:=1.817) -> void:
	note=label
	notice=seconds

func hit_sparks(p:Vector3,ink:="f9c570",n:=8) -> void:
	for i in n:
		var stone:=kit.bead(stage,p,Vector3(.018,.037,.089),ink)
		var dir:=Vector3(3.828*sin(i*8.711+elapsed),.892+4.361*fposmod(i*.213+.394,1.),4.228*cos(i*7.713+elapsed))
		effects.append({"age":.0,"piece":stone,"v":dir,"life":.514+.331*fposmod(i*.231,1.)})

func bits(dt:float) -> void:
	for i in range(effects.size()-1,-1,-1):
		var fx:Dictionary=effects[i]
		var body:MeshInstance3D=fx.piece
		fx.age+=dt
		fx.v.y-=dt*11.621
		body.position+=fx.v*dt
		body.rotation+=fx.v*3.714*dt
		if fx.age>fx.life or body.position.y<base.y-.03:
			body.queue_free()
			effects.remove_at(i)

func advance(rest:=.573) -> void:
	if ending or good:return
	good=true
	queued=false
	primary=false
	ready=false
	shot_pending=false
	hold_until=rest
	saved+=1
	quiver.focus()

func retry(label:String) -> void:
	if good or ending or grace>.0:return
	queued=false
	primary=false
	quiver.lower()
	quiver.focus()
	retries+=1
	failures+=1
	misses+=1
	CHALLENGE.setback(w)
	stagger=.44*CHALLENGE.incoming(w)
	grace=.842
	give_tip(label,2.721)

func finish() -> void:
	if ending:return
	ending=true
	w.chosen[key+"_result"]={"arrows":arrow_count,"retries":retries,"guards":count,"misses":misses}
	w.tasks.complete()

func tick(dt:float,axis:Vector2) -> void:
	if ending:return
	# Read the setting again on resume. Quiver.draw tracks the fraction
	# drawn, so changing strength never resets a bow or an arrow in flight.
	quiver.draw_time=.623/sqrt(CHALLENGE.outgoing(w))
	w.props.family.restore()
	elapsed+=dt
	phase_age+=dt
	turn+=dt
	beat+=dt
	if release_age>=.0:release_age+=dt
	notice=maxf(.0,notice-dt)
	warning=maxf(.0,warning-dt)
	fire_lock=maxf(.0,fire_lock-dt)
	stagger=maxf(.0,stagger-dt)
	grace=maxf(.0,grace-dt)
	stun=maxf(.0,stun-dt)
	turning=maxf(.0,turning-dt)
	cancel_lock=maxf(.0,cancel_lock-dt)
	dodging=maxf(.0,dodging-dt)
	user_axis=axis
	bits(dt)
	motion(dt,axis)
	if rival.bow:
		rival.tick(dt)
		for mark in rival.impacts:on_incoming(mark)
	action(dt)
	if ending:return
	camera(dt)
	var stick:Vector2=axis*aim_speed if quiver.lifting else Vector2.ZERO
	quiver.update(dt,stick,focus,radius+(.0 if CHALLENGE.pro(w) else minf(.074,.014*failures)))
	if queued and quiver.ready() and not good:fire()
	quiver.step(dt)
	for hit in quiver.hits:
		var n:int=hit.id
		if n>=outcomes.size() or n<0:continue
		var snapshot:Dictionary=outcomes[n]
		shot_pending=false
		if good or ending or course!=snapshot.course:continue
		if snapshot.open and hit.near:connect_hit(snapshot)
		else:miss(snapshot,hit)
	after_update(dt)
	if good:
		hold_until-=dt
		if hold_until<=.0:
			course+=1
			if course>=rounds:
				finish()
				return
			failures=0
			phase_age=.0
			if quiver.lifting:quiver.lower()
			set_pass()
	cut=false

func miss(snapshot:Dictionary,hit:Dictionary) -> void:
	misses+=1
	CHALLENGE.setback(w)
	failures+=1
	hit_sparks(hit.to,"a58764",4)
	var reason:String=snapshot.reason
	if not hit.near:reason="Aim within the ring. Release after the bow is drawn."
	give_tip(reason if not reason.is_empty() else "Wait for the opening.",2.053)
	w.impact("iron",-18.,1.311)

func motion(dt:float,axis:Vector2) -> void:
	if turning>.0:
		var t:=smoothstep(.0,1.,1.-turning/roll_time)
		side=lerpf(roll_origin,goal_x,t)
	elif free and not quiver.lifting and absf(axis.x)>.312 and not good:
		side=clampf(side+axis.x*dt*run_speed,span.x,span.y)
	current=start_pos+Vector3.RIGHT*side
	hero.position=current

func camera(dt:float) -> void:
	var shot:=smoothstep(.0,.832,quiver.draw)
	var eye:=current+Vector3(.727,lerpf(2.067,1.788,shot),lerpf(2.643,1.44,shot))
	var toward:=focus.lerp(current+Vector3(.0,1.123,-9.931),.27)
	w.view.frame(eye,toward,lerpf(54.,39.,shot),dt,cut)

func after_bow() -> void:
	var lower:=minf(1.,maxf(stagger/.44,dodging/guard_time))
	if lower>.0:w.props.family.body(hero).lower(.86*sin(pow(lower,.72)*PI),.187,false,false)

func act() -> void:
	if ending or good or blocked or stagger>.0 or cancel_lock>.0 or quiver.recoil>=.0 or shot_pending:return
	if not quiver.lifting:
		quiver.raise()
		if CHALLENGE.guided(w):queued=true
		return
	if quiver.ready():fire()
	else:queued=true

func fire() -> void:
	if not quiver.ready() or shot_pending or good or blocked or ending:return
	if CHALLENGE.guided(w) and not opening():
		queued=true
		return
	queued=false
	var snapshot:={"open":opening(),"course":course,"aim":focus,"time":elapsed,"reason":tip,"stage":count,"side":side}
	if not quiver.loose(outcomes.size(),lead,predicted):return
	release_age=.0
	arrow_count+=1
	outcomes.append(snapshot)
	recent_shot=snapshot
	shot_pending=true
	releasing()

func roll_sign() -> float:
	if absf(user_axis.x)>.216:return signf(user_axis.x)
	return -1. if side>.0 else 1.

func alternate() -> void:
	if turning>.0 or dodging>.0 or good or blocked or ending:return
	queued=false
	primary=false
	quiver.lower()
	quiver.focus()
	rolling(roll_sign())
	rolled()

func rolling(dir:float) -> void:
	roll_origin=side
	goal_x=clampf(side+roll_length*dir,span.x,span.y)
	if absf(goal_x-side)<.517:goal_x=clampf(side-roll_length*dir,span.x,span.y)
	dodging=guard_time
	turning=roll_time
	cancel_lock=.292
	stagger=.0
	w.impact("swing",-17.,.746)

func point(p:Vector2) -> void:
	if blocked:return
	quiver.pin(p)
	act()

func event(e:InputEvent) -> bool:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:
			if w.guide.hits_button(e.position):return false
			primary=true
			quiver.pin(e.position)
			if not quiver.lifting:act()
		elif primary:
			primary=false
			if quiver.lifting:act()
		return true
	if e is InputEventMouseMotion and primary:
		quiver.pin(e.position)
		return true
	return false

func release() -> void:
	primary=false
	queued=false

func prompt() -> String:
	if good or shot_pending or blocked or ending or stagger>.0:return ""
	if quiver.lifting:
		if not quiver.ready():return "Drawing"
		if opening():return "Loose"
		return "Holding" if queued else "Bow ready"
	return "Draw"

func secondary() -> String:return "Dodge" if not good and not blocked and dodging<=.0 else ""
func advice() -> String:return intent

func draw(g) -> void:
	if not good and not ending and not blocked and not shot_pending:quiver.reticle(g,true,opening())
	var mid:Vector2=g.size*.5
	var label:=note if notice>.0 else tip
	if not label.is_empty() and not good:
		var width:=clampf(44.+label.length()*10.,208.,673.)
		var q:=Vector2(mid.x,g.size.y*(.844 if mode=="stand" else .727))
		var shade:=Color("6b281be6") if warning>.0 else Color("152021de")
		g.draw_rect(Rect2(q-Vector2(width*.5,26.),Vector2(width,52.)),shade)
		g.text_ink(label,q+Vector2(.0,7.),21,g.GOLD if opening() and warning<=.0 else g.CREAM,width-16.,true)
	if rounds<=15:
		for j in rounds:
			g.diamond(Vector2(mid.x+(j-(rounds-1)*.5)*23.,g.size.y*(.927 if mode=="stand" else .812)),6.,g.GOLD if j<course or j==course and good else Color("c9c0a4"))
	else:g.text_ink(str(saved)+" / "+str(rounds),Vector2(mid.x,g.size.y*.823),19,g.CREAM,167.,true)
	draw_more(g)

func sample(data:Dictionary) -> void:
	data.round=course
	data.total=rounds
	data.ready=ready
	data.good=good
	data.failures=failures
	data.arrow_count=arrow_count
	data.pending=shot_pending
	data.retries=retries
	data.lifting=quiver.lifting
	data.near=quiver.near
	data.open=opening()
	data.held=quiver.draw
	data.aim=[quiver.aim.x,quiver.aim.y]
	data.side=side
	data.evade=dodging
	data.tip=tip
	data.notice=note
	data.phase_age=phase_age

func in_play() -> bool:
	return primary or shot_pending or dodging>.0 or quiver.lifting or good or grace>.0 or (phase_age<12. and failures<3)

func end() -> void:
	quiver.clear()
	w.props.family.restore()
	if rival.bow:rival.end()
	for guest in guests:guest.end()
	leave()
