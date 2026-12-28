extends RefCounted
# The first rain in the finished house. Lakshmana diverts a runnel.
# With a dry path ready, Sita can bring the water in from the spring.
const COURSE=preload("res://mithila/space/dandaka/watercourse.gd")
const RAIN=preload("res://mithila/space/kosala/squall.gd")
const BROTHERS:=[Vector2(-8.824,-11.941),Vector2(-4.815,-10.923)]
const NAMES:=["Rama","Lakshmana"]
const SPRING:=Vector2(-.771,5.672)
var w
var lakshmana
var sita
var rama
var field
var rain
var state:="bank"
var actor
var side:=-1.
var known:=-1.
var position:=Vector2.ZERO
var offset:=Vector2.ZERO
var approach:=PackedVector2Array()
var index:=0
var wet:=1.
var reserve:=1.
var speed:=Vector2.ZERO
var sway:=Vector2.ZERO
var splash:=Vector2.ZERO
var since:=.0
var clock:=.0
var steady:=false
var helping:=false
var footsteps:=.0
var start_at:=Vector2.ZERO
var giving:=0
var recipient
var grip:=.0
var reach:=.0
var said:=""
var speaker:=""
var until:=.0

func point3(p:Vector2,y:=.0) -> Vector3:return Vector3(p.x,y,p.y)
func floor2(v:Vector3) -> Vector2:return Vector2(v.x,v.z)

func setup(a) -> void:
	w=a.w
	known=1. if w.chosen.get("water",COURSE.WEST)==COURSE.EAST else -1.
	if w.props.course:w.props.course.parent.queue_free()
	field=COURSE.new()
	w.props.course=field
	field.make(w.props,true,known)
	rain=RAIN.new()
	rain.build(w)
	rain.sky(true)
	lakshmana=w.view.actors.lakshmana
	sita=w.view.actors.sita
	rama=w.view.actors.rama
	for id in ["lakshmana","sita","rama"]:
		w.acting.showing(id,true)
		w.view.actors[id].walk_clearance=null
		w.view.actors[id].stop()
	actor=lakshmana
	position=Vector2(.0,4.781)
	lakshmana.position=point3(position)
	lakshmana.rotation.y=PI
	sita.position=point3(SPRING)
	sita.rotation.y=PI
	rama.position=point3(BROTHERS[0])
	rama.rotation.y=.0
	say("Sita","Water from the hillside has covered both approaches.")
	update_camera(a,.0,true)

func say(name:String,words:String,span:=3.92) -> void:
	speaker=name
	said=words
	until=clock+w.director.audio.event_line(name,words,span)

func nearest() -> int:
	return 0 if position.distance_to(offer(0))<position.distance_to(offer(1)) else 1

func offer(which:int) -> Vector2:return BROTHERS[which]+Vector2.DOWN*1.031

func route() -> Vector2:
	if state in ["bank","channel"]:return COURSE.marker(side)
	if index<approach.size():return approach[index]
	return offer(nearest())

func clear_gap() -> float:
	var base:=.381 if side==known else .292
	return clampf(float(w.director.profile.aim_assist),.77,1.33)*base

func aimed() -> bool:return offset.length()<clear_gap()

func open() -> bool:
	if state=="bank":return position.distance_to(route())<1.07
	if state=="channel":return aimed() and wet<.073
	if state=="carry":return index==approach.size() and position.distance_to(route())<1.19
	return false

func prompt() -> String:
	if state=="bank":return "Divert" if open() else "Choose"
	if state=="channel":return "Fix chute" if open() else "Guide"
	if state=="carry":
		if open():return NAMES[nearest()]
		return "Walk faster" if steady else "Steady"
	return "Water"

func help(touch:bool) -> String:
	if state=="bank":
		if open():
			return "The roots here form a stair to the door." if side<.0 else "The shingle will be dry by morning."
		return "Keep the "+("left" if known<.0 else "right")+" approach or clear the other one."
	if state=="channel":
		if open():return "The path is dry. Tie the bamboo in place."
		if aimed():return "Hold the chute steady while the water drains."
		return "Tilt the bamboo toward the outlet. Guide will help." if touch else "Steer the end to the stone lip. Press %s for help."%w.key_label(KEY_E)
	if state=="lift":return "Sita takes the jar at the spring."
	if state=="carry":
		if open():return "Offer the first cup to "+NAMES[nearest()]+"."
		if index==approach.size():return "Who gets the first cup? Walk up to either brother."
		if steady:return "Stay on the raised path. The water is settling."
		return "As Sita, follow the dry path. Take the turns gently."
	return "A cup at the end of the day."

func drive() -> Vector2:
	if state=="channel":return Vector2.ZERO if aimed() else -offset
	if state in ["lift","offer"]:return Vector2.ZERO
	return route()-position

func point(_a,p:Vector2) -> void:
	if state!="channel":return
	var target:Vector2=w.view.camera.unproject_position(field.mouth)/Vector2(w.view.viewport.size)*w.size
	if target.distance_to(p)<87.:helping=true

func act(a) -> void:
	if state=="bank":
		if not open():
			a.note("Stand beside the root stair or the flat stones.",.862)
			return
		lakshmana.stop()
		start_at=position
		a.count=1
		state="channel"
		since=.0
		offset=Vector2(-.791*side,.673 if side==known else -.893)
		say("Lakshmana","The bamboo will take the water around the path.")
		w.foley.play("timber",-16.)
	elif state=="channel":
		if not open():
			helping=true
			return
		approach=COURSE.dry_path(side)
		actor=sita
		position=SPRING
		state="lift"
		a.count=2
		since=.0
		w.foley.play("pitcher",-14.)
		say("Rama","I’ll wait by the step. Mind the turn by the tree.")
	elif state=="carry":
		if not open():
			steady=not steady
			return
		giving=nearest()
		recipient=rama if giving==0 else lakshmana
		sita.stop()
		start_at=position
		state="offer"
		a.count=3
		since=.0
		say(NAMES[giving],"Cold, even after all that rain." if giving==0 else "My hands were all clay. Thank you.",2.083)

func walk(a,dt:float) -> void:
	var rate:=3.72 if state=="bank" else 1.796 if steady else 3.184
	var old:=position
	actor.walk(point3(a.input*rate),dt,w.paths.LIMITS,w.clock)
	position=floor2(actor.position)
	if state=="bank":
		position=position.clamp(Vector2(-4.,2.334),Vector2(4.,5.331))
		side=known if absf(position.x)<.29 else signf(position.x)
	else:
		position=position.clamp(Vector2(-10.21,-11.363),Vector2(4.771,6.774))
		if index<2:
			# The other bank is awash. Only the raised walk takes the load.
			if absf(position.x-approach[0].x)>1.26 and position.y>-.311:
				if old.y>=3.35:position.y=maxf(3.35,position.y)
				else:position.x=clampf(position.x,approach[0].x-1.261,approach[0].x+1.261)
		while index<approach.size() and position.distance_to(approach[index])<1.302:
			index+=1
			if index==approach.size():say("Sita","There’s water enough for both of you.")
		if index>=2 and position.y<=-6.231 and position.x< -3.82:index=approach.size()
		var next:Vector2=(position-old)/maxf(.001,dt)
		# Track surface displacement independently of the jar. The first
		# stop checks the water, a sharp reversal can spill over the rim.
		splash-=(next-speed)*.416
		speed=next
		splash-=dt*32.7*sway
		splash*=exp(-dt*(7.487 if steady else 3.193))
		sway=(sway+splash*dt).limit_length(.416)
		reserve=maxf(.451,reserve-maxf(.0,sway.length()-.137)*dt*1.917)
	actor.position=point3(position,.076 if state=="carry" and absf(position.y-1.4)<2.44 else .0)
	footsteps+=position.distance_to(old)
	if footsteps>.649:
		footsteps=.0
		w.director.audio.effect("stone-step" if side>.0 else "leaf-step",-15.,.932+.129*sin(clock*1.74))

func stand(person,target:Vector3,dt:float) -> void:
	var d:Vector3=target-person.position
	person.rotation.y=rotate_toward(person.rotation.y,atan2(d.x,d.z),dt*4.821)
	person.acting(person.rest_clip,dt,w.clock,w.clock,{},.0,"warm",target,true)

func channel(a,dt:float) -> void:
	var settled:=smoothstep(.0,.318,since)
	lakshmana.position=point3(start_at.lerp(Vector2(2.713*side,2.193),settled))
	if a.input.length()>.12:helping=false
	var vector:Vector2=a.input
	if helping:vector=(-offset*5.873).limit_length(1.)
	offset=(offset+vector*dt*1.196).clamp(Vector2(-1.,-1.),Vector2(1.,1.))
	wet=move_toward(wet,.0 if aimed() else 1.,dt*(1.837 if side==known else 1.257))
	field.channel(side,offset,clock,wet)
	stand(lakshmana,field.end,dt)
	w.props.family.body(lakshmana).bow(.172)
	var rail:Vector3=field.start+(field.end-field.start).normalized()*.128
	var across:Vector3=field.beam.global_basis.y.normalized()
	for j:float in [-1.,1.]:
		var hand:=rail+across*(.136*j)
		w.props.hands.touch(lakshmana,j*across.dot(lakshmana.basis.x)>.0,hand,-j*across,field.beam.global_basis.z.normalized(),settled,.837)
	a.focus=field.mouth

func carry(dt:float) -> void:
	var dip:=.0
	var theta:=.0
	var part:=.0
	if state=="lift":
		dip=sin(PI*smoothstep(.0,.864,since))
		stand(sita,point3(SPRING+Vector2.UP*.49,.538),dt)
		w.props.family.body(sita).lower(dip,.694,false,false)
	elif state=="offer":
		part=smoothstep(.0,.423,since)
		sita.position=point3(start_at.lerp(offer(giving),part))
		theta=sin(PI*smoothstep(.336,1.911,since))
		stand(sita,recipient.eye_position(),dt)
		w.props.family.body(sita).bow(.193*theta)
		sway=sway.move_toward(Vector2.ZERO,dt*.671)
	var target:Vector3=sita.position+sita.basis.z*(.39+.071*theta)+Vector3.UP*(1.033-.713*dip+.189*theta)
	var hand:Vector3=w.props.hands.balance(sita,target,.157)
	var lift:=smoothstep(.238,.452,since) if state=="lift" else 1.
	var error:float=w.props.hands.carry(sita,hand,.157,lift,.687)
	if lift>.999:grip=maxf(grip,error)
	field.jug.position=Vector3(SPRING.x,.192,SPRING.y-.554).lerp(hand,lift)
	field.jug.rotation=Vector3(1.547*theta,sita.rotation.y,.0)
	field.surface.position.y=.134-.117*(1.-reserve)
	field.surface.global_rotation=Vector3(-sway.y,.0,sway.x)
	field.surface.visible=theta<.317
	field.stream.hide()
	if part>.996:
		var cup:Vector3=recipient.position+Vector3.UP*.932+Vector3.BACK*.394
		cup=w.props.hands.balance(recipient,cup,.084)
		var hold:float=w.props.hands.carry(recipient,cup,.084,minf(1.,theta*2.),.174)
		if theta>.81:
			var tip:Vector3=field.jug.to_global(Vector3(.0,.163,.088))
			field.pour(tip,cup)
			reach=maxf(reach,hold)

func companions(dt:float) -> void:
	stand(rama,sita.eye_position(),dt)
	if state in ["bank","channel"]:stand(sita,lakshmana.eye_position(),dt)
	elif state in ["carry","lift","offer"]:
		var delta:Vector3=point3(BROTHERS[1])-lakshmana.position
		if delta.length()>.193 and state!="offer":lakshmana.walk((delta*3.874).limit_length(4.842),dt,w.paths.LIMITS,w.clock)
		else:
			lakshmana.position=lakshmana.position.move_toward(point3(BROTHERS[1]),dt*3.834)
			stand(lakshmana,sita.eye_position(),dt)

func tick(a,dt:float) -> void:
	clock+=dt
	since+=dt
	rain.tick(dt)
	if state in ["bank","carry"]:walk(a,dt)
	elif state=="channel":channel(a,dt)
	companions(dt)
	if state in ["carry","lift","offer"]:
		field.channel(side,Vector2.ZERO,clock,.0)
		carry(dt)
		if state=="lift" and since>.876:
			since=.0
			state="carry"
		elif state=="offer" and since>2.103:
			w.chosen.dry_side=int(side)
			w.chosen.first_cup="lakshmana" if giving==1 else "rama"
			w.chosen.stored_water=reserve>.843
			a.finish()
			return
	update_camera(a,dt)

func update_camera(a,dt:float,instant:=false) -> void:
	if state!="channel":a.focus=point3(route(),.351)
	var eye:=Vector3(.0,4.818,9.69)
	var look:=Vector3(.0,1.06,1.017)
	if state=="channel":
		look=COURSE.shelf(side).lerp(COURSE.gully(side),.436)
		eye=look+Vector3(-1.933*side,4.918,4.756)
	elif state=="offer":
		look=point3(offer(giving),1.117)+Vector3.FORWARD*.53
		eye=look+Vector3(2.994 if giving==0 else -3.091,.427,1.994)
	elif state in ["lift","carry"]:
		look=sita.position+Vector3(.0,.831,-1.827)
		eye=look+Vector3(1.016,4.324,5.889)
		if index>=approach.size():
			look=look.lerp(Vector3(-6.847,1.113,-10.847),.424)
			eye=look+Vector3(.077,3.167,5.615)
	for id in ["lakshmana","sita","rama"]:w.view.sync_shadow(id)
	w.view.frame(eye,look,49.,dt,instant)

func sample(data:Dictionary) -> void:
	var guide:=drive()
	var left:=COURSE.marker(-1.)-position
	var right:=COURSE.marker(1.)-position
	var first:=offer(0)-position
	var second:=offer(1)-position
	data.home={"state":state,"side":side,"known":known,"ready":open(),"seek":[guide.x,guide.y],"west":[left.x,left.y],"east":[right.x,right.y],
		"path":index,"end":index==approach.size(),"rama":[first.x,first.y],"brother":[second.x,second.y],"selected":nearest(),"full":reserve,"wet":wet,"grip":grip,"reach":reach}

func mark(g,p:Vector2,label:String,active:bool) -> void:
	var centre:Vector2=g.projected(point3(p,.431))
	centre=centre.clamp(Vector2(116.,181.),g.size-Vector2(117.,149.))
	var ink:Color=g.MINT if active else g.GOLD
	g.diamond(centre,16.,ink,active)
	g.strip(Rect2(centre-Vector2(98.,61.),Vector2(196.,37.)))
	g.text_ink(label,centre-Vector2(.0,35.),18,g.CREAM,187.,true)

func overlay(g,_a) -> void:
	if state=="bank":
		for route_side:float in [-1.,1.]:mark(g,COURSE.marker(route_side),COURSE.name(route_side),side==route_side and open())
	elif state=="channel":
		var at:Vector2=g.projected(field.mouth)
		var hit:Vector2=g.projected(field.strike)
		g.draw_line(hit,at,g.GOLD,3.,true)
		g.draw_arc(at,27.,.0,TAU,41,g.MINT if aimed() else g.GOLD,4.,true)
		g.draw_arc(at,34.,-PI*.5,-PI*.5+TAU*(1.-wet),42,g.MINT,5.,true)
		g.diamond(hit,11.,g.CREAM,true)
		if not aimed():g.arrow(-offset,32.,Vector2(72.,173.),g.GOLD)
	elif state=="carry":
		if index>=approach.size():
			for j in 2:mark(g,offer(j),NAMES[j],nearest()==j and open())
		else:
			var point:Vector2=g.projected(point3(route(),.173))
			g.diamond(point.clamp(Vector2(79.,143.),g.size-Vector2(91.,159.)),15.,g.GOLD,true)
			g.arrow(drive(),33.,Vector2(71.,177.),g.GOLD)
			var lip:=Vector2(g.size.x*.5,g.size.y*.667)
			g.draw_arc(lip,23.,.0,TAU,31,g.INK,6.,true)
			g.draw_arc(lip,23.,-PI*.5,-PI*.5+TAU*reserve,31,g.MINT,3.77,true)
			g.diamond(lip+sway*83.,7.,g.GOLD,sway.length()<.143)
	if clock<until:
		var at:=Vector2(g.size.x*.5,g.size.y-93.)
		var width:=minf(604.,g.size.x-576.)
		g.strip(Rect2(at-Vector2(width*.5,39.),Vector2(width,92.)))
		g.text_ink(speaker,at-Vector2(.0,14.),18,g.GOLD,width-21.,true)
		g.draw_multiline_string(ThemeDB.fallback_font,at+Vector2(13.-width*.5,16.),said,HORIZONTAL_ALIGNMENT_CENTER,width-26.,18,2,g.CREAM)
	if w.touch and state in ["bank","channel","carry"]:g.piloting()

func clear(world) -> void:
	world.props.hands.restore()
	world.props.family.restore()
	rain.sky(false)
	rain.shower.queue_free()
	field.settle(side)
