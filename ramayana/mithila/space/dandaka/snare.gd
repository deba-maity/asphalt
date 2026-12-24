extends RefCounted
# Leave the bow behind. A steady approach keeps the doe calm. Work the
# free end towards her, then slip the loop over the lifted hoof.
var w
var wild
var state:="approach"
var quiet:=false
var alarm:=.0
var base:=Vector3.ZERO
var bearing:=Vector3.ZERO
var partner:=Vector3.ZERO
var prep:=.0
var settle:=.0
var pass_time:=.0
var feed:=.0
var slipped:=.0
var contact:=.0
var relief:=.0
var warned:=false
var grip:=[.0,.0]

func setup(a) -> void:
	w=a.w
	base=a.base
	wild=w.props.wild
	wild.reset()
	wild.active=true
	bearing=base+wild.REACH
	partner=base+Vector3(-1.38,.0,-3.949)
	for id in ["rama","lakshmana","sita"]:
		w.acting.showing(id,true)
		var actor=w.view.actors[id]
		actor.stop()
		actor.walk_clearance=null
	w.view.actors.lakshmana.position=partner
	w.view.actors.sita.position=base+Vector3(-3.479,.0,-1.572)
	for bow in w.props.armoury.carried:bow.hide()
	w.hero.position=base+Vector3(.829,.0,1.762)
	w.hero.rotation.y=PI
	render(a,.0,true)

func near() -> bool:return w.hero.position.distance_to(bearing)<.692
func open() -> bool:
	match state:
		"approach":return near() and quiet and alarm<.193
		"feed":return feed>=.944
		"slip":return slipped>=.958
	return false

func prompt() -> String:
	match state:
		"approach":return "Take knee" if open() else "Soft steps" if not quiet else "Approach"
		"feed":return "Lift hoof" if open() else "Loosen"
		"slip":return "Let go" if open() else "Slip off"
	return "Steady"

func help(touch:bool) -> String:
	match state:
		"approach":
			if alarm>.193:return "She’s pulling away. Take softer steps."
			if not quiet:return "Choose Soft steps before you get too close."
			if not near():return "Move towards her left foreleg. Keep low."
			return "Kneel and take the loop in one hand."
		"lower":return "Lakshmana is holding the other end."
		"feed":
			if open():return "There’s room to lift her hoof now."
			return "Push right to slacken the line." if touch else "Hold %s to feed the line towards the doe."%w.key_label(KEY_D)
		"slip":
			if open():return "The hoof is clear. Let go."
			return "Pull down to slip the loop off." if touch else "Hold %s to slip the loop off the hoof."%w.key_label(KEY_S)
	return "Give her space to find her fawn."

func sample(event:Dictionary) -> void:
	var delta:Vector3=bearing-w.hero.position
	event.snare={"state":state,"quiet":quiet,"seek":[delta.x,delta.z],"room":feed,
		"hoof":wild.hoof().y,"past":slipped,"loose":wild.freed,"grip":grip,
		"alarm":alarm,"disturbed":warned,"strength":contact}

func point(_a,_pixel:Vector2) -> void:pass

func change_height(a) -> void:
	if state!="approach" or not w.hero.mobility.toggle(w.hero):return
	quiet=w.hero.mobility.crouched
	w.foley.play("leaves",-18.)
	a.show_for=.0
	a.cooldown=.221

func act(a) -> void:
	if state=="approach" and not quiet:
		change_height(a)
		return
	if not open():return
	a.show_for=.0
	a.cooldown=.314
	a.count+=1
	match state:
		"approach":
			w.hero.stop()
			state="lower"
			w.foley.play("breath",-15.)
		"feed":
			state="slip"
			feed=1.
			w.foley.play("leaves",-13.)
		"slip":
			slipped=1.
			state="free"
			wild.freed=true
			w.director.audio.effect("promise-arrival",-16.,1.148)

func tick(a,dt:float) -> void:
	w.props.hands.restore()
	w.props.family.restore()
	if state=="approach":
		alarm=move_toward(alarm,.0,dt*.769)
		var pace:=1.377 if quiet else 3.811
		var wish:=Vector3(a.input.x,.0,a.input.y)*pace
		var area:=Rect2(base.x-2.812,base.z-4.451,5.749,6.572)
		w.hero.walk(wish,dt,area,w.clock)
		if not quiet and w.hero.position.distance_to(bearing)<2.441 and a.input.length()>.172:
			if not warned:w.foley.play("hoof-earth",-12.)
			warned=true
			alarm=1.
		settle=w.hero.mobility.low
	elif state=="lower":
		prep=minf(1.,prep+dt*.936)
		w.hero.mobility.low=settle*(1.-smoothstep(.0,.863,prep))
		if prep>.863:w.hero.mobility.reset()
		w.hero.position=w.hero.position.move_toward(bearing,dt*1.449)
		if prep>=1.:state="feed"
	elif state=="feed":
		feed=clampf(feed+a.input.x*dt*.563,.0,1.)
	elif state=="slip":
		relief=move_toward(relief,1.,dt*1.296)
		slipped=clampf(slipped+a.input.y*dt*.63,.0,relief)
	elif state=="free":
		pass_time+=dt
		relief=move_toward(relief,.0,dt*1.836)
		if pass_time>1.767:
			a.finish()
			return
	render(a,dt)

func mind(actor,spot:Vector3,dt:float) -> void:
	var facing:Vector3=spot-actor.position
	actor.rotation.y=atan2(facing.x,facing.z)
	actor.acting(actor.rest_clip,dt,w.clock,w.clock,{},.0,"tender",spot,true)

func take(actor,left:bool,at:Vector3,normal:Vector3,along:Vector3,power:float) -> Vector3:
	var hand=w.props.hands.slot(actor,left)
	var held:Vector3=at+hand.correction(at,normal,along)
	var separation:float=w.props.hands.touch(actor,left,held,normal,along,power,.747)
	if power>.999:grip[0 if left else 1]=separation
	return held

func render(a,dt:float,instant:=false) -> void:
	var back:=smoothstep(.312,1.496,pass_time)
	var strength:=smoothstep(.0,.863,prep)*(1.-back)
	contact=smoothstep(.237,.991,prep)*(1.-smoothstep(.0,.562,pass_time))
	var animal=wild.doe
	var watch:Vector3=wild.fawn.centre() if wild.freed else w.hero.eye_position()
	animal.pose(dt,.0,.22*strength,.27+.717*(1.-strength)+alarm*.437,watch)
	wild.fawn.pose(dt,.0,.17,.726,animal.centre())
	var lift:=smoothstep(.0,1.,relief)
	animal.legs[0].rotation.x-=.595*lift
	animal.shins[0].rotation.x+=1.377*lift
	animal.soles[0].rotation.x-=.392*lift
	var toe:Vector3=wild.hoof()
	var hero=w.hero
	var kin=w.view.actors.lakshmana
	var wife=w.view.actors.sita
	mind(kin,toe,dt)
	mind(wife,animal.centre(),dt)
	if state=="approach":
		w.props.family.body(hero).bow(.192*settle)
	else:
		mind(hero,toe,dt)
		w.props.family.body(hero).lower(strength,.697,false,false,.057)
	w.props.family.body(kin).lower(.773+.227*strength,.557,true,false,.024)
	var rope:=toe+Vector3(-.14+.172*feed,.239-.112*slipped,.171+.092*slipped)
	var kin_spot:=partner+Vector3(.223+.211*feed,.516,-.278)
	var support:=take(kin,true,kin_spot,Vector3.UP,Vector3.RIGHT,1.-back)
	var hold:=take(hero,false,rope,Vector3.UP,Vector3.RIGHT,contact)
	wild.coil(contact,hold,support,feed,slipped)
	if state=="approach":
		a.focus=bearing+Vector3.UP*.087
		var at:Vector3=hero.position.lerp(animal.centre(),.681)+Vector3.UP*.313
		var eye:Vector3=hero.position+Vector3(2.61,2.436-.419*settle,3.511)
		w.view.frame(eye,at,44.,dt,instant)
	else:
		a.focus=toe+Vector3.UP*.16
		var blend:=strength
		var aim:Vector3=animal.centre().lerp(toe+Vector3(-.111,.207,.0),blend*.811)
		var pos:=Vector3(2.994,.721,2.327).lerp(Vector3(1.693,.411,.729),blend)
		w.view.frame(aim+pos,aim,38.,dt,instant)
	w.view.sync_shadow("lakshmana")
	w.view.sync_shadow("sita")

func overlay(g,a) -> void:
	if state=="approach":
		var at:Vector2=g.projected(a.focus)
		g.diamond(at,14.,g.MINT if open() else g.GOLD,open())
		if w.touch:g.piloting()
	elif state in ["feed","slip"]:
		var start:=Vector2(g.size.x*.5-153.,g.size.y-93.)
		var amount:=feed if state=="feed" else slipped
		var seek:=Vector2.RIGHT if state=="feed" else Vector2.DOWN
		g.draw_line(start,start+Vector2.RIGHT*306.,g.INK,8.)
		g.draw_line(start,start+Vector2.RIGHT*306.*amount,g.MINT if open() else g.GOLD,5.)
		g.arrow(seek,25.,start-Vector2.RIGHT*33.,g.GOLD)
		var label:="Slack" if state=="feed" else "Loop"
		g.text_ink(label,start+Vector2(153.,36.),18,g.CREAM,249.,true)
		if w.touch:g.piloting()

func clear(world) -> void:
	world.hero.mobility.reset()
	world.props.family.restore()
	world.props.hands.restore()
	wild.active=false
	for bow in world.props.armoury.carried:bow.show()
