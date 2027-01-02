extends "res://mithila/space/borrowed/excursion.gd"

const TEAM=preload("res://mithila/space/borrowed/yoked.gd")
const ARMY=preload("res://mithila/space/borrowed/warband.gd")
const WAR=preload("res://mithila/space/borrowed/warcourt.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const DAWN=preload("res://mithila/space/borrowed/dawnwater.gd")
const NAMES_HERE:=["angada","mainda","nila","jambavan"]
const CHIEFS:=["Angada","Mainda","Nila","Jambavan"]
const MUSTER:=[Vector2(-8.273,8.561),Vector2(7.214,4.471),Vector2(-2.183,-2.827),Vector2(8.36,-8.32)]
const HOME:=[Vector2(-9.917,-5.153),Vector2(.51,.216),Vector2(7.834,5.141),Vector2(-1.261,11.182)]
const FIELDS:=[Vector2(5.481,12.086),Vector2(-5.231,8.941),Vector2(-8.861,3.162),Vector2(-.941,1.264),Vector2(6.34,-2.861),Vector2(2.261,-7.891),Vector2(-6.74,-10.17),Vector2(-2.86,-15.361)]
const RIVER:=DAWN.RIVER
const RIDGES:=DAWN.RIDGES
const SETTLE:=[Vector2(8.241,5.331),Vector2(7.43,-5.317),Vector2(-6.742,-8.84),Vector2(-9.44,3.71)]
const CALLSIDE:=["West bank","East bank"]
const BRIDLE:=["Check the unhurt mare first.","The second bridle is twisted.","A strip of cloth lies under the wheel.","Tell Matali the horses can run."]
const CALM:=["The water here has settled.","I have not heard the birds since we reached the city.","It is still the same sun that rose over Ayodhya.","Lakshmana will see it from the camp.","I am ready."]
var king:=KING.new()
var team:=TEAM.new()
var second:=TEAM.new()
var phalanx:=ARMY.new()
var enemy
var driver
var partner
var pupil
var followers:=[]
var handoff:=[]
var route:=[]
var cards:=[]
var traces:=[]
var banners:=[]
var exits:=[]
var lane:=0
var group_index:=0
var open_lane:=-1
var moving:=-1
var sighted:=false
var dispatch:=false
var taking:=false
var matching:=false
var route_step:=0
var span:=.0
var cycle_time:=.0
var movement_time:=.0
var block_side:=0
var busy:=false
var cycle_ready:=true
var flow:=.0
var traffic_time:=.0
var selection_mark:=0
var listening:=false
var fired_at:=-1
var light_at:=-1
var invited:=false
var rise:=.0
var wagons:=[]
var timer:=.0
var direction:=0.
var road_sign:=""
var watch:=false
var cautions:=0
var escort_speed:=.0
var shelter:=[]
var next_event:=.0
var focus_index:=-1
var threshold:=.0
var instruction:=""
var slip_time:=.0
var second_lane:=false
var ready:=false
var cleared:=false
var glow:=[]
var partner_goal:=Vector2.ZERO
var packed:=false
var last_gate:=Vector2.ZERO

func setup() -> void:
	var reverse:=mode in ["return","mercy"]
	var start:=Vector2(.0,-14.267) if reverse else Vector2(.0,15.717)
	if mode in ["landing","mount","team"]:start=Vector2(.0,7.672)
	if reverse:rotation=PI
	lead("rama",start,4.647)
	area_rect=Rect2(-14.,-17.5,28.,36.)
	cam_height=3.456
	cam_dist=5.811
	YARD.rampart(stage,Vector3(.0,.0,-35.))
	if mode in ["mount","team","landing"]:
		YARD.camp(stage)
		WAR.lines(stage,WAR.Layout.CAMP)
	elif mode=="sun":WAR.lines(stage,WAR.Layout.RIVER)
	elif mode=="tracks":WAR.lines(stage,WAR.Layout.SEARCH)
	else:WAR.lines(stage,WAR.Layout.RANKS)
	match mode:
		"road","return":
			var relief:=mode=="return"
			var sites:Array=HOME if relief else MUSTER
			phalanx.build(w,stage,world(Vector2(.0,-17.3)),7,2)
			for i in 4:
				var q:Vector2=sites[i]
				spot(NAMES_HERE[i],q,CHIEFS[i],2.084,1.882)
				followers.append(actor_at(NAMES_HERE[i],q,.0))
				var aid=VANARA.spawn(stage,["vanarawarrior","dvivida","vanaraworker","vanarascout"][i])
				aid.position=world(q+Vector2(.713,-.231))
				handoff.append(aid)
				WAR.stone(stage,world(q-Vector2(.34,1.472)),i,.944)
			for j in 2:
				var exit:=Vector2(11.19 if j else -11.194,14.173)
				exits.append(exit)
				banners.append(WAR.standard(stage,world(exit),["west","east"][j]))
			choose(closest())
			speak("Rama","Keep the bearers behind cover until the wounded are clear.",3.791)
		"cross":
			team.hitch(w,world(Vector2(-12.,6.61),.192),-PI*.5,false)
			enemy=actor_at("warden",Vector2(-12.,6.61))
			king.build(enemy)
			driver=actor_at("sumantra",Vector2(-12.,6.61))
			for i in FIELDS.size():
				var q:Vector2=FIELDS[i]
				spot(str(i),q,["The axle","Rough ground","The flags","The dip","Wreckage","Under the bank","Dry grass","Ravana"][i],1.464,1.64,i==0)
				WAR.stone(stage,world(q+Vector2(.362,-.93)),i)
				if i%2:WAR.tyre(stage,world(q-Vector2(1.397,1.413)),i)
			speak("Hanuman","Cross behind the wheels. Stay low until I call.",3.861)
			threshold=1.931
			cycle_time=2.861
		"landing":
			team.hitch(w,world(Vector2(.08,-5.931),.2),.0,true)
			actor_at("prince",Vector2(.0,-5.71))
			steering=false
			for i in 4:
				followers.append(actor_at(NAMES_HERE[i],SETTLE[i]*.536,.0))
				banners.append(WAR.standard(stage,world(SETTLE[i]),YARD.SIDE[i]))
			cards=[1,3,0,2] if w.chosen.get("x_shield","left")=="left" else [2,0,3,1]
			selection=0
		"mount","team":
			team.hitch(w,world(Vector2(.0,-1.641),.195),PI,true)
			partner=actor_at("prince",Vector2(1.573,-1.17),.321)
			if mode=="mount":
				var ring_path:=[Vector2(-2.793,2.541),Vector2(-2.631,-1.931),Vector2(.073,-4.227),Vector2(3.027,-1.737),Vector2(3.14,3.731)]
				for i in 5:spot("round"+str(i),ring_path[i],["Left trace","Gold rail","Rear step","The spear","Matali"][i],1.314,1.321,i==0)
				kit.bar(stage,world(Vector2(1.76,-1.82),.211),world(Vector2(1.86,-1.832),2.749),.047,"dda44e")
			else:
				var q:=[Vector2(-1.242,3.893),Vector2(1.221,3.817),Vector2(-1.414,-1.187),Vector2(1.969,-1.835)]
				for i in 4:spot(str(i),q[i],["Left mare","Right mare","West wheel","Matali"][i],1.628,1.479)
				speak("Matali",BRIDLE[0])
		"sun":
			driver=actor_at("vasishtha",feet+Vector2(-1.47,.3))
			DAWN.shore(stage,base,w.district.terraces.grove.canopy)
			DAWN.stones(stage,base,RIVER)
			for i in RIVER.size():
				var q:Vector2=RIVER[i]
				spot("listen"+str(i),q,["The water","A branch","The slope","The last stone","Sunrise"][i],1.587,1.14,i==0)
				if i%2:
					var grove:=Vector2(4.814,-.331) if i==1 else Vector2(8.417,2.211)
					var tree:MeshInstance3D=w.props.part("shyama",stage,world(q+grove),1.133*i,false)
					tree.scale=Vector3.ONE*.773
				else:kit.blossom(stage,world(q,.123))
			stride=2.83
			partner_goal=feet+Vector2(-1.21,.0)
		"tracks":
			partner=actor_at("prince",Vector2(2.637,15.249),PI)
			obstacles.append(Vector3(2.637,15.249,.871))
			DAWN.ruts(stage,base,RIDGES)
			for i in 3:
				var q:Vector2=RIDGES[i]
				spot(str(i),q,["Old scuffs","A deep track","A snapped twig"][i],1.916,1.391)
			choose(closest())
			speak("Matali","Look for the deepest trace. His team has turned back.",3.73)
		"mercy":
			cam_height=4.197
			cam_dist=6.168
			partner=actor_at("pilot",feet+Vector2(1.67,.32))
			for i in 4:
				var group:=ARMY.new()
				var p:Vector2=HOME[i]
				group.build(w,stage,world(p),2,3,["archers","young_guard","standard","rear_guard"][i])
				group.time=i*1.313
				for j in group.total:
					var side:=1. if j%2 else -1.
					group.stations[j]=Vector3(side*(2.246+.311*sin(j*2.148+i)),.0,1.53+.239*cos(j+i)+floori(j*.5)*1.761)
					group.positions[j]=group.center+group.stations[j]
					group.unit_heading[j]=PI+side*.427+.126*sin(1.71*j+i)
				wagons.append(group)
				banners.append(WAR.standard(stage,world(p+Vector2(3.124,2.17)),YARD.SIDE[i]))
				spot(str(i),p,["The archers","The young guard","The standard bearer","The last company"][i],2.768,2.191)
			choose(0)
			speak("Vibhishana","See where the spears go down. Open a way for those men.",3.93)

func pose(dt:float,axis:Vector2) -> void:
	w.props.family.restore()
	cycle_time+=dt
	timer+=dt
	slip_time=maxf(.0,slip_time-dt)
	if mode=="landing":
		landing(dt,axis)
		return
	if dispatch:
		if absf(axis.x)<.24:swayed=false
		if not swayed and absf(axis.x)>.438:
			swayed=true
			lane=1 if axis.x>.0 else 0
	trek(dt,axis)
	match mode:
		"road","return":rescue(dt)
		"cross":passing(dt)
		"mount","team":chariot(dt)
		"sun":sunrise(dt)
		"tracks":tracks(dt)
		"mercy":mercy(dt)
	walking(dt,"promise/Indicate" if slip_time>.0 else "")
	if mode=="cross" and not ready and not travelling:w.props.family.body(person).lower(.711,.261,false,false)
	chase(dt)

func rescue(dt:float) -> void:
	phalanx.refresh(dt,.172)
	block_side=int(cycle_time/3.769)%2
	open_lane=1-block_side
	ready=lane==open_lane or cautions>1
	for i in 2:
		banners[i].rotation.z=.06 if i==open_lane else .264*sin(cycle_time*6.471)
	if fposmod(cycle_time,3.769)<.121:
		if fired_at!=block_side:
			for i in 3:
				phalanx.release_spear(block_side*4+i,world(exits[block_side]+Vector2(.362*i,.0)),1.461)
			fired_at=block_side
	for i in 4:
		var commander=followers[i]
		var injured=handoff[i]
		var moving_now:bool=i in route
		var pos:Vector3=world(trail[i].at)
		if moving_now:
			var n:=route.find(i)
			pos=world(exits[cards[n]]+Vector2((i-1.5)*1.176,-1.+i*.414))
		var to:Vector3=pos-commander.position
		var angle:Vector3=to if moving_now else person.position-commander.position
		commander.rotation.y=lerp_angle(commander.rotation.y,atan2(angle.x,angle.z),1.-exp(-7.*dt))
		var active_move:bool=moving_now and to.length()>.317
		# Keep each rescue pair together when Rama crosses their path.
		# Leave room for the bearer's forward lean and Rama's signal.
		var escort:=Vector3(.816,.0,-.277)
		var next:Vector3=commander.position.move_toward(pos,dt*3.847)
		var centre:=world(feet)
		var nearest:=Geometry3D.get_closest_point_to_segment(centre,next,next+escort)
		var away:=nearest-centre
		if away.length()<1.247:
			next+=(away.normalized() if away.length()>.001 else Vector3.FORWARD)*(1.247-away.length())
		commander.position=next
		commander.play(elapsed+i*.416,dt,"run" if active_move else "idle" if moving_now else "guard",person.position+Vector3.UP,.822)
		injured.position=commander.position+escort
		injured.rotation.y=commander.rotation.y
		injured.play(elapsed,dt,"run" if active_move else "idle" if moving_now else "crouch",commander.eye_position(),.762)
	if busy:
		if timer>.593:
			steering=true
			busy=false
			if route.size()==4:
				w.chosen["x_"+mode+"_lanes"]=cards.duplicate()
				w.chosen["x_"+mode+"_order"]=route.duplicate()
				finish()
		return
	if dispatch:gaze=followers[moving].eye_position()
	else:gaze=Vector3.INF

func passing(dt:float) -> void:
	var t:=fposmod(cycle_time,5.047)/5.047
	var side:float=1. if int(cycle_time/5.047)%2==0 else -1.
	var p:Vector2=trail[picked].at
	var q:=Vector2((-16.+t*32.)*side,p.y+1.743)
	team.drive(world(q,.176),-side*PI*.5,elapsed,dt)
	driver.position=team.mount_point(1)
	enemy.position=team.mount_point(0)
	team.driver=driver.palm(false)
	driver.rotation.y=side*PI*.5
	enemy.rotation.y=atan2(person.position.x-enemy.position.x,person.position.z-enemy.position.z)
	driver.acting(driver.rest_clip,dt,elapsed,w.clock,{},.0,"warn",world(q+Vector2(3.*side,.0),1.821),true)
	king.restore()
	enemy.acting(enemy.rest_clip,dt,elapsed,w.clock,{},.0,"warn",person.eye_position(),true)
	king.pose(elapsed)
	var crossing:=t>.196 and t<.681 and absf(p.x-q.x)<4.371
	if crossing and feet.distance_to(q)<2.633 and cautions<2 and threshold<=.0:
		hold_time=.641
		cautions+=1
		threshold=1.783
		speak("Hanuman","Get low! Let the wheels go by.",2.171)
	threshold=maxf(.0,threshold-dt)
	ready=not crossing or cautions>=2
	if near and ready:interact(picked)

func landing(dt:float,axis:Vector2) -> void:
	read_time=maxf(.0,read_time-dt)
	if absf(axis.x)<.233:swayed=false
	elif absf(axis.x)>.417 and not swayed:
		swayed=true
		selection=wrapi(selection+int(signf(axis.x)),0,4)
	var target:int=cards[mini(3,group_index)]
	var h:=3.691-.71*group_index-.431*clampf(timer,0.,1.)
	team.drive(world(Vector2(.0,-5.933),h),.0,elapsed,dt)
	var ally=standing.prince
	ally.rotation.y=PI
	ally.position=team.mount_point(1)
	ally.acting(ally.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",person.eye_position(),true)
	for i in 4:
		var leader=followers[i]
		var go:bool=i in route
		var where:=world(SETTLE[i])
		var diff:Vector3=where-leader.position
		if go:leader.position=leader.position.move_toward(where,dt*4.371)
		leader.rotation.y=atan2(diff.x,diff.z) if go else PI
		leader.play(elapsed,dt,"run" if go and diff.length()>.183 else "guard" if i==target else "idle",ally.position,.91)
		banners[i].rotation.z=.213*sin(elapsed*5.71) if i==target else .0
	walking(dt,"promise/Indicate" if busy else "",world(SETTLE[selection],1.273))
	if busy and timer>1.34:
		group_index+=1
		timer=.0
		busy=false
		if group_index>=4:
			w.chosen.x_landing=route.duplicate()
			finish()
	frame(base+Vector3(.0,11.71,13.17),base+Vector3(.0,1.241,-1.27),58.,dt)

func chariot(dt:float) -> void:
	team.drive(world(Vector2(.0,-1.641),.195),PI,elapsed,dt)
	partner.rotation.y=atan2(person.position.x-partner.position.x,person.position.z-partner.position.z)
	partner.acting(partner.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",person.position+Vector3.UP,true)
	if mode=="mount" and not dispatch and near and travelling:interact(picked)
	if dispatch:gaze=partner.position+Vector3.UP*1.31

func sunrise(dt:float) -> void:
	var target:Vector3=world(partner_goal)
	var delta:Vector3=target-driver.position
	if delta.length()>.517:
		var next:Vector3=driver.position.move_toward(target,dt*2.862)
		driver.walk(delta.normalized()*2.862,dt,Rect2(-16.,-31.,32.,40.),w.clock)
		driver.position=next
	else:
		driver.rotation.y=PI
		driver.acting(driver.rest_clip,dt,elapsed,w.clock,{},.0,"tender",world(RIVER[4],2.317),true)
	if near:interact(picked)
	lookahead=3.272
	cam_height=2.681-.31*route_step
	if route_step>=4:gaze=world(RIVER[4]+Vector2(1.763,-8.752),4.371)

func tracks(dt:float) -> void:
	partner.acting(partner.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",world(feet,1.413),true)
	if dispatch:gaze=world(RIDGES[1],.157)
	if not dispatch and picked>=0 and near:gaze=world(trail[picked].at,.371)
	elif not dispatch:gaze=Vector3.INF

func mercy(dt:float) -> void:
	partner.acting(partner.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",world(feet,1.221),true)
	for j in 4:
		var guard=wagons[j]
		var pos:Vector2=HOME[j]
		var walking_out:bool=j in route
		var phase:=.5+.5*cos(cycle_time*1.138+j*1.673)
		var lowered:=phase<.473 or walking_out or cautions>=2
		# Signal with the front pair. The old throw angle stood spears up
		# just as the hint told Rama it was safe to approach.
		for i in guard.total:
			var attention:=.862+.081*cos(.91*cycle_time+1.3*i+j)
			var drops:bool=i<2 or guard.infantry.labels[i] in ["RakshasaSpearman","SpearGuard"]
			guard.power[i]=move_toward(guard.power[i],attention if drops and lowered else .0,dt*(2.48+.31*(i%3)))
		if j==picked:ready=lowered and minf(guard.power[0],guard.power[1])>.613
		if walking_out:
			var side:=1. if j%2 else -1.
			var dest:=world(Vector2(13.33*side,pos.y+3.131))
			# Advance the centre rather than feeding a soldier's growing
			# offset back into the next frame.
			guard.center=guard.center.move_toward(dest,dt*2.993)
			for i in guard.total:
				var after:Vector3=guard.center+guard.stations[i].rotated(Vector3.UP,side*PI*.5)
				guard.positions[i]=guard.positions[i].move_toward(after,dt*3.611)
				guard.unit_heading[i]=lerp_angle(guard.unit_heading[i],side*PI*.5,1.-exp(-dt*4.82))
		else:
			# Rama can approach from either side. Give him and his camera
			# space even if he walks through a file before the signal.
			for i in guard.total:
				var station:Vector3=guard.center+guard.stations[i]
				var near_x:=1.-smoothstep(.72,2.11,absf(station.x-person.position.x))
				var depth:float=station.z-person.position.z
				var yield_room:=near_x*(1.-smoothstep(1.12,5.41,absf(depth+1.41)))
				station.x+=yield_room*(1.94 if i%2 else -1.94)
				guard.positions[i]=guard.positions[i].move_toward(station,dt*3.27)
		guard.refresh(dt,.86 if walking_out else .0)
		# Archers carry a bow on the left. A missing right-hand socket
		# must not put the distant rank's generic lance in their arms.
		for i in guard.total:
			if guard.infantry.troops.has(i) and guard.infantry.labels[i]=="RakshasaArcher":
				guard.throws.set_instance_transform(i,guard.Infantry.HIDDEN)
		banners[j].rotation.z=-1.163 if lowered else .0

func confirm_lane() -> void:
	if mode in ["mount","tracks"]:
		if mode=="mount":w.chosen.x_racing="west" if lane==0 else "east"
		else:w.chosen.x_forecast="inner" if lane==0 else "outer"
		finish()
		return
	if not ready and lane!=open_lane and cautions<2:
		cautions+=1
		speak(CHIEFS[moving],"Wait. The other bank is clear.",1.56)
		return
	cards.append(lane)
	route.append(moving)
	arrive(moving)
	dispatch=false
	busy=true
	timer=.0
	cautions=0
	slip_time=.587
	w.impact("call",-15.,1.034)
	speak(CHIEFS[moving],"I will take them by the "+("west" if lane==0 else "east")+" bank.",2.36)

func interact(i:int) -> void:
	if i<0 or busy or dispatch or hold_time>.0:return
	match mode:
		"road","return":
			dispatch=true
			cancel_path()
			steering=false
			moving=i
			ready=lane==open_lane
			read_time=.0
		"cross":
			if not ready:
				cautions+=1
				return
			if i==FIELDS.size()-1:
				w.chosen.x_cross=true
				finish()
				return
			trail[i+1].active=true
			arrive(i)
			route_step+=1
			cautions=0
			cycle_time=2.513 if i%2 else 6.47
			hold_time=.236
		"mount":
			if i==4:
				cancel_path()
				steering=false
				dispatch=true
				speak("Matali","Which bank shall we follow?",2.941)
				return
			trail[i+1].active=true
			arrive(i)
			route_step+=1
			if i==3:speak("Matali","The spear is within reach of your right hand.",3.271)
		"team":
			if i==3 and route.size()<3:
				speak("Matali","Tell me when the team and the wheel are ready.",3.23)
				for j in 3:
					if j not in route:
						choose(j)
						return
			route.append(i)
			arrive(i)
			slip_time=.974
			hold_time=.563
			if route.size()==4:
				w.chosen.x_bridle=route.duplicate()
				finish()
				return
			for j in 4:
				if j not in route:
					choose(j)
					speak("Matali",BRIDLE[j])
					break
		"sun":
			if i==4:
				finish()
				return
			speak("Rama",CALM[i],3.251)
			trail[i+1].active=true
			arrive(i)
			partner_goal=RIVER[i]+Vector2(1.517,.163)
			route_step=i+1
		"tracks":
			route.append(i)
			arrive(i)
			if route.size()==3:
				dispatch=true
				steering=false
				speak("Matali","The deep trace turns in. Hold inside him or circle wide?",3.617)
			else:speak("Rama",["The dust has settled here.","The wheel dug in as the driver turned the team.","The twig points to the high road."][i])
		"mercy":
			if not ready:
				cautions+=1
				speak("Vibhishana","Their spears are still raised.",2.17)
				return
			cautions=0
			route.append(i)
			arrive(i)
			slip_time=.624
			hold_time=.579
			w.impact("call",-17.,1.07)
			if route.size()==4:
				w.chosen.x_refuge=route.duplicate()
				finish()

func decide() -> void:
	if busy:return
	if mode=="landing":
		if selection==cards[group_index]:
			busy=true
			timer=.0
			route.append(selection)
			w.impact("call",-14.,1.197)
		else:speak("Rama","Call "+CHIEFS[cards[group_index]]+" first.",1.952)
		return
	if dispatch:
		confirm_lane()
		return
	super.decide()

func alternate() -> void:
	if dispatch:lane=1-lane
	elif mode=="landing":selection=(selection+1)%4
	else:super.alternate()

func secondary() -> String:
	if dispatch:return "Switch bank"
	if mode=="landing":return "Next ally"
	return super.secondary()

func point(p:Vector2) -> void:
	if dispatch:
		lane=1 if p.x>w.size.x*.5 else 0
		ready=lane==open_lane or cautions>=2
		act()
	elif mode=="landing":
		selection=clampi(int(p.x*4./w.size.x),0,3)
		act()
	else:super.point(p)

func advice() -> String:
	if dispatch:
		if mode=="mount":return "The west bank has cover. The east bank is faster."
		if mode=="tracks":return "The inside line turns sharply. Going wide gives the team room."
		return "Signal the bank that is clear of spears."
	match mode:
		"cross":return "Make for the next rock when the wheels have passed."
		"road","return":return "Reach the bearers and guide each company out of the field."
		"landing":return "Call "+CHIEFS[cards[mini(3,group_index)]]+" clear of the horses."
		"mount":return "Circle the chariot and meet Matali at the front."
		"team":return "Inspect both bridles and the wheel. Then return to Matali."
		"sun":return "Walk to the bank with Agastya."
		"tracks":return "Read the three signs at the bend in the road."
	return "Signal each group when their spears are lowered."

func prompt() -> String:
	if busy or hold_time>.0:return ""
	if dispatch:return "Choose"
	if mode=="landing":return "Call"
	if not near:return "Go on" if mode in ["sun","mount"] else "Approach"
	if mode=="mercy":return "Let pass" if ready else "Wait"
	if mode in ["road","return"]:return "Help"
	return "Continue" if mode in ["cross","sun","mount"] else "Inspect"

func draw(g) -> void:
	super.draw(g)
	if dispatch or mode=="landing":
		var items:Array=CHIEFS if mode=="landing" else ["Inside","Wide"] if mode=="tracks" else CALLSIDE
		for i in items.size():
			var p:=Vector2(g.size.x*(i+.5)/items.size(),g.size.y*.637)
			var extent:=Rect2(p-Vector2(98.,26.),Vector2(196.,52.))
			var active:bool=i==selection if mode=="landing" else i==lane
			var colour:=Color("1b1b1ada")
			if mode in ["road","return"]:colour=Color("2e5849ee") if i==open_lane else Color("6a2f21df")
			g.draw_rect(extent,colour)
			if active:g.draw_rect(extent,g.GOLD,false,2.)
			g.text_ink(items[i],p+Vector2(0.,8.),22,g.GOLD if active else g.CREAM,184.,true)
			if mode in ["road","return"]:g.text_ink("Clear" if i==open_lane else "Spears",p-Vector2(0.,38.),20,g.CREAM,177.,true)
	elif mode=="cross":
		g.text_ink("Move" if ready else "Take cover",Vector2(g.size.x*.5,g.size.y*.713),22,g.GOLD,251.,true)
	elif mode=="mercy" and near:
		g.text_ink("Let them pass" if ready else "Wait for the spears to fall",Vector2(g.size.x*.5,g.size.y*.713),22,g.GOLD,445.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.ready=ready
	data.open_lane=open_lane
	data.dispatch=dispatch
	data.route=route
	data.step=route_step
	data.selection=selection
	data.busy=busy

func end() -> void:
	w.props.family.restore()
	king.end()
	super.end()
