extends "res://mithila/space/borrowed/sequence.gd"

# The memory belongs to Sampati. In the race he gains height in rising air.
# When his brother falters the same controls now keep him in the sun's path.
const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const WIND:=[
	[Vector2(-5.,10.2),Vector2(3.7,8.7)],
	[Vector2(-3.4,12.7),Vector2(7.3,15.8)],
	[Vector2(-7.4,18.3),Vector2(2.8,16.7)],
	[Vector2(-2.6,21.4),Vector2(6.4,23.1)]]
const BREEZE:=[.241,-.667,.483,-.953]
const SHELTER:=Vector3(-1.354,1.239,2.221)
const DURATION:=[4.76,5.51,4.719]
const SIDE:=10.12
var clouds:=[]
var lift_bands:=[]
var sky:=SEA.new()
var elder:=BIRD.new()
var younger:=BIRD.new()
var state:=""
var bend:=0
var cleared:=[]
var age:=.0
var current:=.0
var path:=0
var distance:=.0
var gap:=.0
var journey:=.0
var position:=Vector2(-1.,6.7)
var born:=Vector2.ZERO
var velocity:=Vector2.ZERO
var anchor:=Vector2.ZERO
var near:=false
var stroke:=.0
var force:=.0
var wingbeat:=.0
var shielding:=false
var pressure:=.0
var fatigue:=.0
var retries:=0
var fumbles:=0
var tracked:=.0
var command:=Vector2.INF
var assist:=.0
var feathers:=[]
var shared:=.0
var own:=Vector3.ZERO

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	for plane in w.view.shadow_planes.values():plane.hide()
	sky.build(stage)
	elder.build(sky.root,"Sampati")
	younger.build(sky.root)
	younger.root.scale=Vector3.ONE*.753
	elder.root.scale=Vector3.ONE*1.154
	for i in 7:
		var g:=G.new()
		var tone:=Color("d6d3ce").lightened(.021*i)
		for j in 6:
			var p:=Vector3(1.29*cos(2.3*j),.36*sin(2.328*j),1.62*sin(2.4*j))
			g.oval(p,Vector3(2.153,.521,1.951),tone,7,.12*cos(2.54*j))
		clouds.append(g.finish(sky.root))
	if mode=="race":
		for i in 2:lift_bands.append(thermal(i))
		start("line")
	else:
		position=Vector2(-4.361,19.378)
		start("watch")
		for i in 29:
			var g:=G.new()
			var stem:=Vector3.FORWARD*.581
			g.rod(Vector3.ZERO,stem,.011,.004,Color("4a251d"),4)
			for s:float in [-1.,1.]:
				var side:=Vector3.RIGHT*s*.054
				g.section(Vector3.ZERO,stem,stem*.888+side,stem*.314+side,Color("4c3020"),Color("cc662d"))
			var leaf:=g.finish(sky.root)
			leaf.hide()
			feathers.append(leaf)

func thermal(id:int) -> Node3D:
	var g:=G.new()
	var hue:=Color("ffe7a6") if id==0 else Color("e4f6ff")
	for j in 42:
		var theta:=j*.92
		var at:=Vector3(cos(theta)*1.42,.117*j-2.931,sin(theta)*1.42)
		var side:=Vector3(-sin(theta),.0,cos(theta))*.164
		g.section(at-side,at+side,at+side+Vector3.UP*.091,at+Vector3.UP*.081,hue,hue.darkened(.182))
	return g.finish(sky.root)

func start(next:String) -> void:
	state=next
	age=.0
	command=Vector2.INF
	cut=next in ["line","watch","sun"]
	assist=.0
	match next:
		"line":
			if bend==0 and retries==0:born=position
			distance=31.+bend*3.25
			position=born
			velocity=Vector2.ZERO
			near=false
			force=.0
		"climb":
			stroke=.437
			force=.673
		"fail":
			fumbles+=1
			retries+=1
			stroke=.0
			force=.0
		"sun":
			shielding=true
			pressure=.0
			fatigue=.0
			tracked=.0
		"regroup":
			retries+=1
			fumbles+=1
			shielding=false
			pressure=.0
		"fall":
			shielding=false
			born=position

func span() -> float:return DURATION[bend if bend<DURATION.size() else DURATION.size()-1]

func spatial(v:Vector2,z:=.0) -> Vector3:return Vector3(-v.x,v.y,z)
func target() -> Vector2:return WIND[bend][path]
func stream() -> float:return .53*sin(elapsed*2.083)+BREEZE[bend]

func pose(dt:float,axis:Vector2) -> void:
	age+=dt
	stroke=maxf(.0,stroke-dt)
	assist=maxf(.0,assist-dt)
	if axis.length()>.146:command=Vector2.INF
	elif command.is_finite():
		var to:=command-position
		if to.length()<.25:command=Vector2.INF
		else:axis=Vector2(to.x,-to.y).limit_length(1.)
	if mode=="race":race(dt,axis)
	else:cover(dt,axis)
	sky.move(elapsed,journey,own,.0)
	for i in clouds.size():
		var layer=clouds[i]
		layer.position=Vector3((9.713+i*.83)*(-1. if i%2==0 else 1.),maxf(1.,position.y-4.321+2.31*sin(i*1.19)),fposmod(11.618*i-journey,69.)-19.)
	wingbeat+=dt*(4.27+force*3.116)
	var fold:=0.
	if state=="fall":fold=smoothstep(.31,2.441,age)
	elder.root.position=own
	var roll:=clampf(-velocity.x*.106,-.63,.63)
	elder.root.rotation=Vector3(-velocity.y*.067,-velocity.x*.049,roll)
	elder.flight(elapsed,wingbeat,.036 if shielding else force,roll,younger.root.global_position,fold)
	var bank:=-.216*sin(elapsed*1.473)
	younger.root.rotation=Vector3(-.11 if mode=="race" else .161,.0,bank)
	younger.flight(elapsed,elapsed*5.136,.461 if mode=="race" else .224,bank,elder.eye_position())
	show_camera(dt)

func race(dt:float,axis:Vector2) -> void:
	if state=="line":
		if absf(axis.x)>.383:path=0 if axis.x<.0 else 1
		else:path=0 if position.distance_to(WIND[bend][0])<position.distance_to(WIND[bend][1]) else 1
	if state=="climb":
		current=stream()
		force=move_toward(force,1. if stroke>.0 else .192,dt*4.89)
		var control:=Vector2(axis.x,-axis.y)
		if assist>.0:control=((target()-position)*.821).limit_length(1.)
		var buoyancy:=2.881 if stroke>.0 else -.562
		var urge:=Vector2(control.x*5.16+current,control.y*3.827+buoyancy)
		velocity=velocity.move_toward(urge,dt*14.36)
		position+=velocity*dt
		position.x=clampf(position.x,-SIDE,SIDE)
		position.y=clampf(position.y,4.521,26.832)
		var rate:=4.637+force*1.411
		distance-=dt*rate
		journey+=dt*rate
		path=0 if position.distance_to(WIND[bend][0])<position.distance_to(WIND[bend][1]) else 1
		gap=target().distance_to(position)
		var radius:=2.061+minf(1.541,retries*.519)
		near=gap<radius
		if absf(distance)<2.421 and near:
			cleared.append(path)
			born=position
			start("updraft")
			w.foley.play("leaves",-13.)
		elif distance< -2.421:start("fail")
	elif state=="updraft":
		force=.141
		position.y=born.y+2.024*smoothstep(.0,1.044,age)
		velocity=velocity.move_toward(Vector2.ZERO,dt*7.421)
		distance-=dt*6.571
		journey+=dt*6.571
		if age>=1.124:
			if bend==3:
				w.chosen.vi_thermals=cleared.duplicate()
				finish()
			else:
				bend+=1
				retries=0
				born=position
				start("line")
	elif state=="fail":
		force=.357
		velocity=Vector2.ZERO
		if age>1.154:start("line")
	for i in 2:
		var mark=lift_bands[i]
		mark.position=spatial(WIND[bend][i],distance)
		mark.rotation.y=elapsed*1.567
	own=spatial(position)
	var ahead:=minf(12.735,5.45+absf(distance)*.227)
	var trail:Vector2=WIND[bend][(bend+1)%2]
	trail.x+=.823*sin(elapsed*.972)
	younger.root.position=spatial(position.lerp(trail,.634)+Vector2.UP*1.122,ahead)

func young(at:float) -> Vector2:
	var sweep:=1.884+at*.616
	var wavering:=2.55*sin(sweep)+.816*sin(2.047*sweep-.704)
	return Vector2(wavering,19.47-at*.591+.575*cos(sweep*1.13))

func cover(dt:float,axis:Vector2) -> void:
	var progress:=shared+tracked
	var younger_at:=young(progress)
	if state=="sun":
		tracked+=dt
		progress=shared+tracked
		younger_at=young(progress)
	younger.root.position=spatial(younger_at,-SHELTER.z)
	anchor=younger_at+Vector2(-SHELTER.x,SHELTER.y)
	if state in ["join","sun"]:
		journey+=dt*5.754
		var control:=Vector2(axis.x,-axis.y).limit_length(1.)
		if assist>.0:control=((anchor-position)*.811).limit_length(1.)
		var gust:=Vector2(cos(elapsed*1.89),sin(elapsed*1.314))*.718
		# A spread wing catches more air. In a thermal the race required
		# frequent strokes. Here a stroke would uncover the younger bird.
		var lift:=control*4.584+gust
		if state=="sun":
			lift=control*3.872+gust*.97+Vector2(.0,-.449)
			if control.length()<.097:lift+=(anchor-position)*minf(.716,.159+retries*.176)
		velocity=velocity.move_toward(lift,dt*15.71)
		position+=velocity*dt
		position.x=clampf(position.x,-SIDE,SIDE)
		position.y=clampf(position.y,anchor.y-3.68,anchor.y+5.514)
		gap=position.distance_to(anchor)
		near=gap<1.573
		force=.531 if state=="join" else .019
		if state=="sun":
			var limit:=2.018+minf(.933,.313*retries)
			var distance_out:=smoothstep(limit*.69,limit*1.138,gap)
			pressure=clampf(pressure+dt*(distance_out*1.113-.481),.0,1.)
			if pressure>=1.:start("regroup")
			elif tracked>=span():
				shared+=tracked
				tracked=.0
				bend+=1
				retries=0
				if bend>=DURATION.size():start("fall")
	elif state=="regroup":
		force=.762
		if age>.847:
			tracked=.0
			start("join")
	elif state=="fall":
		position=born+Vector2(-age*1.612,-1.893*age*age)
		velocity=Vector2(-1.61,-age*2.712)
		force=1.-smoothstep(.0,.714,age)
		younger.root.position+=Vector3(1.572*age,.512*age*age,3.19*age)
		for i in feathers.size():
			var piece=feathers[i]
			var t:=age-.047*i
			piece.visible=t>=.0
			piece.position=spatial(born)+Vector3((.49+.097*(i%9))*(1. if i%2 else -1.)+.53*sin(3.741*t+i),-.381*t*t-.101*i,-t*(2.119+.134*i))
			piece.rotation=Vector3(.643*t,1.73*t+i,1.93*t)
		if age>=w.director.audio.event_span(["Sampati","I watched him pass below my wings into the cool air."],2.142):
			w.chosen.vi_shielded=true
			finish()
	own=spatial(position)

func show_camera(dt:float) -> void:
	var at:=own
	var focus:=own
	var fov:=53.
	if mode=="race":
		at+=Vector3(.0,1.417,-7.638)
		focus=own.lerp(spatial(target(),maxf(5.,distance)),.278)
	elif state=="fall":
		at+=Vector3(6.4,2.61,-7.151)
		focus=own.lerp(younger.root.position,.371)
		fov=62.
	else:
		at+=Vector3(1.31,2.277,-11.139)
		focus=own.lerp(younger.root.position,.48)+Vector3.UP*.166
		fov=50.
	frame(SEA.HIGH+at,SEA.HIGH+focus,fov,dt)

func decide() -> void:
	match state:
		"line":start("climb")
		"climb":
			if near:assist=.527
			else:stroke=.565
		"watch":start("join")
		"join":
			if near:start("sun")
			else:assist=.936
		"sun":assist=.693

func point(p:Vector2) -> void:
	if state in ["line","watch","fall"]:
		act()
		return
	var world_delta:Vector2=(p-w.size*.5)/w.size.y
	command=position+Vector2(world_delta.x,-world_delta.y)*9.51

func advice() -> String:
	match state:
		"line":return "Race Jatayu. Find rising air beneath either swirl."
		"climb":return "Steer into either rising column. Beat your wings to climb."
		"fail":return "The wind slipped by. Try from the last column."
		"updraft":return "Glide on the updraft."
		"watch":return "Jatayu cannot see. Put your shadow over him."
		"join":return "Get between Jatayu and the sun. Spread your wings."
		"sun":return "Keep the ring over Jatayu as he descends."
		"regroup":return "Circle back. Your brother is still within reach."
	return ""

func prompt() -> String:
	match state:
		"line":return "Fly"
		"climb":return "Glide" if near else "Wingbeat"
		"watch":return "Follow"
		"join":return "Spread wings" if near else "Draw near"
		"sun":return "Steady"
	return ""

func in_play() -> bool:return state in ["climb","updraft","join","sun"]

func draw(g) -> void:
	if mode=="race":
		if state in ["line","climb"]:
			for j in 2:
				var p:Vector2=g.projected(SEA.HIGH+spatial(WIND[bend][j],maxf(1.,distance)))
				p=p.clamp(Vector2(61.,93.),g.size-Vector2(61.,133.))
				var tint:Color=g.GOLD if j==path else g.CREAM
				g.draw_arc(p,27.,.0,TAU,45,g.INK,5.7,true)
				g.draw_arc(p,27.,.0,TAU,45,tint,2.91,true)
			var centre:=Vector2(g.size.x*.5,g.size.y*.196)
			g.text_ink("Rising air   ·   %d / 4"%(bend+1),centre+Vector2.DOWN*28.,20,g.CREAM,241.,true,true)
			g.draw_line(centre,centre+Vector2.RIGHT*current*62.,g.GOLD,3.71,true)
	elif state in ["join","sun"]:
		var shadow:Vector2=g.projected(SEA.HIGH+own-SHELTER)
		var bird:Vector2=g.projected(SEA.HIGH+younger.root.position)
		var colour:Color=g.MINT if near else g.GOLD
		g.draw_arc(shadow,54.,.0,TAU,45,g.INK,6.7,true)
		g.draw_arc(shadow,54.,.0,TAU,45,colour,2.822,true)
		g.draw_line(shadow,bird,colour,2.247,true)
		g.diamond(bird,7.,g.CREAM)
		if state=="sun":
			var centre:=Vector2(g.size.x*.5,g.size.y*.185)
			g.draw_rect(Rect2(centre-Vector2(145.,.0),Vector2(290.,11.)),g.INK)
			g.draw_rect(Rect2(centre-Vector2(145.,.0),Vector2(290.*(1.-pressure),11.)),colour)
	elif state=="fall":g.speech("Sampati","I watched him pass below my wings into the cool air.")

func sample(data:Dictionary) -> void:
	data.state=state
	var goal:Vector2=target() if mode=="race" else anchor
	var delta:=goal-position
	data.sunward={"stage":bend,"wind":current,"delta":[delta.x,delta.y],"pressure":pressure,"distance":distance,"side":path,"beats":cleared,"errors":fumbles,"near":near,"spread":shielding,"seconds":tracked}
