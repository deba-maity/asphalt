extends "res://mithila/space/borrowed/embassy_stage.gd"
const COURT=preload("res://mithila/space/borrowed/court_hall.gd")
const MARBLE:=Vector3(.0,.0,-14.832)
const LANDING:=Vector3(.0,8.,-14.83)
const COLUMNS:=[Vector3(-3.991,7.931,-18.239),Vector3(4.21,7.931,-18.239),Vector3(.0,7.931,-22.409)]
const PAIRS:=[[-1.,-1.],[1.,-1.],[-1.,1.],[1.,1.]]
const RIGS:=["guha","ferryman","pilot","prince"]
const POST:=Vector3(.0,.0,-23.469)
const HALL_BOUNDS:=Rect2(-4.851,-18.,9.702,16.)
const AIR:=[.0,2.491,-2.491,.0]
var guards:=[]
var starts:=[]
var arms:=[]
var snap:=.0
var held_by:=0
var roof:Node3D
var broken:=[]
var debris:=[]
var supports:=[]
var side:=1.
var rung:=.0
var shot_at:=Vector3.ZERO
var launched:=false
var ready:=false
var familiar:=false
var flank:="east"

func leader() -> String:return "angada"

func setup() -> void:
	match mode:
		"embassy_approach":
			wall=SET.rampart(stage,WALL,"south")
			camp=SET.camp(stage)
			lead.position=COUNCIL
			flag(POST+Vector3.RIGHT*1.427,"south")
			tell("entry","front")
		"embassy_parley","embassy_grasp":
			courtyard=COURT.hall(stage)
			sovereign(COURT.SEAT)
			for i in RIGS.size():
				var p:=MARBLE+Vector3(PAIRS[i][0]*4.181,.0,PAIRS[i][1]*2.147)
				var body=actor("attendant"+str(i),RIGS[i],p,-1.412*PAIRS[i][0])
				guards.append(body)
				starts.append(p)
			lead.position=MARBLE
			listener="ravana"
			if mode=="embassy_parley":
				lead.position=Vector3(.0,.0,-5.103)
				enter("audience")
			else:
				tell("refusal","accept")
		"embassy_roof":
			wall=SET.rampart(stage)
			lead.position=LANDING
			make_roof()
			enter("rafters")
		"embassy_flight":
			wall=SET.rampart(stage)
			lead.position=Vector3(.0,8.,-8.43)
			make_roof()
			var shelves:=G.new()
			for j in range(1,4):
				var stair:Vector3=lead.position.lerp(Vector3(.0,.0,10.23),float(j)*.25)
				SET.box(shelves,stair-Vector3.UP*stair.y*.5,Vector3(9.023,stair.y,1.743),SET.ROCK)
				SET.box(shelves,stair-Vector3.UP*.112,Vector3(9.211,.224,1.886),SET.BRASS)
			shelves.finish(stage)
			for name in supports:name.visible=false
			for i in 2:
				var from:=Vector3(-5.945+11.89*i,8.301,-33.69)
				var name:="archer"+str(i)
				actor(name,RIGS[i],from)
				bow(name)
			enter("side")

func make_roof() -> void:
	roof=Node3D.new()
	stage.add_child(roof)
	var g:=G.new()
	SET.box(g,Vector3(.0,3.358,-17.047),Vector3(19.561,6.716,17.03),SET.ROCK)
	SET.box(g,Vector3(.0,7.281,-17.047),Vector3(20.381,1.132,17.923),SET.PLUM)
	SET.box(g,Vector3(.0,7.821,-17.047),Vector3(20.671,.217,18.02),SET.BRASS)
	for j in range(-20,21):
		var at:=Vector3(j*.503,7.865,-17.047)
		SET.box(g,at,Vector3(.478,.251,17.97),Color("9f4937") if j%2 else Color("b56037"))
		g.rod(at+Vector3.FORWARD*8.931,at+Vector3.BACK*8.917,.153,.153,SET.PLUM,9)
	for x:float in [-9.431,9.431]:
		for z:float in [-24.758,-9.147]:
			var pillar:=Vector3(x,7.93,z)
			g.rod(pillar,pillar+Vector3.UP*1.217,.258,.143,GOLD,8)
			g.oval(pillar+Vector3.UP*1.368,Vector3(.244,.299,.244),GOLD,9)
	g.finish(roof)
	for p:Vector3 in COLUMNS:
		var bridge:=G.new()
		SET.box(bridge,Vector3(.0,.0,.0),Vector3(3.72,.591,.571),SET.TIMBER)
		for j in 10:
			var q:=Vector3(-1.743+.383*j,.297,.0)
			bridge.rod(q+Vector3.FORWARD*.51,q+Vector3.BACK*.51,.174,.166,SET.BRASS,7)
		supports.append(bridge.finish(roof,p))

func arrive(phase:String) -> void:
	match phase:
		"front":seek(POST)
		"launch":
			origin=lead.position
			landing=ROOF+Vector3.BACK*.642
		"audience":seek(MARBLE)
		"word":options=["Ask for Sita","Issue the challenge"]
		"accept":
			arms=[]
			for i in 4:
				var side_at:=Vector3((.827 if i<2 else .722)*PAIRS[i][0],.0,.482*PAIRS[i][1])
				arms.append(MARBLE+side_at)
		"carry":
			origin=lead.position
			landing=origin+Vector3(.0,4.83,1.352)
		"rafters":
			landing=COLUMNS[number]+Vector3.UP*.638
			origin=lead.position
			mark=landing
		"side":options=["Western roofs","Eastern roofs"]
		"cross":
			origin=lead.position
			landing=Vector3(.0,.0,10.23)

func approach(dt:float,axis:Vector2) -> void:
	if state=="front":
		run(axis,dt,FIELD,5.964)
		pace_camera(dt,4.95,2.692,2.991,55.)
		if distance<.859:
			w.chosen.viii_from_south=true
			enter("launch")
		return
	var done:=leap(origin,landing,time,1.81,dt,14.731)
	var q:Vector3=lead.position
	lens(q+Vector3(3.581,2.682,4.534),q.lerp(landing,.298)+Vector3.UP*1.612,54.,dt)
	if done:w.tasks.complete()

func parley(dt:float,axis:Vector2) -> void:
	if state=="audience":
		run(axis,dt,HALL_BOUNDS,4.296)
		if distance<.884:tell("name","word")
	else:lead.play(time,dt,"idle",eye("ravana"))
	for i in guards.size():face("attendant"+str(i),lead.eye_position(),dt)
	face("ravana",lead.eye_position(),dt)
	var focus:Vector3=lead.position.lerp(COURT.SEAT,.53)
	lens(lead.position+Vector3(-1.627,2.523,3.675),focus+Vector3.UP,45.,dt)

func captors(dt:float) -> void:
	var total:=0
	var jumping:=state=="carry"
	var lift:=.0
	if jumping:
		lift=clampf(time/.859,.0,1.)
		lead.position=origin.lerp(landing,lift)+Vector3.UP*3.106*lift*(1.-lift)
		lead.play(.146+time,dt,"leap",landing)
		lead.get_node("Ground").hide()
	else:
		# Stay planted while the two pairs approach. A full combat guard
		# here would replace the speaking gesture instantly, then disappear
		# as soon as each wrist starts easing out to meet its captor.
		lead.play(time,dt,"idle",eye("ravana"))
	face("ravana",lead.eye_position(),dt,"strike",.713)
	# Angada braces once per side. The guards in front take his wrists,
	# those behind take the upper forearm. Four independent wrist targets
	# pulled his hands back through the second pair of guards.
	var tension:=1.-smoothstep(.0,.352,lift)
	var holds:=[]
	for side_index in 2:
		var sx:=1. if side_index else -1.
		var brace:=1. if jumping else smoothstep(.19,1.06,time-.298*side_index)
		var palm:Vector3=lead.global_position+Vector3(.642*sx,1.263,-.196)
		lead.hands.touch(lead,sx<.0,palm,Vector3(.0,1.,.21),Vector3(sx,.27,-.52),tension*brace,.61)
		var suffix:="_l" if sx<.0 else "_r"
		var elbow:Vector3=lead.rig.to_global(lead.rig.get_bone_global_pose(lead.rig.find_bone("lowerarm"+suffix)).origin)
		var wrist:Vector3=lead.rig.to_global(lead.rig.get_bone_global_pose(lead.rig.find_bone("hand"+suffix)).origin)
		holds.append([elbow.lerp(wrist,.88),elbow.lerp(wrist,.13)])
	for i in guards.size():
		var role_id:="attendant"+str(i)
		var spy=guards[i]
		var sign_x:float=PAIRS[i][0]
		var sign_z:float=PAIRS[i][1]
		var travel_time:=time-.298*i
		var incoming:=smoothstep(.0,1.31,travel_time)
		if jumping:
			incoming=1.
			var gap_u:=smoothstep(.205,.917,lift)
			spy.position=arms[i]+Vector3(sign_x*1.359*gap_u,1.407*sin(PI*lift),sign_z*1.539*gap_u)
			face(role_id,lead.eye_position(),dt,"strike",1.-gap_u)
		elif incoming<1.:
			var end:Vector3=arms[i]
			# Start running when this guard moves off, and finish the
			# stride before the grip takes over from the arm swing.
			if incoming>.0 and incoming<.862:
				var stride:=clampf((1.-incoming)*5.12,.25,1.)
				spy.walk(starts[i].direction_to(end)*(3.321*stride),dt,HALL_BOUNDS,w.clock)
			else:
				face(role_id,lead.eye_position(),dt)
			spy.position=starts[i].lerp(end,incoming)
			w.view.sync_shadow(RIGS[i])
		else:
			total+=1
			spy.position=arms[i]
			face(role_id,lead.eye_position(),dt)
		if incoming>.77 and tension>.001:
			var normal:=Vector3(.29*sign_x,.51,sign_z).normalized()
			var grip:Vector3=holds[i%2][i/2]+normal*(.082 if i>=2 else .064)
			var fingers:=Vector3(-sign_x*.765,.62,-sign_z*.24)
			hands.touch(spy,sign_x*sign_z<.0,grip,normal,fingers,tension*smoothstep(.77,.998,incoming),.71)
	held_by=total
	var group_focus:Vector3=lead.position+Vector3.UP*(1.087-lift)
	lens(lead.position+Vector3(.16,2.681,-3.841),group_focus,lerpf(41.,59.,lift),dt)
	if lift>=1.:w.tasks.complete()

func shatter(k:int) -> void:
	var plank:Node3D=supports[k]
	plank.hide()
	broken.append(k)
	w.foley.play("timber",-10.)
	for j in 14:
		var g:=G.new()
		SET.box(g,Vector3.ZERO,Vector3(.303,.206,.395),SET.TIMBER if j%3 else SET.BRASS)
		var from:Vector3=plank.position+Vector3(.23*(j-7),.147,.0)
		var push:=Vector3(cos(j*1.817)*1.883,2.115+.577*(j%4),sin(j*1.715)*2.347)
		debris.append({"part":g.finish(roof,from),"velocity":push})

func smash(dt:float) -> void:
	if state=="rafters":
		lead.play(time,dt,"crouch",landing,.628)
		lead.face_direction(landing-lead.position,dt,11.)
	elif state=="drop":
		var elapsed:=time+snap
		ready=time>.319 and time<.996
		if leap(origin,landing,elapsed,1.31,dt,12.914):
			lead.get_node("Ground").show()
			if snap>.0:
				shatter(number)
				success+=1
				enter("land",false)
			else:
				misses+=1
				enter("rafters",false)
				say("Angada","Drive down from the top of the leap.",1.867)
	elif state=="land":
		lead.position=landing-Vector3.UP*.593*smoothstep(.0,.312,time)
		lead.play(time,dt,"crouch",landing,.82)
		if time>.544:
			number+=1
			if number>=COLUMNS.size():
				w.chosen.viii_roof=misses
				tell("call","finish")
				return
			enter("rafters",false)
	var p:Vector3=lead.position.lerp(landing,.284)
	lens(p+Vector3(.0,4.132,5.693),p+Vector3.UP*.883,54.,dt)

func fly(dt:float,axis:Vector2) -> void:
	if state=="side":
		lead.play(time,dt,"ready",WALL)
		lens(lead.position+Vector3(.0,4.07,5.744),lead.position+Vector3.UP,52.,dt)
		return
	# Successive roofs break the descent to the rally point. Every
	# missed lane costs only this interval, never the return journey.
	var guard:="archer0" if flank=="west" else "archer1"
	var target:float=AIR[number]*side
	var span:=1.997+(.321 if familiar else .0)+minf(.877,misses*.221)
	var u:=clampf(time/span,.0,1.)
	rung=move_toward(rung,target if launched else rung+axis.x*3.98,dt*5.685)
	rung=clampf(rung,-3.483,3.483)
	var progress:float=(number+u)/AIR.size()
	var p:=origin.lerp(landing,progress)+Vector3(rung,2.451*4.*u*(1.-u),.0)
	lead.position=p
	lead.face_direction(Vector3.BACK,dt,7.9)
	lead.play(.144+u*.931,dt,"leap",landing)
	lead.get_node("Ground").visible=progress>.984
	for i in 2:aim_bow("archer"+str(i),p+Vector3.UP,dt,u)
	mark=Vector3(target,p.y,lead.position.z)
	distance=absf(target-rung)
	if u>.677 and not ready:
		ready=true
		var position_at:=origin.lerp(landing,float(number+1)/AIR.size())
		for lane in [-2.49,.0,2.49]:
			if absf(lane-target)<.123:continue
			shoot(archers[guard].loose_arrow(),position_at+Vector3(lane,1.,.0),span*.323)
	if u>=1.:
		if distance<1.097:
			number+=1
			success=number
			if number>=AIR.size():
				w.chosen.viii_volleys=misses
				w.tasks.complete()
				return
		else:
			misses+=1
			say("Angada","Through the gap.",1.274)
		launched=false
		ready=false
		time=.0
	lens(Vector3(.0,p.y+3.765,p.z+6.06),Vector3(.0,p.y+.862,p.z-1.33),54.,dt)

func step(dt:float,axis:Vector2) -> void:
	for i in range(debris.size()-1,-1,-1):
		var splinter:Dictionary=debris[i]
		splinter.velocity.y-=9.81*dt
		splinter.part.position+=splinter.velocity*dt
		splinter.part.rotation.x+=dt*4.191
		if splinter.part.position.y<7.928:
			splinter.part.queue_free()
			debris.remove_at(i)
	match state:
		"front","launch":approach(dt,axis)
		"audience","word":parley(dt,axis)
		"accept","carry":captors(dt)
		"rafters","drop","land":smash(dt)
		"side","cross":fly(dt,axis)

func press() -> void:
	match state:
		"front","audience":destination=mark
		"word":
			if selected==1:
				misses+=1
				say("Angada","First, Rama’s offer of peace.",1.705)
			else:tell("peace+challenge","finish")
		"accept":
			if held_by==4:enter("carry",false)
			else:say("Angada","Wait for all four.",.981)
		"rafters":
			snap=.0
			ready=false
			enter("drop",false)
		"drop":
			if ready and snap<=.0:
				snap=.197
				w.foley.play("timber",-13.)
		"side":
			flank="east" if selected else "west"
			side=1. if selected else -1.
			w.chosen.viii_line=flank
			familiar=flank in w.chosen.get("viii_gates",[]) or flank in w.chosen.get("viii_court_route",[])
			enter("cross")
		"cross":launched=true

func verb() -> String:
	match state:
		"front":return "Go south"
		"audience":return "Approach"
		"word":return "Speak"
		"accept":return "Leap" if held_by==4 else "Wait"
		"rafters":return "Leap"
		"drop":return "Stamp" if ready else "Rise"
		"side":return "Choose"
		"cross":return "Evade"
	return ""

func hint() -> String:
	match state:
		"front":return "Reach the southern standard and leap to the palace."
		"audience":return "Stand where the assembly can hear you."
		"word":return "Begin as Rama asked. Give his whole message."
		"accept":return "Leap when all four have hold of you.  %d / 4" % held_by
		"rafters":return "Leap above the next beam.  %d / 3" % (number+1)
		"drop":return "Stamp down at the top of the leap."
		"side":return "Choose an exit. A road you saw on the way in gives a longer warning."
		"cross":return "Move between the arrows as you descend.  %d / 4" % number
	return ""

func report(data:Dictionary) -> void:
	data.held_by=held_by
	data.strike=ready
	data.released=launched
	data.pieces=broken
