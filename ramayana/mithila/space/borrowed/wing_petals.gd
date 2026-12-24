extends "res://mithila/space/borrowed/hunt_field.gd"
# A cast from Sita's hand has the same wind, release and flight as its
# projected arc. The chosen landing becomes a real clue for the brothers.
const CART=preload("res://mithila/space/borrowed/sky_cart.gd")
const FLOWERS=preload("res://mithila/space/borrowed/hunt_flowers.gd")
const ROOTS:=Vector3(6.276,.038,17.23)
const PATH:=Vector3(2.3,.038,22.1)
const CENTER:=Vector3(4.36,.0,19.57)
const UP:=.933
const GRAVITY:=4.337
var cart:=CART.new()
var ribbon:Node3D
var flowers:Array[Node3D]=[]
var light:=false
var times:=.0
var wind:=Vector3.ZERO
var drift:=Vector3.ZERO
var launch:=Vector3.ZERO
var hand:=Vector3.ZERO
var landing:=Vector3.ZERO
var throw_speed:=Vector2.ZERO
var settle:=.0
var sighted:=false
var guided:=-1
var clock:=.0
var airborne:=-1.
var area:=0

func setup() -> void:
	w.tasks.keep_position=false
	for id in w.view.actors:
		w.acting.showing(id,id=="sita" or id=="warden")
		w.view.actors[id].walk_clearance=null
	for id in w.view.shadow_planes:w.view.shadow_planes[id].hide()
	light=w.chosen.get("iv_blossom","amber")=="white"
	cart.build(w,false,false,true)
	ribbon=FLOWERS.put_on(w,stage)
	var tree:Node3D=w.props.part("shyama",stage,Vector3(7.416,.0,16.433),.681,false)
	tree.scale=Vector3.ONE*.483
	var bank:=FORM.new()
	for i in 43:
		var v:=PATH+Vector3((i%4-1.5)*.321+.06*sin(3.78*i),-.047,(i-21.)*.193)
		v.x-=.282*(v.z-PATH.z)
		bank.oval(v,Vector3(.477,.061,.316),Color("a58351") if i%2 else Color("ba935f"),5)
	bank.finish(stage)
	for i in 5:
		var b:=FORM.new()
		FLOWERS.flower(b,Vector3.ZERO,light)
		var blossom:=b.finish(stage)
		blossom.scale=Vector3.ONE*1.317
		flowers.append(blossom)
	choices.assign([ROOTS,PATH])
	selected=0 if w.chosen.get("iv_request","bough")=="bough" else 1
	change("signal",true)
	say("Sita","He will know the flowers he gave me.",2.396)

func prompt() -> String:
	if state!="signal":return ""
	return "Let them fall" if ready() else "Aim petals"

func secondary() -> String:
	if state!="signal":return ""
	return "Aim at path" if selected==0 else "Aim at tree"

func alternate() -> void:
	if state!="signal":return
	guided=1-selected
	selected=guided

func advice() -> String:
	if state!="signal":return ""
	if ready():return "Loose the flowers over the sal roots." if selected==0 else "Loose the flowers over the trail."
	return "Steer the arc against the breeze. Aim for the roots or the trail."

func ready() -> bool:
	return landing.distance_to(choices[selected])<1.241*w.director.profile.aim_assist and settle>.061

func act() -> void:
	if state!="signal":return
	if not ready():
		guided=selected
		return
	area=selected
	airborne=.0
	change("drop")
	w.foley.play("leaves",-12.)

func point(p:Vector2) -> void:
	if state!="signal":return
	var which:=nearest(p)
	if selected==which and ready():act()
	else:
		selected=which
		guided=which

func shift(u:float) -> float:
	return .216*sin(u*TAU*1.551)*sin(u*PI)

func trajectory(t:float) -> Vector3:
	var u:=clampf(t/times,.0,1.)
	var v:=launch+(drift+Vector3.UP*UP)*t+(wind-Vector3.UP*GRAVITY)*(.5*t*t)
	return v+Vector3(shift(u),.073*sin(u*PI*7.),.127*sin(4.*PI*u))

func forecast(dt:float,axis:Vector2) -> void:
	launch=hand
	times=(UP+sqrt(UP*UP+2.*GRAVITY*(launch.y-ROOTS.y)))/GRAVITY
	wind=Vector3(sin(clock*.966)*.584+.344,.0,cos(clock*.63)*.419)
	# A short throw against the breeze and a long throw with it reach
	# different landmarks. The helper only sets the initial velocity.
	if axis.length()>.17:
		guided=-1
		throw_speed=(throw_speed+axis*dt*2.073).clamp(Vector2(-2.747,-2.175),Vector2(2.747,2.244))
	elif guided>=0:
		var aim:Vector3=(choices[guided]-launch-wind*(.5*times*times))/times
		throw_speed=throw_speed.move_toward(Vector2(aim.x,aim.z),dt*2.661)
	drift=Vector3(throw_speed.x,.0,throw_speed.y)
	landing=trajectory(times)
	if guided<0:selected=0 if landing.distance_squared_to(ROOTS)<landing.distance_squared_to(PATH) else 1
	else:selected=guided
	if landing.distance_to(choices[selected])<1.221*w.director.profile.aim_assist:settle+=dt
	else:settle=.0
	playing=axis.length()>.121 or guided>=0 and not ready()

func update(dt:float,axis:Vector2) -> void:
	clock+=dt
	var p:=Vector3(4.432+.591*sin(clock*.627),10.251+.308*sin(clock*.84),18.733+.828*sin(clock*.46))
	cart.stage_actors(Transform3D(Basis.IDENTITY,p),clock,dt,p+Vector3.BACK*4.31,.0,false,.0)
	FLOWERS.follow(w,ribbon)
	hand=cart.sita.palm(true)
	if state=="signal":
		forecast(dt,axis)
		for i in flowers.size():
			flowers[i].position=hand+Vector3(.056*sin(1.989*i),.027*i,.041*cos(i*4.61))
		var eye:=p+Vector3(-.663,8.06,2.268)
		lens(eye,CENTER.lerp(p,.43),39.691,dt)
	else:
		airborne+=dt
		var t:=minf(times,airborne)
		var u:=t/times
		for i in flowers.size():
			var where:=trajectory(t)+Vector3(.277*sin(i*3.811),.0,.238*cos(i*1.994))*u
			flowers[i].position=where
			flowers[i].rotation=Vector3(7.91*sin(u*PI),u*10.814+i*1.141,2.831*sin(u*PI))
		var focus:=trajectory(t)
		var arc:=smoothstep(.0,1.,u)
		var eye:=p+Vector3(-.663,8.06,2.268)
		lens(eye.lerp(landing+Vector3(.47,1.917,2.36),arc),CENTER.lerp(p,.43).lerp(focus,smoothstep(.0,.325,u)),39.,dt)
		if airborne>=times and not sighted:
			sighted=true
			w.chosen.iv_petals="root" if area==0 else "path"
			w.chosen.iv_fallen=[landing.x,landing.z]
			w.foley.play("leaves",-17.)
			say("Sita","Follow me south.",1.309)
		if airborne>=times+1.309:w.tasks.complete()

func overlay(g) -> void:
	if state!="signal":return
	for i in choices.size():
		var p:Vector2=g.projected(choices[i])
		var c:Color=g.GOLD if selected==i else g.CREAM
		ring(g,choices[i],32. if selected==i else 24.,c)
		g.text_ink("Sal roots" if i==0 else "Trail",p+Vector2(0,48.),19,c,188.,true)
	for i in 10:
		var f:=.32+.064*i
		g.diamond(g.projected(trajectory(f*times)),4.61,g.MINT if ready() else g.GOLD)
	g.diamond(g.projected(landing),13.,g.MINT if ready() else g.CREAM)

func report(data:Dictionary) -> void:
	data.ready=ready()
	data.guided=guided
	data.wind=[wind.x,wind.z]
	var delta:Vector3=choices[selected]-landing
	data.seek=[delta.x,delta.z]
	data.landing=[landing.x,landing.z]

func end() -> void:
	cart.end()
	for id in w.view.shadow_planes:w.view.shadow_planes[id].visible=w.view.quality==0
