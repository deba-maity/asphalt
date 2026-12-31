extends "res://mithila/space/borrowed/giant_stage.gd"
const FILE=preload("res://mithila/space/kosala/column.gd")
const BED:=Vector3(.0,.0,-12.)
const AISLE:=Vector3(-18.32,.0,-12.)
const MARCH_HEIGHT:=600.*2.*.73
const HALL:=Rect2(-44.,-59.,88.,94.)
const POSTS_WAKING:=[Vector3(-20.4,.0,-19.7),Vector3(-18.9,.0,-39.9),Vector3(18.9,.0,-39.9)]
const NAMES:=["the vessel","the conch","the water"]
var sentry
var column
var saved_far:=.0
var windows:=[]
var track:=.0
var goal:=0
var lamps:Array[MeshInstance3D]=[]
var last_breath:=-1
var last_swell:=-1

func setup() -> void:
	lead.hide()
	chief(BED)
	listener="kumbhakarna"
	match mode:
		"giant_wake","giant_weight":
			sovereign(Vector3(-22.9,.0,-15.1),2.156)
			sentry=actor("guard","ferryman",Vector3(-21.84,.0,-15.2),-2.473)
			if mode=="giant_wake":sentry.studio_fit.assign(sentry,"siegedrummer")
			room()
			rest(.0)
			if mode=="giant_wake":
				listener="guard"
				tell("order","first")
			else:
				column=FILE.new()
				column.begin(w,true,"WarElephant")
				column.root.reparent(stage,false)
				for id in column.columns:
					if not str(id).begins_with("gaja") and id not in ["GajaGold","ColumnShade"]:column.columns[id].hide()
				column.ground.visible_instance_count=3
				show("ravana",false)
				elephants(.0)
				tell("heavy","lead")
		"giant_counsel":
			field("north",false)
			sovereign(BED+Vector3(-2.7,.0,12.83),2.593)
			listener="ravana"
			tell("brother","answer")
		"giant_armour":
			field("north",false)
			spike=spear()
			spike.position=BED+Vector3(-8.61,3.477*GROWTH,-5.741)
			sovereign(BED+Vector3(11.24,.0,-2.473),-1.058)
			enter("weapon")

func room() -> void:
	var chamber:=preload("res://mithila/space/borrowed/sleeping_hall.gd").new()
	var g:=G.new()
	# Suspended temple lamps move with the sleeper's breath. The guard has
	# a visual warning of the crosswind even with the sound turned down.
	var brass:=G.new()
	brass.rod(Vector3.ZERO,Vector3.DOWN*2.92,.018,.022,SET.BRASS,6)
	for j in 3:
		var edge:=Vector3(cos(j*TAU/3.)*.35,-3.48,sin(j*TAU/3.)*.35)
		brass.rod(Vector3.DOWN*2.8,edge,.014,.021,GOLD,6)
	brass.rod(Vector3.DOWN*3.62,Vector3.DOWN*3.47,.09,.41,SET.BRASS,12)
	brass.rod(Vector3.DOWN*3.47,Vector3.DOWN*3.42,.415,.414,GOLD,12)
	brass.oval(Vector3.DOWN*3.34,Vector3(.071,.184,.067),Color("ffbf59"),7)
	for side:float in [-1.,1.]:
		for k in 4:
			var lamp:MeshInstance3D
			if lamps.is_empty():lamp=brass.finish(stage)
			else:
				lamp=lamps[0].duplicate()
				stage.add_child(lamp)
			lamp.position=Vector3(15.93*side,7.23,-11.-k*9.15)
			lamps.append(lamp)
			chamber.suspend(lamp.position,side)
	chamber.build(stage,POSTS_WAKING[0],w.district.scenery)
	var floor:=Color("702338")
	floor.a=182./255. # woven bedspread, slot 11
	SET.box(g,BED+Vector3(.0,-.12,.0),Vector3(38.76,.151,28.1),Color("201b2c"))
	SET.box(g,BED+Vector3(.0,.019,.0),Vector3(7.346,.037,11.677),floor)
	for side:float in [-1.,1.]:
		SET.box(g,BED+Vector3(side*3.351,.047,.0),Vector3(.133,.047,11.673),Color("712e24"))
		for trim:float in [-.056,.056]:
			SET.box(g,BED+Vector3(side*3.351+trim,.072,.0),Vector3(.009,.005,11.673),SET.BRASS)
	var hall:=g.finish(stage)
	hall.material_override=chamber.ink
	hall.scale=Vector3(GROWTH,2.,GROWTH)
	hall.position=BED-BED*hall.scale
	g=G.new()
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
	if sleep_weight>.002:w.props.family.body(giant).fall(sleep_weight,.321+.013*cycle)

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
			windows.clear()
			if number==2:windows=[Vector3(-19.15,.0,-43.7),Vector3(19.15,.0,-43.7)]
		"answer":options=["The warning he ignored","The houses below"]
		"weapon":mark=Vector3(spike.position.x,.0,spike.position.z)
		"march":mark=Vector3(.0,.0,-25.406)

func elephants(dt:float) -> void:
	column.time=age
	column.rate=move_toward(column.rate,1. if state=="pace" else .0,dt*3.291)
	track+=dt*column.rate*3.91
	column.distance=track
	# The plated giant fills the bed. Bring each rider through the aisle
	# beside the resting palm, keeping all four contacts on solid ground.
	for j in 3:
		var pos:=AISLE+Vector3.BACK*(16.569-track+j*5.138)
		column.elephant(j,FILE.turn(pos,.0,PI))

func station(dt:float,axis:Vector2) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.166:
		destination=Vector3.INF
		windows.clear()
	elif destination.is_finite():
		var p:Vector3=windows[0] if not windows.is_empty() else destination
		if not windows.is_empty() and p.distance_to(sentry.position)<.586:windows.pop_front()
		# Stop within striking distance, clear of the rim. A breath can
		# still blow the guard away and the player can still steer freely.
		elif windows.is_empty() and p==mark:
			p+=mark.direction_to(sentry.position)*1.17
		wish=((p-sentry.position)*1.46).limit_length(1.)
	var breath:=sin(age*1.743)
	var wind:=Vector3.ZERO
	if number>0 and breath>.631 and sentry.position.z< -34.:
		wind=Vector3(.0,.0,-2.12)*smoothstep(.631,1.,breath)
	sentry.walk(wish*5.941+wind,dt,HALL,w.clock)
	var p:Vector3=sentry.position
	if p.z> -41.5 and p.z<17.5 and absf(p.x)<17.1:
		if p.z< -40.6:p.z=-41.51
		else:p.x=17.11 if p.x>.0 else -17.11
		sentry.position=p
	w.view.sync_shadow("ferryman")
	distance=p.distance_to(mark)
	playing=wish.length()>.115
	ready=breath<.326 and distance<1.463
	var q:=p+((mark-p)*.33).limit_length(3.4)
	lens(q+Vector3(.0,10.41,6.46),q+Vector3.UP*.537,53.,dt)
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
	var position_x:=track-16.569-goal*5.138
	ready=sin(time*2.531)>.316-minf(.991,.164*misses)
	if state=="pace" and position_x>.137:
		scatter(AISLE+Vector3(.439,.118,-.72),.452,SET.SHADE,7)
		stamp(AISLE,.39)
		success+=1
		goal+=1
		enter("rise" if goal>=3 else "lead",false)
	if state=="rise" and level>=1.:
		stamp(sentry.position+Vector3.RIGHT*3.71,1.12)
		w.chosen.ix_awakened=true
		tell("eyes","finish")
	# Follow the animal giving the next signal from the approach side.
	# The opposite view puts the giant's knee between it and the player.
	var leader:=clampf(position_x,-16.57,.0)
	var p:=AISLE+Vector3(2.11,2.66,-leader-.56)
	var camera_at:=p+Vector3(-12.43,3.64,-7.65)
	var opening:=smoothstep(.0,.68,level)
	var wide:=BED+Vector3(-23.62,19.84,32.65)
	var target:=BED+Vector3(.0,6.23+level*17.79,.97)
	lens(camera_at.lerp(wide,opening),p.lerp(target,opening),lerpf(49.,63.,opening),dt)

func arm(dt:float,axis:Vector2) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.146:destination=Vector3.INF
	elif destination.is_finite():wish=((destination-giant.position)*.59).limit_length(1.)
	lumber(wish*5.137,dt)
	distance=giant.position.distance_to(mark)
	playing=wish.length()>.09
	if state=="march":
		wield(spike,mark,.136)
		if distance<2.371:
			w.chosen.ix_weapon=true
			tell("march","finish")
	var p:Vector3=giant.position
	lens(p+Vector3(12.33,15.91,35.87),p+Vector3(.0,18.41,-2.231),68.,dt)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"station","use":
			rest(.0)
			station(dt,axis)
		"lead","pace","rise":signal_walk(dt)
		"answer":
			face("kumbhakarna",lord.eye_position(),dt)
			face("ravana",giant.eye_position(),dt)
			lens(BED+Vector3(22.83,2.13,34.62),BED+Vector3(.0,20.43,2.832),68.,dt)
		"weapon","march":arm(dt,axis)

func shot(id:String,other:String,dt:float) -> bool:
	var line:String=reading[talk_line][2]
	if line=="giant-heavy-0":
		var guard:Vector3=eye("guard")
		lens(guard+Vector3(2.32,.09,-.73),guard+Vector3(.17,-.26,.37),36.,dt)
		return true
	if line=="giant-heavy-1":
		var flank:=AISLE+Vector3(.0,2.42,16.57)
		lens(flank+Vector3(-5.64,.26,-6.32),flank+Vector3(.0,-.35,1.1),41.,dt)
		return true
	if line=="giant-order-1":
		# Look past the guard and the bronze vessel at the sleeping king.
		var guard:Vector3=sentry.position
		lens(guard+Vector3(-4.14,1.13,4.83),guard+Vector3(2.44,2.06,-2.72),51.,dt)
		return true
	if line!="giant-march-0":return super.shot(id,other,dt)
	# Yuddha 65 gives the form on the march in bow lengths. Each
	# unflexed limb of the field bow in scripts/bow.gd measures .73.
	# Use the distant form only for the sighting over the rampart.
	if saved_far==.0:
		saved_far=w.view.camera.far
		w.view.camera.far=2400.
		var crown_height:float=giant.eye_position().y-giant.position.y+.15*giant.scale.y
		giant.scale*=MARCH_HEIGHT/crown_height
		giant.position=Vector3(.0,.0,-1024.)
		giant.rotation.y=.0
		spike.hide()
		lord.position=Vector3(-3.2,.0,-13.)
		lord.rotation.y=PI
		w.district.grade.set_shader_parameter("dread",.6)
		stamp(Vector3(-.44,.11,-18.72),1.39)
	var rise:=1. if w.director.profile.reduce_motion else smoothstep(.0,2.34,time)
	lens(Vector3(.0,1.06,-6.17),Vector3(.0,lerpf(57.,437.,rise),-1024.),57.,dt)
	return true

func tick(dt:float,axis:Vector2) -> void:
	if mode in ["giant_wake","giant_weight"]:
		# Every exhalation drains the amber light in the sleeping hall.
		var breath:=.5+.5*sin(age*1.743)
		var dim:=.41+.27*breath
		var inhale:=floori((age*1.743+1.81)/TAU)
		if inhale!=last_breath:
			last_breath=inhale
			w.director.audio.effect("kosala-breath",-15.,.54)
		var swell:=floori((age*1.743-.73)/TAU)
		if swell!=last_swell:
			last_swell=swell
			w.impact("thermal",-20.,.61)
			if state=="station":w.impact("iron",-29.,.82)
		for lamp in lamps:
			var wave:=sin(age*1.743+lamp.position.z*.039)
			lamp.rotation.x=.21*wave+.041*sin(age*3.486)
		if state=="rise":dim=lerpf(dim,.94,smoothstep(.0,1.63,time))
		if state=="dialogue" and reading[talk_line][2]=="giant-eyes-0":
			dim=.92-.63*smoothstep(.0,.96,time)
		w.district.grade.set_shader_parameter("dread",.56 if w.director.profile.steady_light else dim)
	super.tick(dt,axis)

func leave() -> void:
	if saved_far>.0:w.view.camera.far=saved_far
	w.district.grade.set_shader_parameter("dread",.0)
	super.leave()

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
