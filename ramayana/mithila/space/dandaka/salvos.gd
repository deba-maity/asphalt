extends RefCounted
# Read the open lane between the flights before trying to loose a reply.
# Either side of the lane is dangerous. A timed roll also gets through,
# leaving a short chance to shoot from the other side of the attack.
const METHODS:=["flank","gandharva","storm"]
const SPAN:={"flank":[4.169,3.86,3.729],"gandharva":[3.516,4.179,4.29],"storm":[3.478,4.108,4.191]}
const ANGLE:={"flank":[.27,-.379,.39],"gandharva":[-.173,.353,-.34],"storm":[.35,-.426,.0]}
const RELEASE:=.414
const IMPACT:=.771
const FLAG=preload("res://mithila/space/dandaka/standard.gd")
var w
var mode:=""
var incoming:MultiMeshInstance3D
var flight:MultiMesh
var clear_lane:=false
var sent:=false
var arrived:=false
var reply:=-1.
var lanes:=0
var avoided:=0
var fell:=[.0,.0,.0]
var hits:=0
var slope:=.0
var centre:=Vector2.ZERO
var radius:=1.47
var count:=0
var blocked:=false
var alert:=false
var ambush
var retreating:=false

func setup(a) -> void:
	w=a.w
	mode=a.mode
	incoming=MultiMeshInstance3D.new()
	incoming.name="ClosingFlights"
	incoming.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	incoming.material_override=w.props.shafts
	incoming.custom_aabb=AABB(Vector3(-28.,-1.,-31.),Vector3(56.,15.,34.))
	a.enemy.stage.add_child(incoming)
	flight=MultiMesh.new()
	flight.transform_format=MultiMesh.TRANSFORM_3D
	flight.mesh=a.enemy.shots[0].get_child(0).mesh
	flight.instance_count=51 if w.view.quality==0 else 81
	incoming.multimesh=flight
	if mode=="flank":
		ambush=preload("res://mithila/space/dandaka/stalks.gd").new()
		ambush.setup(a)

func begin(a) -> void:
	count=a.count
	blocked=false
	arrived=false
	sent=false
	alert=false
	reply=-1.
	incoming.hide()
	centre=a.TACTICS.mark(mode,count)
	slope=ANGLE[mode][count]
	retreating=mode=="storm" and (count==0 and w.chosen.get("hooked_sword",false) or count==1 and w.chosen.get("held_axe",false))
	radius=1.391+minf(.494,.124*a.attempts)+(.618 if retreating else .0)
	clear_lane=inside(a)
	a.pinned_aim=false
	a.cycle=.0
	if ambush:
		ambush.begin(a)
		ambush.update(a)

func reset(a) -> void:
	fell=[1. if a.count>0 else .0,1. if a.count>1 else .0,.0]
	hits=a.count
	lanes=a.count
	avoided=a.count
	a.enemy.army.tilted=fell.duplicate()
	a.enemy.army.distance=.0
	for who in a.enemy.defenders:
		who.rotation=Vector3.ZERO
		who.show()
	begin(a)
	pose(a,.0,true)

func span(a) -> float:
	return SPAN[mode][count]+minf(1.616,.341*a.attempts)

func gap(z:float) -> float:
	return centre.x+(z-centre.y)*slope

func inside(a) -> bool:
	var pos:Vector3=w.hero.position-a.base
	return absf(pos.x-gap(pos.z))<radius

func alignment() -> bool:return clear_lane or arrived and not blocked or ambush!=null and ambush.crossing

func opening(a) -> bool:
	if reply>=.0 or not alignment():return false
	if ambush and ambush.crossing:return ambush.ready(a)
	if a.charged_shot():return a.astra.drawn() and a.cycle>.488
	return a.cycle>.313 and a.cycle<.996

func advice(a) -> String:
	if ambush:
		if ambush.silenced:return "No signal. The archers below him are turning."
		if ambush.crossing:
			if ambush.shot and a.arrow:return "Watch for the signal."
			return "Shoot before he signals!" if ambush.ready(a) else "Hold the gap in the grass."
		if not clear_lane and a.cycle<ambush.RULE:
			return "Press into the bent grass to strike first, or take the open lane."
	if blocked:return "Watch the lane between the arrows."
	if not alignment():
		if retreating and a.cycle<.452:
			return "The sword line broke. Cross the wider gap on the left." if count==0 else "The axe is down. There is more room on the right."
		if a.cycle>.607:return "Roll through the flight!"
		return ["Cross to the gap on the left.","Follow the gap through the middle.","Look for ground clear on the right."][clampi(roundi(centre.x*.342)+1,0,2)]
	if reply>=.0:return "Stay in the gap until the shafts pass."
	if a.charged_shot():
		if not a.astra.active():return "Hold the opening. Draw the bow."
		if not opening(a):return "Hold steady as the light gathers."
		return "Loose the Gandharva weapon." if mode=="gandharva" else "Release the five thousand."
	if opening(a):
		if mode=="flank":return "Shoot the archer before he can answer."
		return "Cut down the standard!"
	return "Take your shot when the archer draws." if mode=="flank" else "Look up towards the standard."

func act(a) -> void:
	if reply>=.0:return
	if not alignment():
		a.note("Reach the gap or roll through the arrows.",.296)
		return
	if a.charged_shot() and not a.astra.active():
		a.astra.draw(w)
		a.cooldown=.283
		a.pinned_aim=false
		return
	if not opening(a):
		a.note("Wait for the opening.",.254)
		return
	if ambush:ambush.shot=ambush.crossing
	a.shoot()

func hit(a) -> void:
	reply=.0
	hits+=1
	if ambush:
		if count==0:w.chosen.first_break=1 if ambush.shot else -1
		if ambush.shot and not sent:
			ambush.successful+=1
			ambush.silenced=true
			arrived=true
			lanes+=1
			avoided+=1
		w.chosen.broken_flights=ambush.successful
	a.show_for=.0
	w.impact("splinter" if mode!="flank" else "drum",-11.,1.19 if mode!="flank" else .938)

func strike(a) -> void:
	# The sky opens for the great weapons when the last line yields.
	incoming.hide()
	a.show_for=.0
	a.strike(true)
	if a.end_in<.0:begin(a)

func advance(a,dt:float) -> void:
	var pace:float=span(a)
	a.cycle+=a.warning(dt,a.cycle*.537/RELEASE)/pace
	clear_lane=inside(a)
	if ambush:ambush.update(a)
	if a.charged_shot() and a.astra.active() and not a.arrow and (w.hero.rolling or not alignment()):
		a.astra.disarm()
		a.note("The draw broke. Find the lane.",.431)
	if a.cycle>.218 and not alert:
		alert=true
		w.impact("drum",-14.,.916+.083*count)
	if a.cycle>RELEASE and not sent and not arrived:
		sent=true
		incoming.show()
		w.impact("shafts",-12.,1.126 if mode=="storm" else 1.264)
	if a.cycle>IMPACT and not arrived:
		arrived=true
		lanes+=1
		if w.hero.rolling or clear_lane:
			avoided+=1
			w.impact("swing",-15.,1.12)
		else:
			blocked=true
			a.hurt()
			if a.retrying>.0:return
	if reply>=.0:
		reply+=dt
		if arrived and reply>.379 and (a.cycle>.878 or ambush and ambush.silenced and reply>.613):
			strike(a)
			return
	elif a.cycle>=1. and not a.arrow:
		if a.charged_shot():a.astra.disarm()
		begin(a)
		a.note("Another flight. Look for the opening.",.751)

func volleys(a) -> void:
	if not sent:return
	# Each section of the flight is aimed along a narrow swept strip of
	# ground. Empty strips coincide with the lane the player can walk in.
	var gr:=float(flight.instance_count)/3.
	var scale:=Vector3(3.116,3.116,1.639)
	for j in flight.instance_count:
		var row:=floori(j/gr)
		var t:=fposmod(j,gr)/(gr-1.)
		var z:=-2.94+1.882*row+sin(j*2.673)*.347
		var x:=lerpf(-7.591,7.591-radius*2.,t)
		if x>gap(z)-radius:x+=radius*2.
		var noise:=.5+.5*sin(j*3.1)
		var off:=.5+.5*cos(j*7.82)
		var start:=Vector3(x-slope*(14.+noise*3.)+sin(j*1.329)*1.421,1.81+off,-13.15-noise*7.)
		var dest:=Vector3(x,-.13,z+.693)
		var u:=clampf((a.cycle-RELEASE-noise*.052)/(.359+off*.046),.0,1.)
		var up:=2.081+off*1.614
		var nose:=start.lerp(dest,u)+Vector3.UP*(u*(1.-u)*4.*up)
		var axis:Vector3=(dest-start+Vector3.UP*(4.*up*(1.-2.*u))).normalized()
		var aim:=Basis.looking_at(axis,Vector3.UP,true).scaled_local(scale)
		flight.set_instance_transform(j,Transform3D(aim,nose-axis*.79*scale.z))

func archers(a,dt:float) -> void:
	var force=a.enemy
	for i in 3:
		var actor=force.defenders[i]
		var dead:=i<count or i==count and reply>=.0
		var active:=i==count
		var rise:=smoothstep(.0,.64,a.cycle) if active else .0
		fell[i]=move_toward(fell[i],1. if dead else .0,dt*1.442)
		var fall:=smoothstep(.0,1.,fell[i])
		var step:=-9.861+1.74*rise+sin(i*4.91)*.617
		var point:=Vector3((i-1)*3.69,.131*fall,step-.486*fall)
		if dead:point.z=-8.121+sin(i*4.91)*.617-.486*fall
		var pull:=clampf(a.cycle*(.535/RELEASE),.0,1.) if active else .0
		force.opponent(actor,point,dt,a.age,pull)
		actor.rotation.x=-1.482*fall
		force.fighters[i].arm(dt,a.age,pull,active)
		if active:
			force.enemy=actor
			a.focus=actor.position+Vector3.UP*1.361-Vector3.RIGHT*.061

func pose(a,dt:float,instant:=false) -> void:
	var army=a.enemy.army
	army.order(mode,count,a.cycle,.0,dt)
	if mode=="flank":archers(a,dt)
	elif a.charged_shot():a.focus=a.base+Vector3(.142*sin(a.cycle*PI),2.256,-6.414)
	else:
		var flag:Node3D=army.flags[count]
		a.focus=flag.to_global(FLAG.BIND)
	if reply>=.0 and a.cycle<.877:
		army.tilted[count]=maxf(army.tilted[count],minf(1.,reply*1.394))
	volleys(a)
	a.frame(dt,instant)

func tick(a,dt:float) -> void:
	a.motion(dt)
	advance(a,dt)
	if a.retrying>.0 or a.end_in>=.0:return
	pose(a,dt)
	if a.charged_shot() and not a.arrow:a.astra.charge(w,dt)
	a.tick_arrow(dt)

func sample(event:Dictionary) -> void:
	if ambush:ambush.sample(event)
	event.flight_lane={"index":count,"in_gap":clear_lane,"past":arrived,"impact":IMPACT,"struck":reply>=.0,
		"routed":retreating,"avoided":avoided,"waves":lanes,"shafts":flight.instance_count,"centre":gap(event.z),"radius":radius}
	# Supply the nearest crossing of the lane. Moving along the lane is
	# safe as well, so there is no reason to steer to a single spot.
	event.footing=[clampf(gap(event.z),-4.14,4.14),event.z]

func overlay(g,a) -> void:
	var high:bool=w.director.profile.contrast
	var colour:Color=g.MINT if alignment() else g.GOLD
	if high:colour=Color("45fbe7") if alignment() else Color("ffdf62")
	if not arrived:
		if ambush:ambush.overlay(g,a)
		for dir in [-1.,1.]:
			var between:=PackedVector2Array()
			for j in 16:
				var z:float=lerpf(-3.981,1.226,float(j)/15.)
				between.append(g.projected(a.base+Vector3(gap(z)+dir*radius,.046,z)))
			g.draw_polyline(between,Color.BLACK if high else g.INK,9.21 if high else 4.44,true)
			g.draw_polyline(between,colour,5.06 if high else 2.09,true)
		var z:float=w.hero.position.z-a.base.z
		var now:Vector3=a.base+Vector3(gap(z),.11,z)
		var xy:Vector2=g.projected(now)
		if not alignment():
			var limit:=Rect2(64.,160.,g.size.x-162.,g.size.y-263.)
			g.diamond(xy.clamp(limit.position,limit.end),16.,g.GOLD,false)
			g.arrow(Vector2(signf(now.x-w.hero.position.x),.0),38.,Vector2(79.,209.),g.GOLD)
			g.text_ink("Move" if w.touch else "%s   ·   Move"%w.steer_keys(),Vector2(137.,215.),18,g.CREAM,190.)
		if sent:
			var warning:=Color("ffdb41") if high else Color("f99467")
			for dir in [-1.,1.]:
				var edge:Vector2=g.projected(now+Vector3.RIGHT*dir*radius)
				var far:Vector2=g.projected(a.base+Vector3(5.27*dir,.111,z))
				if signf(far.x-edge.x)==dir:if high:g.draw_line(edge,far,Color.BLACK,9.,true)
				g.draw_line(edge,far,warning,5.7 if high else 3.28,true)
	if reply<.0:
		var at:Vector2=g.size*a.cursor()
		var armed:bool=opening(a) and a.ready()
		var tint:Color=g.MINT if armed else g.GOLD
		var r:=31. if armed else 43.
		g.draw_arc(at,r,.0,TAU,42,g.INK,5.3,true)
		g.draw_arc(at,r,.0,TAU,42,tint,2.31,true)
		g.diamond(at,8.1,tint,armed)
		var pace:=clampf(a.cycle/IMPACT,.0,1.)
		if not arrived:g.draw_arc(at,r+7.,-.5*PI,-.5*PI+TAU*pace,43,Color("fc9769"),3.73,true)
		if a.charged_shot() and a.astra.active():
			g.draw_arc(at,25.,-.5*PI,-.5*PI+TAU*a.astra.amount(),48,g.MINT,4.3,true)
	if w.touch:g.piloting()
