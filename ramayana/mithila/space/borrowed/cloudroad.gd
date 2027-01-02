extends RefCounted

# Every road has a different racing line. Matali follows the player's
# steering. An assisted turn becomes available at a missed bend without
# restarting the approach or a speech.
const TEAM=preload("res://mithila/space/borrowed/yoked.gd")
const ROAD=preload("res://mithila/space/borrowed/ratharoad.gd")
const DRESS=preload("res://mithila/space/borrowed/court_costume.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const COURSE:={
	"start":"MMWWEEMWEW",
	"bank":"EEMWMEEMWWME",
	"smoke":"WMEWMWEMWMEW",
	"iron":"MWEWMEEWMWM",
	"ruts":"WMWEWMMMMEWEEM",
	"storm":"MEMWWEEMWEMWE",
	"open":"WMEMWEEMWMMME",
	"parallel":"EEWMWMEEMMWEM",
	"inner":"WWEWMMEEMWEWME",
	"night":"MEWEWWMEEMWWME",
	"change":"MWMEWMEMWEWMEME",
	"lamps":"WEMMEWWMEWMEEMW",
	"final":"MEMWEMMWWEMWEWMM"}
const PRINCIPLE:={
	"start":"Follow the open road between the posts. Steer left or right.",
	"bank":"Keep the chariot on the river side of the bearers.",
	"smoke":"Read the gaps between falling shafts. Follow Matali’s calls.",
	"iron":"Steer between the pieces of the iron spear.",
	"ruts":"Pick a rut before the bend. Keep the wheels on sound ground.",
	"storm":"Cross the falling shafts on the clear side.",
	"open":"Lead the pursuit away from the companies at the bank.",
	"parallel":"Match the king’s pace on the open stretch.",
	"inner":"Take the inside of each bend as the king draws alongside.",
	"night":"Look for the pair of burning lamps on high ground.",
	"change":"Cross behind the other team when Matali calls.",
	"lamps":"Follow the lamps. Brake before crossing the ruts.",
	"final":"Pass Ravana before dawn to open his guard. Brake at the ruts."}
const CALLS:=["West","Middle","East"]
const SPEED_NAMES:=["Hold back","Steady","Faster"]
var w
var stage:Node3D
var base:=Vector3.ZERO
var mode:=""
var our:=TEAM.new()
var enemy:=TEAM.new()
var king:=KING.new()
var road:=ROAD.new()
var dress:=DRESS.new()
var guide
var lord
var driver
var hero
var gates:=[]
var trace:=[]
var elapsed:=.0
var time:=.0
var started:=false
var paused:=false
var pace:=1
var running:=false
var pursuit:=false
var finished:=false
var course:=0
var length:=.0
var distance:=.0
var last_turn:=.0
var current_lane:=1
var steering:=.0
var track_x:=.0
var turn_rate:=.0
var held:=false
var heading:=.0
var oldheading:=.0
var estimate:=.0
var predicted:=.0
var approach:=.0
var last_hit:=.0
var delay:=.0
var signal_time:=.0
var impact:=.0
var speed:=.0
var finish_age:=.0
var travel:=.0
var bounce:=.0
var safe:=false
var control:=.0
var missed:=0
var rescued:=0
var caught:=0
var mistakes:=0
var hint:=""
var feedback:=.0
var last_sound:=-1
var good_turn:=false
var ahead:=.0
var lead:=.0
var rival_pace:=.0
var passed_king:=false
var enemy_side:=1.
var choice:=""
var speed_request:=1
var available:=false
var ready:=false
var wide:=false
var target:=1
var cooldown:=.0
var lockout:=.0
var settling:=false
var gap:=.0
var cut:=true
var moving:=.0
var front:=.0
var hud_pace:=.0
var scrape:=.0
var walking:=false

func begin(journey,which:String) -> void:
	w=journey
	stage=w.tasks.stage
	base=w.tasks.base
	mode=which.get_slice("_",1)
	for who in w.view.actors.values():who.hide()
	pursuit=mode in ["parallel","inner","change","final"]
	choice=w.chosen.get("x_racing","west")
	wide=w.chosen.get("x_forecast","inner")=="outer"
	if mode=="final":lead=-6.
	road.build(stage,base,mode)
	our.hitch(w,base+Vector3.UP*.211,.0,true)
	hero=w.view.actors.rama
	guide=w.view.actors.prince
	hero.show()
	guide.show()
	dress.fit(guide,"aksha")
	if pursuit:
		enemy_side=-1. if wide else 1.
		lord=w.view.actors.warden
		driver=w.view.actors.sumantra
		lord.show()
		driver.show()
		king.build(lord)
		enemy.hitch(w,base+Vector3(7.,.216,-7.),.0,false)
		if mode!="parallel":enemy.damage("flag")
	map_route()
	tick(.0,Vector2.ZERO)

func map_route() -> void:
	var path:String=COURSE[mode]
	var run:=.0
	for i in path.length():
		var lane: int="WME".find(path[i])
		if choice=="east":lane=2-lane
		if wide and mode in ["ruts","open","change"]:lane=2-lane
		var choices:=[lane]
		if i%4==0 or i==1 and mode=="start":choices.append((lane+1+(i%2))%3)
		var meters:=24.847+5.613*absf(sin(i*3.481+path.length()))
		if not gates.is_empty() and abs(int(gates[-1].preferred)-lane)==2:meters+=5.394
		if mode in ["inner","change","lamps"]:meters+=3.224
		run+=meters
		var call:=1
		if mode in ["parallel","final","change"] and i%3==2:call=2
		if mode in ["lamps","ruts","change"] and i%4==1:call=0
		if mode=="bank" and choice=="east" and i%3==1:call=2
		if mode=="final" and i in [4,10]:call=0
		gates.append({"preferred":lane,"allowed":choices,"at":run,"pace":call})
	length=run+8.84
	target=gates[0].preferred

func center(p:float) -> float:
	# Wide sweeps along the water and tighter alternating turns on
	# the broken approach. Both teams follow this exact centreline.
	if mode in ["bank","open","inner"]:return 2.18*sin(p*.052)+.487*sin(p*.086)
	if mode in ["smoke","iron","storm","change"]:return 1.273*sin(p*.092)+.704*sin(p*.119)
	if mode in ["night","lamps"]:return 1.611*sin(p*.073)-.411*sin(p*.141)
	var swing:=1.511 if mode in ["parallel","ruts"] else .769
	return swing*sin(p*.0873)+.361*sin(p*.1324)

func begin_move() -> void:
	elapsed=.0
	started=true
	cut=true
	speed=3.017
	w.impact("march",-11.,.76)

func tick(dt:float,axis:Vector2) -> void:
	time+=dt
	if not started and axis.length()>.42:begin_move()
	if started:
		elapsed+=dt
		feedback=maxf(.0,feedback-dt)
		impact=maxf(.0,impact-dt)
		delay=maxf(.0,delay-dt)
		scrape=maxf(.0,scrape-dt)
		cooldown=maxf(.0,cooldown-dt)
		lockout=maxf(.0,lockout-dt)
		change_direction(axis)
		if not finished:race(dt)
		else:
			finish_age+=dt
			speed=move_toward(speed,.0,dt*6.739)
			distance+=dt*speed
			if finish_age>1.242:
				var drive:={"line":trace.duplicate(),"safe":rescued,"missed":missed,"time":snappedf(elapsed,.01)}
				if mode=="final":drive.overtake=passed_king
				w.chosen["x_drive_"+mode]=drive
				w.tasks.complete()
				return
	refresh_road()
	mouthed(dt)
	follow(dt)
	cut=false

func change_direction(axis:Vector2) -> void:
	if absf(axis.x)<.27:held=false
	if absf(axis.x)>.512 and not held:
		held=true
		var sign_now:=int(signf(axis.x))
		if sign_now!=0:
			current_lane=clampi(current_lane+sign_now,0,2)
			control=.362
	if axis.y<-.611:pace=2
	elif axis.y>.611:pace=0
	elif absf(axis.x)>.31 and pace!=1 and speed_request==1:pace=1

func race(dt:float) -> void:
	if course>=gates.size():
		finished=true
		return
	var next:Dictionary=gates[course]
	speed_request=next.pace
	target=next.preferred
	var running_speed:float=[5.183,8.617,11.453][pace]
	if mode=="bank" and choice=="east":running_speed*=1.063
	if delay>.0:running_speed=1.617
	if mistakes>=2:
		var assist_step:float=next.at-distance
		if assist_step<18.:
			current_lane=target
			if speed_request!=1:pace=speed_request
	speed=move_toward(speed,running_speed,dt*(7.743 if speed<running_speed else 13.547))
	distance+=dt*speed
	gap=next.at-distance
	var desired:float=(current_lane-1)*ROAD.SPACING
	var diff:=desired-steering
	var wanted:=clampf(diff*3.79,-7.931,7.931)
	turn_rate=move_toward(turn_rate,wanted,dt*31.916)
	if absf(diff)<.174 and absf(turn_rate)<1.713:
		turn_rate=.0
		steering=desired
	else:steering=clampf(steering+turn_rate*dt,-4.82,4.82)
	safe=false
	for lane in next.allowed:
		if absf(steering-ROAD.SPACING*(lane-1))<1.931:safe=true
	var pace_ok:=speed_request==1 or pace==speed_request or mode=="change" and pace==0
	if gap<=14.63 and last_sound!=course:
		last_sound=course
		w.impact("call",-18.,1.046 if target==1 else .872 if target==0 else 1.228)
	if gap<=4.19:
		if safe and pace_ok:
			trace.append(current_lane)
			rescued+=1
			mistakes=0
			advance()
		else:
			miss(1 if safe else 0)
	if speed>.1:
		moving+=speed*dt
		if moving>8.026:
			moving=.0
			w.impact("march",-17.,.82+speed*.046)
	if mode=="final":
		# Distances are relative to Matali. Keep both teams in the shot
		# even when the player brakes or misses a gate. The rival slows
		# in the two ruts, then sprints on the last straight.
		var rival_target:=6.83 if next.pace==0 else (10.23 if next.pace==2 else 9.18)
		rival_pace=move_toward(rival_pace,rival_target,dt*6.86)
		lead=clampf(lead+(speed-rival_pace)*dt,-11.,3.65)
		if finished:passed_king=lead>.0
	elif pursuit:
		var rate:=clampf((speed-8.513)*dt*.512,-.21,.21)
		lead=clampf(lead+rate,-2.974,3.176)

func miss(why:int) -> void:
	missed+=1
	mistakes+=1
	delay=.64
	impact=.491
	feedback=1.762
	hint="Follow the open lane" if why==0 else "Slow the team before the ruts" if speed_request==0 else "Urge the horses on"
	if mistakes>=2:hint="Matali takes this turn"
	w.impact("iron",-15.,.718)
	distance=maxf(.0,gates[course].at-17.814)
	speed=2.317
	last_sound=-1
	if mistakes>=2:
		current_lane=target
		if speed_request!=1:pace=speed_request

func advance() -> void:
	course+=1
	last_sound=-1
	cooldown=.62
	feedback=.0
	if course<gates.size():
		target=gates[course].preferred
		speed_request=gates[course].pace
		gap=gates[course].at-distance
	else:
		finished=true
		hint="Clear"
		feedback=1.14
	w.impact("march",-16.,1.287)

func refresh_road() -> void:
	var forward:=center(distance)
	track_x=forward+steering
	heading=lerp_angle(heading,-.043*turn_rate-(center(distance+2.)-forward)*.318,.18)
	road.advance(distance,center,track_x,time,wrapi(target+1,0,3),speed)
	for j in road.gates.size():
		var idx:=course+j
		if idx>=gates.size():
			road.gates[j].hide()
			continue
		var item:Dictionary=gates[idx]
		var z:float=distance-item.at
		if z< -49.:
			road.gates[j].hide()
			continue
		road.display(j,item,Vector3(center(item.at),.031,z),j==0)

func mouthed(dt:float) -> void:
	var p:=base+Vector3(track_x,.247,.0)
	our.drive(p,heading,time,dt,speed)
	guide.position=our.mount_point(1)
	hero.position=our.mount_point(0)
	hero.rotation.y=PI+heading-.13*enemy_side
	guide.rotation.y=PI+heading
	var focus:=base+Vector3(center(distance+11.)+(target-1)*ROAD.SPACING,1.514,-11.)
	guide.acting(guide.rest_clip,dt,time,w.clock,{},.0,"resolve",focus,true)
	hero.acting("promise/Indicate" if cooldown>.0 else hero.rest_clip,dt,time,w.clock,{},.0,"resolve",focus,true)
	our.driver=guide.palm(false)
	if not pursuit:return
	king.restore()
	var offset:=-5.117+lead+2.113*sin(elapsed*.432)
	if mode=="final":offset=lead
	var k:=base+Vector3(enemy_side*7.717,.228,offset)
	enemy.drive(k,.046*cos(time),time,dt,rival_pace if mode=="final" and not finished else speed*.973)
	lord.position=enemy.mount_point(0)
	driver.position=enemy.mount_point(1)
	lord.rotation.y=-enemy_side*1.703
	driver.rotation.y=PI
	driver.acting(driver.rest_clip,dt,time,w.clock,{},.0,"warn",k+Vector3.FORWARD*6.,true)
	lord.acting(lord.rest_clip,dt,time,w.clock,{},.0,"warn",hero.position+Vector3.UP,true)
	king.pose(elapsed)
	enemy.driver=driver.palm(true)

func follow(dt:float) -> void:
	var shake:=.0 if w.director.profile.reduce_motion else impact*.154*sin(elapsed*31.743)
	var horizon:=base+Vector3(center(distance+9.)+steering*.446,1.086,-8.89)
	var eye:=base+Vector3(track_x*.913+shake,4.437+shake,6.514)
	if mode in ["bank","open","inner"]:
		eye+=Vector3(-1.836,1.406,.719)
	elif mode in ["smoke","iron","storm","change"]:
		eye+=Vector3(1.396,.424,1.16)
	elif mode in ["night","lamps"]:
		eye+=Vector3(.0,1.133,-.492)
	if mode=="final":
		var middle:=lerpf(track_x,enemy_side*7.717,.44)
		eye=base+Vector3(middle+shake,5.3+shake,11.82)
		horizon.x=base.x+middle
	w.view.frame(eye,horizon,61.,dt,cut)

func act() -> void:
	if not started:
		begin_move()
		return
	if speed_request!=1 and pace!=speed_request:pace=speed_request
	else:pace=1 if pace==2 else 2

func alternate() -> void:
	if not started:
		begin_move()
		return
	pace=0 if pace!=0 else 1

func lane_rect(lane:int) -> Rect2:
	var extent:=Vector2(140.,88. if w.touch else 56.)
	var center_point:=Vector2(w.size.x*.5+(lane-1)*151.,w.size.y-extent.y*.5-73.)
	return Rect2(center_point-extent*.5,extent)

func event(e:InputEvent) -> bool:
	if finished or w.interact_lock>.0:return false
	# Handle a visible lane before the side of the screen can claim
	# the same finger for the movement stick, including left-handed play.
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if w.guide.hits_button(e.position):return false
		for lane in 3:
			if lane_rect(lane).has_point(e.position):
				take_lane(lane)
				return true
	var change:=0
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_LEFT,KEY_A]:change=-1
		elif e.keycode in [KEY_RIGHT,KEY_D]:change=1
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_DPAD_LEFT:change=-1
		elif e.button_index==JOY_BUTTON_DPAD_RIGHT:change=1
	if change==0:return false
	if not started:begin_move()
	current_lane=clampi(current_lane+change,0,2)
	held=true
	return true

func point(p:Vector2) -> void:
	take_lane(clampi(int(p.x*3./w.size.x),0,2))

func take_lane(lane:int) -> void:
	if not started:begin_move()
	current_lane=lane
	if current_lane==target:
		if speed_request!=1:pace=speed_request
		elif pace==0:pace=1

func release() -> void:held=false

func advice() -> String:
	if not started:return PRINCIPLE[mode]
	if not finished and speed_request!=1:
		return "Brake before the marked ruts." if speed_request==0 else "Urge the team through the opening."
	if w.guide.pad_hints:return "Steer with the stick or D-pad. Follow Matali’s signal."
	return "Steer left or right, or tap a lane. Watch for Matali’s signal."

func prompt() -> String:
	if not started:return "Drive"
	if finished:return ""
	if speed_request!=1 and pace!=speed_request:return "Brake" if speed_request==0 else "Urge on"
	return "Steady" if pace==2 else "Urge on"

func secondary() -> String:return "" if not started or finished else "Steady" if pace==0 else "Brake"

func draw(g) -> void:
	var mid:Vector2=g.size*.5
	if mode=="final" and started:
		var caption:="Ravana leads by %.1f m"%absf(lead) if lead<.0 else "Matali leads by %.1f m"%lead
		if finished:caption="Ahead at dawn   ·   The guard is open" if passed_king else "Ravana holds the inside"
		var at:=Vector2(mid.x,g.size.y*.205)
		g.strip(Rect2(at-Vector2(232.,22.),Vector2(464.,44.)))
		g.text_ink(caption,at+Vector2.DOWN*7.,20,g.GOLD if lead>.0 else g.CREAM,444.,true)
	if finished:return
	var panel:=lane_rect(1).get_center()
	var half:=lane_rect(1).size.y*.5
	for i in 3:
		var rect:=lane_rect(i)
		var p:=rect.get_center()
		var allowed:bool=i in gates[course].allowed
		g.draw_rect(rect,Color("224236ee") if allowed else Color("271a19e6"))
		if i==current_lane:g.draw_rect(rect,g.GOLD,false,2.)
		g.text_ink(CALLS[i] if allowed else "×",p+Vector2(0,7),21,g.GOLD if i==current_lane else g.CREAM,122.,true)
	var text:String=hint if feedback>.0 else "Matali   ·   "+CALLS[target]
	if speed_request!=1:text+="    "+SPEED_NAMES[speed_request]
	g.text_ink(text,panel-Vector2(0,half+22.),22,g.CREAM,649.,true)
	var at:=panel+Vector2(-216.,half+19.)
	g.draw_rect(Rect2(at,Vector2(432.,6.)),Color("1a1716cb"))
	g.draw_rect(Rect2(at,Vector2(432.*clampf(distance/length,.0,1.),6.)),g.GOLD)
	g.text_ink(str(course)+" / "+str(gates.size())+"    "+SPEED_NAMES[pace],panel+Vector2(.0,half+53.),18,g.CREAM,391.,true)

func sample(data:Dictionary) -> void:
	data.started=started
	if mode=="final":data.lead=lead
	data.progress=distance
	data.length=length
	data.pace=pace
	data.wants=speed_request
	data.lane=current_lane
	data.target=target
	data.safe=safe
	data.gates=course
	data.total=gates.size()
	data.gap=gap
	data.mistakes=missed

func in_play() -> bool:return started and not finished

func end() -> void:
	dress.end()
	king.end()
