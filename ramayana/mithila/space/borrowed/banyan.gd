extends "res://mithila/space/borrowed/excursion.gd"

const SET=preload("res://mithila/space/borrowed/nik_set.gd")
const TROOP=preload("res://mithila/space/borrowed/warband.gd")
const CAR=preload("res://mithila/space/borrowed/battle_car.gd")
const ROUTES:={
	"ridge":[Vector2(-6.2,11.3),Vector2(-10.,4.8),Vector2(-4.1,1.2),Vector2(-8.,-7.8),Vector2(-3.18,-13.7)],
	"hollow":[Vector2(4.3,9.2),Vector2(-3.26,5.5),Vector2(2.21,-.81),Vector2(-3.89,-8.12),Vector2(-3.18,-13.7)],
	"bank":[Vector2(8.,11.9),Vector2(10.,3.36),Vector2(5.7,-3.39),Vector2(8.83,-10.45),Vector2(-3.18,-13.7)]}
const SAYING:={
	"ridge":["We can watch their sentries from this ledge.","The patrol has started down. Hold to the ridge.","They have left a man behind the rock.","Go down the far side when he goes to his fire."],
	"hollow":["Follow me as far as the dark earth.","Their men can see the path above the roots.","When I show myself, make for the wall.","Their sentry is watching me. Pass behind him."],
	"bank":["Keep to the wet ground. The horses cannot follow.","See where the water flows under the roots.","These stones will take our weight.","The branches will hide you while you pass."]}
const LINES:=[
	[Vector2(-6.23,6.198),Vector2(6.817,5.837)],
	[Vector2(-6.673,-1.627),Vector2(5.983,-.419)],
	[Vector2(-5.197,-9.824),Vector2(4.72,-10.472)]]
const CHIEFS:=["hanuman","jambavan","angada","nila"]
const TITLES:=["Hanuman","Jambavan","Angada","Nila"]
const POSTED:=[Vector2(-8.,11.546),Vector2(5.33,9.72),Vector2(-6.633,2.918),Vector2(8.013,-2.82)]
const SAFE:=[Vector2(-4.943,-8.04),Vector2(6.197,-8.173),Vector2(-.537,-12.734)]
const GUARD:=[Vector2(-6.827,-5.674),Vector2(7.476,-5.217),Vector2(-5.836,-12.16)]
const DRAWS:=[Vector2(-7.314,-6.12),Vector2(4.038,-.162),Vector2(8.731,6.72),Vector2(1.74,11.081)]
const CHARIOT:=[Vector2(-5.941,-3.037),Vector2(6.349,-3.041),Vector2(-4.873,4.263),Vector2(4.734,4.237)]
const WHEELS:=["Pramathi","Rabhasa","Sharabha","Gandhamadana"]
const BANDAGE:=[Vector2(-5.147,-8.113),Vector2(3.226,-9.314),Vector2(7.471,1.117),Vector2(-3.187,4.812)]
const TREATED:=["lakshmana","pilot","hanuman","angada"]
const PATIENT:=["Lakshmana","Vibhishana","Hanuman","Angada"]
const REQUESTS:=["Your brother has been waiting. Take him the salve.","He held the front while Lakshmana recovered. Bring the cloth.","See to the strong arms that carried Lakshmana home.","Angada has been on his feet since we left the gate."]
var route:=""
var hero_name:=""
var wagon:=CAR.new()
var attackers:=TROOP.new()
var companion
var watching:=[]
var centre:=Vector2.ZERO
var squad:=[]
const Steps=preload("res://mithila/space/borrowed/axle_steps.gd")
var steps:=[]
var bracing:=[.0,.0,.0,.0]
var retire:=.0
var led:=[]
var order:=[]
var guides:=[]
var last_pos:=Vector2.ZERO
var passage_index:=0
var final_pace:=false
var running_time:=.0
var crossed:=false
var push:=.0
var ahead_of:=-1
var duration_hold:=.0
var seen:=0
var alert:=.0
var signal_at:=-1
var line:=0
var timing:=.0
var angle:=.0
var retreat:=false
var order_index:=0
var command:=[]
var calling:=-1
var direction_idx:=0
var hold_last:=-1
var moving:=-1
var guard_lines:=[]
var collapsed:=false
var command_time:=.0
var active:=false
var handoff:=false
var cup:Node3D
var hold_position:=Vector3.ZERO
var focus:=-1
var treatment:=[]
var start:Vector2
var guard:=[]
var carriers:=[]
var stretch:=0
var escorting:=false
var speed_cap:=.0
var safe_side:=-1
var spotted:=false
var lift:=.0
var mark:=-1
var settle:=.0

func setup() -> void:
	route=w.chosen.get("ix_path","hollow")
	if not ROUTES.has(route):route="hollow"
	hero_name={"ridge":"angada","bank":"jambavan","hollow":"hanuman"}[route]
	var start_id:="lakshmana"
	if mode in ["challenge","return"]:start_id="hanuman"
	elif mode=="care":start_id="rama"
	elif mode=="relief":start_id="pilot"
	start=Vector2(.0,15.746)
	if mode in ["challenge","return"]:
		start=Vector2(.0,-13.911)
		rotation=PI
		ahead=Vector2.DOWN
	elif mode=="wheels":start=Vector2(.0,8.471)
	elif mode=="care":start=Vector2(.0,9.343)
	lead(start_id,start,4.5 if start_id!="hanuman" else 6.142)
	person.rotation.y=PI+rotation
	area_rect=Rect2(-13.,-17.7,26.,35.)
	cam_dist=5.777
	cam_height=3.371
	if mode=="care":
		YARD.camp(stage)
	else:SET.wood(w,stage,base,10)
	if mode in ["approach","sentinels","muster","relief","challenge"]:
		attackers.build(w,stage,world(Vector2(.0,-15.31)),7,2)
	match mode:
		"approach":
			var sites:Array=ROUTES[route]
			companion=actor_at(hero_name,feet+Vector2(-.973,-1.183))
			var labels:Array=["The ledge","High watch","The cleft","Far side","Vibhishana"]
			if route=="hollow":labels=["The hollow","Roots","Dark earth","The wall","Vibhishana"]
			if route=="bank":labels=["River stones","The ford","Low branches","Last stone","Vibhishana"]
			for i in 5:
				var p:Vector2=sites[i]
				spot("way"+str(i),p,labels[i],1.627,1.667,i==0)
				if i<4:
					add_stone(p+Vector2(1.471,-1.741),1.31,1.19 if route=="ridge" else .523)
					if route=="bank":kit.bead(stage,world(p,.031),Vector3(2.832,.055,1.649),"4a6971",.491)
					elif route=="hollow":
						var tree_here=w.props.part("shyama",stage,world(p+Vector2(-2.416,.0)),.413*i,false)
						tree_here.scale=Vector3.ONE*.86
			actor_at("pilot",sites[4],.0)
			speak(hero_name.capitalize(),SAYING[route][0])
		"sentinels":
			for i in 3:
				for j in 2:
					var q:Vector2=LINES[i][j]
					spot("gap"+str(2*i+j),q,["West gap","East gap"][j],1.614,1.467,i==0)
					guard_lines.append(YARD.standard(stage,world(q+Vector2(.0,-1.163)),["west","east"][j]))
					add_stone(q-Vector2(.0,-1.4),1.4,.717)
			choose(1 if route=="bank" else 0)
			companion=actor_at(hero_name,feet+Vector2(1.391,.441))
			last_pos=feet
		"muster":
			for i in 3:
				var p:Vector2=POSTED[i]
				squad.append(actor_at(CHIEFS[i],p,.0))
				spot(CHIEFS[i],p,TITLES[i],1.961,1.819)
			choose(CHIEFS.find(hero_name))
			actor_at("pilot",Vector2(-3.728,-9.638),.0)
		"challenge":
			SET.tree(w,stage,world(Vector2(-5.931,-20.61)))
			SET.altar(stage,world(Vector2(2.036,-19.632)))
			for i in 4:
				spot("call"+str(i),DRAWS[i],["Challenge","Turn east","Clear the bank","Call out"][i],2.146,1.728,i==0)
				add_stone(DRAWS[i]+Vector2(1.672,.763),1.166,.641)
			companion=actor_at("lakshmana",Vector2(-8.221,.37),.0)
			cam_height=4.411
			cam_dist=7.26
			centre=Vector2(.0,-15.3)
			speak("Lakshmana","Draw the guard toward us. Call at the opening!",3.272)
		"relief":
			actor_at("lakshmana",Vector2(1.117,12.842),PI)
			obstacles.append(Vector3(1.117,12.842,.986))
			for i in 3:
				squad.append(actor_at(CHIEFS[i],GUARD[i],PI))
				spot(CHIEFS[i],GUARD[i],TITLES[i],2.163,1.816)
				YARD.standard(stage,world(SAFE[i]+Vector2(.719,-1.621)),YARD.SIDE[i])
			choose(closest())
		"wheels":
			wagon.build(stage,base,Color("862733"))
			steering=false
			for i in 4:
				var soldier=VANARA.spawn(stage,"pramathivanara" if i==0 else WHEELS[i].to_lower())
				soldier.position=world(CHARIOT[i])
				squad.append(soldier)
				steps.append(Steps.new())
			command=[0,3,1,2] if route!="bank" else [1,2,0,3]
			speak("Angada","Call them in pairs. The wheels have to stop together.",3.16)
		"return":
			companion=actor_at("lakshmana",feet+Vector2(.714,-.164),.0)
			actor_at("pilot",feet+Vector2(-1.476,-1.121),.0)
			var paths:=[Vector2(-6.177,-7.62),Vector2(2.473,-3.23),Vector2(8.129,3.434),Vector2(.0,13.34)]
			for i in 4:
				spot("way"+str(i),paths[i],["The bank","Rest by the roots","Last watch","The camp"][i],1.889,1.593,i==0)
				add_stone(paths[i]+Vector2(-1.651,.935),1.279,.869)
			speed_cap=2.186
			stride=speed_cap
			speak("Hanuman","Lean on me. I will go at your pace.")
		"care":
			actor_at("sushena",feet+Vector2(-1.354,.617),2.02)
			for i in 4:
				squad.append(actor_at(TREATED[i],BANDAGE[i],.0))
				spot(TREATED[i],BANDAGE[i],PATIENT[i],1.987,1.731)
				kit.bowl(stage,world(BANDAGE[i]+Vector2(.427,.683)))
			cup=kit.bowl(stage,world(feet,.78),false)
			treatment=[0,2,1,3] if w.chosen.get("ix_assist","hanuman")=="hanuman" else [0,1,3,2]
			choose(treatment[0])
			speak("Sushena",REQUESTS[treatment[0]],4.1)

func pose(dt:float,axis:Vector2) -> void:
	w.props.family.restore()
	alert=maxf(.0,alert-dt)
	push=maxf(.0,push-dt)
	settle=maxf(.0,settle-dt)
	timing+=dt
	if mode=="wheels":
		wheel(dt,axis)
		return
	trek(dt,axis)
	if mode in ["approach","sentinels","muster","challenge","relief"]:attackers.refresh(dt,.19)
	match mode:
		"approach":trail_leader(dt)
		"sentinels":watch(dt)
		"muster","relief":rally(dt)
		"challenge":tempt(dt)
		"care":nurse(dt)
	var gesture:=""
	if not travelling and push>.0:gesture="ready" if person_id in kin else "promise/Indicate"
	var facing:float=person.rotation.y
	walking(dt,gesture)
	if mode=="return":
		# The outside partner has a longer stride through a corner.
		person.rotation.y=facing+clampf(angle_difference(facing,person.rotation.y),-3.813*dt,3.813*dt)
		support(dt)
	if mode=="care":cup.position=person.palm(true)
	chase(dt)

func trail_leader(dt:float) -> void:
	var goal:Vector2=trail[picked].at
	var q:=world(goal+Vector2(1.863,.122))
	var aim:Vector3=q-companion.position
	var going:=aim.length()>.15
	companion.position=companion.position.move_toward(q,dt*4.863)
	companion.rotation.y=lerp_angle(companion.rotation.y,atan2(aim.x,aim.z) if going else .0,1.-exp(-8.*dt))
	companion.play(elapsed,dt,"run" if going else "crouch" if passage_index!=4 else "guard",world(feet,1.413),.86)
	var leader=standing.pilot
	leader.acting(leader.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",world(feet,1.4),true)
	attackers.columns_at(world(Vector2(5.673*sin(elapsed*.372),-11.176)),PI*.5*cos(elapsed*.372),.8)
	if near and travelling:interact(picked)

func watch(dt:float) -> void:
	if passage_index>=3:return
	var phase:=fposmod(timing,7.641)
	var opens_left:bool=phase<3.82
	safe_side=0 if opens_left else 1
	var to:Vector2=LINES[passage_index][1-safe_side]
	var progress:=smoothstep(.0,1.281,fposmod(phase,3.82))
	var from:Vector2=LINES[passage_index][safe_side]
	var p:=from.lerp(to,progress)
	attackers.columns_at(world(p+Vector2(.0,-2.196)),PI*.5 if opens_left else -PI*.5,1.)
	for i in 2:
		var post=guard_lines[passage_index*2+i]
		post.rotation.z=.318*sin(timing*6.12) if i==safe_side else .0
	var q:=world(feet+Vector2(1.36,1.464))
	var run:bool=companion.position.distance_to(q)>.767
	if run:companion.position=companion.position.move_toward(q,dt*4.771)
	companion.rotation.y=PI
	companion.play(elapsed,dt,"run" if run else "guard",world(p,1.34))
	active=seen>=2 or (picked%2==safe_side and progress>.329)
	if selected_gap() and near and active:interact(picked)

func selected_gap() -> bool:return picked>=0 and picked<6

func rally_step(chief:Node3D,goal:Vector3,dt:float) -> void:
	# A following column can cross a stationary captain as Lakshmana
	# rounds the next marker. Pass on the clearer flank before closing up.
	var travel:=(goal-chief.position).slide(Vector3.UP).normalized()
	var right:=Vector3.UP.cross(travel)
	var next:=goal
	for other in squad:
		if chief==other:continue
		var to:Vector3=other.position-chief.position
		var ahead:=travel.dot(to)
		var side:=right.dot(to)
		if ahead>.0 and ahead<1.631 and absf(side)<.938:
			next=other.position+right*(1.116 if side<.0 else -1.116)
			break
	yield_space(chief,next,dt*4.313)
	for other in squad:
		if chief==other:continue
		var gap:Vector3=chief.position-other.position
		if gap.length_squared()<.789*.789 and not gap.is_zero_approx():
			chief.position=other.position+gap.normalized()*.789

func rally(dt:float) -> void:
	var helping:=mode=="relief"
	var witness=standing.lakshmana if helping else standing.pilot
	witness.acting(witness.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",world(feet,1.398),true)
	if helping:w.props.family.body(witness).lower(.843,.291,true,false)
	for i in 3:
		var chief=squad[i]
		var dest:Vector3=world(Vector2((i-1)*2.158,12.13)) if helping else world(feet+Vector2((i-1)*1.947,2.316))
		var called:bool=i in order
		var moving_now:bool=called and chief.position.distance_to(dest)>.481
		if helping:
			yield_space(chief,dest if called else world(GUARD[i]),dt*4.313)
		elif moving_now:rally_step(chief,dest,dt)
		var dir:Vector3=(dest if called else person.position)-chief.position
		chief.rotation.y=lerp_angle(chief.rotation.y,atan2(dir.x,dir.z),1.-exp(-9.11*dt))
		chief.play(elapsed+i*.631,dt,"run" if moving_now else "guard" if not called and helping else "idle",world(feet,1.357),.927)
	if helping:
		signal_at=int(timing/2.573)%3
		active=signal_at!=picked or seen>1 or picked>=3
		for i in 7:attackers.power[i]=.943 if i/3==signal_at else .0
		if fposmod(timing,2.573)<.113 and not crossed:
			attackers.release_spear([1,5,3][signal_at],world(GUARD[signal_at],.273),1.118)
			crossed=true
		elif fposmod(timing,2.573)>.114:crossed=false
	else:active=true

func tempt(dt:float) -> void:
	companion.acting(companion.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",person.eye_position(),true)
	if mark>=0:
		var to:Vector2=DRAWS[mark]
		centre=centre.move_toward(to,dt*2.813)
		active=centre.distance_to(to)<2.83 or timing>3.38
	else:active=true
	attackers.columns_at(world(centre),.0,.793)
	for i in 7:attackers.power[i]=.483+.396*sin(timing*3.217+i*.343)
	if picked==3 and near and not active:gaze=world(centre,1.421)
	else:gaze=Vector3.INF

func guide_corner(i:int,first:int,dt:float) -> void:
	var ally=squad[i]
	steps[i].restore()
	var side:float=signf(CHARIOT[i].x)
	var end:float=signf(CHARIOT[i].y)
	# Follow the upright as the first wheel breaks away and the car leans.
	# Aim at two different heights, with both thumbs inside the post.
	var along:Vector3=wagon.frame.global_basis.y.normalized()
	var post:Vector3=wagon.frame.to_global(Vector3(.696*side,.0,.86*end))
	post+=along*((base.y+1.372-post.y)/along.y)
	var outward:=Vector3(.76*side,.0,.65*end)
	var stand:=post+outward*(.464+1.033*smoothstep(.147,.816,retire))
	stand.y=base.y
	var called:=i in order
	var mark:Vector3=stand if called else world(CHARIOT[i])
	var origin:Vector3=ally.position
	ally.position=origin.move_toward(mark,dt*6.313)
	var velocity:Vector3=(ally.position-origin)/maxf(dt,.0001)
	var delta:Vector3=post-ally.position
	ally.rotation.y=atan2(delta.x,delta.z)
	# Judge arrival after the step. The moving cart can cover more than
	# the old proximity threshold in a single frame at low frame rates.
	var gap:float=ally.position.distance_to(mark)
	var reach:=called and retire<=.0 and gap<.863
	var action:="haul" if reach or bracing[i]>.0 else "run" if velocity.length()>.25 else "ready" if called or i==first else "idle"
	ally.play(elapsed,dt,action,post,.992)
	steps[i].follow(ally,velocity,reach,dt)
	bracing[i]=move_toward(bracing[i],1. if reach else .0,dt*3.12)
	if bracing[i]<=.0:return
	var across:=along.cross(ally.global_basis.z).normalized()
	var axes:=Basis(across,along,across.cross(along))
	var grip:=smoothstep(.0,1.,bracing[i])
	for s:float in [-1.,1.]:
		ally.hands.handle(ally,s>0.,post+along*.089*s*side*end,axes,grip)

func wheel(dt:float,axis:Vector2) -> void:
	read_time=maxf(.0,read_time-dt)
	if absf(axis.x)<.231:swayed=false
	if absf(axis.x)>.469 and not swayed:
		swayed=true
		selection=wrapi(selection+int(signf(axis.x)),0,4)
	var position:=base+Vector3(sin(timing*1.451)*1.774,.033,.64*sin(timing*2.021))
	if not collapsed:centre=ground(position)
	# The axle sits .21 m below the body origin. Rest the .531 m tyres
	# on the road, so the posts meet the hands above the side rails.
	position=world(centre,.741)
	wagon.run_to(position,.0,elapsed,dt)
	walking(dt,"promise/Indicate" if moving>=0 else "",position+Vector3.UP*1.471)
	var current:=mini(order_index,3)
	var first:int=command[current]
	var rival:Vector2=CHARIOT[first]
	var across:float=rival.x-centre.x
	active=absf(across)<absf(rival.x)+.61 or seen>=2 or order_index==3
	if collapsed:retire+=dt
	for i in 4:guide_corner(i,first,dt)
	if moving>=0:
		command_time+=dt
		if command_time>1.136 and not crossed:
			crossed=true
			if order_index in [1,3]:
				wagon.damage("left" if order_index==1 else "right")
				w.impact("splinter",-9.,.862)
			if order_index==3:
				wagon.damage("roof")
				collapsed=true
		if command_time>1.513 and order_index<3 or command_time>2.743:
			order_index+=1
			command_time=.0
			crossed=false
			seen=0
			moving=-1
			if order_index>=4:
				w.chosen.ix_axle=order.duplicate()
				finish()
				return
	frame(base+Vector3(.463,7.932,11.472),base+Vector3(.0,.57,1.19),54.,dt)

func support(dt:float) -> void:
	# Keep the wounded man's right arm on Hanuman's left shoulder,
	# even as the player changes direction or waits at a marker.
	hands.restore()
	var frame_body:Basis=person.global_basis.orthonormalized()
	var destination:Vector3=person.position+frame_body*Vector3(.714,.0,-.164)
	var speed:=minf(speed_cap,companion.position.distance_to(destination)/maxf(dt,.001))
	companion.rotation.y=person.rotation.y
	companion.walk(frame_body.z*speed,dt,Rect2(-18.,-34.,36.,44.),w.clock,{},.0,Vector3.INF,true)
	companion.position=destination
	w.props.family.body(companion).bend("Head",-.167)
	var support_point:Vector3=person.position+frame_body*Vector3(.237,1.452,.068)
	hands.touch(companion,false,support_point,Vector3.DOWN,frame_body.z,1.,.207)
	assist_human(standing.pilot,person.position+frame_body*Vector3(-1.423,.0,-1.28),dt,3.811)
	active=true
	if near and active and travelling:interact(picked)

func assist_human(who,to:Vector3,dt:float,speed:float) -> void:
	var delta:Vector3=to-who.position
	if delta.length()>.129:
		var pos:Vector3=who.position.move_toward(to,dt*speed)
		who.walk(delta.normalized()*speed,dt,Rect2(-18.,-34.,36.,44.),w.clock)
		who.position=pos
	else:who.acting(who.rest_clip,dt,elapsed,w.clock,{},.0,"loss",person.eye_position(),true)

func nurse(dt:float) -> void:
	var doctor=standing.sushena
	yield_space(doctor,world(Vector2(-1.354,9.96)),dt*1.612)
	doctor.face_direction(world(feet)-doctor.position,dt,4.517)
	doctor.play(elapsed,dt,"talk" if read_time>.0 else "idle",world(feet,1.348),.972)
	for i in 4:
		var who=squad[i]
		var well:bool=i in order
		var aim:Vector3=world(feet,1.429)
		var turn:Vector3=person.position-who.position
		who.rotation.y=lerp_angle(who.rotation.y,atan2(turn.x,turn.z),1.-exp(-5.226*dt))
		if i>=2:who.play(elapsed,dt,"ready" if well else "crouch",aim)
		else:
			who.acting(who.rest_clip,dt,elapsed,w.clock,{},.0,"warm" if well else "loss",aim,true)
			if not well:w.props.family.body(who).lower(.906,.398,true,false)
	active=true

func wheel_signal() -> void:
	if moving>=0 or order_index>=4:return
	if selection!=command[order_index] or not active:
		seen+=1
		alert=1.451
		return
	order.append(selection)
	moving=selection
	command_time=.0
	w.impact("call",-14.,.638+selection*.16)

func interact(i:int) -> void:
	if i<0 or hold_time>.0:return
	push=.673
	match mode:
		"approach":
			if passage_index>=4:
				w.chosen.ix_guide=hero_name
				finish()
				return
			passage_index+=1
			if passage_index<=3:speak(hero_name.capitalize(),SAYING[route][passage_index],2.896)
			trail[passage_index].active=true
			arrive(i)
			hold_time=.223
		"sentinels":
			if not active:
				seen+=1
				alert=.91
				speak(hero_name.capitalize(),"The opposite gap is clear.",1.837)
				return
			seen=0
			order.append(i%2)
			trail[passage_index*2+1-i%2].active=false
			passage_index+=1
			if passage_index>=3:
				w.chosen.ix_watch_path=order.duplicate()
				finish()
				return
			for j in 2:trail[passage_index*2+j].active=true
			arrive(i)
			choose(passage_index*2+1-i%2)
			timing=.0
			hold_time=.277
		"muster","relief":
			if i==3:
				w.chosen["ix_"+mode]=order.duplicate()
				finish()
				return
			if not active:
				seen+=1
				speak(TITLES[i],"They are raising their spears here. Call when they turn.",2.86)
				return
			seen=0
			order.append(i)
			w.impact("call",-14.,.781)
			arrive(i)
			hold_time=.435
			if order.size()==3:
				var p:=Vector2(-3.723,-9.641) if mode=="muster" else Vector2(1.117,12.842)
				spot("end",p,"Vibhishana" if mode=="muster" else "Lakshmana",2.16,1.713)
				choose(3)
				if mode=="relief":rotation=PI
				speak("Vibhishana","Come back to me. We take the line together." if mode=="muster" else "See to Lakshmana. I can hold them here.",3.451)
		"challenge":
			if not active:
				alert=.617
				return
			w.impact("call",-12.,.927)
			mark=i
			if i==3:
				w.chosen.ix_challenge=true
				finish()
				return
			hold_time=.561
			timing=.0
			trail[i+1].active=true
			arrive(i)
			speak("Hanuman",["Face me!","Keep up with me if you can.","Come forward, Indrajit!"][i],1.934)
		"return":
			if not active:return
			if i==3:
				finish()
				return
			trail[i+1].active=true
			arrive(i)
			speak("Lakshmana",["At that bank I thought I had lost you.","I need a moment here. I am all right.","I can see my brother now."][i],2.538)
			hold_time=.772
		"care":
			if i in order:return
			order.append(i)
			arrive(i)
			hold_time=.961
			w.impact("march",-18.,.936)
			if order.size()==4:
				w.chosen.ix_care=order.duplicate()
				finish()
			else:
				for k in treatment:
					if k in order:continue
					choose(k)
					speak("Sushena",REQUESTS[k],3.174)
					break

func decide() -> void:
	if mode=="wheels":wheel_signal()
	else:super.decide()

func command_rect(i:int) -> Rect2:
	if mode!="wheels":return super.command_rect(i)
	var span:=Vector2(232.,88. if w.touch else 49.)
	return Rect2(w.size*Vector2((i+.5)/4.,.672)-span*.5,span)

func point(p:Vector2) -> void:
	if mode=="wheels":
		selection=clampi(int(p.x/w.size.x*4.),0,3)
		act()
	else:super.point(p)

func alternate() -> void:
	if mode=="wheels":selection=(selection+1)%4
	else:super.alternate()

func secondary() -> String:
	if mode=="wheels":return "Next ally"
	return super.secondary()

func advice() -> String:
	match mode:
		"approach":return "Follow "+hero_name.capitalize()+" along the "+route+" to Vibhishana."
		"sentinels":return "Cross when the patrol leaves your gap."
		"muster":return "Gather the scattered companies." if order.size()<3 else "Lead the companies to Vibhishana."
		"challenge":return "Draw the guards out from under the tree. Wait for them to follow."
		"relief":return "Call the fighters out of the line when the spears turn away." if order.size()<3 else "Meet Lakshmana on the bank."
		"wheels":return "Call "+WHEELS[command[mini(order_index,3)]]+" as the wheel comes near."
		"return":return "Support Lakshmana all the way down to the camp."
	return "Bring Sushenaâ€™s dressing to each of the wounded."

func prompt() -> String:
	if mode=="wheels":return "" if moving>=0 else "Call" if active else "Wait"
	if not near:return "Approach"
	if hold_time>.0:return ""
	match mode:
		"approach","return":return "Go on"
		"muster","relief":return "Join" if picked==3 else "Call" if active else "Wait"
		"sentinels":return "Cross" if active else "Wait"
		"challenge":return "Challenge" if active else "Wait"
	return "Help"

func draw(g) -> void:
	super.draw(g)
	var p:=Vector2(g.size.x*.5,g.size.y*(.768 if mode=="wheels" else .718))
	if mode=="wheels":
		for i in 4:
			var area:=command_rect(i)
			var q:=area.get_center()
			g.draw_rect(area,Color("684129e3") if command[mini(order_index,3)]==i and active else Color("1a1b16df"))
			if selection==i:g.draw_rect(area,g.GOLD,false,2.)
			g.text_ink(WHEELS[i],q+Vector2(.0,7.),21,g.GOLD if i in order else g.CREAM,221.,true)
		if read_time<=.0:g.text_ink("Call now" if active else "Watch the wheels",p,24,g.GOLD,283.,true)
	elif mode=="sentinels" and safe_side>=0 and read_time<=.0:
		g.text_ink("West gap clear" if safe_side==0 else "East gap clear",p,22,g.GOLD,263.,true)
	elif mode=="challenge" and not active:
		g.text_ink("The guard is coming",p,21,g.GOLD,316.,true)
	elif mode=="care":
		for i in 4:g.diamond(p+Vector2((i-1.5)*22.,.0),6.,g.GOLD if i in order else g.CREAM)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.active=active
	data.route=route
	data.order=order
	data.gap=safe_side
	data.phase=passage_index
	data.moving=moving
	data.selected=selection

func end() -> void:
	w.props.family.restore()
	super.end()
