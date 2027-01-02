extends "res://mithila/space/borrowed/arena.gd"

# Matali needs a clear line before Rama can stand and shoot. Both teams
# stay in motion during a shot. Travel, reins, dust and the next bend all
# derive from the same distance, including when a caller asks for a turn.
const TEAM=preload("res://mithila/space/borrowed/yoked.gd")
const ROAD=preload("res://mithila/space/borrowed/ratharoad.gd")
const CROWN=preload("res://mithila/space/borrowed/king.gd")
const CALLS:=["West","Middle","East"]
const BENDS:=[0,1,2,0,2,1,0,2,1]
const LAMPS:=[1,2,0,2,1,0,2,0,1]
var track:=ROAD.new()
var ours:=TEAM.new()
var theirs:=TEAM.new()
var king:=CROWN.new()
var matali
var lord
var driver
var night:=false
var reversed:=false
var line:=1
var desired:=1
var split:=false
var lane_ok:=false
var guide:=false
var chosen:=[]
var speed:=.0
var local_x:=.0
var distance:=.0
var gate_at:=.0
var remaining:=.0
var attack:={}
var enemy:Vector3
var aim_at:=Vector3.ZERO
var last_aim:=Vector3.INF
var enemy_yaw:=.0
var approaching:=true
var bounced:=.0
var cooldown:=.0
var fired:=false
var fly:=.0
var gap_time:=.0
var order:=[]
var braces:=0
var paths:=[]
var tactic:=""
var last_side:=1
var brake:=false
var lock:=.0
var dust_lamp:MeshInstance3D

func equip() -> void:
	night=mode=="lamplight"
	reversed=w.chosen.get("x_forecast","inner")=="outer"
	tactic=w.chosen.get("x_bank_skill","")
	rounds=BENDS.size()
	span=Vector2(-ROAD.SPACING,ROAD.SPACING)
	matali=human("prince",base,"aksha")
	lord=human("warden",base+Vector3(.0,.0,-15.))
	driver=human("sumantra",lord.position)
	track.build(stage,base,"night" if night else "open")
	for gate in track.gates:gate.hide()
	ours.hitch(w,base+Vector3.UP*.218,.0,true)
	theirs.hitch(w,base+Vector3(.0,.214,-17.),.0,false)
	if night:theirs.damage("flag")
	king.build(lord)
	rival.fit(w,lord)
	speed=8.38
	dust_lamp=kit.bead(stage,base,Vector3(.143,.198,.143),"ffdc8b")
	dust_lamp.hide()
	var last:Array=w.chosen.get("x_wheel_lines",[])
	for i in rounds:
		var to:int=LAMPS[i] if night else BENDS[i]
		if reversed:to=2-to
		# The pursuit at night crosses tracks left in the daylight.
		if night and i<last.size() and to==int(last[i]):to=(to+1)%3
		order.append(to)

func begin_pass() -> void:
	line=order[course]
	split=not night and course%3==1
	paths=[line,2-line] if split and line!=1 else [line]
	if split and line==1:paths=[1,0 if reversed else 2]
	if night and course in [2,6] and w.chosen.get("x_wheel_lines",[]).size()>course:
		var spared:int=w.chosen.x_wheel_lines[course]
		if spared not in paths:paths.append(spared)
	intent="Steer through the lamps, then intercept Ravana’s shot." if night else "Take an open rut. Draw once the wheels are clear."
	next_bend(false)

func next_bend(again:bool) -> void:
	approaching=true
	guide=false
	fired=false
	attack.clear()
	quiver.lower()
	quiver.focus()
	rival.clear()
	last_aim=Vector3.INF
	blocked=true
	ready=false
	dust_lamp.hide()
	turn=.0
	gate_at=distance+(29.34 if again else 36.97+course%3*4.117)
	remaining=gate_at-distance
	gap_time=.0
	fly=1.77+.19*minf(failures,3)+(.224 if tactic=="counter" else .0)
	cooldown=.0
	if failures>=2:
		desired=line
		guide=true
		give_tip("Matali has the turn. Ready the bow.",1.86)

func curve(at:float) -> float:
	if night:return 1.362*sin(at*.099)-.227*sin(at*.133)
	return 1.893*sin(at*.047)+.623*sin(at*.081)

func motion(dt:float,axis:Vector2) -> void:
	if approaching and not good:
		if absf(axis.x)<.21:lock=.0
		elif lock<=.0 and absf(axis.x)>.421:
			desired=clampi(desired+int(signf(axis.x)),0,2)
			lock=.351
			guide=false
		lock=maxf(.0,lock-dt)
		brake=axis.y>.421
	var pace:=7.463 if brake and approaching else 9.873
	if bounced>.0:pace=3.4
	speed=move_toward(speed,pace,dt*6.75)
	distance+=dt*speed
	var to:float=(desired-1)*ROAD.SPACING
	var turn_rate:=8.64 if guide or tactic=="evade" else 7.33
	local_x=move_toward(local_x,to,turn_rate*dt)
	side=local_x
	remaining=gate_at-distance
	var x:=curve(distance)+local_x
	var yaw:float=-.27*(curve(distance+2.)-curve(distance))-.258*clampf(to-local_x,-1.,1.)
	ours.drive(base+Vector3(x,.213,.0),yaw,elapsed,dt,speed)
	current=ours.mount_point(0)
	hero.position=current
	matali.position=ours.mount_point(1)
	matali.rotation.y=PI+yaw
	matali.acting(matali.rest_clip,dt,elapsed,w.clock,{},.0,"warn",base+Vector3(x,1.957,-8.),true)
	ours.driver=matali.palm(true)
	track.advance(distance,curve,x,elapsed,line,speed)
	track.display(0,{"allowed":paths,"preferred":line},Vector3(curve(gate_at),.029,-remaining),true)
	track.gates[0].visible=remaining>=-5.2 and remaining<51.
	lane_ok=false
	for lane in paths:
		if absf(local_x-(lane-1)*ROAD.SPACING)<1.37:lane_ok=true

func pursue(dt:float) -> void:
	var x:=sin(elapsed*.717)*4.81
	if not approaching:
		var edge:float=1. if last_side==0 else -1. if last_side==2 else (1. if course%2 else -1.)
		x=lerpf(x,edge*4.27,smoothstep(.0,1.14,gap_time))
	var reach:=16.4+2.79*sin(elapsed*.612)-minf(5.18,gap_time*1.484)
	if approaching:reach=minf(reach,maxf(9.41,remaining+4.17))
	enemy=base+Vector3(x+curve(distance+reach),.21,-reach)
	enemy_yaw=lerp_angle(enemy_yaw,-.148*cos(elapsed*.717),1.-exp(-3.67*dt))
	theirs.drive(enemy,enemy_yaw,elapsed,dt,speed+.761*cos(elapsed))
	lord.position=theirs.mount_point(0)
	driver.position=theirs.mount_point(1)
	driver.rotation.y=PI+enemy_yaw
	driver.acting(driver.rest_clip,dt,elapsed,w.clock,{},.0,"warn",enemy+Vector3(.0,1.97,-6.),true)
	theirs.driver=driver.palm(true)
	king.restore()
	if not fired:aim_at=ours.aim("rail")+Vector3.UP*.777
	var load_amount:=.29 if approaching else smoothstep(.0,.972,gap_time)
	if fired:load_amount=1.-smoothstep(.981,1.468,gap_time)
	rival.pose(dt,aim_at,load_amount,clampf(gap_time-.981,.0,.41))
	king.pose(elapsed)

func start_shot() -> void:
	approaching=false
	guide=false
	blocked=false
	last_side=clampi(roundi(local_x/ROAD.SPACING)+1,0,2)
	gap_time=.0
	turn=.0
	notice=.0
	quiver.focus()
	w.impact("march",-16.,1.231)

func action(dt:float) -> void:
	bounced=maxf(.0,bounced-dt)
	cooldown=maxf(.0,cooldown-dt)
	if not approaching:gap_time+=dt
	pursue(dt)
	focus=rival.origin
	radius=.125
	lead=Vector3.ZERO
	ready=false
	dust_lamp.hide()
	if good:return
	if approaching:
		tip=CALLS[line]+"   ·   Steer" if not lane_ok else "Hold this line"
		if not lane_ok and remaining<18.:warning=.12
		if remaining<=4.137:
			if lane_ok:
				start_shot()
			else:
				bounced=.61
				retry("Broken wheel rut. Let Matali take the next turn.")
				next_bend(true)
		return
	if not fired and gap_time>=.981:
		fired=true
		attack=rival.fire(aim_at,fly,"bow")
		var to:=aim_at+Vector3(2.491,.336,.331)
		rival.fire(to,fly+.271,"miss",Vector3(.607,.047,.0))
		w.impact("shafts",-13.,1.066)
	if night:
		if fired:
			focus=rival.future(attack,.253)
			focus.z=minf(focus.z,current.z-2.21)
			dust_lamp.show()
			dust_lamp.position=attack.point
			ready=gap_time>.994 and gap_time<.981+fly*.866
			tip="Break the bright shaft" if ready else "Keep your guard up"
		else:tip="Watch the bowstring"
	else:
		var fitting:String=["rail","left","right"][course%3]
		focus=theirs.aim(fitting)
		if last_aim.is_finite() and dt>.0:lead=((focus-last_aim)/dt).limit_length(6.22)
		last_aim=focus
		ready=gap_time>.864 and gap_time<.981+fly*.914
		tip=("Strike the rail" if course%3==0 else "Strike the "+fitting+" wheel") if ready else "Wait for the turn"

func on_incoming(item:Dictionary) -> void:
	if item.kind!="bow" or approaching or good or (shot_pending and recent_shot.get("open",false)):return
	if tactic=="shelter" and braces<2:
		braces+=1
		give_tip("The rail took the blow. You have another shot.",2.11)
	else:
		retry("Draw as the wheels clear the posts. Loose on the opening.")
	rival.clear()
	fired=false
	attack={}
	gap_time=.0
	fly=minf(2.711,fly+.176)
	quiver.focus()

func connect_hit(hit:Dictionary) -> void:
	if not attack.is_empty() and attack in rival.flight:
		rival.deflect(attack,Vector3(2.741,3.21,.73))
	hit_sparks(hit.aim,"f8c568",13)
	w.impact("iron",-12.,.92)
	dust_lamp.hide()
	count+=1
	chosen.append(last_side)
	advance(.974)

func alternate() -> void:
	if approaching and not good and cooldown<=.0:
		guide=true
		desired=line
		cooldown=.481
	elif not approaching and quiver.lifting:
		quiver.lower()
		quiver.focus()
		queued=false
		primary=false

func secondary() -> String:
	if good:return ""
	if approaching:return "Take turn" if not guide else "Steering"
	return "Lower bow" if quiver.lifting else ""

func point(p:Vector2) -> void:
	if approaching:
		desired=clampi(floori(p.x*3./w.size.x),0,2)
		guide=false
	else:super.point(p)

func event(e:InputEvent) -> bool:
	if approaching and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		if w.guide.hits_button(e.position):return false
		point(e.position)
		return true
	return super.event(e)

func camera(dt:float) -> void:
	var pull:=smoothstep(.0,.719,quiver.draw)
	var at:=base+Vector3((current.x-base.x)*.876,4.826,6.341)
	var near:=current+Vector3(.747,2.117,1.877)
	var road:=base+Vector3(curve(distance+12.)+local_x*.327,1.12,-9.1)
	var look:=road.lerp(focus,pull)
	look.z=minf(current.z-3.481,look.z)
	w.view.frame(at.lerp(near,pull),look,lerpf(61.,42.,pull),dt,cut)

func draw_more(g) -> void:
	if good:return
	var center:=Vector2(g.size.x*.5,g.size.y-75. if approaching else g.size.y*.632)
	if approaching:
		for i in 3:
			var p:=center+Vector2((i-1)*97.,.0)
			var c:Color=g.MINT if i in paths else g.CREAM
			g.strip(Rect2(p-Vector2(46.,19.),Vector2(92.,39.)))
			if i==desired:g.draw_rect(Rect2(p-Vector2(46.,19.),Vector2(92.,39.)),g.GOLD,false,2.)
			g.text_ink(CALLS[i] if i in paths else "×",p+Vector2(.0,6.),18,c,84.,true)
	else:
		var ratio:=clampf(gap_time/.981,.0,1.) if not fired else 1.-clampf((gap_time-.981)/fly,.0,1.)
		g.draw_rect(Rect2(center-Vector2(142.,.0),Vector2(284.,6.)),Color("151c16de"))
		g.draw_rect(Rect2(center-Vector2(142.,.0),Vector2(284.*ratio,6.)),g.GOLD if not fired else Color("e97749"))

func finish() -> void:
	if night:w.chosen.x_wheel_lamps=chosen.duplicate()
	else:w.chosen.x_wheel_lines=chosen.duplicate()
	w.chosen[key+"_distance"]=roundi(distance)
	super.finish()

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.road=approaching
	data.gap=remaining
	data.lanes=paths
	data.line=line
	data.accepted=lane_ok
	data.sway=local_x
	data.metres=distance
	data.skill=tactic

func in_play() -> bool:return true

func leave() -> void:king.end()
