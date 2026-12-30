extends "res://mithila/space/borrowed/rains.gd"

const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const GUARD=preload("res://mithila/space/borrowed/warband.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const NIGHT=preload("res://mithila/space/borrowed/night.gd")
const MARKS:=[Vector3(-2.61,.0,-1.743),Vector3(.36,.0,-3.641),Vector3(2.683,.0,-5.621),Vector3(-.618,.0,-8.591)]
const RESCUE:=[Vector3(-5.79,0,-3.81),Vector3(4.51,0,-2.17),Vector3(-1.471,0,-5.776)]
const HELP:=[Vector3(-2.04,.0,1.36),Vector3(-.751,.0,1.694),Vector3(1.244,.0,1.737)]
const UNITS:=["nila","hanuman","angada"]
const GATES:=["east","west","south"]
const FACING:=["west","north","east","south"]
const ORDER:=["West","North","East","South"]
const GAPS:=[.453,.764,.941,.608]
var safe_company:=-1
var army:=GUARD.new()
var kit:=SIGN.new()
var squad:=[]
var posts:=[]
var step:=0
var position_index:=0
var current:=Vector3.ZERO
var turn_time:=.0
var release_at:=0.
var cadence:=.0
var outgoing:=false
var move:=false
var free_path:=false
var mark:=0
var assigned:=[]
var through:=[]
var stir:=.0
var pebbles:=[]
var hero
var reply:=0.
var brace:=false
var latched:=false
var fail:=0
var planned:=[]
var known:=[]

var bindings: Array[Node3D]=[]

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	YARD.rampart(stage)
	if mode!="cover":YARD.camp(stage)
	known=w.chosen.get("viii_gates",[])
	match mode:
		"captains":
			gather("rama",Vector3(.0,.0,1.92))
			for i in 3:gather(UNITS[i],Vector3((i-1)*1.73,.0,.0))
			for i in 4:
				var x:float=(i-1.5)*3.597
				posts.append(YARD.standard(stage,base+Vector3(x,0,-4.72),FACING[i]))
			selection=1
		"cover":
			gather("lakshmana",Vector3.ZERO)
			hero=standing.lakshmana
			hero.rotation.y=PI
			current=base
			army.build(w,stage,Vector3(.0,.0,-30.611),7,3)
			var rocks:=G.new()
			for i in 4:
				var p:Vector3=base+MARKS[i]+Vector3.FORWARD*.67
				rocks.oval(p+Vector3.UP*.421,Vector3(1.263,.841,.574),Color("66574f"),8)
				rocks.oval(p+Vector3(.712,.111,.0),Vector3(.76,.469,.683),Color("90765c"),7)
				posts.append(YARD.standard(stage,p+Vector3(.911,.0,.0),FACING[i]))
			rocks.finish(stage)
			volley()
		"return":
			# Nila holds the east gate, Hanuman the west. An old save
			# without the escorted families keeps the original three lanes.
			safe_company=GATES.find(w.chosen.get("viii_clear",""))
			if safe_company>=0:
				actor="Vibhishana"
				words="The "+GATES[safe_company]+" road is still clear. Bring "+UNITS[safe_company].capitalize()+" through."
				reply=3.75
			gather("lakshmana",Vector3.ZERO)
			hero=standing.lakshmana
			hero.rotation.y=PI
			for i in 3:
				gather(UNITS[i],RESCUE[i])
				squad.append(standing[UNITS[i]])
			army.build(w,stage,Vector3(.0,.0,-32.19),7,3)
			selection=1
			current=base
		"watch","wind":
			gather("rama",Vector3(-.66,.0,.0))
			gather("lakshmana",Vector3(.73,.0,.084))
			for who in [standing.rama,standing.lakshmana]:
				who.rotation.y=.0
				var knot:=NIGHT.snake(stage)
				knot.position=who.position
				bindings.append(knot)
			for i in 4:
				var id:String=["angada","hanuman","nila","sugriva"][i]
				var a:=i*PI*.5
				var offset:=Vector3(sin(a),0,-cos(a))
				gather(id,offset*3.441)
				posts.append(YARD.standard(stage,base+offset*4.16,YARD.SIDE[i]))
				squad.append(standing[id])
			if mode=="watch":
				army.build(w,stage,Vector3(.0,.0,-30.),7,3)
				planned=[1,3,0,2] if w.chosen.get("viii_line","west")=="east" else [3,0,2,1]
			else:
				planned=[0,2,3,1,0]
				for i in 46:
					var p:=kit.bead(stage,Vector3.ZERO,Vector3(.111,.037,.253),"ba7e39" if i%2 else "67864c")
					pebbles.append(p)

func volley() -> void:
	cadence=.0
	outgoing=false
	release_at=1.816+.162*step
	free_path=false

func pose(dt:float,axis:Vector2) -> void:
	w.props.family.restore()
	turn_time=maxf(.0,turn_time-dt)
	stir=maxf(.0,stir-dt)
	reply=maxf(.0,reply-dt)
	if reply<=.0:words=""
	if mode!="cover":
		if axis.length()<.217:latched=false
		elif axis.length()>.43 and not latched:
			latched=true
			if mode in ["watch","wind"]:selection=wrapi(roundi(atan2(axis.x,-axis.y)/(PI*.5)),0,4)
			else:selection=wrapi(selection+(1 if axis.x>0. else -1),0,3 if mode=="return" else 4)
	match mode:
		"captains":deploy(dt)
		"cover":dash(dt,axis)
		"return":guide_unit(dt)
		"watch","wind":perimeter(dt)

func deploy(dt:float) -> void:
	var row:=mini(2,step)
	var aim:Vector3=posts[selection].position+Vector3.UP*1.137
	var chief=standing.rama
	var diff:Vector3=aim-chief.position
	chief.rotation.y=atan2(diff.x,diff.z)
	chief.acting("promise/Indicate" if move else chief.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",aim,true)
	for i in 3:
		var soldier=standing[UNITS[i]]
		var at:Vector3=posts[FACING.find(GATES[i])].position
		var active:=i<step or i==row and move
		var heading:Vector3=at-soldier.position if active else chief.position-soldier.position
		soldier.rotation.y=lerp_angle(soldier.rotation.y,atan2(heading.x,heading.z),1.-exp(-7.*dt))
		if active:soldier.position=soldier.position.move_toward(at,dt*4.016)
		soldier.play(elapsed,dt,"run" if active and heading.length()>.163 else "ready" if i==row else "idle",aim,.84)
		if active and i==row and heading.length()<.238:
			step+=1
			move=false
			if step==3:
				w.chosen.ix_posts=assigned.duplicate()
				finish()
				return
			selection=1
	frame(base+Vector3(.0,4.437,7.378),base+Vector3(.0,.971,-2.142),57.,dt)

func dash(dt:float,axis:Vector2) -> void:
	cadence+=dt
	var span:=release_at+1.79+minf(1.67,.312*fail)
	var event_time:=cadence-release_at
	if event_time>=.0 and not outgoing:
		outgoing=true
		for i in 7:
			var x:=(i-3)*1.496
			army.release_spear(i,base+Vector3(x,1.357,MARKS[step].z+1.782),.76+.073*(i%2))
		w.impact("shafts",-9.,.83)
	army.refresh(dt)
	for i in 7:army.power[i]=smoothstep(.0,release_at,cadence)
	free_path=event_time>.724 or cadence<.431 and "north" in known
	if cadence>span:volley()
	var to:Vector3=base+MARKS[step]
	if axis.y<-.54 and free_path and not move:
		move=true
	var previous:Vector3=hero.position
	if move:
		current=current.move_toward(to,dt*5.016)
		var delta:Vector3=current-previous
		hero.walk(delta/maxf(dt,.001),dt,Rect2(-13,-31,26,26),w.clock)
		if current.distance_to(to)<.061:
			hero.position=to
			current=to
			move=false
			step+=1
			if step>=4:
				w.chosen.ix_cover=fail
				finish()
				return
			volley()
	else:
		hero.rotation.y=lerp_angle(hero.rotation.y,PI,1.-exp(-6.*dt))
		hero.acting(hero.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",Vector3(.0,1.61,-30.),true)
		w.props.family.body(hero).lower(.82 if outgoing or stir>.0 else .581,.443,false,false)
	frame(current+Vector3(.0,2.924,4.912),current.lerp(to,.46)+Vector3(0,1.028,-2.681),52.,dt)

func guide_unit(dt:float) -> void:
	time_update(dt)
	var to:Vector3=squad[selection].position
	var angle:Vector3=to-hero.position
	hero.rotation.y=lerp_angle(hero.rotation.y,atan2(angle.x,angle.z),1.-exp(-7.111*dt))
	hero.acting("promise/Indicate" if move else hero.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",to+Vector3.UP,true)
	for i in 3:
		var unit=squad[i]
		var goal:Vector3=base+HELP[i]
		var go:bool=i in through or move and i==mark
		if go:
			unit.position=unit.position.move_toward(goal,dt*4.498)
			if i==mark and unit.position.distance_to(goal)<.1 and move:
				through.append(i)
				move=false
				if through.size()==3:
					w.chosen.ix_rescued=through.duplicate()
					finish()
					return
				for k in 3:
					if k not in through:
						selection=k
						break
		var look:Vector3=goal-unit.position
		unit.rotation.y=atan2(look.x,look.z) if go else .0
		unit.play(elapsed,dt,"run" if go and look.length()>.179 else "crouch" if not go else "idle",hero.position+Vector3.UP,.82)
	frame(base+Vector3(.0,6.91,8.482),base+Vector3(.0,.67,-2.316),61.,dt)

func time_update(dt:float) -> void:
	var wave:=fposmod(elapsed,5.824)
	var sector:=floori(wave/1.942)
	army.refresh(dt,.081)
	position_index=-1 if sector==safe_company else sector
	for i in 7:army.power[i]=.862 if i/3==position_index else .0
	free_path=position_index!=selection

func perimeter(dt:float) -> void:
	cadence+=dt
	var goal:int=planned[step]
	for j in 2:
		var man=standing.rama if j==0 else standing.lakshmana
		NIGHT.sway(bindings[j],elapsed+.82*j)
		man.acting(man.rest_clip,dt,elapsed,w.clock,{},.0,"loss",base+Vector3.UP*2.346,true)
		w.props.family.body(man).recline(1.,.0,.317,1.)
	var storm:=mode=="wind"
	var limit:=3.19 if storm else 4.729
	var rise:=clampf(cadence/limit,.0,1.)
	if storm:
		for i in pebbles.size():
			var t:=fposmod(elapsed*.741+i*.309,1.)
			var p:=Vector3(-5.764+11.52*t,.157+sin(PI*t)*(1.538+.78*cos(i)),5.4*sin(i*3.84))
			pebbles[i].position=base+p.rotated(Vector3.UP,goal*PI*.5)
			pebbles[i].rotation=Vector3(elapsed*6.19,i*.162,elapsed*3.291)
	else:army.refresh(dt,.13)
	for i in squad.size():
		var who=squad[i]
		var out:Vector3=DIR[i]
		var tighten:bool=i in through if not storm else i==goal and brace
		var radius:=1.713 if tighten else 3.14+1.564*rise if i==goal else 3.1
		who.position=who.position.move_toward(base+out*radius,dt*3.44)
		who.rotation.y=atan2(out.x,out.z)
		var mood:="crouch" if tighten else "stagger" if i==goal and rise>.53 else "guard"
		who.play(elapsed,dt,mood,who.position+out*4.+Vector3.UP,.866)
		posts[i].rotation.z=.061*sin(i+elapsed*5.)+(.361*rise if i==goal else .0)
	free_path=not storm or rise>.351
	if brace and turn_time<=.0:
		step+=1
		cadence=.0
		brace=false
		if step>=planned.size():
			w.chosen["ix_"+mode]=true
			finish()
			return
	elif cadence>limit and not brace:
		cadence=.397
		fail+=1
		if fail%2==0:selection=goal
		w.impact("wings" if storm else "drum",-15.,.912)
	frame(base+Vector3(.127,10.387,6.141),base+Vector3.UP*.306,53.,dt)

func decide() -> void:
	if move or brace:return
	match mode:
		"captains":
			if FACING[selection]==GATES[step]:
				assigned.append(FACING[selection])
				move=true
				w.impact("march",-14.,.97)
			else:
				actor="Rama"
				words=["Nila goes east to Prahasta.","Hanuman will guard the west.","Angada must take the southern gate."][step]
				reply=2.43
		"cover":
			if not free_path:
				stir=.621
				fail+=1
			else:move=true
		"return":
			if selection in through:return
			if not free_path:
				stir=.884
				return
			mark=selection
			move=true
			w.impact("march",-16.,1.414)
		"watch","wind":
			if selection!=planned[step] or not free_path:
				stir=.821
				return
			brace=true
			through.append(selection)
			turn_time=.456
			w.impact("wings" if mode=="wind" else "march",-15.,.86)

func point(p:Vector2) -> void:
	if mode in ["watch","wind"]:
		var offset:Vector2=p-w.size*.5
		if offset.length()>47.:selection=wrapi(roundi(atan2(offset.x,-offset.y)/(PI*.5)),0,4)
	elif mode!="cover":
		var n:=4 if mode=="captains" else 3
		selection=clampi(int(p.x/w.size.x*n),0,n-1)
	act()

func advice() -> String:
	match mode:
		"captains":return ["Post Nila opposite Prahasta at the east gate.","Place Hanuman on the western road.","Send Angada to the south."][mini(2,step)]
		"cover":return "Move to the next rock after the spears have passed."
		"return":return "Call a company when its road is free of spears."
		"watch":return "Call the sentry back from the shaking standard."
	return "Face the gust. Brace as the flag bends."

func prompt() -> String:
	if move or brace:return ""
	match mode:
		"captains":return "Send"
		"cover":return "Advance" if free_path else "Take cover"
		"return":return "Rally" if free_path else "Wait"
	return "Call back" if mode=="watch" else "Brace" if free_path else "Wait"

func command_rect(i:int) -> Rect2:
	var center:Vector2
	var span:=Vector2(166.,88. if w.touch else 54.)
	if mode in ["watch","wind"]:
		center=w.size*.5+Vector2(DIR[i].x*228.,DIR[i].z*143.)
		span=Vector2(132.,88. if w.touch else 50.)
	elif mode=="captains" or (mode=="return" and i<3):
		center=Vector2(w.size.x*(i+.5)/(4 if mode=="captains" else 3),w.size.y*.693)
	else:return Rect2()
	return Rect2(center-span*.5,span)

func draw(g) -> void:
	if not words.is_empty():g.speech(actor,words)
	var mid:Vector2=g.size*.5
	if mode in ["watch","wind"]:
		for i in 4:
			var at:=command_rect(i)
			var p:=at.get_center()
			var target:bool=i==planned[step]
			var c:Color=g.GOLD if selection==i else g.CREAM
			g.draw_rect(at,Color("854526ed") if target else Color("171512ce"))
			if selection==i:g.draw_rect(at,c,false,2.)
			g.text_ink(NAMES[i],p+Vector2(0,7),20,c,119.,true)
	elif mode=="cover":
		g.text_ink("Move" if free_path else "Stay low",mid+Vector2(0,171.),23,g.GOLD if free_path else g.CREAM,311.,true)
	else:
		var labels:Array=ORDER if mode=="captains" else ["Nila","Hanuman","Angada"]
		for i in labels.size():
			var tile:=command_rect(i)
			var p:=tile.get_center()
			var c:Color=g.GOLD if selection==i else g.CREAM
			var back:Color=Color("8c4932d7") if mode=="return" and i==position_index else Color("111917dc")
			if mode=="return" and i==safe_company:back=Color("195543dc")
			g.draw_rect(tile,back)
			g.text_ink(labels[i],p+Vector2(.0,7.),22,c,158.,true)
			if mode=="return" and i==safe_company and i not in through:
				g.text_ink("Clear road",p-Vector2(.0,tile.size.y*.5+9.),17,g.MINT,147.,true)
	var amount:int=through.size() if mode=="return" else step
	var maximum:int=3 if mode in ["captains","return"] else 5 if mode=="wind" else 4
	for i in maximum:g.diamond(Vector2(mid.x+(i-(maximum-1)*.5)*26.,g.size.y*.773),7.,g.GOLD if i<amount else Color("dfd8c6"))

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.step=step
	data.move=move
	data.path=free_path
	data.through=through
	data.heading=selection
	data.closing=position_index
	if mode in ["watch","wind"] and step<planned.size():data.gust=planned[step]

func in_play() -> bool:return move or cadence>.0 and elapsed<4.+(step+fail)*5.
