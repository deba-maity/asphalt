extends "res://mithila/space/borrowed/excursion.gd"

const ARMY=preload("res://mithila/space/borrowed/warband.gd")
const CAR=preload("res://mithila/space/borrowed/battle_car.gd")
const FRONT:=[Vector2(-7.235,6.427),Vector2(6.13,.19),Vector2(-1.471,-10.38)]
const REAR:=[Vector2(-9.319,-8.831),Vector2(8.449,-6.498),Vector2(-2.19,4.386)]
const ALLIES:=["nila","mainda","angada"]
const CALLS:=["Nila","Mainda","Angada"]
const BANKS:=[Vector2(-6.873,9.462),Vector2(6.616,4.829),Vector2(.374,-3.171),Vector2(-3.392,-10.771),Vector2(2.41,-14.578)]
const FIRE:=[1,5,3]
const TARGETS:=["West flank","East flank","Pursuit"]
const THROW_FROM:=[Vector2(-6.79,-8.24),Vector2(5.194,-7.63),Vector2(1.769,-11.131)]
var column:=ARMY.new()
var posts:=[]
var squad:=[]
var retinue:=[]
var extra_wagons:=[]
var orders:=[]
var section:=0
var slip:=.0
var step_time:=.0
var side:=-1
var attack:=false
var volley_sent:=false
var ready:=false
var charging:=false
var contact:=false
var effect:=.0
var carry:=false
var released:=false
var rock:Node3D
var handle:Node3D
var rest:=Vector3.ZERO
var throwing:=false
var launch:=Vector3.ZERO
var landing:=Vector3.ZERO
var shot_time:=.0
var taken:=0
var human_delay:=.0
var convoy:=false
var brace:=.0
var block_index:=-1
var success:=-1
var start_mark:=Vector2.ZERO
var fragment:=[]
var escorts:=[]
var current_tag:=""
var stops:=0
var flash:=.0

func setup() -> void:
	var retreat:=mode=="rear"
	lead("hanuman",Vector2(.0,-13.981) if retreat else Vector2(-2.8,-12.7) if mode=="break" else Vector2(.52,14.641),5.787)
	area_rect=Rect2(-13.,-15.8,26.,34.32)
	if retreat:
		rotation=PI
		ahead=Vector2.DOWN
		person.rotation.y=.0
	cam_height=3.421
	cam_dist=5.797
	YARD.rampart(stage,Vector3(.0,0.,-35.),"west")
	column.build(w,stage,world(Vector2(.0,-19.571)),7,2)
	for j in 8:
		var lane:float=1. if j%2 else -1.
		var q:=Vector2(lane*(10.147+1.281*cos(j*3.482)),16.127-4.217*j)
		add_stone(q,1.682,.932)
		add_stone(q+Vector2(.784,-.72),1.133,.642)
		if j%3:kit.wheel(stage,world(q+Vector2.UP*1.146,.391))
	if mode in ["lines","rear"]:
		for i in 3:
			var at:Vector2=REAR[i] if retreat else FRONT[i]
			var unit=actor_at(ALLIES[i],at,.0)
			squad.append(unit)
			for j in 2:
				var companion=VANARA.spawn(stage,["nala","dadhimukha"][j])
				companion.position=world(at+Vector2(-1.514 if j==0 else 1.617,.694))
				retinue.append(companion)
			spot(ALLIES[i],at,CALLS[i],2.264,2.197)
			posts.append(YARD.standard(stage,world(at+Vector2(-.864,-1.162)),YARD.SIDE[i]))
		choose(closest())
		if retreat and w.chosen.has("ix_first_line"):
			var first:=ALLIES.find(w.chosen.ix_first_line)
			if first>=0:choose(first)
		return
	if mode=="stone":
		for i in BANKS.size():
			var center:Vector2=BANKS[i]
			add_stone(center+Vector2(.0,-.817),1.491 if i<4 else .76,.799)
			posts.append(YARD.standard(stage,world(center+Vector2(1.278,-1.411)),YARD.SIDE[i%4]))
			spot("cover"+str(i),center,["Boulder","Culvert","Low wall","Broken gate","The causeway"][i],1.373,1.346,i==0)
		rock=add_stone(BANKS[0],.681,.671,false,"724e39")
		for i in 2:
			var q:=Vector2(-4.71+7.34*i,-.786)
			squad.append(actor_at(["angada","nila"][i],q))
	elif mode=="break":
		for i in 3:
			spot(str(i),THROW_FROM[i],TARGETS[i],2.14,1.688)
			posts.append(YARD.standard(stage,world(THROW_FROM[i]+Vector2(.794,-.739)),YARD.SIDE[i]))
			retinue.append(add_stone(THROW_FROM[i],.613,.526,false,"8c7659"))
		rock=add_stone(Vector2.ZERO,.684,.594)
		rock.hide()
		choose(closest())
		for i in 11:
			var chip=add_stone(Vector2.ZERO,.063+.019*(i%4),.102,false,"93795b")
			chip.hide()
			fragment.append(chip)
		actor_at("angada",Vector2(6.971,-3.471))
	start_mark=feet

func pose(dt:float,axis:Vector2) -> void:
	flash=maxf(.0,flash-dt)
	brace=maxf(.0,brace-dt)
	effect=maxf(.0,effect-dt)
	if mode=="break" and throwing:
		throw_rock(dt)
		return
	trek(dt,axis)
	column.refresh(dt,.24)
	var act:="guard" if brace>.0 else "strike" if effect>.0 and mode=="stone" else ""
	if mode in ["lines","rear"]:
		companies(dt)
		if effect>.0:act="ready"
		walking(dt,act)
		chase(dt)
	elif mode=="stone":
		cross(dt)
		walking(dt,"guard" if carry and not travelling else act)
		if carry:
			var hand:Vector3=person.palm("l").lerp(person.palm("r"),.5)
			rock.position=hand.lerp(person.eye_position()+Vector3.UP*.944,.921)
			rock.rotation.x=sin(elapsed*4.876)*.067
		chase(dt)
	else:
		assault(dt)
		walking(dt,"guard" if near and ready else "")
		chase(dt)

func companies(dt:float) -> void:
	step_time+=dt
	if step_time>=4.51:
		step_time=.0
		volley_sent=false
		side=wrapi(side+1,0,3)
	if side<0:side=1
	if not volley_sent and step_time>2.497:
		for i in 2:
			var p:=world(trail[side].at+Vector2(1.28 if i else -1.14,-1.883),.0)
			column.release_spear(FIRE[side]+i,p,.934)
		volley_sent=true
		w.impact("shafts",-15.,.786)
	for j in 7:column.power[j]=smoothstep(.0,2.537,step_time) if j==FIRE[side] else .0
	ready=picked!=side or step_time<1.436 or step_time>3.463 or stops>=2
	for i in 3:
		var saved:bool=i in orders
		var target:=Vector2((i-1)*4.27,15.941 if mode=="rear" else 11.814)
		var leader=squad[i]
		var old:Vector3=leader.position
		var underway:bool=saved and old.distance_to(world(target))>.169
		if underway:leader.position=old.move_toward(world(target),dt*4.63)
		var face:Vector3=world(feet)-leader.position if not saved else Vector3.BACK
		leader.rotation.y=lerp_angle(leader.rotation.y,atan2(face.x,face.z),1.-exp(-8.*dt))
		leader.play(elapsed,dt,"run" if underway else "crouch" if i==side and not saved else "idle",world(feet,1.17),.833)
		for j in 2:
			var ally=retinue[i*2+j]
			var to:Vector3=leader.position+Vector3(-1.137 if j==0 else 1.137,.0,-.821 if saved else .73)
			ally.position=ally.position.move_toward(to,dt*4.96)
			ally.rotation.y=.0 if mode=="rear" or saved else PI
			ally.play(elapsed+j*.419,dt,"run" if underway else "crouch" if not saved else "idle",world(feet,1.23),.671)
	if convoy and section>=3:
		var destination:Vector2=trail[3].at
		gaze=world(destination,1.2)
		if near and travelling and feet.distance_to(destination)<.968:interact(3)

func cross(dt:float) -> void:
	var lane_period:=4.541+minf(1.9,stops*.237)
	step_time+=dt
	if step_time>=lane_period:
		step_time=.0
		volley_sent=false
	var edge:=2.364
	var sampled:=maxi(0,section-1)
	for i in 7:column.power[i]=smoothstep(.0,edge,step_time)
	if step_time>=edge and not volley_sent:
		w.impact("shafts",-11.,1.16)
		var q:Vector2=BANKS[sampled]
		for j in 7:
			var at:=world(Vector2(q.x+(j-3)*1.731,q.y+.491),.286)
			column.release_spear(j,at,.811)
		volley_sent=true
		if carry and travelling and not charging:
			if person.position.distance_to(world(BANKS[sampled]))>3.26:
				brace=.894
				hold_time=.383
				stops+=1
	elif step_time<.82:charging=false
	ready=not carry or step_time>3.031 or step_time<1.391 or stops>=2
	for i in 2:
		var friendly=squad[i]
		var to:Vector3=world(feet+Vector2(-2.061 if i else 2.061,1.932))
		var dist:float=friendly.position.distance_to(to)
		friendly.position=friendly.position.move_toward(to,dt*4.121)
		friendly.rotation.y=PI
		friendly.play(elapsed+i*.413,dt,"run" if dist>.429 else "guard",world(BANKS[section],1.2),.78)
	if near and carry and not charging and hold_time<=.0:interact(picked)

func assault(dt:float) -> void:
	step_time+=dt
	var foe=standing.angada
	foe.play(elapsed,dt,"guard",world(Vector2(0,-19.),1.46))
	if picked<0:return
	var enemy:int=FIRE[picked]
	var cycle_time:=3.712+minf(stops*.461,1.98)
	if step_time>cycle_time:
		step_time=.0
		volley_sent=false
	if step_time>1.794 and not volley_sent:
		column.release_spear(enemy,world(feet+Vector2(-.94,.202),.0),.919)
		volley_sent=true
		w.impact("shafts",-11.,.941)
	for i in 7:column.power[i]=smoothstep(.0,1.791,step_time) if i==enemy and not volley_sent else .0
	ready=step_time>1.918 or stops>=2
	gaze=column.aim(enemy) if near else Vector3.INF
	if near and carry:
		rock.visible=true
		rock.position=person.eye_position()+Vector3.UP*.786

func throw_rock(dt:float) -> void:
	shot_time+=dt
	column.refresh(dt)
	var j:int=FIRE[block_index]
	var t:=clampf((shot_time-.223)/.84,.0,1.)
	var p:=launch.lerp(landing,t)+Vector3.UP*3.104*sin(t*PI)
	rock.position=p
	rock.rotation=Vector3(shot_time*4.179,shot_time*2.541,shot_time*2.351)
	person.play(shot_time,dt,"strike",landing,1.)
	var front:=landing-launch
	person.rotation.y=atan2(front.x,front.z)
	var eye:=launch+Vector3(3.761,1.351,2.937)
	var focus:=launch.lerp(landing,.532)
	if not w.director.profile.reduce_motion:
		eye=eye.lerp(landing+Vector3(4.494,1.641,4.278),t*.951)
		focus=focus.lerp(p,.73)
	frame(eye,focus,54.,dt)
	if t>=1.:
		if not contact:
			w.impact("splinter",-8.,.814)
			contact=true
			rock.hide()
			for k in range(j-1,j+2):column.retreat(k)
		var age:=shot_time-1.063
		for i in fragment.size():
			var bit=fragment[i]
			var spin:=i*2.583
			var dir:=Vector3(sin(spin),1.724+i*.36,cos(spin))
			bit.visible=true
			bit.position=landing+dir*age+Vector3.DOWN*6.71*age*age
			bit.rotation=dir*age*3.274
		if age>.811:
			throwing=false
			section+=1
			if section>=3:
				w.chosen.ix_scatter=orders.duplicate()
				finish()
				return
			for piece in fragment:piece.hide()
			step_time=.0
			contact=false
			carry=false
			steering=true
			volley_sent=false
			stops=0
			gaze=Vector3.INF
			cut=true
			arrive(block_index)

func interact(i:int) -> void:
	if hold_time>.0 or throwing or i<0:return
	if mode in ["lines","rear"]:
		if convoy and i==3:
			if mode=="lines":w.chosen.ix_first_line=ALLIES[orders.front()]
			else:w.chosen.ix_rear=orders.duplicate()
			finish()
			return
		if i==side and not ready:
			stops+=1
			brace=.71
			speak(CALLS[i],"Wait for the spear to fall.",1.58)
			return
		if i in orders:return
		w.impact("call",-13.,1.041+i*.117)
		orders.append(i)
		arrive(i)
		speak(CALLS[i],["Our wounded can walk. I will take them out.","The men at the culvert heard you.","I can see a way between their chariots."][i] if mode=="lines" else ["I have the last two men.","Lead on. We can keep up.","The gate is clear behind us."][i],2.89)
		effect=.792
		hold_time=.441
		section+=1
		stops=0
		if section==3:
			convoy=true
			var q:=Vector2(.0,14.52) if mode=="rear" else Vector2(1.84,-14.113)
			spot("exit",q,"The road" if mode=="rear" else "Western gate",1.812,1.413)
			YARD.standard(stage,world(q),"west")
			choose(3)
	elif mode=="stone":
		if section==0:
			carry=true
			stride=3.791
			effect=.597
			hold_time=.382
			speak("Angada","Stay behind the stones until they loose their spears.",3.75)
		elif section==4:
			w.chosen.ix_stone=stops
			finish()
			return
		section+=1
		trail[section].active=true
		arrive(i)
		step_time=1.222
		volley_sent=false
		charging=false
	elif mode=="break":
		if not ready:
			stops+=1
			brace=.583
			speak("Angada","When his arm drops!",1.64)
			return
		orders.append(i)
		carry=true
		steering=false
		cancel_path()
		throwing=true
		retinue[i].hide()
		rock.show()
		launch=person.eye_position()+Vector3.UP*.416
		landing=column.aim(FIRE[i])
		shot_time=.0
		block_index=i
		w.impact("swing",-12.,.873)

func decide() -> void:
	if hold_time>.0 or not steering:return
	if mode=="stone" and carry and not near:
		if not ready:
			brace=.731
			stops+=1
			return
		charging=true
	super.decide()

func advice() -> String:
	match mode:
		"lines":return "Call the companies aside between volleys." if not convoy else "Go up to the western gate."
		"rear":return "Find the three scattered captains. Call each clear of the spears." if not convoy else "Lead the remaining company to the road."
		"stone":return "Lift the boulder at the foot of the wall." if not carry else "Carry the boulder from cover to cover after the spears pass."
	return "Reach the stones. Throw as the leader lowers his arm."

func prompt() -> String:
	if hold_time>.0 or not steering or picked<0:return ""
	if not near:return "Move" if mode!="stone" or ready else "Guard"
	match mode:
		"lines","rear":return "Lead on" if convoy else "Call" if ready else "Wait"
		"stone":return "Lift" if not carry else "Advance"
	return "Throw" if ready else "Guard"

func draw(g) -> void:
	if throwing:return
	super.draw(g)
	if read_time>.0:return
	var prefix:=""
	if mode=="stone" and carry:prefix="Advance" if ready else "Stay low"
	if mode=="break" and near:prefix="Throw now" if ready else "Wait for the throw"
	if mode in ["lines","rear"] and near and not convoy:prefix="Call now" if ready else "Spears"
	if not prefix.is_empty():
		var p:=Vector2(g.size.x*.5,g.size.y*.747)
		g.draw_rect(Rect2(p-Vector2(135.,23.),Vector2(270.,46.)),Color("221b15cf"))
		g.text_ink(prefix,p+Vector2(.0,7.),22,g.GOLD if ready else g.CREAM,262.,true)
	var n:=5 if mode=="stone" else 3
	for i in n:g.diamond(Vector2(g.size.x*.5+(i-(n-1)*.5)*21.,g.size.y*.824),6.,g.GOLD if i<section else g.CREAM)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.section=section
	data.orders=orders
	data.carry=carry
	data.ready=ready
	data.throwing=throwing
	data.stops=stops

func in_play() -> bool:return throwing or super.in_play()
