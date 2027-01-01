extends RefCounted

const DECK=preload("res://mithila/space/borrowed/setu.gd")
const MAP=preload("res://mithila/space/borrowed/bridge_map.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const TIED:={"cord":"Tie","secure":"Tie","lash":"Bind","close":"Mend","sound":"Sound"}
const DONE:={
	"test":["Nala","Fourteen yojanas today. The stakes still line up."],
	"run":["Hanuman","Twenty more since morning. We can send the bearers across."],
	"third":["Nala","Twenty-one today. Fifty-five in all. The far bank is closer now."],
	"fourth":["Hanuman","Twenty-two more. Tomorrow we reach Lanka."],
	"cross":["Rama","Bring everyone through. No one sleeps on the water tonight."]}
const FLAT:=Rect2(-128.,-128.,256.,256.)
var w
var deck:=DECK.new()
var key:String
var role:String
var state:=""
var age:=.0
var t:=.0
var previous:=""
var positions:Array[Vector2i]=[]
var checkpoints:Array[Vector3]=[]
var raised:Array[Node3D]=[]
var trap:Dictionary={}
var actor
var hands:=HANDS.new()
var rod:Node3D
var string:Node3D
var bank:Node3D
var kite:Node3D
var people:Array=[]
var route:Array=[]
var breadcrumbs:Array[Vector3]=[]
var destination:=Vector3.ZERO
var near:=false
var chosen:=0
var mark:=.0
var place:=Vector3.ZERO
var home:=Vector3.ZERO
var returning:=Vector3.ZERO
var ledge:=Vector3.ZERO
var velocity:=Vector3.ZERO
var assist:=false
var obstacles:=0
var stumbles:=0
var mended:=0
var error:=0
var distance:=.0
var shown:=.0
var message:=""
var tied:=0
var direction:=1.
var moved:=false
var placed:=false
var motion:=.0
var walk_cell:=DECK.START
var look:=Vector3.FORWARD
var panel:=""
var travel:=.0
var heading:=Vector3.FORWARD
var order:Array=[]
var last_line:=Vector3.ZERO
var free_look:=false

func begin(journey,which:String) -> void:
	w=journey
	key=which
	var outer:bool=w.chosen.get("setu_channel","stone")=="wood"
	deck.build(w,MAP.shape(key,outer),MAP.day(key),key in ["close","third","secure","fourth","cross"],key!="close")
	positions=MAP.stops(key,outer)
	for i in positions.size():
		var p:=deck.at(positions[i])
		checkpoints.append(p)
		var pos:=p+Vector3(-.731 if p.x>.0 else .731,.0,-.71)
		var flag:Node3D=deck.stake(pos,DECK.AQUA if i else DECK.RED,.728)
		raised.append(flag)
		if key=="close":
			deck.points[positions[i]].rotation.z=.113 if i%2 else -.142
			deck.points[positions[i]].position.y-=.247
	place=deck.at(DECK.START)
	home=place
	last_line=place+Vector3(.719,.927,.0)
	role="hanuman" if key in ["cord","lash","secure","close"] else "rama"
	actor=deck.cast_member(role,place)
	if key in ["test","run","third","fourth","cross"]:
		people={"test":["nala"],"run":["mainda","nila"],"third":["nala","nila"],
			"fourth":["mainda","angada"],"cross":["lakshmana","sugriva","nala","hanuman"]}[key]
		for i in people.size():
			var p:=place+Vector3((1. if i%2==0 else -1.)*(.947+.426*floori(i*.5)),.0,1.16+.671*floori(i*.5))
			deck.cast_member(people[i],p)
	breadcrumbs.append(place)
	if key=="sound":pole()
	if key in ["cord","secure"]:string=rope()
	if key in ["lash","close"]:tools()
	walk_to_next()
	camera(.0)

func pole() -> void:
	var g:=G.new()
	g.rod(Vector3.DOWN*1.526,Vector3.UP*1.391,.037,.028,DECK.WOOD,8)
	for i in 10:
		var p:=Vector3.DOWN*1.469+Vector3.UP*.263*i
		g.rod(p,p+Vector3.UP*.092,.043,.042,DECK.RED if i%2 else DECK.WHITE,8)
	rod=g.finish(deck.root)

func rope() -> Node3D:
	var g:=G.new()
	g.rod(Vector3.ZERO,Vector3.UP,.023,.023,DECK.CORD,6)
	return g.finish(deck.root)

func span(node:Node3D,p:Vector3,q:Vector3) -> void:
	var v:=q-p
	node.position=p
	if v.length()<.003:return
	node.quaternion=Quaternion(Vector3.UP,v.normalized())
	node.scale=Vector3(1.,v.length(),1.)

func tools() -> void:
	var g:=G.new()
	g.rod(Vector3(.0,-.287,.0),Vector3(.0,.211,.0),.029,.031,DECK.WOOD,7)
	g.rod(Vector3(-.144,.178,.0),Vector3(.144,.178,.0),.092,.089,DECK.SLATE,9)
	rod=g.finish(deck.root)

func enter(next:String) -> void:
	state=next
	t=.0
	mark=.0
	if next in ["action","done","end"]:
		assist=false
		velocity=Vector3.ZERO
		if role=="rama":actor.stop()
	if next=="end":w.tasks.complete()

func walk_to_next() -> void:
	if chosen>=positions.size():
		w.chosen["setu_"+key]=true
		if key in DONE:
			w.chosen.setu_length=MAP.DISTANCES[MAP.day(key)-1]
			enter("done")
		else:enter("end")
		return
	assist=false
	destination=checkpoints[chosen]
	near=false
	route.clear()
	enter("walk")

func note(text:String) -> void:
	message=text
	shown=2.153

func prompt() -> String:
	if state=="done":return "Next"
	if state=="action":return "Set"
	if state!="walk":return ""
	if near:return TIED.get(key,"Signal")
	return "Stop" if assist else "Advance"

func advice() -> String:
	if shown>.0:return message
	if state=="action":
		if key=="sound":return "Plant the pole when its tip is on the bed."
		if key=="close":return "Drive the wedge when both seams line up."
		return "Tighten the binding in the bright band."
	if state=="walk":
		if near:return "Signal the company to follow." if key in DONE else "Work the marked joint."
		if deck.rough and deck.swell>.688:return "The pale bars mark low stones. Stay on the dry deck."
		return MAP.MESSAGES[key]
	return ""

func point(p:Vector2) -> void:
	if state!="walk" or near:
		act()
		return
	var k:=deck.cell(place)
	var target:=positions[chosen]
	var best:float=p.distance_to(w.guide.projected(DECK.HIGH+destination))
	for index:Vector2i in deck.states:
		if not deck.dry(index) or k.distance_to(index)>4.6:continue
		var gap:float=p.distance_to(w.guide.projected(DECK.HIGH+deck.at(index)))
		if gap<best:
			best=gap
			target=index
	plan_path(target)

func plan_path(goal:Vector2i) -> void:
	var k:=deck.cell(place)
	route=deck.connected(k,goal,deck.rough)
	if route.is_empty():route=deck.connected(k,goal)
	if route.is_empty():
		assist=false
		note("The flood covers that stone. Try the raised line.")
		return
	assist=true

func act() -> void:
	if state=="done":
		if t>.144:enter("end")
	elif state=="walk":
		if near:
			if key in TIED:
				start_joint()
			else:mark_safe()
		elif assist:assist=false
		else:plan_path(positions[chosen])
	elif state=="action":
		if mark>.706-minf(error*.057,.211):
			w.impact("drum",-22.,1.136)
			enter("set")
		else:
			error+=1
			note("Wait for the bright band.")
			t=.0

func start_joint() -> void:
	enter("action")
	var node:=raised[chosen]
	ledge=node.position+Vector3.UP*.718
	direction=1. if ledge.x>place.x else -1.
	if role=="rama":actor.rotation.y=atan2(ledge.x-place.x,ledge.z-place.z)

func mark_safe() -> void:
	var node:=raised[chosen]
	node.scale=Vector3.ONE*.494
	if key in ["secure","cord"]:
		var now:=node.position+Vector3.UP*.696
		span(rope(),last_line,now)
		last_line=now
	if key in ["lash","close"]:
		var tie:=G.new()
		for i in 4:
			var p:=destination+Vector3(.0,.068,.211+.083*i)
			tie.rod(p-Vector3.RIGHT*.971,p+Vector3.RIGHT*.971,.019,.021,DECK.CORD,5)
		tie.finish(deck.root)
	mended+=1
	chosen+=1
	w.impact("wings",-26.,1.193)
	walk_to_next()

func can_move(p:Vector3) -> bool:
	return deck.dry(deck.cell(p))

func travel_party(dt:float,axis:Vector2) -> void:
	var move:=Vector3(axis.x,.0,axis.y)
	if move.length()>.109:
		assist=false
		route.clear()
	if assist and not route.is_empty():
		var step:Vector2i=route[0]
		if not deck.dry(step):
			plan_path(positions[chosen])
			return
		var gap:Vector3=(deck.at(step)-place).slide(Vector3.UP)
		move=(gap*2.754).limit_length()
		if gap.length()<.219:
			route.pop_front()
			if route.is_empty():assist=false
	var pace:=3.92 if role=="rama" else 4.362
	velocity=velocity.move_toward(move.limit_length()*pace,dt*12.333)
	var next:=place+velocity*dt
	var each:=Vector3(next.x,place.y,place.z)
	var blocked:=false
	if not can_move(each):
		next.x=place.x
		blocked=true
	if not can_move(next):
		next.z=place.z
		blocked=true
	if not can_move(place):
		returning=place
		velocity=Vector3.ZERO
		stumbles+=1
		note("A wave covers the shoal. Return to the last high stone.")
		enter("wash")
		return
	if blocked:
		if shown<=.0:
			obstacles+=1
			note("Open water. Go round the edge of the gap.")
	var k:=deck.cell(next)
	if not deck.dry(k):return
	next.y=move_toward(place.y,deck.top(k),dt*3.474)
	var delta:=next-place
	var shift:=delta.slide(Vector3.UP)
	var length:=shift.length()
	if length>.001:
		heading=shift.normalized()
		look=heading
		moved=true
	else:moved=false
	if deck.states[k]!="L":home=deck.at(k)
	position_party(dt,next,shift/maxf(.001,dt))
	distance+=length
	place=next
	near=place.distance_to(destination)<.86
	if near and assist and route.size()<=1:
		assist=false
		velocity=Vector3.ZERO

func position_party(dt:float,p:Vector3,step:Vector3) -> void:
	pose(role,p,step,dt)
	if people.is_empty():return
	if p.distance_to(breadcrumbs[-1])>.142:
		breadcrumbs.append(p)
		if breadcrumbs.size()>64:breadcrumbs.pop_front()
	var occupied:Array[Vector3]=[p]
	for i in people.size():
		var id:String=people[i]
		var person=deck.cast[id]
		var pos:Vector3=person.global_position-DECK.HIGH
		var dest:=pos
		var back:=8+8*i
		if breadcrumbs.size()>back:
			dest=breadcrumbs[-1-back]
		var next:=make_room(pos,dest,occupied,dt)
		if not deck.dry(deck.cell(next)):next.y=DECK.HEIGHT
		pose(id,next,(next-pos)/maxf(dt,.001),dt)
		occupied.append(next)

# A U-turn retraces the same stones in reverse. Step to the open edge
# of the slab before passing a brother, keeping the player's path free.
# Leave room for a running arm and the shorter scout's head, even
# when their feet pass safely on the same stone.
const PASSING_GAP:=1.065

func make_room(pos:Vector3,dest:Vector3,occupied:Array[Vector3],dt:float) -> Vector3:
	var delta:=dest-pos
	for other in occupied:
		var gap:=(pos-other).slide(Vector3.UP)
		if gap.length_squared()>2.69 or delta.dot(gap)>=.0:continue
		var along:=delta.slide(Vector3.UP).normalized()
		var right:=along.cross(Vector3.UP)
		if absf(gap.dot(right))>PASSING_GAP:continue
		if gap.dot(right)<.0:right=-right
		if not can_move(other+right*PASSING_GAP):right=-right
		if can_move(other+right*PASSING_GAP):delta+=right*delta.length()*.985
	var next:=pos+delta.limit_length(4.674*dt)
	if not can_move(next):next=pos.move_toward(dest,4.674*dt)
	for other in occupied:
		var gap:=(next-other).slide(Vector3.UP)
		if gap.length_squared()>=PASSING_GAP*PASSING_GAP:continue
		var free:=gap.normalized() if gap.length_squared()>.0001 else Vector3.RIGHT
		var clear:=next+free*(PASSING_GAP-gap.length())
		if can_move(clear):next=clear
	return next

func pose(id:String,p:Vector3,step:Vector3,dt:float) -> void:
	var person=deck.cast[id]
	if id in ["rama","lakshmana"]:
		person.walk(step,dt,FLAT,age)
		person.global_position=DECK.HIGH+p
		if step.length()>.087:person.rotation.y=lerp_angle(person.rotation.y,atan2(step.x,step.z),1.-exp(-dt*9.11))
		return
	person.position=p
	if step.length()>.083:person.face_direction(step,dt,10.2)
	person.play(age,dt,"run" if step.length()>.117 else "idle",Vector3.INF,step.length()/5.128)

func animate_tool(dt:float) -> void:
	var action:=state in ["action","set"]
	var amount:=mark if state=="action" else 1.-smoothstep(.0,.674,t) if state=="set" else .0
	if action:
		var face:Vector3=ledge-place
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(face.x,face.z),1.-exp(-dt*7.31))
		if role=="rama":
			actor.acting(actor.rest_clip,dt,t,age,{},.0,"resolve",DECK.HIGH+ledge,true)
		else:
			# Make room for the forearm at the closest posts. The
			# crouch moves Hanuman's shoulders nearly half a metre.
			if string:
				var toward:=face.slide(Vector3.UP)
				var back:=maxf(.0,.838-toward.length())
				actor.global_position=DECK.HIGH+place-toward.normalized()*back*amount
			actor.play(age,dt,"crouch",DECK.HIGH+ledge,amount)
	if rod:
		var head:Vector3=actor.to_global(Vector3(-.368,1.057,.326))-DECK.HIGH
		if key=="sound":
			head.y+=.316-.613*amount
			rod.rotation.z=.274*(1.-amount)
		else:
			head.y+=.213-.537*amount
			rod.rotation.x=-1.476+.687*amount
		rod.position=head
		hands.touch(actor,false,DECK.HIGH+head,actor.global_basis.x.normalized(),Vector3.UP,1.,.924)
	if string:
		var grasp:Vector3=actor.to_global(Vector3(-.411,1.157,.291))-DECK.HIGH
		if action:grasp=grasp.lerp(ledge,amount)
		span(string,last_line,grasp)
		hands.touch(actor,false,DECK.HIGH+grasp,actor.global_basis.x.normalized(),Vector3.UP,1.,.871)
	if key=="close" and action:
		var stone:Node3D=deck.points[positions[chosen]]
		var u:=smoothstep(.0,.457,t) if state=="set" else mark*.35
		stone.rotation.z=(.113 if chosen%2 else -.142)*(1.-u)
		stone.position.y=destination.y-.247*(1.-u)

func tick(dt:float,axis:Vector2) -> void:
	hands.restore()
	age+=dt
	t+=dt
	shown=maxf(.0,shown-dt)
	deck.tick(dt)
	match state:
		"walk":travel_party(dt,axis)
		"wash":
			var u:=smoothstep(.0,.842,t)
			var p:=returning.lerp(home,u)+Vector3.UP*.576*sin(u*PI)
			actor.global_position=DECK.HIGH+p
			if role=="rama":actor.acting(actor.rest_clip,dt,t,age,{},.0,"warn",DECK.HIGH+home,true)
			else:actor.play(.187+u*.854,dt,"leap",DECK.HIGH+home)
			place=p
			if u>=1.:
				assist=false
				route.clear()
				near=false
				enter("walk")
		"action":mark=.5-.5*cos(t*(2.384 if key=="sound" else 3.146))
		"set":
			if t>.732:mark_safe()
		"done":
			var talk:String=DONE[key][0].to_lower()
			for id in deck.cast:
				var member=deck.cast[id]
				var aim:=DECK.HIGH+place+Vector3.UP*1.507
				if id==role:aim=deck.cast[people[0]].eye_position()
				if id in ["rama","lakshmana"]:member.acting(member.rest_clip,dt,t,age,{},.0,"warm",aim,true)
				else:member.play(age,dt,"talk" if id==talk else "idle",aim)
			if t>w.director.audio.event_span(DONE[key],4.084):enter("end")
	if state!="end":
		animate_tool(dt)
		camera(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func camera(dt:float) -> void:
	var eye:=place+Vector3(.816,4.716,5.134)
	var aim:=place+Vector3(.0,.387,-1.684)
	var fov:=48.3
	if state in ["action","set"]:
		eye=place+Vector3(-3.11*direction,2.274,2.106)
		aim=place.lerp(ledge,.586)+Vector3.UP*.419
		fov=38.1
	elif state=="done":
		eye=place+Vector3(-3.861,2.263,-3.789)
		aim=place+Vector3(.0,1.146,.861)
		fov=42.7
	deck.frame(dt,eye,aim,fov)

func in_play() -> bool:
	return assist or state in ["action","set"]

func draw(g) -> void:
	if state=="done":
		g.speech(DONE[key][0],DONE[key][1])
		return
	if state=="walk":
		var dest:=destination
		var guide:=deck.connected(deck.cell(place),positions[chosen],deck.rough)
		if guide.size()>1:
			var count:=mini(4,guide.size())
			for i in range(1,count):
				var p:Vector2=g.projected(DECK.HIGH+deck.at(guide[i])+Vector3.UP*.168)
				if p.y>143. and p.y<g.size.y-136.:
					g.diamond(p,7.5,g.MINT if i==1 else g.GOLD,true)
			if guide.size()>3:dest=deck.at(guide[2])
		deck.marker(g,dest+Vector3.UP*.43,near)
	elif state=="action":
		var span:=minf(422.,g.size.x*.421)
		var p:=Vector2((g.size.x-span)*.5,g.size.y-153.)
		var low:=.706-minf(error*.057,.211)
		g.strip(Rect2(p-Vector2(14.,26.),Vector2(span+28.,52.)))
		g.draw_line(p,p+Vector2.RIGHT*span,g.GOLD,3.)
		g.draw_rect(Rect2(p+Vector2(low*span,-9.),Vector2(span*(1.-low),18.)),g.MINT)
		var x:=p+Vector2.RIGHT*mark*span
		g.draw_line(x-Vector2.UP*19.,x+Vector2.UP*19.,Color.WHITE,5.,true)
	if deck.rough and state=="walk":
		var low:=Vector2(g.size.x-94.,g.size.y*.512+67.)
		g.strip(Rect2(low-Vector2(22.,152.),Vector2(44.,169.)))
		g.draw_line(low,low-Vector2.UP*131.,g.INK,11.)
		g.draw_line(low,low-Vector2.UP*131.*deck.swell,g.MINT if deck.swell<.884 else Color("ffa16d"),10.)
		g.draw_line(low-Vector2(14.,115.),low+Vector2(14.,-115.),g.CREAM,3.)

func sample(data:Dictionary) -> void:
	data.bridge={"state":state,"role":role,"at":[place.x,place.y,place.z],"near":near,"assist":assist,
		"mark":mark,"current":chosen,"total":positions.size(),"party":people,"wash":stumbles,
		"distance":distance,"height":deck.tide,"errors":error,"set":mended,"prompt":prompt()}

func end() -> void:
	hands.restore()
	deck.end_stage()
