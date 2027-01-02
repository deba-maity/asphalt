extends "res://mithila/space/borrowed/giant_stage.gd"
# The intervention in the grove belongs to Suparshva. The player
# walks beside the king, and the order to turn back is never a wager.
const OPENINGS:=[1,3,5,2,4]
const LIGHTS:=[Vector3(-5.56,.0,-19.814),Vector3(3.941,.0,-21.713),Vector3(-1.683,.0,-17.391)]
const CHARGE:=[-2.53,2.53,-1.71]
var states:=[]
var adviser
var helper
var commander
var arms:=[]
var run_time:=.0
var from:=Vector3.ZERO
var dest:=Vector3.ZERO
var sweep:=.0
var fired:=false
var lodged:=false
var second:=false
var side:=1.
var cover:=.0
var beams:=[]
var shielded:=0
var lit:=0
var dark_lance:Node3D
var reply:=false

func leader() -> String:
	if mode=="spear_pair":return "angada"
	return "sugriva" if mode=="spear_counter" else "hanuman"

var charge_team:=preload("res://mithila/space/borrowed/yoked.gd").new()

func setup() -> void:
	line_prefix="spear_"
	if mode in ["spear_word","spear_turn"]:
		lead.hide()
		courtyard=GROVE.courtyard(w,stage,true,true)
		actor("sita","sita",GROVE.SPOT,.46)
		sovereign(Vector3(2.176,.0,-7.352),-2.595)
		adviser=actor("suparshva","sumantra",Vector3(-2.816,.0,-1.663),2.646)
		listener="ravana"
		if mode=="spear_word":tell("news","intercede")
		else:
			adviser.position=Vector3(1.067,.0,-8.263)
			lord.rotation.y=.0
			tell("leave","escort")
		return
	field()
	brothers(COUNCIL)
	actor("vibhishana","pilot",COUNCIL+Vector3(2.153,.0,-.366),PI)
	listener="rama"
	lead.position=Vector3(-3.844,.0,-14.333)
	match mode:
		"spear_advance":
			company=COMPANY.new()
			company.build(w,stage,ENTRY,7,3)
			for i in OPENINGS.size():
				var q:Vector3=company.positions[OPENINGS[i]]
				var banner:=flag(q+Vector3(.0,.0,1.766),"south",.614)
				arms.append(banner)
			tell("breach","guard")
		"spear_counter","spear_pair":
			commander=actor("mahodara" if mode=="spear_counter" else "mahaparshva","warden",ENTRY)
			charge_team.hitch(w,ENTRY+Vector3.UP*1.186,PI,false)
			cart=charge_team.node
			helper=friend("hanuman" if mode=="spear_counter" else "jambavan",Vector3(2.994,.0,-15.11),PI)
			listener=role
			tell("mace" if mode=="spear_counter" else "next","flank")
		"spear_shadow":
			sovereign(ENTRY)
			dark_lance=spear()
			dark_lance.scale*=.256
			dark_lance.hide()
			for i in LIGHTS.size():
				var tower:=flag(LIGHTS[i],"south",.744)
				beams.append(tower)
			tell("shade","gloom")

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	super.face(id,focus,dt,gesture,weight,mood)
	if id=="ravana" and mode=="spear_word":king.pose(time,true,.0)
	if id=="suparshva":
		var note:Vector3=adviser.to_global(Vector3(-.307,1.115,.294))
		hands.touch(adviser,false,note,Vector3.UP,adviser.global_basis.z,.933,.242)

func arrive(phase:String) -> void:
	match phase:
		"intercede":mark=Vector3(1.063,.0,-8.279)
		"escort":mark=Vector3(.0,.0,.41)
		"guard":
			draw_bow("rama")
			pick_shield()
		"flank":
			from=Vector3(CHARGE[number],1.186,-29.917)
			dest=Vector3(CHARGE[number],1.186,-18.958)
			seek(Vector3(CHARGE[number],.0,-17.574))
			cart.position=from
			run_time=.0
			fired=false
			reply=false
			cover=.0
		"sweep":
			origin=lead.position
			landing=cart.position+Vector3(.0,-.664,1.041)
			from=helper.position
			second=mode=="spear_pair"
		"gloom":
			draw_bow("rama")
			target_id=0
			tempo=.0

func pick_shield() -> void:
	var index:int=OPENINGS[target_id]
	from=company.positions[index]
	dest=from+Vector3.BACK*7.123
	run_time=.0
	fired=false
	quiver.focus()

func talk_road(dt:float,axis:Vector2) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.178:destination=Vector3.INF
	elif destination.is_finite():wish=((destination-adviser.position)*1.453).limit_length(1.)
	adviser.walk(wish*3.412,dt,YARD,w.clock)
	w.view.sync_shadow("sumantra")
	distance=adviser.position.distance_to(mark)
	playing=wish.length()>.126
	face("sita",lord.eye_position(),dt,"idle",1.,"alarm")
	if state=="escort":
		var at:Vector3=adviser.position+Vector3(.816,.0,-1.227)
		travel("ravana",at,3.107,dt,.61)
		if distance<.728 and lord.position.distance_to(at)<1.121:
			w.chosen.x_restrained=true
			w.tasks.complete()
	else:
		face("ravana",eye("suparshva"),dt,"idle",1.,"firm")
		if distance<.804:tell("counsel","finish")
	var p:Vector3=adviser.position
	# There is a solid wall on each side of the southern gate. Track
	# inside the courtyard when Suparshva approaches or leaves it.
	var escort:=state=="escort"
	var camera_at:=p+(Vector3(3.741,2.958,4.491) if escort else Vector3(-1.418,2.613,4.29))
	var near_gate:=smoothstep(-4.61,-.37,p.z)
	camera_at.z=minf(camera_at.z,-.171)
	camera_at.x=lerpf(camera_at.x,p.x+(3.218 if escort else -2.821),near_gate)
	camera_at.y+=near_gate*.711
	var aim:=p+Vector3(.0,1.148,-1.258) if escort else p.lerp(lord.position,lerpf(.54,.247,near_gate))+Vector3.UP*1.041
	lens(camera_at,aim,54.,dt)

func guard_pass(dt:float,axis:Vector2) -> void:
	var id:int=OPENINGS[target_id]
	if quiver.lifting or run_time>.0 or target_id>0:run_time+=dt
	var v:=smoothstep(.0,3.237,run_time)
	company.positions[id]=from.lerp(dest,v)
	company.power[id]=v
	company.refresh(dt,.419)
	var at:Vector3=company.aim(id)
	arms[target_id].rotation.z=sin(time*3.381)*.271
	var cut:bool=absf(lead.position.x-at.x)>1.27 or v>.731
	lead.position.x=5.71*sin(time*.685)
	lead.position.z=-17.637
	lead.play(time,dt,"run",actors.rama.eye_position(),.68)
	lead.rotation.y=PI*.5*signf(cos(time*.685))
	face("lakshmana",at,dt)
	face("vibhishana",at,dt)
	lens(actors.rama.position+Vector3(.597,1.814,1.821),Vector3(.0,1.041,-26.37),43.,dt)
	target_bow(dt,axis,at,cut,Vector3.ZERO,.093)

func meet(dt:float,axis:Vector2) -> void:
	if state=="sweep":
		var u:=smoothstep(.0,.943,time)
		charge_team.drive(dest,PI,time,dt,.0)
		charge_team.frame.rotation.z=u*.724
		charge_team.frame.position.y=-.527*u
		commander.position=charge_team.frame.global_position
		lead.position=origin.lerp(landing,u)+Vector3.UP*4.413*u*(1.-u)
		lead.play(time,dt,"strike",commander.eye_position(),sin(PI*minf(1.,time*.954)))
		helper.position=from.lerp(landing+Vector3.RIGHT*1.136,u*.941)
		helper.play(time,dt,"strike",cart.position,sin(PI*u))
		lens(cart.position+Vector3(3.327,2.764,4.61),cart.position+Vector3.UP*.867,49.,dt)
		if u>.511 and not fired:
			fired=true
			scatter(cart.position+Vector3.UP*.585,1.13,SET.TIMBER,14)
		if u>=1.:
			w.chosen["x_"+mode]=misses
			w.tasks.complete()
		return
	run(axis,dt,Rect2(-6.337,-18.041,12.674,5.118),5.942)
	cover=maxf(.0,cover-dt)
	if distance<1.331 or run_time>.0:run_time+=dt
	var span:=2.241+minf(.911,misses*.234)
	var u:=smoothstep(.0,span,run_time)
	charge_team.drive(from.lerp(dest,u),PI,time,dt,from.distance_to(dest)*6.*u*(1.-u)/span)
	commander.position=cart.position
	face("mahodara" if mode=="spear_counter" else "mahaparshva",lead.eye_position(),dt,"strike",u)
	var in_pair:=mode=="spear_pair"
	var assist:=smoothstep(1.06,1.782,run_time) if in_pair and reply else .0
	helper.position=Vector3(3.731,.0,-16.281).lerp(mark+Vector3(1.381,.0,-1.111),assist)
	helper.play(time,dt,"strike" if assist>.3 else "ready",cart.position,assist)
	if cover>.0:lead.play(time,dt,"guard",cart.position)
	ready=run_time>=span-.787 and distance<1.57
	if run_time>span:
		if cover>.0 and distance<1.648 and (not in_pair or reply):
			success+=1
			number+=1
			if number==CHARGE.size():enter("sweep")
			else:enter("flank",false)
		else:
			misses+=1
			run_time=.0
			say("Jambavan" if in_pair else "Sugriva","Call me first, then strike." if in_pair else "Turn as he closes.",1.427)
	lens(Vector3(3.24,4.746,-10.421),Vector3(.0,1.179,-20.434),53.,dt)

func darkness(dt:float,axis:Vector2) -> void:
	tempo+=dt
	for i in beams.size():
		var tower:Node3D=beams[i]
		var k:=minf(1.,tempo/3.148)
		tower.rotation.z=(1. if i%2 else -1.)*(1.15*k if i==target_id else .0)
	var p:Vector3=beams[target_id].to_global(Vector3(.431,2.72,.0))
	p.y+=.621
	dark_lance.position=p
	dark_lance.rotation.x=1.832
	dark_lance.show()
	var flash:=sin(tempo*3.326)
	ready=flash>.071-minf(.514,misses*.207)
	if tempo>3.974:
		misses+=1
		tempo=.0
		say("Vibhishana","Look for the flash over the standard.",1.167)
	face("ravana",actors.rama.eye_position(),dt,"strike",.711)
	lead.play(time,dt,"guard",p)
	lens(actors.rama.position+Vector3(.0,2.273,2.241),Vector3(.0,1.361,-20.757),58.,dt)
	target_bow(dt,axis,p,ready)

func impact(at:Vector3) -> void:
	if state=="guard":
		company.retreat(OPENINGS[target_id])
		arms[target_id].hide()
		scatter(at,.614,SET.TIMBER,8)
		target_id+=1
		success+=1
		if target_id==OPENINGS.size():
			stop_bow()
			tell("withdraw","finish")
		else:pick_shield()
	else:
		scatter(at,.473,GOLD,8)
		beams[target_id].rotation.z=.0
		target_id+=1
		success+=1
		if target_id>=LIGHTS.size():
			stop_bow()
			w.chosen.x_darkness=misses
			w.tasks.complete()
		else:
			quiver.focus()
			tempo=.0

func step(dt:float,axis:Vector2) -> void:
	match state:
		"intercede","escort":talk_road(dt,axis)
		"guard":guard_pass(dt,axis)
		"flank","sweep":meet(dt,axis)
		"gloom":darkness(dt,axis)

func press() -> void:
	match state:
		"intercede","escort":destination=mark
		"flank":
			if distance>=1.331:destination=mark
			elif mode=="spear_pair" and not reply:reply=true
			else:cover=.816

func alternate() -> void:
	if state=="flank":reply=true
	else:super.alternate()

func secondary() -> String:
	if mode=="spear_pair" and state=="flank" and not reply:return "Call Jambavan"
	return super.secondary()

func verb() -> String:
	match state:
		"intercede":return "Approach"
		"escort":return "Lead out"
		"flank":
			if distance>=1.331:return "Run"
			if mode=="spear_pair" and not reply:return "Call"
			return "Strike"
	return ""

func hint() -> String:
	match state:
		"intercede":return "As Suparshva, stand between the king and Sita."
		"escort":return "Walk with Ravana to the gate."
		"guard":return "Break the advancing line. Wait while Hanuman crosses your aim.  %d / 5" % target_id
		"flank":return "Call Jambavan, then strike as the chariot closes." if mode=="spear_pair" else "Reach the marked flank. Turn the charge at close range."
		"gloom":return "Use each flash to clear the spear above the banner.  %d / 3" % target_id
	return ""

func overlay(g) -> void:
	if state=="gloom":
		var opacity:=.126 if ready else .619
		g.draw_rect(Rect2(Vector2.ZERO,g.size),Color(.079,.055,.148,opacity))
	if state=="flank":
		var p:Vector2=g.projected(cart.position+Vector3.UP*1.75)
		g.draw_arc(p,23.,.0,TAU,32,g.CREAM,2.,true)
		if ready:g.diamond(p,15.,g.GOLD)

func report(data:Dictionary) -> void:data.called=reply
