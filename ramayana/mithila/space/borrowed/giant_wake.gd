extends "res://mithila/space/borrowed/giant_stage.gd"
const FILE=preload("res://mithila/space/kosala/column.gd")
const BED:=Vector3(.0,.0,-12.)
const POSTS_WAKING:=[Vector3(-6.23,.0,-11.68),Vector3(-4.384,.0,-16.691),Vector3(4.941,.0,-16.751)]
const NAMES:=["the vessel","the conch","the water"]
var sentry
var column
var impulse:=.0
var whistle:Node3D
var mark_step:=.0
var now:=.0
var first:=0
var windows:=[]
var extinguish:=.0
var track:=.0
var goal:=0

func setup() -> void:
	lead.hide()
	chief(BED)
	listener="kumbhakarna"
	match mode:
		"giant_wake","giant_weight":
			sovereign(Vector3(-7.882,.0,-8.449),2.156)
			sentry=actor("guard","ferryman",Vector3(-5.524,.0,-8.416),-2.473)
			room()
			rest(.0)
			if mode=="giant_wake":
				listener="guard"
				tell("order","first")
			else:
				column=FILE.new()
				column.begin(w,true)
				column.root.reparent(stage,false)
				for id in column.columns:
					if not str(id).begins_with("gaja") and id!="ColumnShade":column.columns[id].hide()
				column.ground.visible_instance_count=3
				show("ravana",false)
				elephants(.0)
				tell("heavy","lead")
		"giant_counsel":
			field("north",false)
			sovereign(BED+Vector3(-1.746,.0,5.658),2.593)
			listener="ravana"
			tell("brother","answer")
		"giant_armour":
			field("north",false)
			spike=spear()
			spike.position=BED+Vector3(-4.376,3.477,-4.871)
			sovereign(BED+Vector3(4.712,.0,-2.473),-1.058)
			enter("weapon")

func room() -> void:
	var g:=G.new()
	var floor:=Color("462b38")
	SET.box(g,BED+Vector3(.0,-.077,.0),Vector3(38.76,.151,28.1),SET.SHADE)
	SET.box(g,BED+Vector3(.0,.019,.0),Vector3(7.346,.037,11.677),floor)
	for side:float in [-1.,1.]:
		SET.box(g,BED+Vector3(side*3.351,.047,.0),Vector3(.133,.047,11.673),GOLD)
		for k in 5:
			var column_at:=BED+Vector3(side*9.938,.0,-10.3+k*4.686)
			g.rod(column_at,column_at+Vector3.UP*13.,.661,.626,SET.TIMBER,11)
			g.rod(column_at,column_at+Vector3.UP*1.431,.884,.774,SET.BRASS,11)
	SET.box(g,BED+Vector3(.0,5.86,-12.331),Vector3(36.5,11.7,.633),floor)
	var vessel:Vector3=POSTS_WAKING[0]
	g.rod(vessel,vessel+Vector3.UP*1.216,.413,.767,SET.BRASS,17)
	g.rod(vessel+Vector3.UP*1.216,vessel+Vector3.UP*1.236,.763,.777,Color("e5c891"),17)
	var conch:Vector3=POSTS_WAKING[1]
	g.rod(conch,conch+Vector3.UP*.862,.281,.297,SET.TIMBER,9)
	for j in 6:
		var p:=conch+Vector3(j*.103-.248,1.121-.146*j*.11,.0)
		g.oval(p,Vector3(.147,.266-.031*j,.219-.019*j),Color("f4ddbb"),8)
	var well:Vector3=POSTS_WAKING[2]
	g.oval(well+Vector3.UP*.483,Vector3(.413,.543,.406),AMBER,8)
	g.rod(well+Vector3.UP*.736,well+Vector3.UP*1.06,.289,.297,GOLD,10)
	g.rod(well+Vector3.UP*1.061,well+Vector3.UP*1.07,.262,.262,Color("679fb5"),10)
	g.finish(stage)

func rest(grow:float) -> void:
	var sleep_weight:=1.-grow
	var cycle:=sin(age*1.743)
	giant.position=BED
	giant.rotation.y=.0
	giant.acting(giant.rest_clip,.0,time,w.clock,{},.0,"look",sentry.eye_position(),true)
	if sleep_weight>.002:w.props.family.body(giant).recline(sleep_weight,.0,(.321+.013*cycle)*sleep_weight,sleep_weight)

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if id=="kumbhakarna" and mode in ["giant_wake","giant_weight"] and (state!="dialogue" or reading[talk_line][2]!="giant-eyes-0" and reading[talk_line][2]!="giant-eyes-1"):
		rest(.0)
		return
	super.face(id,focus,dt,gesture,weight,mood)

func arrive(phase:String) -> void:
	match phase:
		"first":
			show("ravana",false)
			enter("station")
		"station":
			mark=POSTS_WAKING[number]
			destination=Vector3.INF
			# Keep the route outside the arm of the sleeper.
			windows=[Vector3(.0,.0,-19.557)] if number==2 else []
			if number==2:windows.push_front(Vector3(-4.273,.0,-19.253))
		"answer":options=["The warning he ignored","The houses below"]
		"weapon":mark=spike.position-Vector3.UP*3.477
		"march":mark=Vector3(.0,.0,-25.406)

func elephants(dt:float) -> void:
	column.time=age
	column.rate=move_toward(column.rate,1. if state=="pace" else .0,dt*3.291)
	track+=dt*column.rate*2.693
	column.distance=track
	for j in 3:
		var pos:=BED+Vector3(-5.369+track-j*4.638,.0,1.612)
		pos.y=1.384*(1.-smoothstep(.687,3.177,absf(pos.x)))
		column.elephant(j,FILE.turn(pos,.0,PI*.5))

func station(dt:float,axis:Vector2) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.166:
		destination=Vector3.INF
		windows.clear()
	elif destination.is_finite():
		var p:Vector3=windows[0] if not windows.is_empty() else destination
		if not windows.is_empty() and p.distance_to(sentry.position)<.586:windows.pop_front()
		wish=((p-sentry.position)*1.46).limit_length(1.)
	var breath:=sin(age*1.743)
	var wind:=Vector3.ZERO
	if number>0 and breath>.631 and sentry.position.z< -15.24:
		wind=Vector3(.0,.0,-2.12)*smoothstep(.631,1.,breath)
	sentry.walk(wish*4.131+wind,dt,FIELD,w.clock)
	var p:Vector3=sentry.position
	if p.z>-17.73 and p.z< -6.04 and absf(p.x)<3.236:
		if p.z< -16.22:p.z=-17.741
		else:p.x=3.251 if p.x>.0 else -3.251
		sentry.position=p
	w.view.sync_shadow("ferryman")
	distance=p.distance_to(mark)
	playing=wish.length()>.115
	ready=breath<.326 and distance<1.463
	var q:=p.lerp(BED,.217)
	lens(q+Vector3(.0,7.981,4.811),q+Vector3.UP*.537,53.,dt)
	if state=="use":
		face("guard",mark+Vector3.UP,dt,"strike",sin(PI*time/.617))
		if time>.61:
			success+=1
			number+=1
			if number==3:w.tasks.complete()
			elif number==1:tell("breath","station")
			else:enter("station")

func signal_walk(dt:float) -> void:
	elephants(dt)
	var level:=smoothstep(.0,1.681,time) if state=="rise" else .0
	rest(level)
	face("guard",giant.eye_position(),dt)
	var position_x:=track-5.369-goal*4.638
	ready=sin(time*2.531)>.316-minf(.991,.164*misses)
	if state=="pace" and position_x>.137:
		scatter(BED+Vector3(.0,.171,1.641),.452,SET.SHADE,7)
		success+=1
		goal+=1
		enter("rise" if goal>=3 else "lead",false)
	if state=="rise" and level>=1.:
		w.chosen.ix_awakened=true
		tell("eyes","finish")
	var p:=BED+Vector3(.0,1.262,.0)
	lens(p+Vector3(6.771,8.281,9.83),p+Vector3.UP*level*2.776,55.,dt)

func arm(dt:float,axis:Vector2) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.146:destination=Vector3.INF
	elif destination.is_finite():wish=((destination-giant.position)*.59).limit_length(1.)
	giant.walk(wish*5.137,dt,FIELD,w.clock)
	distance=giant.position.distance_to(mark)
	playing=wish.length()>.09
	if state=="march":
		wield(spike,mark,.136)
		if distance<2.371:
			w.chosen.ix_weapon=true
			tell("march","finish")
	var p:Vector3=giant.position
	lens(p+Vector3(3.736,6.213,11.853),p+Vector3(.0,4.043,-2.231),53.,dt)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"station","use":
			rest(.0)
			station(dt,axis)
		"lead","pace","rise":signal_walk(dt)
		"answer":
			face("kumbhakarna",lord.eye_position(),dt)
			face("ravana",giant.eye_position(),dt)
			lens(BED+Vector3(8.672,4.531,8.612),BED+Vector3(.0,4.431,2.832),57.,dt)
		"weapon","march":arm(dt,axis)

func press() -> void:
	match state:
		"station":
			if distance>1.463:destination=mark
			elif ready:
				# Preserve the current station for posing.
				state="use"
				time=.0
				destination=Vector3.INF
				w.foley.play("timber",-17.)
			else:say("Guard","Wait for the breath to pass.",1.157)
		"lead":
			if ready:enter("pace",false)
			else:misses+=1
		"answer":
			w.chosen.ix_brother="counsel" if selected==0 else "homes"
			tell("truth+city+family" if selected==0 else "city+truth+family","finish")
		"weapon":
			if distance>2.337:destination=mark
			else:
				enter("march",false)
				w.foley.play("timber",-14.)
		"march":destination=mark

func hint() -> String:
	match state:
		"station":return "Reach %s. Act between breaths." % NAMES[number]
		"lead":return "Send the next elephant when its mark turns gold.  %d / 3" % goal
		"answer":return "As Kumbhakarna, choose how to begin."
		"weapon":return "Take up your spear."
		"march":return "Carry the spear to the gate."
	return ""

func verb() -> String:
	match state:
		"station":return "Proceed" if distance>1.463 else "Signal" if ready else "Wait"
		"lead":return "Forward"
		"answer":return "Answer"
		"weapon":return "Take" if distance<2.337 else "Approach"
		"march":return "March"
	return ""

func overlay(g) -> void:
	if state=="lead" or state=="station":
		var p:=Vector2(g.size.x*.5,g.size.y-146.)
		g.draw_arc(p,25.,.0,TAU,36,g.CREAM,2.411,true)
		g.diamond(p,17. if ready else 9.,g.GOLD if ready else g.CREAM,ready)

func report(data:Dictionary) -> void:
	data.goal=goal
	data.near=distance<1.463
