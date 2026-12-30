extends "res://mithila/space/borrowed/message.gd"

# Play the same grove twice. Angada looks up for the combs and down for
# friends. Dadhimukha sees the damage they left behind on his way to court.
const PAIR:=["nila","mainda"]
const SAFE:=Rect2(-43.2,22.1,27.17,19.18)
var state:=""
var hero
var picking:=0
var party:=[]
var branch:=[]
var stacks:=[]
var witness:=[]
var pair_age:=.0
var current_pos:=Vector3.ZERO
var approach:=Vector3.INF
var goal:=Vector3.ZERO
var reached:=false
var travel:=false
var taken:=[]
var spilled:=[]
var dropped:=Vector3.ZERO
var fall_velocity:=Vector3.ZERO
var pan:=.0
var assist:=.0
var gap_to:=.0
var speech:=.0
var inspected:=[]
var dry_patch:=0
var active_index:=0
var first:=""

func setup() -> void:
	for actor in w.view.actors.values():actor.hide()
	for pad in w.view.shadow_planes.values():pad.hide()
	grove()
	first=w.chosen.get("vii_watcher","nila")
	if mode=="orchard":
		gather("angada",START-base)
		hero=standing.angada
		for i in 2:
			var side_x:=1. if i else -1.
			var point:=START+ahead*(4.26+7.08*i)+side*side_x*2.212
			var friend:=START+ahead*(6.327+5.617*i)-side*side_x*2.342
			gather(PAIR[i],friend-base)
			party.append(standing[PAIR[i]])
			var top:=point+Vector3.UP*3.231
			var g:=G.new()
			var end:=top+side*side_x*2.046
			g.rod(end,top,.157,.056,Color("643b1d"),7)
			g.rod(end-Vector3.UP*3.28,end,.224,.147,Color("643b1d"),7)
			for j in 9:
				var q:=top+Vector3(.387*cos(j*2.36),.451+.116*cos(j*1.721),.531*sin(j*2.36))
				g.oval(q,Vector3(.71,.271,.524),Color("58683a"),6,j*.116)
			g.finish(stage)
			branch.append(top)
			var item=honeycomb()
			item.position=top
			item.rotation.x=1.197
			item.scale=Vector3.ONE*1.462
			stacks.append(item)
		picking=0 if first=="nila" else 1
		enter("order")
	else:
		gather("dadhimukha",FINISH-base)
		hero=standing.dadhimukha
		gather("angada",START-base)
		gather("hanuman",START+Vector3(1.714,.0,.731)-base)
		var opened:Array=w.chosen.get("vii_honey",[])
		dry_patch=0 if opened.is_empty() or opened[0]=="nila" else 2
		for i in 3:
			var p:=START+ahead*(12.217-4.811*i)+side*(1.827 if i==1 else -1.314)
			var rack:=G.new()
			rack.rod(p+Vector3(-.38,.067,-.436),p+Vector3(.288,.067,.571),.051,.037,Color("7c5834"),6)
			for j in 7:
				var q:=p+Vector3(.463*sin(j*2.57),.051,.413*cos(j*2.57))
				rack.oval(q,Vector3(.142,.051,.101),Color("7c8d36") if i==dry_patch else Color("847145"),5,.314*j)
			rack.finish(stage)
			var item=honeycomb()
			item.rotation.x=1.327
			item.position=p+Vector3.UP*.106
			item.scale=Vector3.ONE*(1.117 if i==dry_patch else .831)
			if i==dry_patch:
				var drip:=G.new()
				for j in 5:
					var q:=Vector3(.164*cos(j*1.531),.21-.044*j,.211*sin(j*1.531))
					drip.oval(q,Vector3(.026,.078,.043),Color("ffc244"),5,.61)
				drip.finish(item)
			witness.append(item)
		enter("witness")

func speak(who:String,line:String,duration_sec:=2.541) -> void:
	actor=who
	words=line
	speech=w.director.audio.event_line(who,line,duration_sec)

func enter(next:String) -> void:
	state=next
	pair_age=.0
	cut=next in ["order","below","sample","caught","tell","leave"]
	reached=false
	travel=false
	approach=Vector3.INF
	assist=.0
	match state:
		"order":
			if taken.is_empty():speak("Angada","You two were first to see Hanuman. Take the first honey.",2.91)
		"approach":goal=branch[picking]-Vector3.UP*3.231-ahead*.729
		"below":
			hero.position=goal
			hero.face_direction(ahead,1.,8.412)
			pan=.0
		"fall":
			var wind:=sin(elapsed*1.814)
			current_pos=stacks[picking].position
			fall_velocity=side*wind*1.383+Vector3.UP*.699
			dropped=current_pos
			travel=true
		"fallen":
			goal=dropped
			goal.y=.0
			spilled.append(PAIR[picking])
			speak(PAIR[picking].capitalize(),"It landed among the leaves. Pick it up before the bees come back.",2.782)
		"caught":
			goal=party[picking].position-ahead*.743
			speak("Angada","Come here, "+PAIR[picking].capitalize()+"!",1.717)
		"share":travel=true
		"witness":speak("Dadhimukha","I’ll show Sugriva what they did. Where did they start?",2.539)
		"sample":travel=false
		"leave":
			goal=START+ahead*1.829
			speak("Dadhimukha","This one is still dripping. His own bees followed them out.",3.011)

func move(dt:float,axis:Vector2,walking_speed:=3.641) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.147:approach=Vector3.INF
	elif approach.is_finite():wish=((approach-hero.position)*1.957).limit_length(1.)
	var p:Vector3=hero.position
	var q:=p+wish*dt*walking_speed
	q.x=clampf(q.x,SAFE.position.x,SAFE.end.x)
	q.z=clampf(q.z,SAFE.position.y,SAFE.end.y)
	if mode=="orchard":
		for friend in party:
			var away:Vector3=q-friend.position
			var room:=.841 if state=="caught" and friend==party[picking] else 1.168
			if away.length()>=room:continue
			if approach.is_finite():
				var step:=Vector3(away.z,.0,-away.x).normalized()
				if step.dot(approach-q)<.0:step=-step
				away+=step*dt*walking_speed
			q=friend.position+away.normalized()*room
	travel=p.distance_to(q)>.006
	if travel:hero.face_direction(q-p,dt,7.86)
	hero.position=q
	hero.play(elapsed,dt,"run" if travel else "idle",goal+Vector3.UP,walking_speed/4.952)
	gap_to=goal.distance_to(q)
	reached=gap_to<.933

func pose(dt:float,axis:Vector2) -> void:
	pair_age+=dt
	speech-=dt
	if speech<=.0:words=""
	hands.restore()
	if mode=="orchard":orchard(dt,axis)
	else:aftermath(dt,axis)
	if end_of_story:return
	var p:Vector3=hero.position
	var eye:=p+Vector3(.0,4.691,5.599)
	var target:=p+Vector3.UP*.732
	if state in ["fall","below"]:
		var mark:Vector3=branch[picking]
		eye=mark-ahead*5.862-Vector3.UP*.483
		target=mark-Vector3.UP*1.363
	elif state=="sample":
		var centre:Vector3=witness[active_index].position
		eye=centre+Vector3(.751,.698,1.137)
		target=centre
	elif state=="order":
		eye=START+ahead*4.271+Vector3(.0,8.892,7.173)
		target=START+ahead*6.21+Vector3.UP*.773
	elif state=="share":
		eye=p+Vector3(2.627,2.321,2.217)
		target=p.lerp(party[picking].position,.512)+Vector3.UP
	frame(eye,target,54.,dt)

func orchard(dt:float,axis:Vector2) -> void:
	for i in 2:
		var friend=party[i]
		friend.face_direction(hero.position-friend.position,dt,3.837)
		friend.play(elapsed,dt,"bow" if PAIR[i] in taken else "idle",hero.eye_position(),.541)
		if PAIR[i] not in taken and (i!=picking or state in ["order","below","approach"]):
			stacks[i].position=branch[i]+side*sin(elapsed*1.814)*1.317
			stacks[i].rotation.z=.412*sin(elapsed*1.814)
	match state:
		"order":
			if absf(axis.x)>.265:picking=0 if axis.x<.0 else 1
			hero.face_direction(branch[picking]-hero.position,dt,4.241)
			hero.play(elapsed,dt,"talk",branch[picking])
		"approach","fallen":move(dt,axis)
		"below","fall":
			if absf(axis.x)>.1:pan=clampf(pan+axis.x*dt*4.164,-2.216,2.216)
			elif assist>.0:
				assist-=dt
				var steer:float=side.dot(stacks[picking].position-branch[picking])
				pan=move_toward(pan,steer,dt*4.37)
			hero.position=goal+side*pan
			hero.play(elapsed,dt,"ready",stacks[picking].position)
			var spot:Vector3=hero.position+Vector3.UP*1.371+ahead*.729
			for hand in [false,true]:hands.touch(hero,hand,spot+side*(.229 if hand else -.229),Vector3.UP,ahead,.996,.52)
			if state=="fall":
				dropped+=dt*fall_velocity+Vector3.DOWN*(4.905*dt*dt)
				fall_velocity.y-=9.81*dt
				stacks[picking].position=dropped
				if dropped.y<=spot.y and dropped.distance_to(spot)<.798:enter("caught")
				elif dropped.y<.128:
					dropped.y=.128
					stacks[picking].position=dropped
					w.foley.play("leaves",-15.)
					enter("fallen")
		"caught","share":
			var other=party[picking]
			if state=="caught":move(dt,axis,2.773)
			var a:Vector3=hero.to_global(Vector3(.0,1.058,.464))
			var b:Vector3=other.to_global(Vector3(.0,1.043,.402))
			var u:=smoothstep(.0,.837,pair_age) if state=="share" else .0
			var pos:=a.lerp(b,u)
			stacks[picking].position=pos
			hands.carry(hero,pos,.16,1.-u,.109)
			hands.touch(other,true,pos-Vector3.UP*.104,Vector3.UP,Vector3.BACK,u,.617)
			if u>=1.:
				taken.append(PAIR[picking])
				if taken.size()==2:
					w.chosen.vii_honey=taken.duplicate()
					w.chosen.vii_fallen_comb=spilled.duplicate()
					finish()
				else:
					picking=1-picking
					enter("approach")

func aftermath(dt:float,axis:Vector2) -> void:
	for role in ["hanuman","angada"]:
		var member=standing[role]
		member.play(elapsed,dt,"idle",hero.eye_position())
	match state:
		"witness":
			var best:=INF
			for i in 3:
				if i in inspected:continue
				var d:float=hero.position.distance_to(witness[i].position)
				if d<best:
					best=d
					active_index=i
			goal=witness[active_index].position
			move(dt,axis)
		"sample":
			hero.play(elapsed,dt,"crouch",goal)
		"leave":
			move(dt,axis)
			carry_comb()

func carry_comb() -> void:
	# A running stride sends alternate shoulders forward. Fit to the
	# two shoulders so that neither elbow crosses behind the chest.
	var rig:Skeleton3D=hero.rig
	var l:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("upperarm_l")).origin)
	var r:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("upperarm_r")).origin)
	var side:Vector3=hero.global_basis.x.normalized().slerp(r.direction_to(l),.52)
	var front:=side.cross(Vector3.UP).normalized()
	var up:=front.cross(side).normalized()
	var at:Vector3=(l+r)*.5+front*.416-up*.189
	var item:Node3D=witness[dry_patch]
	item.global_transform=Transform3D(Basis(side,up,front)*Basis(Vector3.RIGHT,1.327),at).scaled_local(Vector3.ONE*1.117)
	for s:float in [-1.,1.]:
		var pole:=side*s*.933-Vector3.UP*.77-front*.24
		hands.slot(hero,s>0.).target(at+side*s*.172,-side*s+up*.26,front+up*.19,1.,.187,pole)

func decide() -> void:
	match state:
		"order":enter("approach")
		"approach","fallen","caught":
			if not reached:approach=goal
			else:
				if state=="approach":enter("below")
				elif state=="fallen":enter("caught")
				else:enter("share")
		"below":enter("fall")
		"fall":assist=.667
		"witness":
			if reached:enter("sample")
			else:approach=goal
		"sample":
			if active_index==dry_patch:enter("leave")
			else:
				inspected.append(active_index)
				enter("witness")
				speak("Dadhimukha","This one is empty. I’ll look under another tree.",1.961)
		"leave":
			if reached:
				w.chosen.vii_honey_witness=PAIR[0 if dry_patch==0 else 1]
				finish()
			else:approach=goal

func point(p:Vector2) -> void:
	if state=="order":picking=0 if p.x<w.size.x*.5 else 1
	if state=="below":pan=clampf((p.x-w.size.x*.5)*6./w.size.y,-2.216,2.216)
	act()

func advice() -> String:
	match state:
		"order":return "Serve Nila first, or Mainda."
		"approach":return "Get below the swaying branch."
		"below","fall":return "Move left or right. Catch the comb as it drops."
		"fallen":return "Pick up the honey among the leaves."
		"caught":return "Bring the comb to "+PAIR[picking].capitalize()+"."
		"share":return "Share the honey."
		"witness":return "Find a freshly broken comb among the leaves."
		"sample":return "Fresh honey is still dripping." if active_index==dry_patch else "An old comb, empty and dry."
		"leave":return "Carry the comb to the path to Sugriva."
	return ""

func prompt() -> String:
	match state:
		"order":return PAIR[picking].capitalize()
		"approach":return "Reach up" if reached else "Go over"
		"below":return "Shake"
		"fall":return "Reach"
		"fallen":return "Pick up" if reached else "Go over"
		"caught":return "Share" if reached else "Bring honey"
		"witness":return "Inspect" if reached else "Look closer"
		"sample":return "Take comb" if active_index==dry_patch else "Keep looking"
		"leave":return "Report" if reached else "Go on"
	return ""

func in_play() -> bool:return travel

func draw(g) -> void:
	if words!="":g.speech(actor,words)
	if state in ["approach","fallen","caught","witness","leave"]:g.diamond(g.projected(goal+Vector3.UP*.177),14.,g.GOLD)
	if state in ["below","fall"]:g.draw_arc(g.projected(stacks[picking].position),24.,.0,TAU,41,g.GOLD,2.73,true)
	if state=="order":
		for i in 2:
			g.text_ink(PAIR[i].capitalize(),g.projected(party[i].eye_position())+Vector2.UP*32.,20,g.GOLD if i==picking else g.CREAM,181.,true,true)

func sample(data:Dictionary) -> void:
	data.state=state
	data.fruit={"picked":taken,"branch":picking,"near":reached,"checked":inspected,"spot":active_index,"comb":dry_patch}
