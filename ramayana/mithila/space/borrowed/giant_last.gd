extends "res://mithila/space/borrowed/giant_stage.gd"
# One body underlies the moving handholds, hammer, tree and aim points.
# The final collapse is seen through dust, with the soldiers in front.
# Fall along the rampart. A fall across the lane puts the right
# forearm through Nila and the camera inside the upper arm.
const FALL_AT:=Vector3(-9.76,.0,-33.091)
const FALL_TURN:=1.405
const CLEAR_LANE:=Rect2(-7.2,-17.89,29.9,24.89)
const FIGHT:=Vector3(.0,.0,-27.61)
const PADS:=[Vector3(-.302,.338,.205),Vector3(.244,.859,.228),Vector3(-.337,1.328,.135)]
const ORDER:=[0,1,0]
const STRIKES:=["Disarm the hammer","Stop the uprooted tree","Stop the left foot","Stop the right foot","Release the weapon of Indra"]
var side:=1.
var stone:Node3D
var thrown:=false
var aim_velocity:=Vector3.ZERO
var rate:=.0
var jerk:=.0
var walkers:=[]
var shoulder:=0
var lost:=false
var crumble:=.0
var guarded:=false
var exchange:=CHALLENGE.new()
var sentry
var staff:Node3D
var mark_phase:=.0
var released:=false
var reach:=.0
var ally
var focus_pos:=Vector3.ZERO
var start_tip:=Vector3.ZERO
var hit_ready:=false

func setup() -> void:
	field()
	brothers(Vector3(.0,.0,-9.47))
	chief(FIGHT)
	lead.position=COUNCIL+Vector3(3.386,.0,-1.182)
	listener="rama"
	var fallen:Array=w.chosen.get("ix_faults",[0,1,2,3])
	for j in fallen.size():
		var at:=Vector3(-1. if j%2==0 else 1.,.0,.0)
		block(Vector3(at.x*(5.276+.661*j),.144,-15.817-j*2.144),.816)
	match mode:
		"giant_deflect":
			hammer=mace()
			listener="lakshmana"
			tell("brothers","draw")
		"giant_peak":
			stone=block(giant.to_global(Vector3(-.391,1.521,.381)),1.821)
			tell("stone","peak")
		"giant_climb":
			lead.position=LINE
			for j in 3:
				var body=friend(["nila","sugriva","mainda"][j],LINE+Vector3((j-1)*2.872,.0,-1.88),PI)
				walkers.append(body)
			listener="hanuman"
			tell("rise","scramble")
		"giant_storm":
			var safe:Array=w.chosen.get("ix_safe_order",[])
			guarded=safe.size()==3
			for key in safe:
				var i:=int(key)
				if i<0 or i>2:continue
				var fighter=friend(["nila","sugriva","mainda"][i],Vector3((i-1)*3.71,.0,-7.331),PI)
				fighter.play(.0,.0,"crouch",eye("kumbhakarna"))
				walkers.append(fighter)
			hammer=mace()
			hammer.position=giant.palm(false)
			tree()
			timber.hide()
			tell("summon","final")
		"giant_fallen":
			lead.position=Vector3(3.386,.0,-7.46)
			giant.position=FALL_AT
			giant.rotation.y=FALL_TURN
			actor("vibhishana","pilot",Vector3(-5.194,.0,-11.929),PI)
			sentry=friend("nila",Vector3(6.324,.0,-14.018),PI)
			sentry.play(.0,.0,"down")
			staff=flag(Vector3(-3.712,.0,-16.716),"east")
			staff.rotation.z=1.501
			settle(1.,.0)
			enter("regroup")

func tree() -> void:
	var g:=G.new()
	g.rod(Vector3.DOWN*1.151,Vector3.UP*6.074,.234,.071,SET.TIMBER,9)
	for j in 6:
		var delta:=Vector3(.976*cos(j*1.047),1.108,1.063*sin(j*1.047))
		var root:=Vector3.UP*(3.886+j*.217)
		g.rod(root,root+delta,.121,.041,SET.TIMBER,7)
		g.oval(root+delta,Vector3(.875,.669,.748),Color("51714a"),7)
		g.rod(Vector3.DOWN,Vector3.DOWN-delta*.576,.091,.024,SET.TIMBER,6)
	timber=g.finish(stage)

func arrive(phase:String) -> void:
	match phase:
		"draw":draw_bow("lakshmana")
		"peak":
			draw_bow("rama")
			reset_throw()
		"scramble":
			options=["Left handhold","Right handhold"]
			selected=1-ORDER[number]
		"up":
			origin=lead.position
			landing=giant.to_global(PADS[number])
		"shake":
			origin=lead.position
			landing=LINE+Vector3(3.517,.0,1.983)
			for person in walkers:person.get_node("Ground").hide()
		"final":
			draw_bow("rama")
			tempo=.0
		"grip":
			origin=timber.position
			landing=Vector3(4.117,.0,-22.111)
		"collapse":
			origin=giant.position
			landing=FALL_AT
			fall=.0
		"regroup":
			seek(sentry.position if number==0 else staff.position)
			waypoint="Nila" if number==0 else "the standard"

func reset_throw() -> void:
	thrown=false
	tempo=.0
	origin=giant.to_global(Vector3(-.307,1.613,.396))
	landing=actors.rama.position+Vector3.UP*1.213
	stone.position=origin
	stone.show()
	quiver.focus()

func bow_view(dt:float,id:String,target:Vector3,angle:=47.) -> void:
	var body=actors[id]
	# The hand and crown are well above the old horizontal sightline.
	lens(body.position+Vector3(.684,1.842,1.76),target,angle,dt)
	face("lakshmana" if id=="rama" else "rama",target,dt)
	lead.play(time,dt,"guard",target)

func defend(dt:float,axis:Vector2) -> void:
	face("kumbhakarna",eye("lakshmana"),dt,"strike",.347+.31*sin(tempo*2.314),"firm")
	var u:=.5+.5*sin(tempo*2.591-1.12)
	wield(hammer,eye("lakshmana"),.244+.576*u)
	var focus:Vector3=giant.palm(false) if target_id==0 else giant.to_global(Vector3(.003,1.312,.215))
	var available:=u<.683 if target_id==0 else u>.469
	if CHALLENGE.guided(w):available=true
	bow_view(dt,"lakshmana",focus)
	target_bow(dt,axis,focus,available,Vector3.ZERO,.093)

func peak(dt:float,axis:Vector2) -> void:
	face("kumbhakarna",eye("rama"),dt,"strike",smoothstep(.0,1.227,tempo),"firm")
	var flight:=2.54*CHALLENGE.reaction(w)+(.0 if CHALLENGE.pro(w) else minf(1.47,.336*misses))
	quiver.target_acceleration=Vector3.DOWN*12.864/(flight*flight)
	var elapsed:=maxf(.0,tempo-1.194)
	var u:=minf(1.,elapsed/flight)
	if elapsed>.0:
		thrown=true
		stone.position=origin.lerp(landing,u)+Vector3.UP*6.432*u*(1.-u)
		stone.rotation.x+=dt*2.114
		aim_velocity=(landing-origin+Vector3.UP*6.432*(1.-2.*u))/flight
	else:
		aim_velocity=Vector3.ZERO
		hands.touch(giant,false,origin-Vector3.UP,Vector3.UP,Vector3.LEFT,.911,.494)
	bow_view(dt,"rama",stone.position,52.)
	if u>=.942:
		misses+=1
		CHALLENGE.setback(w)
		scatter(stone.position,.934)
		reset_throw()
		say("Rama","Release once the rock leaves his hand.",1.791)
	target_bow(dt,axis,stone.position,thrown,aim_velocity,.104)

func ascent(dt:float) -> void:
	face("kumbhakarna",lead.eye_position(),dt,"strike",.5+.476*sin(age*3.311),"firm")
	var p:Vector3=lead.position
	for i in walkers.size():
		var idx:=mini(2,number+i-1 if i>0 else number)
		var at:Vector3=giant.to_global(PADS[idx]+Vector3(.179*(i-1),.0,-.272))
		var offset:=Vector3((i-1)*2.76,.0,-1.437)
		var person=walkers[i]
		if state=="shake":
			var u:=minf(1.,time/1.56)
			person.position=at.lerp(LINE+offset,u)+Vector3.UP*4.271*u*(1.-u)
			person.play(.123+.98*u,dt,"leap",LINE)
			person.get_node("Ground").visible=u>.964
		else:
			person.position=(LINE+offset).lerp(at,smoothstep(.42*i,.42*i+1.384,age))
			person.play(age,dt,"guard",giant.position+Vector3.UP*8.)
			person.get_node("Ground").hide()
	match state:
		"scramble":
			ready=CHALLENGE.guided(w) or sin(time*2.41-.811)>(.44 if CHALLENGE.pro(w) else .193-minf(.864,misses*.227))
			if CHALLENGE.guided(w):selected=ORDER[number]
			if number==0:lead.play(time,dt,"ready",giant.eye_position())
			else:
				lead.position=giant.to_global(PADS[number-1])
				lead.play(time,dt,"crouch",giant.eye_position(),.811)
				lead.get_node("Ground").hide()
		"up":
			if leap(origin,landing,time,1.097,dt,10.991):
				number+=1
				success+=1
				if number==PADS.size():enter("shake")
				else:enter("scramble",false)
			lead.get_node("Ground").hide()
		"shake":
			if leap(origin,landing,time,1.56,dt,12.164):
				w.chosen.ix_climb=misses
				w.tasks.complete()
	# Frame both the climber and the next actual handhold.
	var grip:Vector3=giant.to_global(PADS[mini(number,PADS.size()-1)])
	var middle:=p.lerp(grip,.5)
	var wide:=maxf(9.,p.distance_to(grip)*1.29)
	lens(middle+Vector3(.32,.09,1.)*wide,middle,55.,dt)

func impact(at:Vector3) -> void:
	match state:
		"draw":
			scatter(at,.592,GOLD,7)
			target_id+=1
			if target_id>=2:
				stop_bow()
				w.chosen.ix_turned=true
				w.tasks.complete()
		"peak":
			var overshoot:=.0
			for hit in quiver.hits:
				if hit.to==at:overshoot=hit.overshoot
			var contact:Vector3=stone.position-aim_velocity*overshoot+quiver.target_acceleration*(.5*overshoot*overshoot)
			if at.distance_to(contact)>2.66*CHALLENGE.target(w):
				misses+=1
				CHALLENGE.setback(w)
				say("Rama","Lead it downwards.",1.458)
				return
			scatter(at,1.817,SET.ROCK,26)
			stone.hide()
			stop_bow()
			enter("shower",false)
		"final":
			scatter(at,.827,GOLD,10)
			if not exchange.strike(w):
				tempo=.0
				say("Rama","His guard is cracking. One more opening.",1.46)
				return
			success+=1
			target_id+=1
			tempo=.0
			match target_id:
				1:
					stop_bow()
					hammer.position=giant.position+Vector3(-11.28,4.85,.0)
					hammer.rotation.z=1.538
					tell("windbolt","final")
				2:
					stop_bow()
					enter("grip")
				5:
					stop_bow()
					w.chosen.ix_final_shots=quiver.fired
					enter("collapse")
	quiver.focus()

func finish_charge(dt:float,axis:Vector2) -> void:
	if CHALLENGE.level(w)>CHALLENGE.MEDIUM and tempo>5.6*CHALLENGE.reaction(w) and quiver.flights.is_empty():
		tempo=.0
		stamp(giant.sole(true),.84)
		quiver.lower()
		CHALLENGE.setback(w)
		if exchange.suffer(w):
			target_id=0
			timber.hide()
			hammer.show()
			say("Rama","He broke through. Start with the hammer.",1.96)
		else:say("Rama","Steady. Watch his next swing.",1.48)
	var advance:=minf(.697,target_id*.148+minf(.137,.047*tempo))
	if target_id>tremors:
		var foot:Vector3=giant.sole(target_id%2==0)
		foot.y=.1
		stamp(foot,.81)
	giant.position=FIGHT.lerp(LINE,advance)
	for fighter in walkers:fighter.play(time,dt,"crouch",eye("kumbhakarna"),.76)
	var u:=.5+.5*sin(tempo*(1.917 if guarded and target_id<2 else 2.333)-.628)
	face("kumbhakarna",eye("rama"),dt,"strike",.287+.456*u,"firm")
	var target:Vector3
	var ok:=true
	match target_id:
		0:
			wield(hammer,eye("rama"),.369+.379*u)
			target=giant.palm(false)
			ok=u>.32
		1:
			wield(timber,eye("rama"),.325+.328*u,true)
			target=giant.palm(true)
			ok=u<.637
		2,3:
			var left:=target_id==2
			target=giant.sole(left)+Vector3.UP*.433*GROWTH
			ok=u>.317 if left else u<.597
		_:
			target=giant.eye_position()+Vector3.DOWN*.213
			ok=u>.534
	bow_view(dt,"rama",target,56.)
	if CHALLENGE.guided(w):ok=true
	elif CHALLENGE.pro(w):ok=ok and absf(u-.5)>.24
	target_bow(dt,axis,target,ok,Vector3.ZERO,.086)

func settle(amount:float,dt:float) -> void:
	giant.acting(giant.rest_clip,dt,time,w.clock,{},.0,"loss",COUNCIL,true)
	w.props.family.body(giant).fall(amount,.34)
	w.view.sync_shadow("guha")

func clear_path(p:Vector3) -> Vector3:
	if state=="regroup":return pass_ally(p,sentry,1.054 if number==0 else 1.011)
	return p

func aftermath(dt:float,axis:Vector2) -> void:
	settle(1.,dt)
	var p:Vector3=lead.position
	if state=="regroup":
		run(axis,dt,CLEAR_LANE,5.913)
		if number==1:
			travel("nila",p+Vector3.BACK*1.173,5.264,dt,.463)
			var away:Vector3=(sentry.position-lead.position).slide(Vector3.UP)
			if away.length()<.996:
				sentry.position=lead.position+(away.normalized() if away.length()>.001 else Vector3.BACK)*.996
		if distance<1.157:
			if number==0:
				number+=1
				enter("regroup",false)
			else:
				staff.rotation.z=.0
				listener="vibhishana"
				tell("field","finish")
	lens(p+Vector3(.0,5.334,6.27),p+Vector3(.0,1.272,-2.69),54.,dt)

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if id=="kumbhakarna" and mode=="giant_fallen":
		settle(1.,dt)
		return
	super.face(id,focus,dt,gesture,weight,mood)
	# Keep the grip through the warning. Grabbing the tree on the impact
	# frame and releasing it for dialogue caused two opposite elbow snaps.
	if id=="kumbhakarna" and mode=="giant_deflect" and state=="dialogue":
		wield(hammer,eye("lakshmana"),.244)
	if id=="kumbhakarna" and mode=="giant_storm" and state=="dialogue":
		if target_id==1:
			timber.show()
			wield(timber,eye("rama"),.394,true,smoothstep(.0,.46,time))
		elif target_id==0:
			wield(hammer,eye("rama"),.449)

func step(dt:float,axis:Vector2) -> void:
	tempo+=dt
	match state:
		"draw":defend(dt,axis)
		"peak":peak(dt,axis)
		"shower":
			if time>.681:w.tasks.complete()
		"scramble","up","shake":ascent(dt)
		"final":finish_charge(dt,axis)
		"grip":
			var u:=smoothstep(.0,.918,time)
			timber.position=origin.lerp(landing,u)
			timber.rotation.z=u*1.48
			if u>=1.:
				scatter(landing,1.171,SET.TIMBER,12)
				enter("final")
		"collapse":
			fall=smoothstep(.0,2.146,time)
			giant.position=origin.lerp(landing,fall)
			giant.rotation.y=FALL_TURN*fall
			settle(fall,dt)
			if fall>.767 and not released:
				released=true
				stamp(giant.position+Vector3.BACK*6.59,1.92)
			lens(Vector3(33.48,12.96,12.94),giant.position+Vector3.UP*(22.66-18.31*fall),58.,dt)
			if time>2.644:w.tasks.complete()
		"regroup":aftermath(dt,axis)

func press() -> void:
	match state:
		"scramble":
			if not CHALLENGE.guided(w) and (selected!=ORDER[number] or not ready):
				misses+=1
				CHALLENGE.setback(w)
				say("Hanuman","The gold mark shows the free side.",1.497)
				return
			enter("up",false)
		"regroup":destination=mark

func hint() -> String:
	match state:
		"draw":return "As Lakshmana, strike the hammer hand, then the breastplate."
		"peak":return "Draw before the rock leaves his hand. Release as it flies."
		"scramble":return "Leap to the gold handhold when the mark fills."
		"final":return "%s.  %d / 5" % [STRIKES[target_id],target_id+1]
		"regroup":return "Reach %s." % waypoint
	return ""

func verb() -> String:
	if state=="scramble":return "Leap"
	if state=="regroup":return "Go"
	return ""

func overlay(g) -> void:
	if state=="scramble":
		var p:Vector2=g.projected(giant.to_global(PADS[number]))
		g.draw_arc(p,21.,.0,TAU,32,g.CREAM,2.195,true)
		g.diamond(p,18. if ready else 8.,g.GOLD,ready)
		light(g,giant.to_global(PADS[number])+Vector3.UP*.481,"Left" if not ORDER[number] else "Right")

func report(data:Dictionary) -> void:
	if state=="scramble":data.pad=ORDER[number]
