extends RefCounted

const DECK=preload("res://mithila/space/borrowed/setu.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const ISLES:=[
	Vector3.ZERO,Vector3(3.184,.0,-3.14),Vector3(5.23,.0,-6.71),Vector3(9.64,.0,-7.42),
	Vector3(11.34,.0,-10.82),Vector3(14.59,.0,-12.14),Vector3(18.17,.0,-13.71)]
var w
var deck:=DECK.new()
var hands:=HANDS.new()
var key:=""
var state:=""
var age:=.0
var t:=.0
var previous:=""
var actor
var friend
var here:=0
var there:=1
var rescues:=0
var errors:=0
var waves:=false
var returning:=false
var side:=1.
var start:=Vector3.ZERO
var target:=Vector3.ZERO
var fronts:Array[Node3D]=[]
var centres:Array[Vector3]=[]
var forward:=Vector3.FORWARD
var right:=Vector3.RIGHT
var face:=Vector3.FORWARD
var floor_y:=.0
var error:=.0
var pressed:=.0
var lean:=.0
var follow:=.0
var grip:=.0
var duration:=.0
var assist:=.0
var flag:Node3D
var missed:=Vector3.ZERO
var tap:=.0

func begin(journey,which:String) -> void:
	w=journey
	key=which
	waves=key=="mainda"
	side=-1. if waves else 1.
	var shape:Array=["...RR","...RR","...TR","...RT","...RR","...RT","...BR","...RT","...RR","...RT","...RR","...TR","...RR"]
	if side>0.:
		for i in shape.size():shape[i]="RR..."
	shape[0]="RRRRR"
	shape[shape.size()-1]="RRRRR"
	deck.build(w,shape,4 if waves else 3,true)
	var begin_at:=deck.at(Vector2i(2,2))
	deck.set_cell(Vector2i(2,2),"R")
	var causeway:=Vector2i(3 if waves else 1,2)
	deck.set_cell(causeway,"T")
	for j in ISLES.size():
		var deck_piece:=deck.slab("B" if waves and j%2 else "R",j)
		var point:Vector3=begin_at+ISLES[j]*Vector3(side,1.,1.)
		deck_piece.position=point
		if j>0:deck.works.shadow(point,Vector2(1.837,2.621),.777)
		if j==0:deck_piece.hide()
		centres.append(point)
		fronts.append(deck_piece)
	actor=deck.cast_member("hanuman",centres[0])
	friend=deck.cast_member(key,centres[-1],-.98*side)
	flag=deck.stake(centres[-1]+Vector3(.714,.0,-.956),DECK.RED,.877)
	face=(centres[1]-centres[0]).normalized()
	enter("call")
	frame(.0)

func enter(next:String) -> void:
	state=next
	t=.0
	tap=.0
	if next=="ready":
		there=here+(-1 if returning else 1)
		lean=.0
		error=.0
		target=fronts[there].position
		forward=(target-fronts[here].position).slide(Vector3.UP).normalized()
		right=forward.cross(Vector3.UP)
		duration=.714+fronts[here].position.distance_to(target)*.07+(.139 if returning else .0)
	elif next=="end":w.tasks.complete()

func prompt() -> String:
	match state:
		"ready":return "Leap"
		"call":return "Answer"
		"lift":return "Carry"
		"edge":return "Climb"
		"safe":return "Set down"
	return ""

func advice() -> String:
	match state:
		"ready":return "Aim at the raft as it rises." if waves else "Leap when the line crosses the landing mark."
		"flight":return "Correct your drift in the air."
		"edge":return "Your hand has the lip. Pull up."
		"lift":return "Get him back to the main crossing."
		"safe":return "Set him down on solid stone."
	return ""

func point(p:Vector2) -> void:
	if state=="flight":
		var middle:Vector2=w.guide.projected(DECK.HIGH+target)
		tap=clampf((p.x-middle.x)/91.,-1.,1.)
	else:act()

func act() -> void:
	match state:
		"call":enter("ready")
		"ready":
			if t<.147:return
			start=actor.position
			pressed=error
			lean=.0
			w.impact("swing",-19.,.851 if returning else 1.069)
			enter("flight")
		"edge":enter("climb")
		"lift":enter("rescue")
		"safe":enter("lower")

func reached() -> void:
	here=there
	actor.position=fronts[here].position
	w.impact("drum",-22.,1.278)
	if returning and here==0:enter("safe")
	elif here+1==fronts.size():enter("lift")
	else:enter("ready")

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	t+=dt
	deck.tick(dt)
	for i in range(1,fronts.size()):
		var bob:=sin(age*1.537+1.08*i) if waves and i%2 else .0
		fronts[i].position=centres[i]+Vector3(.37*bob,.667*bob,.046*bob)
		fronts[i].rotation.z=.086*bob
	if state in ["ready","call","lift","rescue","safe","lower"]:actor.position=fronts[here].position
	if state in ["flight","ready"]:target=fronts[there].position
	match state:
		"ready":
			lean=clampf(lean+axis.x*dt*1.824,-1.266,1.266)
			var roll:=sin(t*(2.453 if waves else 2.04)+.928)
			var tilt:=.447*sin(age*1.531+there*1.08) if waves and there%2 else .0
			error=1.537*roll+lean+tilt
		"flight":
			var u:=clampf(t/duration,.0,1.)
			lean=clampf(lean+dt*(axis.x+tap)*1.91,-1.8,1.8)
			var cross:=pressed+lean
			actor.position=start.lerp(target+right*cross,u)+Vector3.UP*(4.061*duration*duration*u*(1.-u)*1.97)
			if u>=1.:
				if absf(cross)<.781+minf(.174,errors*.053):reached()
				else:
					errors+=1
					missed=target+right*signf(cross)*.895
					actor.rotation.y=atan2(-right.x*cross,-right.z*cross)
					actor.position=missed-actor.global_basis*actor.catch_offset
					enter("edge")
		"edge","climb":
			var u:=smoothstep(.0,.883,t) if state=="climb" else .0
			var grab:Vector3=missed-actor.global_basis*actor.catch_offset
			actor.position=grab.lerp(fronts[there].position,u)+Vector3.UP*.618*sin(u*PI)
			if u>=1.:reached()
		"rescue":
			grip=smoothstep(.0,1.163,t)
			if grip>=1.:
				returning=true
				rescues=1
				deck.stake(fronts[0].position+Vector3(.739,.0,.866),DECK.AQUA,.799)
				enter("ready")
		"lower":
			grip=1.-smoothstep(.0,1.227,t)
			if grip<=.0:
				w.chosen["setu_rescued_"+key]=true
				enter("end")
	frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func frame(dt:float) -> void:
	hands.restore()
	w.props.family.body(friend).restore()
	var p:Vector3=actor.position
	actor.scale=Vector3.ONE*lerpf(1.,1.238,grip)
	if state not in ["edge","climb"]:
		# Present his back before the rider climbs on, never turn under him.
		actor.face_direction(-forward if state in ["lift","rescue"] else forward,dt,9.41)
	if state=="flight":actor.play(.227+clampf(t/duration,.0,1.)*.957,dt,"leap")
	elif state=="edge":actor.leap(1.30,"LedgeReach")
	elif state=="climb":actor.leap(1.3+minf(.832,t),"LedgeReach")
	elif state in ["rescue","lower"]:actor.play(age,dt,"crouch",friend.eye_position(),sin(PI*grip))
	else:actor.play(age,dt,"ready" if state=="ready" else "idle",DECK.HIGH+target)
	var at:Vector3=fronts[-1].position+Vector3(.853*side,.0,-.117)
	if state in ["lower","end"]:at=fronts[0].position+Vector3(.868*side,.0,-.225)
	friend.position=at
	friend.rotation.y=lerp_angle(-.958*side,actor.rotation.y,grip)
	friend.play(age,dt,"crouch" if grip>.001 else "talk" if state=="call" else "ready",actor.eye_position(),.47*grip)
	if grip>.0:carry_passenger()
	var turn:=angle_difference(atan2(face.x,face.z),atan2(forward.x,forward.z))
	face=face.rotated(Vector3.UP,turn*(1.-exp(-dt*4.21)))
	var eye:=p-face*6.916+Vector3.UP*4.746+face.cross(Vector3.UP)*grip*.968
	var look:=p+face*1.817+Vector3.UP*.761
	if state=="call":
		eye=at+Vector3(-2.913*side,1.946,3.546)
		look=at+Vector3.UP*1.267
	elif state in ["lift","rescue","lower","safe","end"]:
		eye=p+Vector3(3.883*side,2.173,3.658)
		look=p+Vector3.UP*1.342
	deck.frame(dt,eye,look,46.6)

func carry_passenger() -> void:
	# The leap moves the chest independently of the feet. Keep the
	# passenger behind the moving rib cage and fold his legs at the hip.
	var kin=w.props.family
	var body=kin.body(friend)
	var across:Vector3=actor.global_basis.x.normalized()
	var forward_axis:Vector3=actor.global_basis.z.normalized()
	var chest:Vector3=kin.bind_point(actor,"spine_03",Vector3.ZERO)
	var rider:Vector3=kin.bind_point(friend,"spine_03",Vector3.ZERO)
	var seat:=chest-forward_axis*.573+Vector3.UP*.279+across*.039
	friend.global_position+=(seat-rider)*grip
	for s:float in [-1.,1.]:
		var end:="_l" if s>.0 else "_r"
		body.arc("thigh"+end,"calf"+end,Vector3(.325*s,-.211,.296),grip)
		body.arc("calf"+end,"foot"+end,Vector3(.031*s,-.398,-.172),grip)
		var shoulder:Vector3=kin.bind_point(actor,"upperarm"+end,Vector3.ZERO)
		var hold:=shoulder+Vector3.UP*.067-forward_axis*.047
		hands.touch(friend,s>.0,hold,-Vector3.UP,forward_axis,grip,.51)

func in_play() -> bool:return state in ["flight","climb","rescue","lower"]

func draw(g) -> void:
	if state=="call":
		g.speech("Mainda" if waves else "Nila","The lashings are gone. I can see your flag from here!")
	elif state=="ready":
		deck.marker(g,target+Vector3.UP*.158,true)
		var expected:=target+right*error+Vector3.UP*.146
		var p:Vector2=g.projected(DECK.HIGH+expected)
		g.diamond(p,12.,g.MINT if absf(error)<.781 else g.GOLD,true)
		var a:Vector2=g.projected(DECK.HIGH+actor.position+Vector3.UP*.411)
		g.draw_line(a,p,Color(g.GOLD,.61),2.47,true)
	elif state=="flight":deck.marker(g,target+Vector3.UP*.142,true)

func sample(data:Dictionary) -> void:
	data.bridge={"state":state,"role":"hanuman","friend":key,"from":here,"to":there,"return":returning,"grip":grip,
		"error":error,"hangs":errors,"rescued":rescues,"prompt":prompt()}

func end() -> void:
	hands.restore()
	w.props.family.body(friend).restore()
	deck.end_stage()
