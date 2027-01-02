extends RefCounted

# The chase is flown relative to the moving carriage. A bank changes which
# wing reaches the bow, and the same side leads the first pass over the roof.
const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
const FLIGHT=preload("res://mithila/space/borrowed/sky_cart.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const FLOWERS=preload("res://mithila/space/borrowed/hunt_flowers.gd")
const START:={"wing_lift":"lift","wing_bow":"aim","wing_chariot":"cloth","wing_last":"bar"}
const SWEEP:=1.36
const CONTACT:=.77
const STRIKE:=["bow","cloth","wheel","bar"]
const DODGE:=["warning","volley"]
const PASSIVE:=["swoop","stagger","ahead","fall","bank","ground"]
var w
var cart:=FLIGHT.new()
var bird:=BIRD.new()
var mode:=""
var state:=""
var from:=""
var age:=.0
var t:=.0
var side:=1.
var current:=Transform3D.IDENTITY
var right:=Vector3.LEFT
var ahead:=Vector3.BACK
var lane:=Vector2.ZERO
var velocity:=Vector2.ZERO
var assist:=.0
var tap_target:=Vector2.ZERO
var tap_left:=.0
var near:=.0
var passes:=0
var hits:=0
var misses:=0
var waiting:=false
var threatened:=Vector2.ZERO
var bolt:=Vector3.ZERO
var strike_at:=Vector3.ZERO
var wing_angle:=.0
var beat:=.0
var part:=0
var first:=true
var thermal:Array[MultiMeshInstance3D]=[]
var drop_start:=Vector3.ZERO
var drop_flower:=Vector3.ZERO
var landed:=Vector3.ZERO
var tap_to_commit:=false
var reach:=.0
var touched:=false
var last_prompt:=""
var last_extra:=""
var acted:=false
var known:=-1.
var closure:=.0
var pulling:=false
var rush:=-1.
var dive_side:=1.
var early:=false
var ribbon:Node3D
var learnt:=false

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	for id in w.view.actors:
		var who=w.view.actors[id]
		who.visible=id in ["sita","warden"]
		who.walk_clearance=null
		if w.view.shadow_planes.has(id):w.view.shadow_planes[id].hide()
	known=1. if w.chosen.get("sky_path","Banyan stair")=="Shingle" else -1.
	learnt=w.chosen.get("iv_wrist","")=="string"
	side=-1. if w.chosen.get("wing_path","shade" if known<.0 else "sun")=="shade" else 1.
	cart.build(w,mode=="wing_bow",mode!="wing_last",mode=="wing_last")
	ribbon=FLOWERS.put_on(w,w.tasks.stage)
	if mode=="wing_last" and ribbon:
		var single:=G.new()
		FLOWERS.flower(single,Vector3.ZERO,w.chosen.iv_blossom=="white")
		cart.blossom=single.finish(w.tasks.stage)
		cart.blossom.hide()
	bird.build(w.tasks.stage)
	part=0 if side>0. else 1
	lane=Vector2(.0,1.86) if mode=="wing_lift" else Vector2(-side*1.43,.47)
	if mode=="wing_lift":
		for s in [-1.,1.]:make_current(s)
		w.impact("call",-11.,1.)
	set_state(START[mode])
	pose(.0)

const CALLS:=[
	["Sita","Jatayu! Tell Rama which way we went!"],
	["Jatayu","Dasharatha was my friend. Ravana, you must pass me first."],
	["Jatayu","No more arrows."],
	["Narrator","Ravana’s blade cut through Jatayu’s wings."],
	["Narrator","Sita let a flower fall. They were flying south."],
	["Sita","Save your strength. My husband will find you."]
]
var spoken:=-1
var spoken_until:=.0

func call_out(index:int,span:float) -> void:
	spoken=index
	spoken_until=age+w.director.audio.event_span(CALLS[index],span)

func set_state(next:String) -> void:
	match next:
		"lift":call_out(0,3.72)
		"bow":call_out(2,1.3)
		"bar":call_out(5,3.45)
		"fall":call_out(3,3.146)
		"ground":call_out(4,2.88)
	state=next
	t=.0
	near=.0
	assist=.0
	tap_left=.0
	tap_to_commit=false

func in_play() -> bool:
	return assist>.0 or tap_left>.0 or (state in DODGE and acted)

func make_current(sign_x:float) -> void:
	# The spiral rises through the moving target, legible without the HUD.
	var g:=G.new()
	var tint:=Color("fcd274") if sign_x>0. else Color("fff9e3")
	g.section(Vector3(-.131,.0,.0),Vector3(.0,.041,.041),Vector3(.117,.0,.0),Vector3(.0,-.041,.027),tint.darkened(.18),tint)
	var shape:=g.finish(w.tasks.stage)
	var leaves:=MultiMeshInstance3D.new()
	leaves.multimesh=MultiMesh.new()
	leaves.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	leaves.multimesh.mesh=shape.mesh
	leaves.multimesh.instance_count=27
	leaves.material_override=shape.material_override
	leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.tasks.stage.add_child(leaves)
	shape.queue_free()
	thermal.append(leaves)

func spiral() -> void:
	for i in thermal.size():
		var cloud:=thermal[i]
		cloud.visible=state=="lift"
		if not cloud.visible:continue
		var s:=-1. if i==0 else 1.
		cloud.global_position=in_air(Vector2(3.03*s,-1.07),6.94)
		for j in 27:
			var a:=s*(age*2.71+j*1.647)
			var y:=fposmod(age*1.63+j*.173,4.2)-2.1
			var offset:=Vector3(cos(a),.0,sin(a))*(.742+.14*y)+Vector3.UP*y
			cloud.multimesh.set_instance_transform(j,Transform3D(Basis.from_euler(Vector3(a,.58*a,y)),offset))

func in_air(offset:Vector2,distance:float) -> Vector3:
	return current.origin+Vector3.UP*(1.23-offset.y)+right*offset.x-ahead*distance

func aim() -> Vector2:
	match state:
		"lift":return Vector2(3.03*side,-1.07)
		"run":return wake()
		"bow":return Vector2(1.66,-.08)
		"cloth":return Vector2(2.51*side,-1.91)
		"wheel":return Vector2(2.48*side,1.71)
		"bar":return Vector2(1.85,-.76)
		"warning","volley":
			if passes==0:
				return Vector2(threatened.x+(-3.41 if threatened.x>.0 else 3.41),threatened.y)
			return Vector2(threatened.x,threatened.y+(-2.678 if threatened.y>.0 else 2.678))
	return lane

func seek() -> Vector2:
	if state in PASSIVE or state=="aim":return Vector2.ZERO
	return ((aim()-lane)*1.24-velocity*.129).limit_length(1.)

func distance() -> float:
	return lane.distance_to(aim())

func ready() -> bool:
	if state in PASSIVE or state=="aim" or state in DODGE:return false
	if state=="run" and closure<1.:return false
	if state=="bar" and t<1.39:return false
	return near>=.105 and distance()<=.96

func choose(next:float) -> void:
	if side==next or not choose_side():return
	side=next
	if state=="cloth" or state=="wheel":part=0 if side>.0 else 1
	near=.0

func choose_side() -> bool:
	return state=="lift" or state=="cloth" and hits==0 or state=="wheel"

func wake() -> Vector2:
	# Fly through the moving slipstream. A route watched in chapter III
	# is easier to follow when the wind changes above the sal trees.
	var strength:=.509 if side==known else .876
	var drift:=sin(t*1.386)*strength*(1.-closure*.52)
	return Vector2(-side*1.456+drift,-.467+.397*cos(t*1.743))

func overtake(dt:float) -> void:
	var radius:=1.86 if side==known else 1.534
	pulling=distance()<radius
	if pulling:
		var push:float=.459+.174*(1.-distance()/radius)
		if w.chosen.get("iv_high_branch",false):push+=.077
		closure=minf(1.,closure+dt*push)
	elif closure<1.:closure=maxf(.0,closure-dt*.083)

func secondary() -> String:
	if mode!="wing_bow" or passes>0 or rush>.0:return ""
	if state=="warning" and t>(.548 if learnt else .742):return "Fold wings"
	if state=="volley" and t<.273:return "Fold wings"
	return ""

func alternate() -> void:
	if secondary().is_empty():return
	# Folding is a real bank with high lateral speed. It grants no
	# immunity to arrows. A late dive can still be hit.
	rush=.69
	dive_side=1. if threatened.x<.0 else -1.
	assist=.0
	tap_left=.0
	acted=true
	w.impact("wings",-11.,1.127)

func prompt() -> String:
	if state in PASSIVE:return ""
	if state=="aim" or state in DODGE:return "Bank"
	if not ready():return "Glide"
	return {"lift":"Climb","run":"Overtake","bow":"Break bow","cloth":"Tear silk","wheel":"Dive","bar":"Intercept"}.get(state,"Glide")

func advice() -> String:
	var steer:String="Stick" if w.touch else w.move_keys()
	match state:
		"lift":return steer+" to fly. Choose either current. You know the "+("left" if known<.0 else "right")+" bank."
		"run":
			if closure>=1.:return "Overtake him at the rail."
			return "Stay in the rising air behind the chariot." if pulling else "Follow the moving ring to gain on him."
		"aim":return "Watch where Ravana points his bow."
		"warning","volley":
			if not secondary().is_empty():return "Bank aside or dive for the bow before he reloads."
			return "Bank sideways out of the arrows." if passes==0 else "Climb or dive out of the arrows."
		"stagger":return "Open your wings. He will draw again."
		"bow":return "Fly at the hand that holds the bow."
		"cloth":return "Choose either corner of the canopy." if hits==0 else "Bank across to the other corner."
		"wheel":return "Dive under the rail. Strike the axle."
		"bar":return "Block his escape to the south."
	return ""

func point(p:Vector2) -> void:
	if state in PASSIVE:return
	if state=="aim" or state in DODGE:
		act()
		return
	var g=w.guide
	if choose_side():
		var here:=aim()
		var left:Vector2=g.projected(in_air(Vector2(-absf(here.x),here.y),gap()))
		var right_mark:Vector2=g.projected(in_air(Vector2(absf(here.x),here.y),gap()))
		choose(1. if p.distance_to(right_mark)<p.distance_to(left) else -1.)
	var target:Vector2=g.projected(in_air(aim(),gap()))
	if p.distance_to(target)<maxf(77.,g.size.y*.17) or ready():
		if not ready():tap_to_commit=true
		act()
		return
	# Screen taps away from the mark are a two-axis flight control.
	var center:Vector2=g.projected(in_air(Vector2.ZERO,gap()))
	var h:Vector2=g.projected(in_air(Vector2.RIGHT,gap()))
	var v:Vector2=g.projected(in_air(Vector2.DOWN,gap()))
	tap_target=Vector2((p.x-center.x)/maxf(1.,h.x-center.x),(p.y-center.y)/maxf(1.,v.y-center.y))
	tap_left=1.53
	tap_to_commit=false
	assist=.0

func act() -> void:
	if state in PASSIVE:return
	acted=true
	if state=="aim":
		waiting=true
		return
	if not ready():
		assist=2.516
		tap_left=.0
		return
	if state=="lift":
		w.chosen.wing_path="sun" if side>0. else "shade"
		set_state("run")
		velocity=Vector2(.0,-.831)
		w.impact("wings",-8.,1.21)
	elif state=="run":
		w.chosen.iv_ascent="familiar" if side==known else "crosswind"
		set_state("ahead")
		w.impact("call",-12.,.871)
	elif state in STRIKE:
		from=state
		if from=="cloth" and hits==0:w.chosen.iv_torn="left" if part==0 else "right"
		touched=false
		set_state("swoop")
		velocity=Vector2.ZERO
		w.impact("wings",-9.,.872)

func steer(axis:Vector2,dt:float) -> void:
	if state in PASSIVE:return
	assist=maxf(.0,assist-dt)
	tap_left=maxf(.0,tap_left-dt)
	var direction:=axis.limit_length(1.)
	if direction.length()>.117:
		acted=true
		assist=.0
		tap_left=.0
		tap_to_commit=false
	elif assist>.0:
		direction=seek()
	elif tap_left>.0:
		direction=((tap_target-lane)*1.56-velocity*.169).limit_length(1.)
	else:direction=Vector2.ZERO
	var wind:=Vector2(sin(age*.944),.56*cos(age*1.286))*(.611 if state=="cloth" else .147)
	rush-=dt
	if rush>.0:
		velocity=velocity.move_toward(Vector2(dive_side*8.651,1.325),dt*86.88)
	else:velocity=velocity.move_toward(direction*5.661+wind,dt*21.234)
	lane=(lane+velocity*dt).clamp(Vector2(-4.77,-3.05),Vector2(4.77,3.13))
	if state=="lift" and absf(lane.x)>.19 and assist<=.0:choose(signf(lane.x))
	elif state in ["cloth","wheel"] and choose_side() and absf(lane.x)>1.36 and axis.x*lane.x>.433:choose(signf(axis.x))
	if state=="run":overtake(dt)
	near=near+dt if distance()<=.96 else .0
	if tap_to_commit and ready():act()

func gap() -> float:
	if state=="lift":return 9.71
	if state=="run":return lerpf(9.71,5.7,smoothstep(.0,1.,closure))
	if state=="ahead":return 5.7-3.4*smoothstep(.0,1.26,t)
	if mode=="wing_bow":return 6.73
	return 5.72

func course(dt:float) -> void:
	# Keep the flight over the playable river valley. The final bearing
	# straightens south, so the direction seen here agrees with the clues.
	var theta:float=age*.218+[.013,.587,1.281,.0][START.keys().find(mode)]
	var path:=Vector3(26.*sin(theta),17.34+.93*sin(age*.811),-34.*cos(theta)-8.)
	var normal:=Vector3(26.*cos(theta),.0,34.*sin(theta)).normalized()
	if mode=="wing_last":
		var glide:=smoothstep(.0,2.9,t) if state in ["fall","ground"] else .0
		path=Vector3(3.31*sin(age*.378)*(1.-glide),17.97+glide*3.71,-12.+5.47*sin(age*.427)+glide*31.)
		normal=Vector3.BACK
	ahead=normal
	right=ahead.cross(Vector3.UP)
	var tilt:=.036*sin(age*2.067)
	if mode=="wing_chariot":tilt+=hits*.032*cos(age*4.183)
	current=Transform3D(Basis.looking_at(ahead,Vector3.UP,true)*Basis(Vector3.BACK,tilt),path)
	wing_angle=lerpf(wing_angle,clampf(velocity.x*.119,-.716,.716),1.-exp(-dt*7.619))

func fire() -> void:
	w.impact("shafts",-9.,.927)
	bolt=cart.bow_tip
	var delay:=.509
	strike_at=in_air(threatened,gap())+ahead*1.53
	set_state("volley")
	if waiting:
		assist=delay+.137
		waiting=false

func volley(dt:float) -> void:
	if state=="aim" and t>=1.23:
		threatened=lane
		set_state("warning")
		if waiting:assist=1.911
	elif state=="warning" and t>=.978:
		if assist>.0:waiting=true
		fire()
	elif state=="volley":
		var fraction:=t/.509
		cart.arrows(bolt,strike_at,Vector3.UP*1.3 if passes==0 else right*1.63,fraction)
		if t-dt<.509 and t>=.509:
			var safe:=absf(lane.x-threatened.x)>1.377 if passes==0 else absf(lane.y-threatened.y)>1.195
			if safe:
				if passes==0 and rush>-.382:
					early=true
					w.chosen.iv_breakbow="dive"
				passes+=1
				w.impact("swing",-13.,1.3)
			else:
				misses+=1
				w.impact("wings",-10.,.755)
				lane.y=minf(3.1,lane.y+.91)
				set_state("stagger")
		if fraction>=1.47:set_state("bow" if passes>=2 or early else "aim")
	elif state=="stagger" and t>.798:set_state("aim")
	if state!="volley":cart.arrows(bolt,strike_at,Vector3.ZERO,-1.)

func anchor() -> Vector3:
	match from:
		"bow":return cart.bow_tip
		"cloth":return cart.point(part)
		"wheel":return cart.point(part+2)
	return cart.king.tip

func impact() -> void:
	touched=true
	hits+=1
	match from:
		"bow":
			cart.archer.hide()
			w.chosen.iv_breakbow="dive" if early else "bank"
			w.impact("splinter",-8.,1.18)
		"cloth":cart.tear(part)
		"wheel":cart.wreck(part)
		"bar":
			w.impact("swing",-8.,.773)
			drop_start=bird.root.global_position
			drop_flower=cart.sita.palm(true)
			w.chosen.iv_flower_fell=true
			cart.blossom.show()
			landed=Vector3(.0,.0,-6.)
			set_state("fall")

func pass_end() -> void:
	match from:
		"bow":w.tasks.complete()
		"cloth":
			if hits==1:
				part=1-part
				side=-side
				set_state("cloth")
			else:set_state("wheel")
		"wheel":
			w.chosen.skywheel="east" if part==1 else "west"
			w.tasks.complete()

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	t+=dt
	steer(axis,dt)
	if mode=="wing_bow":volley(dt)
	if state=="ahead" and t>=1.22:w.tasks.complete()
	if state=="swoop" and t>=SWEEP:pass_end()
	if spoken==0 and age>=spoken_until:call_out(1,4.12)
	if state=="fall" and age>=spoken_until:set_state("ground")
	if state=="ground" and age>=spoken_until:w.tasks.complete()
	pose(dt)
	if prompt()!=last_prompt or secondary()!=last_extra:
		last_prompt=prompt()
		last_extra=secondary()
		w.guide.refresh()

func pose(dt:float) -> void:
	course(dt)
	spiral()
	var at:=in_air(lane,gap())
	var facing:=ahead
	var aim_at:=current.origin+Vector3.UP*1.381
	var effort:=clampf(.28-velocity.y*.117+absf(wing_angle)*.36,.07,.997)
	var fold:=.0
	var bank:=wing_angle
	var pitch:=clampf(velocity.y*.066,-.38,.27)
	var pull:=.0
	if state=="aim":pull=.415*smoothstep(.0,1.19,t)
	elif state=="warning":pull=.415+.465*smoothstep(.0,.91,t)
	elif state=="volley":pull=.89+.11*smoothstep(.0,.147,t)
	var slash:=smoothstep(.444,.818,t) if state=="swoop" else 1. if state in ["fall","ground"] else .0
	cart.stage_actors(current,age,dt,at,pull,mode=="wing_last",slash)
	FLOWERS.follow(w,ribbon)
	if rush>.0:fold=.694*sin(clampf(rush/.69,.0,1.)*PI)
	if state=="swoop":
		var progress:=clampf(t/SWEEP,.0,1.)
		var hit:=anchor()
		var burst:=smoothstep(.0,CONTACT,t)*(1.-smoothstep(CONTACT,SWEEP,t))
		var claw:=hit+Vector3.UP*.571-ahead*.157
		if from=="bar":claw=hit-right*.714
		at=at.lerp(claw,burst)
		at.y+=(1.46 if from=="wheel" else .911)*sin(PI*minf(t/CONTACT,1.))
		aim_at=hit
		pitch=.34*sin(TAU*(progress-.18))
		bank=side*.347*sin(TAU*progress)
		effort=.345
		fold=burst*.667
		if t>=CONTACT and not touched:reach=at.distance_to(claw)
	elif state=="stagger":
		bank=.75*sin(4.92*t)
		effort=.973
	elif state in ["fall","ground"]:
		var u:=minf(1.,t/3.146) if state=="fall" else 1.
		at=drop_start.lerp(landed,u)
		at.y=lerpf(drop_start.y,.0,u*u)
		bank=.73*sin(4.*u)*sin(PI*u)
		pitch=.788*sin(u*PI)
		effort=.112*(1.-u)
		fold=.514+.472*smoothstep(.0,.392,u)
		cart.blossom.global_position=drop_flower.lerp(landed+Vector3(1.24,.08,-.812),u)+Vector3.UP*sin(u*PI)*3.717
		cart.blossom.rotation=Vector3(u*9.1,u*16.8,.73)
	beat+=dt*(4.7+2.37*effort)
	var basis:=Basis.looking_at(facing,Vector3.UP,true)*Basis(Vector3.BACK,bank)*Basis(Vector3.RIGHT,pitch)
	bird.root.global_transform=Transform3D(basis,at)
	if state=="ground":bird.testimony(t,false)
	else:bird.flight(age,beat,effort,bank,aim_at,fold)
	if state=="swoop" and t>=CONTACT and not touched:impact()
	camera(at,dt)

func camera(at:Vector3,dt:float) -> void:
	var reduce:bool=w.director.profile.reduce_motion
	var fan:=.0
	if state=="swoop":fan=sin(PI*clampf(t/SWEEP,.0,1.))
	var eye:=at-ahead*5.34+Vector3.UP*2.003+right*(.0 if reduce else wing_angle*.47)
	var focus:=at.lerp(current.origin+Vector3.UP*1.357,.566)
	var lens:=44.6
	if fan>.0:
		var local_side:=side if from!="bar" else -1.
		eye+=right*fan*local_side*(2.07 if reduce else 3.16)
		eye+=Vector3.UP*fan*.43
		focus=focus.lerp(at,fan*.34)
	if state=="fall":
		var u:=smoothstep(.0,3.14,t)
		eye=at+ahead*(-4.474+7.201*u)+right*(2.231+2.115*sin(PI*u)-1.16*u)+Vector3.UP*(2.68-1.171*u)
		focus=at+Vector3.UP*.441
		lens=44.-10.*u
	elif state=="ground":
		eye=at+ahead*(2.729-.093*t)+right*(1.08-.096*t)+Vector3.UP*1.514
		focus=bird.eye_position().lerp(at+Vector3.UP*.42,.278)
		lens=33.
	w.view.frame(eye,focus,lens,dt,first)
	first=false

func caption(g) -> void:
	if spoken_until>age:g.speech(CALLS[spoken][0],CALLS[spoken][1])

func mark(g,point_at:Vector2,on:bool,warning:=false) -> void:
	var p:Vector2=g.projected(in_air(point_at,gap()))
	p=p.clamp(Vector2(64.,146.),g.size-Vector2(62.,147.))
	var ink:Color=Color("ff916e") if warning else g.MINT if on else g.GOLD
	var r:=26. if on else 22.
	g.draw_arc(p,r,.0,TAU,36,g.INK,6.7,true)
	g.draw_arc(p,r,.0,TAU,36,ink,2.87,true)
	if warning:
		var axis:=Vector2.DOWN if passes==0 else Vector2.RIGHT
		g.draw_line(p-axis*61.,p+axis*61.,ink,4.,true)
		if state=="warning":g.draw_arc(p,r+9.,-PI*.5,-PI*.5+TAU*minf(t/.978,1.),35,ink,3.4,true)
	else:
		g.diamond(p,10.,ink,on)
		var here:Vector2=g.projected(bird.root.global_position)
		if (here-p).length()>93.:g.arrow(p-here,25.,here.lerp(p,.49),ink)

func draw(g) -> void:
	if state in DODGE:mark(g,threatened,false,true)
	if state not in PASSIVE and state!="aim":
		if choose_side():mark(g,Vector2(-aim().x,aim().y),false)
		if state=="run":
			var target:Vector2=g.projected(in_air(aim(),gap()))
			g.draw_arc(target,33.,-.5*PI,-.5*PI+TAU*closure,46,g.MINT if pulling else g.GOLD,4.16,true)
		mark(g,aim(),ready())
	caption(g)

func sample(data:Dictionary) -> void:
	var input:=seek()
	var goal:=aim()
	data.wing={"side":side,"draft":closure,"fold":not secondary().is_empty(),"early":early,"state":state,"from":from,"phase":t,"ready":ready(),"seek":[input.x,input.y],
		"lane":[lane.x,lane.y],"target":[goal.x,goal.y],"bank":wing_angle,"altitude":bird.root.global_position.y,
		"passes":passes,"hits":hits,"misses":misses,"part":part,"touch_error":reach,
		"left":cart.lost[0],"right":cart.lost[1],"airborne":cart.flying,"path":w.chosen.get("wing_path","")}

func end() -> void:
	cart.end()
	for id in w.view.shadow_planes:
		w.view.shadow_planes[id].visible=w.view.quality==0
