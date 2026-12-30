extends "res://mithila/space/borrowed/refuge.gd"

# Rama's promise includes all four attendants. Preparing a place for them
# is a duty, never a test of the strangers and never a vote on sanctuary.
const CAMP_RECT:=Rect2(-6.722,9.308,22.359,18.477)
const SHORE:=Vector3(-16.,.0,37.)
const OUTSIDE:=Rect2(-26.1,29.14,21.818,13.487)
const SEA_GREEN:=Color("1f7772")
const COPPER:=Color("b9693e")
const WHEAT:=Color("d8b66d")
const NEW_SHELTERS:=[Vector3(-6.,.0,-3.),Vector3(5.812,.0,-3.262)]
var state:=""
var who_moves
var place_at:=Vector3.ZERO
var walking_to:=Vector3.INF
var near:=false
var moving:=false
var clock:=.0
var shelter:=[]
var carried:Node3D
var lifted:=false
var gain:=.0
var filled:=.0
var water:Node3D
var tide:Node3D
var engaged:=false
var offer:=Vector3.ZERO
var turn_start:=.0
var front:=[]
var stores:=[]
var stop_at:=[]
var sentence_for:=.0

func setup() -> void:
	for member in w.view.actors.values():member.hide()
	for pad in w.view.shadow_planes.values():pad.hide()
	selection=1 if w.chosen.get("viii_voice","angada")=="hanuman" else 0
	if mode=="salt":
		gather("lakshmana",Vector3(-3.,.0,-2.817))
		gather("hanuman",Vector3(3.186,.0,-2.321))
		who_moves=standing.lakshmana
		vessel()
		enter("sea")
		return
	# Keep the open canopies in the clearing west of the two
	# permanent huts. The east lane passes through a roof otherwise.
	base.x-=3.863
	var receiving:=mode=="lodging"
	gather("pilot",Vector3(.0,.0,5.361 if receiving else -.612))
	visitor=standing.pilot
	attire.fit(visitor,"vibhishana")
	gather("hanuman",Vector3(-.386,.0,1.724))
	gather("rama",Vector3(-1.254,.0,-2.369))
	gather("lakshmana",Vector3(1.064,.0,-1.129))
	gather("nila",Vector3(-7.213,.0,1.539))
	gather("angada",Vector3(7.097,.0,1.614))
	figure_group()
	beacon.position=base+Vector3(-1.165,.0,4.847)
	for i in 2:
		shelter.append(open_house(base+NEW_SHELTERS[i],i))
		var p:=base+Vector3((i-.5)*4.126,.0,1.081)
		var cup:=kit.bowl(stage,p) if i==0 else standard(2)
		if i!=0:cup.position=p
		stores.append(cup)
		for j in 2:
			var mark:Vector3=base+NEW_SHELTERS[i]+Vector3((j-.5)*1.531,.0,-.286)
			stop_at.append(mark)
			# Both pairs keep their left-to-right order all the way to the tents.
			var lane:=(3.0845 if i==1 else -3.0845)+(j-.5)*1.247
			waiting[i*2+j].position=mark if not receiving else base+Vector3(lane,.0,5.493)
		if receiving:shelter[i].scale.y=.26
		else:cup.position=base+NEW_SHELTERS[i]+Vector3(.0,.0,1.121)
	if receiving:
		who_moves=standing.hanuman
		enter("decide")
	else:
		who_moves=standing.lakshmana
		carried=kit.bowl(stage,who_moves.position)
		BOWL.mount(carried,BOWL)
		carried.call("prepare",who_moves,visitor,kit)
		enter("present")

func open_house(p:Vector3,side_id:int) -> Node3D:
	var g:=G.new()
	for i in 2:
		for j in 2:
			var at:=Vector3((i-.5)*3.85,.0,(j-.5)*3.812)
			g.rod(at,at+Vector3.UP*2.177,.072,.047,COPPER,7)
	for i in 19:
		var a:=Vector3(-1.987+.214*i,2.148+.52*sin(i/19.*PI),-2.121)
		var b:=Vector3(a.x+.219,2.148+.52*sin((i+1)/19.*PI),-2.121)
		var offset:=Vector3.BACK*4.277
		var color:=WHEAT if i%7==0 else SEA_GREEN if side_id==1 else COPPER
		g.section(a,b,b+offset,a+offset,color,color.lightened(.191))
		g.section(a+offset,b+offset,b+offset-Vector3.UP*.133,a+offset-Vector3.UP*.187,color,WHEAT)
		var tag:=Vector3(a.x,.017,-1.51)
		g.section(tag,tag+Vector3.RIGHT*.217,tag+Vector3(.217,.0,2.894),tag+Vector3.BACK*2.894,WHEAT.darkened(.094),WHEAT)
	return g.finish(stage,p)

func vessel() -> void:
	var sea:=G.new()
	for i in 37:
		var p:=Vector3(-11.+i*.628,.0,.107*sin(i*2.146))
		var q:=Vector3(-11.+(i+1)*.628,.0,.107*sin((i+1)*2.146))
		sea.section(p,q,q+Vector3.BACK*6.,p+Vector3.BACK*6.,Color("68a7a4"),Color("305e67"))
		sea.oval(p,Vector3(.414,.051,.168),Color("e3ede1"),5)
	tide=sea.finish(stage,SHORE+Vector3(.0,.037,3.728))
	carried=kit.bowl(stage,SHORE+Vector3(1.14,.08,-.873),false)
	water=kit.bead(carried,Vector3.UP*.013,Vector3(.35,.021,.353),"b9c6b8")

func say(who:String,line:String,sec:=3.873) -> void:
	actor=who
	words=line
	sentence_for=w.director.audio.event_line(who,line,sec)

func enter(next:String) -> void:
	state=next
	clock=.0
	moving=false
	near=false
	walking_to=Vector3.INF
	engaged=false
	gain=.0
	cut=next in ["decide","raise","present","bowl","honour","weigh","speak"]
	match state:
		"decide":say("Hanuman","Four friends came with him. Rama’s word shelters them too.")
		"take":place_at=stores[selection].position+Vector3.BACK*.683
		"deliver":place_at=base+NEW_SHELTERS[selection]+Vector3.BACK*1.79
		"raise":
			stores[selection].position=place_at-Vector3.BACK*.667
		"invite":place_at=waiting[selection*2+(1-selection)].position+Vector3.FORWARD*1.087
		"guide":
			for i in 2:front.append(waiting[selection*2+i].position)
			say("Hanuman","Walk beside me. There is a place for each of you.")
		"sea":place_at=carried.position+Vector3.FORWARD*.756
		"shore":place_at=SHORE+Vector3(-2.5 if selection==0 else 2.5,.0,2.842)
		"bowl":
			say("Hanuman","The next wave will reach your hands.")
			who_moves.rotation.y=.0
		"return":place_at=SHORE+Vector3(.0,.0,-3.622)
		"present":
			place_at=visitor.position+Vector3(.647,.0,.812)
			say("Rama","You have entrusted us with your companions. Take this place beside us, Vibhishana.")
		"honour":captured_start()
		"weigh":
			selection=1 if w.chosen.get("vii_landing",0)==1 else 0
			say("Vibhishana","You saw our houses from above. Shall we speak first of the families, or of the gates?")
		"speak":
			var sheltered:bool=w.chosen.get("vii_residents",[]).size()>0
			if selection==0:
				if sheltered:say("Vibhishana","The neighbours you led across the awnings are safe in our court. I will show you the way past those homes.",5.239)
				else:say("Vibhishana","The homes below the western watch share a water stair. Keep it open for the families.",4.839)
			else:
				var gate:="copper roofs" if w.chosen.get("vii_landing",0)==1 else "dyer’s walk"
				say("Vibhishana","From the "+gate+" you saw the outer guard. Come to me at our next camp. I can tell you how they change watch.",5.273)

func captured_start() -> void:
	offer=who_moves.position
	turn_start=who_moves.rotation.y

func pose(dt:float,axis:Vector2) -> void:
	hands.restore()
	if mode=="answer":w.props.family.restore()
	clock+=dt
	sentence_for-=dt
	if sentence_for<=.0:words=""
	if mode=="lodging":make_room(dt,axis)
	elif mode=="salt":wave(dt,axis)
	else:welcome(dt,axis)
	if end_of_story:return
	for i in waiting.size():
		var marching:=state=="guide" and (i>>1)==selection
		var aim:Vector3=who_moves.position+Vector3.UP*1.44
		if marching:aim=stop_at[i]+Vector3(.0,1.44,-.48)
		poise(i,dt,aim,marching)
	for id in standing:
		var body=standing[id]
		if body==who_moves:continue
		var target:Vector3=who_moves.position+Vector3.UP*1.277
		var delta:Vector3=target-body.position
		body.rotation.y=lerp_angle(body.rotation.y,atan2(delta.x,delta.z),1.-exp(-4.42*dt))
		if id in kin:body.play(elapsed,dt,"idle",target)
		else:
			var clip:String="promise/Answer" if words!="" and ((id=="pilot" and actor=="Vibhishana") or (id=="rama" and actor=="Rama")) else body.rest_clip
			body.acting(clip,dt,clock,w.clock,{},.0,"warm",target,true)
			if mode=="answer" and id=="pilot" and state=="honour":
				var bow:=smoothstep(.51,1.43,clock)*(1.-smoothstep(2.17,3.14,clock))
				w.props.family.body(visitor).lower(.694*bow,.38,true,false)
			w.view.sync_shadow(id)
	if lifted:
		carried.position=who_moves.to_global(Vector3(.0,1.053,.413))
		if state=="deliver" and selection==1:
			carried.position=who_moves.to_global(Vector3(.373,.046,.293))
			hands.touch(who_moves,true,carried.position+Vector3.UP*1.091,Vector3.UP,Vector3.FORWARD,.971,.463)
		else:hands.carry(who_moves,carried.position+Vector3.UP*.069,.184,.981,.136)
	look(dt)


func choose_side(axis:Vector2) -> void:
	if absf(axis.x)>.156:selection=0 if axis.x<.0 else 1

func walk_to(dt:float,axis:Vector2,pace:=3.67) -> void:
	var direction:=-1. if mode=="salt" else 1.
	var drive:=Vector3(axis.x,.0,axis.y)*direction
	if drive.length()>.171:walking_to=Vector3.INF
	elif walking_to.is_finite():drive=(walking_to-who_moves.position)*1.916
	var use:=drive.limit_length(1.)*pace
	if mode=="lodging":
		var p:Vector3=who_moves.position
		var q:=p+use*dt
		q.x=clampf(q.x,CAMP_RECT.position.x,CAMP_RECT.end.x)
		q.z=clampf(q.z,CAMP_RECT.position.y,CAMP_RECT.end.y)
		if use.length()>.072:who_moves.face_direction(use,dt,9.3)
		who_moves.position=q
		who_moves.play(elapsed,dt,"run" if use.length()>.131 else "idle",place_at,pace/5.123)
	else:
		who_moves.walk(use,dt,OUTSIDE if mode=="salt" else CAMP_RECT,elapsed)
		w.view.sync_shadow("lakshmana")
	near=who_moves.position.distance_to(place_at)<.876
	moving=use.length()>.153

func make_room(dt:float,axis:Vector2) -> void:
	if state=="decide":
		choose_side(axis)
		who_moves.face_direction(stores[selection].position-who_moves.position,dt,6.441)
		who_moves.play(elapsed,dt,"talk",stores[selection].position)
	elif state=="raise":
		var pull:=1. if engaged else maxf(.0,-axis.y)
		gain=minf(1.,gain+pull*dt*.724)
		var part=shelter[selection]
		part.scale.y=lerpf(.26,1.,smoothstep(.0,1.,gain))
		who_moves.play(elapsed,dt,"guard",place_at+Vector3.UP*2.)
		if gain>=1.:enter("invite")
	elif state=="guide":
		var u:=smoothstep(.0,4.44,clock)
		for j in 2:
			var p:Vector3=front[j]
			var to:Vector3=stop_at[selection*2+j]
			var body=waiting[selection*2+j]
			body.position=p.lerp(to,u)+Vector3.UP*.041*absf(sin(9.*PI*u))
		# Lead from the inner lane, leaving the way back to the stores open.
		var inner:=1-selection
		who_moves.position=front[inner].lerp(stop_at[selection*2+inner],u)+Vector3(.0,.0,-1.087)
		who_moves.face_direction(Vector3.FORWARD,dt,6.147)
		who_moves.play(elapsed,dt,"run" if u<.941 else "idle",place_at,.558)
		if u>=1.:
			gathered.append(selection)
			front.clear()
			if gathered.size()==2:
				w.chosen.viii_guest_first="water" if gathered[0]==0 else "standard"
				w.chosen.viii_camp_complete=true
				finish()
			else:
				selection=1-selection
				enter("take")
	else:walk_to(dt,axis)

func wave(dt:float,axis:Vector2) -> void:
	var phase:=.5+.5*sin(elapsed*1.497)
	tide.position.z=SHORE.z+3.759-1.241*phase
	if state=="bowl":
		who_moves.acting(who_moves.rest_clip,dt,clock,w.clock,{},.0,"tender",SHORE,true)
		w.view.sync_shadow("lakshmana")
		var pull:=1. if engaged else maxf(.0,axis.y)
		gain=minf(1.,gain+pull*dt*1.111)
		carried.position=who_moves.position+Vector3(.0,1.159-gain*.834,.56)
		hands.carry(who_moves,carried.position+Vector3.UP*.047,.181,.951,.127)
		if gain>.81 and phase>.39:filled=minf(1.,filled+dt*.916)
		if filled>=1.:
			lifted=true
			enter("return")
	else:walk_to(dt,axis,2.186 if lifted else 3.416)
	water.visible=filled>.02
	water.position.y=.074+.051*filled

func welcome(dt:float,axis:Vector2) -> void:
	if state=="present":
		walk_to(dt,axis,1.697)
		hands.carry(who_moves,who_moves.to_global(Vector3(.0,1.112,.367)),.187,1.,.31)
		return
	# The player can arrive from either side of the approach mark.
	# Turn with the bowl before lifting it and keep it in both hands
	# as Vibhishana speaks, including while the choice is open.
	var mark:Vector3=visitor.position+Vector3(.873,.0,.409)
	var turn:=smoothstep(.0,.624,clock) if state=="honour" else 1.
	var forward:Vector3=(visitor.position-mark).normalized()
	who_moves.position=offer.lerp(mark,turn)
	who_moves.rotation.y=lerp_angle(turn_start,atan2(forward.x,forward.z),turn)
	who_moves.acting(who_moves.rest_clip,dt,clock,w.clock,{},.0,"warm",visitor.eye_position(),true)
	w.view.sync_shadow("lakshmana")
	var lift:=.0
	var tip:=.0
	if state=="honour":
		lift=smoothstep(.48,1.497,clock)*(1.-smoothstep(2.244,3.238,clock))
		tip=smoothstep(1.427,1.87,clock)*(1.-smoothstep(2.074,2.497,clock))
		if clock>=3.238:enter("weigh")
	elif state=="weigh":choose_side(axis)
	var grip:Vector3=who_moves.to_global(Vector3(.0,1.112+.58*lift,.367+.054*lift))
	hands.carry(who_moves,hands.balance(who_moves,grip,.187),.187,1.,.31)
	carried.set("tilt",.433*tip)
	carried.set("elapsed",clock)

func look(dt:float) -> void:
	var at:Vector3=who_moves.position
	var away:=1. if mode!="salt" else -1.
	var eye:=at+Vector3(.0,4.517,5.537*away)
	var aim:=at+Vector3.UP*.853
	if state=="decide":
		eye=base+Vector3(.0,7.413,8.741)
		aim=base+Vector3.UP
	if state in ["raise","guide"]:
		var inside:=1. if selection==0 else -1.
		eye+=Vector3(1.739*inside,.0,.0)
		var shelter_at:Vector3=base+NEW_SHELTERS[selection]
		aim=at.lerp(shelter_at,.364)+Vector3.UP*.862
		if state=="guide":
			# Duck below the awning as the last pair enters.
			var near_door:=1.-smoothstep(2.9,6.718,at.z-shelter_at.z)
			eye=eye.lerp(shelter_at+Vector3(1.341*inside,1.826,4.693),near_door)
			aim=aim.lerp(shelter_at+Vector3.UP*.973,near_door)
	if state=="bowl":eye=at+Vector3(-1.953,1.866,-2.334)
	if state in ["honour","weigh","speak"]:
		var mid:Vector3=at.lerp(visitor.position,.57)
		eye=mid+Vector3(-.632,1.691,1.522)
		aim=mid+Vector3.UP*1.384
	frame(eye,aim,51.,dt)

func decide() -> void:
	match state:
		"decide":enter("take")
		"take","deliver","invite","sea","shore","return","present":
			if not near:
				walking_to=place_at
				return
			match state:
				"take":
					carried=stores[selection]
					lifted=true
					enter("deliver")
				"deliver":
					lifted=false
					enter("raise")
				"invite":enter("guide")
				"sea":
					lifted=true
					enter("shore")
				"shore":
					lifted=false
					enter("bowl")
				"return":
					w.chosen.viii_seawater=true
					finish()
				"present":enter("honour")
		"raise","bowl":engaged=true
		"weigh":
			w.chosen.viii_brief="families" if selection==0 else "guards"
			enter("speak")
		"speak":
			w.chosen.viii_consecrated=true
			finish()

func point(p:Vector2) -> void:
	if state in ["weigh","decide"]:selection=0 if p.x<w.size.x*.5 else 1
	act()

func prompt() -> String:
	match state:
		"decide":return "Water first" if selection==0 else "Flag first"
		"take":return "Take" if near else "Go over"
		"deliver":return "Set down" if near else "Carry"
		"raise":return "" if engaged else "Raise"
		"invite":return "Welcome" if near else "Go over"
		"sea":return "Take bowl" if near else "Find bowl"
		"shore":return "Dip bowl" if near else "Approach"
		"bowl":return "" if engaged else "Lower"
		"return":return "To camp" if near else "Walk back"
		"present":return "Offer" if near else "Bring water"
		"weigh":return "Households" if selection==0 else "Gate watch"
		"speak":return "Go on"
	return ""

func advice() -> String:
	match state:
		"decide":return "Prepare shelter for all four companions."
		"take":return "Fetch water for the left awning." if selection==0 else "Fetch the flag for the right awning."
		"deliver":return "Take the supplies to the camp."
		"raise":return "Push up to raise the shelter."
		"invite":return "Go back for the two companions."
		"sea":return "Find a bowl for the consecration."
		"shore":return "Take the bowl to the sea."
		"bowl":return "Lower the bowl into the next wave."
		"return":return "Carry the water up the shore."
		"present":return "Approach Vibhishana as Lakshmana."
		"weigh":return "What should Vibhishana tell Hanuman about first?"
	return ""

func draw(g) -> void:
	if words!="":g.speech(actor,words)
	if state in ["decide","weigh"]:
		var labels:=["Water","Flag"] if state=="decide" else ["Households","Gate watch"]
		for j in 2:
			var p:=Vector2(g.size.x*.5+317.*(j-.5),g.size.y*.589)
			g.strip(Rect2(p-Vector2(145.,43.),Vector2(290.,86.)))
			g.text_ink(labels[j],p+Vector2.DOWN*7.,21,g.GOLD if selection==j else g.CREAM,273.,true)
	elif state in ["take","deliver","invite","sea","shore","return","present"]:
		var at:Vector2=g.projected(place_at+Vector3.UP*.253)
		g.diamond(at.clamp(Vector2(75.,134.),g.size-Vector2(75.,154.)),14.,g.GOLD)
	elif state in ["raise","bowl"]:
		g.draw_rect(Rect2(32.,133.,238.,10.),g.INK)
		g.draw_rect(Rect2(32.,133.,238.*(filled if state=="bowl" else gain),10.),g.GOLD)

func in_play() -> bool:return moving or state in ["raise","guide","bowl"]

func sample(data:Dictionary) -> void:
	var d:Vector3=place_at-who_moves.position
	if mode=="salt":d=-d
	data.state=state
	data.camp={"choice":selection,"next":[d.x,d.z],"near":near,"received":gathered,"water":filled}
