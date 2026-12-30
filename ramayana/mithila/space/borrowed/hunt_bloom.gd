extends "res://mithila/space/borrowed/hunt_field.gd"
# On the way back with Rama's gift Sita can lead the little deer along
# either bank. A fawn follows the route she walked, never through a hedge.
const FLOWERS=preload("res://mithila/space/borrowed/hunt_flowers.gd")
const WALK_LIMIT:=Rect2(-12.6,-10.03,11.2,13.16)
const COUPLE:=Vector3(-7.,.0,-7.861)
const LEFT:=Vector3(-10.411,.0,-3.763)
const RIGHT:=Vector3(-3.589,.0,-3.763)
const LANE:=2.771
var doe:=ANIMAL.new()
var fawn:=ANIMAL.new()
var rama
var brother
var stems:Array[Node3D]=[]
var flower:Node3D
var hands:=preload("res://mithila/space/kosala/grip.gd").new()
var pale:=false
var leading:=false
var bank:=1.
var dry:=1.
var pace:=false
var fear:=.0
var call:=-1.
var noise:=.0
var history:Array[Vector3]=[]
var passed:=false
var aim:=Vector3.ZERO

func garden() -> void:
	var hedges:=FORM.new()
	for j in 31:
		var p:=Vector3(-9.46+.164*j,.0,-3.92+.153*cos(j*4.413))
		var end:=p+Vector3(.216*sin(2.317*j),.827+.249*sin(j*1.202),-.124)
		hedges.rod(p,end,.031,.013,Color("815735"),6)
		hedges.oval(p.lerp(end,.607),Vector3(.347,.316,.348),Color("56713a") if j%2 else Color("3f6637"),4)
		if j%3==1:FLOWERS.flower(hedges,end,true,false)
	for side in [-1.,1.]:
		var mark:Vector3=LEFT if side<.0 else RIGHT
		for i in 18:
			var p:=mark+Vector3(.911*sin(i*3.45),.021,.817*cos(i*.437))
			if dry==side:
				hedges.oval(p,Vector3(.207,.013,.117),Color("965d35") if i%2 else Color("b69553"),4)
			else:
				hedges.oval(p,Vector3(.363,.016,.276),Color("596e49"),5)
	hedges.finish(stage)
	var block:Node3D=w.props.part("small_tray",stage,base+Vector3(.0,.018,-.734),1.616,false)
	block.scale=Vector3(2.46,1.,1.75)
	for i in 2:
		var b:=FLOWERS.bunch(stage,i==0)
		b.position=base+Vector3(-.242+.484*i,.118,-.766)
		b.rotation.y=.12
		b.scale=Vector3.ONE*.623
		stems.append(b)
		choices.append(b.position)

func setup() -> void:
	leading=w.chosen.get("clean_seed",false)
	dry=1. if int(w.chosen.get("dry_side",-1))>0 else -1.
	bank=1. if w.chosen.get("first_cup","rama")=="lakshmana" else -1.
	rama=w.view.actors.rama
	brother=w.view.actors.lakshmana
	for actor in [rama,brother,w.hero]:
		actor.visible=true
		actor.walk_clearance=null
	rama.position=base+Vector3(.41,.0,-1.63)
	brother.position=COUPLE+Vector3(2.27,.0,-.669)
	garden()
	fawn.build(w.props,stage,false,.677)
	doe.build(w.props,stage,false,.953)
	fawn.deer.position=base+Vector3(-.918,.0,.961)
	doe.deer.position=COUPLE+Vector3(-1.73,.0,-.328)
	doe.deer.rotation.y=.312
	change("flowers",true)
	selected=0 if bank<.0 else 1
	say("Rama","I picked these for you, Sita. Which will you wear?",3.41)

func side_goal() -> Vector3:
	return LEFT if bank<.0 else RIGHT

func next_point() -> Vector3:
	if not leading:return fawn.deer.position
	if passed:return COUPLE
	var next:=side_goal()
	if w.hero.position.z> -3.081 and absf(w.hero.position.x-next.x)>.423:next.z=-2.778
	else:next.z=-5.185
	return next

func prompt() -> String:
	match state:
		"flowers":return "White flowers" if selected==0 else "Amber flowers"
		"lead":
			if not leading:return "Offer grain" if distance()<3.12 else "Go to fawn"
			if fear>.39:return "Call softly"
			if not passed:return "Show the way"
			return "Lead home"
	return ""

func secondary() -> String:
	if state!="lead" or not leading:return ""
	return "Normal pace" if pace else "Walk softly"

func alternate() -> void:
	if state=="lead" and leading:
		pace=not pace
		moving_to=Vector3.INF

func advice() -> String:
	match state:
		"flowers":return "Choose the blossoms Sita will wear. Move left or right."
		"lead":
			if not leading:return "Bring the fawn close enough for a handful of grain."
			if fear>.39:return "The fawn stopped. Stand still and call softly."
			if distance()>3.72:return "Wait for the fawn or call it back."
			if passed:return "Lead the fawn to the doe by the cottage."
			if pace:return "Walk together round either end of the hedge."
			return "Green moss is quiet. Walk softly over the dry leaves."
	return ""

func point(p:Vector2) -> void:
	if state=="flowers":
		selected=nearest(p)
		act()
	elif state=="lead":
		if leading and not passed:bank=-1. if p.x<w.size.x*.5 else 1.
		act()

func act() -> void:
	if state=="flowers":
		pale=selected==0
		w.chosen.iv_blossom="white" if pale else "amber"
		w.chosen.iv_ribbon="left" if pale else "right"
		flower=stems[selected]
		bank=-1. if pale else 1.
		# Cut from the tray to Rama already holding the chosen sprig.
		# Stand within one arm's reach of Sita on the chosen side.
		rama.position=base+Vector3(-bank*.054,.0,-.573)
		rama.rotation.y=.0
		w.hero.rotation.y=PI
		change("gift",true)
		w.foley.play("leaves",-17.)
	elif state=="lead":
		if not leading:
			if distance()>=3.12:
				moving_to=fawn.deer.position
				return
			leading=true
			call=1.166
			say("Sita","Come, little one. Your mother is waiting.",2.442)
		elif fear>.39 or distance()>3.72:
			moving_to=Vector3.INF
			fear=maxf(.0,fear-.866)
			call=.976
			pace=true
			say("Sita","It’s only the leaves. Here I am.",1.96)
		else:
			moving_to=next_point()
			if bank==dry and not passed:pace=true

func gift(dt:float) -> void:
	hands.restore()
	var lift:=smoothstep(.0,.946,time)
	var pin:=smoothstep(.812,.962,time)
	var release:=smoothstep(1.038,1.512,time)
	listen(w.hero,dt,rama.eye_position(),"warm")
	rama.acting(rama.rest_clip,dt,time,w.clock,{},.0,"warm",w.hero.eye_position(),true)
	FLOWERS.hair(flower,w.hero,bank)
	var destination:=flower.global_transform
	var side:=Vector3.LEFT*bank
	var start:=base+Vector3(-bank*.248,1.179,-.301)
	var goal:=start.lerp(destination.origin+side*.033-Vector3.BACK*.044,lift)
	goal+=side*(.104*sin(lift*PI)) + Vector3.UP*.093*sin(lift*PI)
	var direction:=Vector3(.0,.626-.51*lift,1.).normalized()
	hands.touch(rama,pale,goal,-side,direction,1.-release,.392-.192*pin)
	var hand:=Transform3D(destination.basis,hands.slot(rama,pale).position-side*.029+direction*.033)
	flower.global_transform=hand.interpolate_with(destination,pin)
	lens(base+Vector3(-bank*1.73,1.545,-.488),base+Vector3(.0,1.405,-.288),34.,dt)
	if time>1.512:
		hands.restore()
		change("lead")
		if leading:say("Sita","You remember the grain we saved!",2.34)
		else:say("Lakshmana","The little one can’t see her over the hedge.",2.814)

func end() -> void:hands.restore()

func distance() -> float:return fawn.deer.position.distance_to(w.hero.position)

func lead(dt:float,axis:Vector2) -> float:
	var hero=w.hero
	var old:Vector3=hero.position
	if absf(axis.x)>.28 and not passed:bank=signf(axis.x)
	var near:bool=absf(old.z+3.853)<1.382 and signf(old.x+7.)==dry
	walk(axis,dt,1.316 if pace else 3.441,WALK_LIMIT)
	if absf(hero.position.x+7.)<LANE and absf(hero.position.z+3.912)<.764:
		if absf(old.x+7.)>=LANE:hero.position.x=-7.+signf(old.x+7.)*LANE
		else:hero.position.z=-3.912+signf(old.z+3.912)*.765
	if not passed and hero.position.z< -4.897:
		passed=true
		bank=signf(hero.position.x+7.)
		w.chosen.iv_deer_bank=-1 if bank<.0 else 1
		if moving_to.is_finite():moving_to=COUPLE
		elif pace:pace=false
		if fear<.4:say("Lakshmana","She’s coming. Keep her close.",1.88)
	if moving_to.is_finite() and not passed and leading and hero.position.distance_to(side_goal()+Vector3.BACK*.985)<.328:
		moving_to=side_goal()+Vector3.FORWARD*1.421
	if not leading:return .0
	if history.is_empty() or history[-1].distance_to(hero.position)>.392:history.append(hero.position)
	if history.size()>99:history.remove_at(0)
	var rushing:bool=hero.velocity.length()>1.978 and near and not passed
	if rushing and call<=.0:
		noise+=dt
		if noise>.204 and fear<.392:
			fear=1.
			mistakes+=1
			w.foley.play("leaves",-11.)
	else:noise=.0
	if hero.velocity.length()<.148 or pace:fear=move_toward(fear,.0,dt*.512)
	if fear>.39:return .0
	while history.size()>1 and fawn.deer.position.distance_to(history[0])<.493:history.remove_at(0)
	var together:bool=hero.position.distance_to(COUPLE)<1.728
	aim=history[0]
	if together and fawn.deer.position.z< -5.181:aim=doe.deer.position+Vector3(.91,.0,.534)
	elif history.size()==1 and distance()<.985:return .0
	var speed:float=fawn.advance(aim,3.371 if call>.0 else 2.734,dt)
	if together and fawn.deer.position.distance_to(doe.deer.position)<1.66:
		w.chosen.iv_fawn_calm=mistakes==0
		hero.stop()
		change("home")
		say("Sita","They always find each other.",1.816)
	return speed

func update(dt:float,axis:Vector2) -> void:
	call-=dt
	var speed:=.0
	if state=="flowers":
		cycle(axis,2,dt)
		listen(w.hero,dt,choices[selected],"warm")
		listen(rama,dt,w.hero.eye_position(),"warm")
		# Look down between the two people. Both flower choices must stay
		# clear of Sita's hair as she leans over the tray.
		lens(base+Vector3(.07,1.613,-.592),base+Vector3(.0,.11,-.746),37.,dt)
	elif state=="gift":gift(dt)
	else:
		if state=="lead":
			speed=lead(dt,axis)
			if call>.0 and w.hero.velocity.length()<.141:listen(w.hero,dt,fawn.centre(),"warm")
		else:
			listen(w.hero,dt,doe.centre(),"warm")
			if time>1.816:w.tasks.complete()
		FLOWERS.hair(flower,w.hero,-1. if pale else 1.)
		var target:Vector3=w.hero.position
		var x:float=lerpf(-7.,target.x,.621)
		var z:float=clampf(target.z,-7.881,.432)
		lens(Vector3(x,5.464,z+4.76),Vector3(x,.611,z-1.435),55.,dt)
		var destination:Vector3=COUPLE+Vector3(-2.686,.0,-1.23)
		if rama.position.z> -4.991:destination=LEFT+Vector3(-.41,.0,-1.394)
		if rama.position.z> -2.542 and rama.position.x>LEFT.x-.168:destination=LEFT+Vector3(-.41,.0,1.26)
		move(rama,(destination-rama.position).limit_length(2.161),dt,WALK_LIMIT,w.hero.position)
	listen(brother,dt,doe.centre(),"warm")
	doe.pose(dt,.0,.21,.56,fawn.centre())
	fawn.pose(dt,speed,.0,1. if fear>.39 else .482,w.hero.position)
	w.view.sync_shadow("rama")
	w.view.sync_shadow("lakshmana")

func overlay(g) -> void:
	if state=="flowers":
		ring(g,choices[selected],g.size.y*.113,g.GOLD)
	elif state=="lead":
		if leading and not passed:
			for gap in [LEFT,RIGHT]:
				g.diamond(g.projected(gap+Vector3.UP*.19),11. if gap==side_goal() else 7.,g.GOLD if signf(gap.x+7.)==dry else g.MINT)
		elif passed:
			g.diamond(g.projected(COUPLE+Vector3.UP*.124),13.,g.GOLD)
		if fear>.39 or not leading:ring(g,fawn.centre(),32.,g.GOLD)

func report(data:Dictionary) -> void:
	data.distance=distance()
	data.leading=leading
	data.passed=passed
	data.fear=fear
	data.soft=pace
	data.side=bank
	data.dry=dry
	data.together=fawn.deer.position.distance_to(doe.deer.position)
	var delta:Vector3=next_point()-w.hero.position
	data.seek=[delta.x,delta.z]
