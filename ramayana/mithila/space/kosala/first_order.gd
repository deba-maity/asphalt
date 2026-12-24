extends RefCounted
# Bharata's first order. Listen at both workshops, put the order into
# a neighbour's hands and carry it out at the river. The choice of road
# or boat remains independent of how the street receives the milk.
const G=preload("res://mithila/space/dandaka/carving.gd")
const HELPERS:=["dyer","miller"]
const LABOUR:=["Dyer","Miller"]
const PLANS:=["shade","rounds"]
const VOICES:=[
	"I have cloth enough to shade the steps. We could serve everyone there.",
	"My sons know every door here. We can carry the milk to the houses."
]
const OFFERS:=["Raise a shade","Send porters"]
const COUNTER:=Vector2(.0,1.582)
const MARKS:=[Vector2(-3.174,2.017),Vector2(3.174,2.017)]
const HOMES:=[Vector2(-3.719,2.152),Vector2(4.166,2.152)]
const STAFF:=Color("6d3a20")
const HEMP:=Color("ecd5aa")
const CLOTH:=Color("2b586d")
const DYE:=Color("953b30")
var w
var v
var root:Node3D
var origin:Vector3
var actors:Dictionary
var present:Dictionary={}
var state:=""
var mode:=""
var plan:=""
var heard:Array=[]
var served:Array=[]
var at:=Vector2.ZERO
var angle:=PI
var active:=-1
var age:=.0
var time:=.0
var recovered:=false
var tilt:=.0
var sway:=.0
var velocity:=Vector2.ZERO
var pouring:=false
var level:=.0
var rack:Node3D
var jug:Node3D
var shade:Node3D
var parcel:Node3D
var vessels:Array[Node3D]=[]
var fullness:MeshInstance3D
var jet:MeshInstance3D
var bowl:MeshInstance3D
var load_contact:=.0
var done:=false

func begin(journey,task:String) -> void:
	w=journey
	v=w.props.village
	actors=w.view.actors
	mode=task
	var office:bool=mode=="witness"
	var saved:Dictionary=w.chosen.get("issued",{})
	origin=v.BENCH if office else v.STEPS
	heard=saved.get("heard",[]).duplicate()
	served=saved.get("served",[]).duplicate()
	plan=saved.get("plan",w.chosen.get("petition",""))
	active=PLANS.find(plan)
	at=Vector2(float(saved.get("x",0))*.001,float(saved.get("z",3350))*.001)
	root=w.props.bundle(w.props.root,origin)
	w.view.has_shown=false
	w.hero.stop()
	for id in actors:
		w.acting.showing(id,id=="bharata")
	var stalls:=MARKS if office else HOMES
	for i in 2:
		var offset:Vector2=stalls[i]
		if not office and plan=="shade":offset=MARKS[i]
		guest(HELPERS[i],offset+Vector2(.0,-1.049))
	guest("dipika",Vector2(-1.273,.846))
	guest("shatrughna",Vector2(1.156,.917) if office else Vector2(2.405,.516))
	if office:
		parcel=w.props.bundle(root,Vector3.ZERO)
		if plan!="":take_token()
		elif heard.size()==2:enter("order")
		else:enter("hear")
	else:
		# Also rebuild the berth on a direct resumption without replaying
		# the old loading shot, crossing or the first hand-delivered bowl.
		var by:String=w.chosen.supply
		if by=="wagon":
			v.cart.position=Vector3(-36.,.0,-34.)
			v.cart.rotation.y=-3.041
		else:
			v.boat.position=Vector3(-36.,-.143,-54.)
			v.boat.rotation.y=-.062
		v.unload(by)
		if plan=="shade":canopy()
		build_service()
		enter("fetch" if served.size()<2 else "reserve")
		for i in 2:
			if served.has(i):vessels[i].show()
		sync_bed()
	frame(.0,Vector2.ZERO,true)
	if saved.is_empty():save()

func remain(journey) -> void:
	# Recreate the empty carrying frame, two deliveries and one reserved
	# jar beside the same steps after returning to a report checkpoint.
	w=journey
	v=w.props.village
	origin=v.STEPS
	plan=w.chosen.petition
	root=w.props.bundle(w.props.root,origin)
	if plan=="shade":canopy()
	benches()
	for vessel in vessels:vessel.show()
	for i in v.jars.size():v.jars[i].visible=i==5

func guest(id:String,where:Vector2) -> void:
	if not actors.has(id):return
	w.acting.showing(id,true)
	present[id]=where
	actors[id].position=origin+flat(where)
	actors[id].stop()

func flat(point:Vector2,y:=.0) -> Vector3:return Vector3(point.x,y,point.y)

func save() -> void:
	w.chosen.issued={"mode":mode,"heard":heard.duplicate(),"served":served.duplicate(),
		"plan":plan,"x":roundi(at.x*1000.),"z":roundi(at.y*1000.)}
	w.checkpoint_pos=Vector2(origin.x+at.x,origin.z+at.y)
	w.checkpoint()

func enter(next:String) -> void:
	state=next
	age=.0
	w.interact_lock=.23

func take_token() -> void:
	var cloth:bool=plan=="shade"
	var piece:MeshInstance3D=w.props.part("cloth_roll" if cloth else "basket",parcel,Vector3(.0,-.09,.0),.0,false)
	piece.scale=Vector3.ONE*(.596 if cloth else .627)
	enter("seal")

func canopy() -> void:
	# A public serving cloth braced across the steps. The front is left
	# open so both the family's bowls and the steward remain in sight.
	var g:=G.new()
	for sign_x:float in [-1.,1.]:
		for z:float in [-.884,1.08]:
			var foot:=Vector3(4.155*sign_x,.0,z)
			g.rod(foot,foot+Vector3.UP*2.844,.051,.032,STAFF,8)
			g.rod(foot+Vector3.UP*2.559,foot+Vector3.UP*2.721,.062,.062,HEMP,8)
	for j in 14:
		var x:=-4.155+j*.59357
		var a:=Vector3(x,2.71-.208*sin(j*PI/14.),-.884)
		var b:=Vector3(x+.59357,2.71-.208*sin((j+1)*PI/14.),-.884)
		var span:=Vector3(.0,-.18,1.964)
		var tone:=CLOTH if j%2 else DYE
		g.section(a,b,b+span,a+span,tone.lightened(.134),tone)
		g.section(a+span,b+span,b+span-Vector3.UP*.116,a+span-Vector3.UP*.116,tone,HEMP)
	shade=g.finish(root)

func pair(parent:Node3D,p:Vector3) -> Node3D:
	var result:Node3D=w.props.bundle(parent,p)
	var base:=G.new()
	for y:float in [-.121,-.049]:
		base.rod(Vector3(-.282,y,.0),Vector3(.282,y,.0),.028,.028,HEMP,8)
	for s:float in [-1.,1.]:
		var jar:=v.jar(result,Vector3(.139*s,-.152,.0),true,plan=="rounds") as MeshInstance3D
		jar.scale=Vector3.ONE*.797
		for z:float in [-.134,.134]:
			base.rod(Vector3(s*.248,-.122,z),Vector3(s*.248,.138,z),.018,.018,STAFF,6)
	base.finish(result)
	return result

func build_service() -> void:
	rack=pair(root,Vector3(.0,.0,.0))
	rack.hide()
	benches()
	if plan!="shade":return
	measure_jug()

func benches() -> void:
	for i in 2:
		var point:Vector2=MARKS[i] if plan=="shade" else HOMES[i]
		var bench:=flat(point+Vector2(.733 if i==0 else -.733,-.798))
		var seat:MeshInstance3D=w.props.part("work_bench",root,bench,.0,false)
		seat.scale=Vector3(.421,.919,.775)
		var delivered:=pair(root,bench+Vector3.UP*.828)
		delivered.hide()
		vessels.append(delivered)

func measure_jug() -> void:
	jug=v.jar(root,Vector3.ZERO,true,false)
	jug.hide()
	bowl=w.props.part("cup_bowl",root,Vector3.ZERO,.0,false)
	bowl.hide()
	var liquid:=G.new()
	liquid.rod(Vector3.ZERO,Vector3.UP*.009,.112,.114,Color("fff4d2"),16)
	fullness=liquid.finish(bowl)
	var stream:=G.new()
	stream.rod(Vector3.ZERO,Vector3.UP,.016,.023,Color("f6e5c7"),10)
	jet=stream.finish(root)
	jet.hide()

func sync_bed() -> void:
	# Dipika's mother already received one portion. Each porter takes
	# another two. The sixth jar remains for those who stayed behind.
	for i in v.jars.size():v.jars[i].visible=i>served.size()*2
	if state in ["tray","pour","carry","leave"]:
		for i in 2:v.jars[1+2*served.size()+i].hide()

func nearest() -> int:
	var positions:=HOMES if mode=="shares" and plan=="rounds" else MARKS
	for i in 2:
		if at.distance_to(positions[i])<1.018:return i
	return -1

func verb() -> String:
	var who:=nearest()
	match state:
		"hear":return "Hear "+LABOUR[who] if who>=0 and who not in heard else ""
		"answer":return "I understand" if age>.823 else ""
		"order":return OFFERS[who] if who>=0 else ""
		"seal":return "Give the order" if at.distance_to(COUNTER)<1.014 else ""
		"fetch":return ("Pour milk" if plan=="shade" else "Lift two jars") if at.distance_to(COUNTER)<1.014 else ""
		"pour":return "Stand upright" if pouring else "Pour"
		"carry":
			if sway>.594:return "Steady jars"
			if who>=0 and who not in served:return "Serve" if plan=="shade" else "Set down jars"
		"reserve":return "Keep a jar" if at.distance_to(COUNTER)<1.09 else ""
	return ""

func act() -> void:
	if verb()=="":return
	match state:
		"hear":
			active=nearest()
			heard.append(active)
			enter("answer")
			w.message_for(LABOUR[active]+"   ·   "+VOICES[active],6.)
		"answer":
			w.toast_clock=.0
			enter("hear" if heard.size()<2 else "order")
			save()
		"order":
			active=nearest()
			plan=PLANS[active]
			take_token()
			save()
		"seal":
			enter("sign")
			w.message_for("Bharata   ·   Give shade to anyone who waits." if plan=="shade" else "Bharata   ·   Start with the houses furthest from the steps.",3.23)
		"fetch":
			enter("lift")
			level=.0
			recovered=false
			pouring=false
			sway=.0
		"pour":
			if pouring:stop_flow()
			else:
				pouring=true
				w.interact_lock=.121
		"carry":
			if sway>.594:
				sway=.0
				velocity=Vector2.ZERO
				w.interact_lock=.21
			else:
				active=nearest()
				enter("leave")
		"reserve":
			enter("share")
			w.message_for("Bharata   ·   Keep this last jar for the people still at work.",3.61)

func stop_flow() -> void:
	pouring=false
	w.interact_lock=.137
	if level>=.654 and level<=.906:
		level=.812
		w.toast_clock=.0
		enter("tray")
	else:
		w.message_for("A little more will reach the rim.",1.7)

func pour(dt:float,raw:Vector2) -> void:
	if raw.x>.52 and not pouring and age>.31:pouring=true
	if raw.x<-.54 and pouring:stop_flow()
	if pouring:level+=dt*(.238 if recovered else .339 if served.is_empty() else .411)
	tilt=move_toward(tilt,1. if pouring else .0,dt*4.683)
	if level>1.:
		# A catch bowl under the rim keeps the extra milk. Offer a
		# second, slower chance to judge the fill from the last notch.
		pouring=false
		level=.359
		recovered=true
		enter("recover")
		w.message_for("Tip back at the gold line. The lower bowl catches the extra milk.",2.563)

func destination() -> Vector2:
	var positions:=HOMES if plan=="rounds" and mode=="shares" else MARKS
	match state:
		"hear":
			for i in 2:
				if i not in heard:return positions[i]
		"order":return MARKS[active] if active>=0 else MARKS[0]
		"carry":
			for i in 2:
				if i not in served:return positions[i]
	return COUNTER

func tick(dt:float,raw:Vector2) -> bool:
	age+=dt
	time+=dt
	var before:=at
	if state in ["hear","order","seal","fetch","carry","reserve"]:
		var carrying:bool=state=="carry"
		var desired:=raw.limit_length(1.)*(2.232 if carrying else 2.941)
		var prior:=velocity
		velocity=velocity.move_toward(desired,dt*(4.18 if carrying else 10.65))
		if carrying:
			sway=clampf(sway+velocity.distance_to(prior)*.329-dt*.379,.0,1.)
		at+=velocity*dt*(1.-sway*.55 if carrying else 1.)
		at.x=clampf(at.x,-4.166,4.33)
		at.y=clampf(at.y,1.693,4.962)
	else:velocity=Vector2.ZERO
	if state=="answer" and age>6.:act()
	elif state=="sign" and age>2.47:
		w.chosen.petition=plan
		done=true
	elif state=="lift" and age>.917:
		enter("pour" if plan=="shade" else "carry")
		sync_bed()
	elif state=="pour":pour(dt,raw)
	elif state=="recover" and age>1.27:enter("pour")
	elif state=="tray" and age>1.131:enter("carry")
	elif state=="leave" and age>1.076:
		served.append(active)
		vessels[active].show()
		enter("fetch" if served.size()==1 else "reserve")
		sync_bed()
		save()
	elif state=="share" and age>2.416:
		w.chosen.milk_served=true
		done=true
	if raw.length()>.08 or state=="pour":w.director.played_seconds+=dt
	if done:
		end()
		return true
	frame(dt,at-before,false)
	return false

func perform(person,clip:String,dt:float,look:Vector3,walking:bool,feeling:="resolve") -> void:
	var motion:String=person.pace_clip if walking else clip
	if not person.player.has_animation(motion):motion=person.rest_clip
	var length:float=person.player.get_animation(motion).length
	var phase:float=person.directed_stride(dt,length) if walking else fposmod(time,length)
	person.acting(motion,dt,phase,w.clock,{},.0,feeling,look,true)

func frame(dt:float,step:Vector2,snap:bool) -> void:
	var hero=w.hero
	hero.position=origin+flat(at)
	var moving:=step.length()>.001
	var talk:=state in ["answer","order","hear","leave"]
	var aim:Vector3=origin+Vector3(.0,1.129,.487)
	var converse:=active if state in ["answer","leave"] else nearest()
	if talk and converse>=0:aim=actors[HELPERS[converse]].eye_position()
	if moving:aim=hero.position+flat(step.normalized(),1.36)
	angle=rotate_toward(angle,atan2(aim.x-hero.position.x,aim.z-hero.position.z),dt*10.063)
	hero.rotation.y=angle
	var in_hand:bool=state in ["lift","seal","sign","carry","tray","leave","pour","recover"]
	perform(hero,"promise/GatherHands" if in_hand else "promise/Indicate" if state=="share" else hero.rest_clip,dt,aim,moving)
	w.view.sync_shadow("bharata")
	for id in present:
		var guest=actors[id]
		var point:Vector3=hero.eye_position()
		guest.rotation.y=atan2(point.x-guest.position.x,point.z-guest.position.z)
		var answering:bool=state=="answer" and HELPERS[active]==id
		var pleased:bool=id in HELPERS and HELPERS.find(id) in served
		perform(guest,"promise/Indicate" if answering else guest.rest_clip,dt,point,false,"warm")
		if pleased:w.props.family.namaste(guest,.89,.06)
		w.view.sync_shadow(id)
	if mode=="shares":serve(hero)
	elif in_hand:
		var point:=grip(hero,.169)
		var release:=smoothstep(.42,1.63,age) if state=="sign" else .0
		parcel.global_position=point.lerp(origin+Vector3(-.34,.936,.062),release)
		parcel.rotation.y=hero.rotation.y
		load_contact=maxf(load_contact,w.props.hands.carry(hero,point,.169,1.-release))
		hero.bends.sample()
	camera(dt,snap)

func grip(hero,span:float) -> Vector3:
	var loc:Vector3=w.props.family.bind_point(hero,"spine_03",Vector3(.0,-.168,.319))
	return w.props.hands.balance(hero,loc,span)

func serve(hero) -> void:
	var measuring:bool=state in ["pour","recover","tray"] or state=="lift" and plan=="shade"
	rack.visible=state in ["carry","leave"] or state=="lift" and plan=="rounds"
	if jug:
		jug.visible=measuring
		bowl.visible=measuring
		jet.visible=measuring and pouring and tilt>.72
	if not rack.visible and not measuring:return
	var grip_span:=.145 if measuring else .239
	var point:=grip(hero,grip_span)
	var release:=smoothstep(.195,.878,age) if state=="leave" else .0
	if measuring:
		var lean:=smoothstep(.122,.873,age) if state=="lift" else 1.
		var pull:=1.-smoothstep(.032,.976,age) if state=="tray" else 1.
		var high:=Vector3(.0,.237*tilt,.0)
		var bowl_position:Vector3=hero.to_global(Vector3(-.286,.812,.547))
		bowl.global_position=bowl_position
		fullness.position.y=.017+level*.079
		jug.rotation=Vector3(.0,hero.rotation.y,.846*tilt)
		jug.global_position=v.handout.global_position.lerp(point+high-Vector3.UP*.152,lean*pull)
		v.handout.visible=lean*pull<.015
		var lip:=jug.to_global(Vector3(-.081,.346,.0))
		jet.global_position=bowl_position+Vector3.UP*.064
		jet.scale.y=maxf(.001,lip.distance_to(jet.global_position))
		jet.global_basis=Basis(Quaternion(Vector3.UP,jet.global_position.direction_to(lip))).scaled_local(Vector3(1.,jet.scale.y,1.))
		load_contact=maxf(load_contact,w.props.hands.carry(hero,point,grip_span,lean*pull))
	else:
		v.handout.show()
		var lifted:=smoothstep(.137,.839,age) if state=="lift" else 1.
		rack.global_position=v.package.global_position.lerp(point,lifted)
		if state=="leave":rack.global_position=point.lerp(vessels[active].global_position,release)
		rack.rotation.y=hero.rotation.y*(1.-release)
		rack.rotation.z=sway*.137*sin(time*6.74)
		load_contact=maxf(load_contact,w.props.hands.carry(hero,point,grip_span,(1.-release)*lifted))
	hero.bends.sample()

func camera(dt:float,snap:bool) -> void:
	var focus:Vector3=origin+Vector3(at.x*.657,.996,at.y*.55+.474)
	var eye:=focus+Vector3(.0,4.477,6.55)
	var lens:=47.7
	if state=="answer":
		focus=actors[HELPERS[active]].eye_position().lerp(w.hero.eye_position(),.282)-Vector3.UP*.151
		eye=focus+Vector3(-2.117 if active==0 else 2.117,.646,2.163)
		lens=39.4
	elif state in ["pour","tray","recover"]:
		focus=w.hero.to_global(Vector3(-.164,.993,.386))
		eye=focus+Vector3(1.571,.51,-.437)
		lens=36.6
	elif state in ["sign","share"]:
		focus=w.hero.position+Vector3(.0,1.12,-.493)
		eye=focus+Vector3(2.271,.769,1.263)
		lens=42.4
	w.view.frame(eye,focus,lens,dt,snap,false)

func end() -> void:
	w.chosen.erase("issued")
	w.toast_clock=.0
	root.queue_free()
	w.hero.stop()
	w.props.hands.restore()
	w.props.family.restore()
	w.view.has_shown=false
	w.acting.change_cast(true)
	w.view.recenter()

func sample() -> Dictionary:
	var v2:=destination()-at
	return {"mode":state,"age":age,"verb":verb(),"order":plan,"walk":[v2.x,v2.y],
		"level":level,"flow":pouring,"loaded":served.size(),"heard":heard.size(),"sway":sway}

func draw(ui) -> void:
	var title:="Bharata   ·   The first petition"
	var text:=""
	match state:
		"hear":
			if heard.is_empty():text="Hear the dyer on the left and the miller on the right."
			else:text="Hear the miller on the right." if 0 in heard else "Hear the dyer on the left."
		"answer":text=LABOUR[active]+"   ·   The river steps"
		"order":text="Choose the dyer’s shelter or the miller’s porters."
		"seal":text="Take the "+("cloth" if plan=="shade" else "basket")+" to Dipika in the middle."
		"sign":text="The order goes to the river steps."
		"fetch","lift":
			title="The river steps   ·   %s / 2 served"%served.size()
			text="Take a pair of jars from the centre." if plan=="rounds" else "Pour a measure at the centre table."
		"pour","tray","recover":
			title="The river steps   ·   Serve under the awning"
			text="Pour and tip back at the gold mark."
			var bar:=Rect2(ui.size.x*.281,ui.size.y*.765,ui.size.x*.438,19.)
			ui.draw_rect(bar,Color("0c1b1aee"))
			ui.draw_rect(Rect2(bar.position,Vector2(bar.size.x*level,bar.size.y)),ui.CREAM)
			ui.draw_rect(Rect2(bar.position+Vector2(.654*bar.size.x,-5.),Vector2(bar.size.x*.252,bar.size.y+10.)),ui.GOLD,false,4.)
		"carry","leave":
			title="The river steps   ·   %s / 2 served"%served.size()
			if served.is_empty():text="Choose the household on the left or the right."
			else:text="Go right for the second household." if served[0]==0 else "Go left for the second household."
			if sway>.594:text="Slow down or steady the jars."
		"reserve","share":
			title="The river steps   ·   One jar left"
			text="Return to the centre. Keep a share for the workers."
	ui.header(title,text)
	if state in ["carry","seal","fetch","hear","reserve","order"]:
		if verb()=="":
			var direction:=destination()-at
			if state=="order" or state=="carry" and served.is_empty() or state=="hear" and heard.is_empty():
				ui.arrow(Vector2.LEFT,42.,ui.size*.5,ui.GOLD)
				ui.arrow(Vector2.RIGHT,42.,ui.size*.5,ui.GOLD)
			else:ui.arrow(direction,31.,ui.size*.5,ui.GOLD)
		if w.touch:ui.piloting()
