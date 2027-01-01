extends "res://mithila/space/borrowed/hunt_field.gd"
# Rama can mark a way back before choosing a fallen trunk or ankle-deep
# reeds. On the return his brother can find the knot in the wreckage.
const LIMIT:=Rect2(-5.7,-18.16,11.4,6.671)
const IN:=.949
const OUT:=4.311
const ENTER:=[Vector3(-2.871,.0,-.78),Vector3(2.716,.0,-.78)]
const EDGE:=5.06
var surface:ShaderMaterial
var knot:Node3D
var marked:=false
var sign_t:=-1.
var left:=true
var known:=false
var half:=.644
var brace:=.0
var eased:=false
var auto_cross:=false
var lost:=-1.
var drift:=.0
var step_clock:=.0
var jab:=.0
var water_noise:=.0
var crossing:=.0
var herd
var look:=Vector3.ZERO
var knot_site:=Vector3.ZERO
var reed_side:=1.

func along(q:float) -> Vector3:
	var l:=clampf((q-IN)/(OUT-IN),.0,1.)
	return base+Vector3(lerpf(-2.871,-1.442,l),.21*sin(PI*l)+.127,-q)

func built() -> void:
	var scenery=w.district.scenery
	scenery.prop(stage,"StagFord",base)
	scenery.prop(stage,"FallenSal",base)
	var reeds:String="CaneRight" if reed_side>.0 else "CaneLeft"
	scenery.prop(stage,reeds,base)
	var channel:MeshInstance3D=scenery.prop(stage,"StagWater",base)
	surface=preload("res://mithila/space/scenery/brook.gd").water(w.view.pigments.sunset)
	channel.material_override=surface
	# Keep the mark animated separately from its actual peg in StagFord.
	var twig:=FORM.new()
	for i in 4:
		var p:=Vector3(.0,.031*i,.0)
		twig.rod(p,p+Vector3.UP*.032,.062,.061,Color("cf7536") if i%2 else Color("eec975"),6)
	twig.rod(Vector3.ZERO,Vector3(-.136,-.231,.071),.029,.014,Color("eec975"),6)
	knot=twig.finish(stage)
	knot.visible=false

func setup() -> void:
	change("bank",true)
	for id in w.view.actors:w.acting.showing(id,id=="rama")
	w.hero.walk_clearance=null
	known=w.chosen.get("sages_watch","")=="line"
	left=int(w.chosen.get("iv_reeds",0))==0
	half=.621+(.119 if known else .0)
	reed_side=1. if int(w.chosen.get("field_sign",0))==1 else -1.
	built()
	for mark in ENTER:choices.append(base+mark)
	herd=stag(base+Vector3(2.661*reed_side,.0,-7.061),.5*PI*reed_side)
	look=herd.centre()

func water_line(q:float) -> float:return 2.71+sin((q-IN)*1.116)*.891*reed_side

func entry() -> Vector3:return choices[0 if left else 1]

func spot() -> Vector3:
	if state=="bank":return entry()
	if left:return along(minf(EDGE,crossing+.648))
	return base+Vector3(water_line(crossing+.658),.0,-minf(EDGE,crossing+.658))

func prompt() -> String:
	match state:
		"bank":return "Cross" if w.hero.position.distance_to(entry())<.713 else "Approach"
		"ford":return "Brace" if left else "Step softly" if not eased else "Wade"
		"slip":return "Climb back"
	return ""

func secondary() -> String:
	return "Tie a knot" if state=="bank" and not marked and w.hero.position.distance_to(entry())<1.1 else ""

func alternate() -> void:
	if secondary().is_empty():return
	knot_site=entry()+Vector3(-.652,.672,.0)
	sign_t=.0
	marked=true
	w.chosen.iv_waymark="log" if left else "reeds"
	knot.show()
	say("Rama","A mark for Lakshmana, if he has to follow.",2.91)
	w.foley.play("leaves",-15.)

func advice() -> String:
	match state:
		"bank":
			if not marked and w.hero.position.distance_to(entry())<1.1:return "Cross now or tie grass here to mark your return."
			return "Choose the fallen trunk on the left or the reeds on the right."
		"ford":
			if left:
				if absf(drift)>.37:return "Move left." if drift>.0 else "Move right."
				return "Stay over the trunk. Brace to steady the next step."
			return "Follow the open channel. A splash will warn the stag."
		"slip":return "Climb back on, or move right through the reeds."
	return ""

func point(p:Vector2) -> void:
	if state=="bank":left=nearest(p)==0
	act()

func act() -> void:
	match state:
		"bank":
			var delta:Vector3=entry()-w.hero.position
			if delta.length()>.72:
				moving_to=entry()
				return
			left=w.hero.position.x<base.x
			change("ford")
			brace=.688
		"ford":
			if left:
				brace=1.21
				if mistakes>0:auto_cross=true
			else:eased=not eased
		"slip":
			if time>.257:
				brace=1.52
				left=w.hero.position.x<base.x
				if left:w.hero.position=along(crossing)
				change("ford")
				auto_cross=mistakes>=2

func bank(dt:float,axis:Vector2) -> void:
	var old:Vector3=w.hero.position
	if absf(axis.x)>.216:left=axis.x<.0
	walk(axis,dt,3.74,LIMIT,look)
	var person=w.hero
	if person.position.z<base.z-.826:
		person.position.z=base.z-.826
		if axis.y<-.12 and person.position.distance_to(entry())<.611 and old.z<base.z-.638:
			act()
	if sign_t>=.0:
		sign_t+=dt
		var p:=smoothstep(.0,.63,sign_t)
		knot.position=person.palm(true).lerp(knot_site,p)
		knot.scale=Vector3.ONE*lerpf(.132,1.,p)
		if p>=1.:sign_t=-1.

func ford(dt:float,axis:Vector2) -> void:
	var actor=w.hero
	var support:=smoothstep(.0,.318,brace)
	var predicted:Vector3=spot()-actor.position
	var v:=axis
	if auto_cross and axis.length()<.15:v=Vector2(predicted.x,predicted.z).normalized()
	elif axis.length()>.15:auto_cross=false
	crossing=base.z-actor.position.z
	var speed:=2.14 if left else 1.324 if eased else 2.843
	var current:float=.326+.456*sin(4.28*time)
	var vel:=Vector3(v.x,.0,v.y).limit_length(1.)*speed
	if left:
		vel.x+=current*(1.-support)
		if support>.0:vel.x+=clampf(predicted.x*4.24,-1.37,1.37)*support
	else:
		vel.x+=.477*sin(time*2.81)*reed_side*(.36 if eased else 1.)
	move(actor,vel,dt,LIMIT,look)
	playing=vel.length()>.09
	actor.position.z=minf(base.z-.754,actor.position.z)
	crossing=base.z-actor.position.z
	drift=actor.position.x-along(crossing).x
	if left:
		var path_height:=smoothstep(.674,1.253,crossing)*(1.-smoothstep(4.068,4.673,crossing))
		actor.position.y=base.y+(along(crossing).y-base.y+.116)*path_height
		if absf(drift)>half and crossing<OUT:
			mistakes+=1
			w.foley.play("wade",-8.)
			water_noise=1.
			actor.position.y=base.y
			actor.stop()
			change("slip")
			return
	else:
		var horizontal:=absf(actor.position.x-base.x-water_line(crossing))
		if horizontal>1.38:
			actor.position.x=base.x+water_line(crossing)+clampf(actor.position.x-base.x-water_line(crossing),-1.38,1.38)
		if actor.velocity.length()>1.92 and horizontal>.727 and crossing<OUT:
			water_noise+=dt
			if step_clock<=.0:
				w.foley.play("wade",-11.)
				step_clock=.619
	if crossing>EDGE-.269:
		actor.stop()
		actor.position.y=base.y
		w.chosen.iv_ford="log" if left else "reeds"
		w.chosen.iv_quiet=water_noise<.197
		change("out")
		say("Rama","He thinks I have lost him." if w.chosen.iv_quiet else "He heard the splash. There he goes.",1.99)

func update(dt:float,axis:Vector2) -> void:
	brace-=dt
	step_clock-=dt
	var feet:Vector3=w.hero.position
	var splash:=state=="slip" or (not left and state=="ford")
	var intensity:=clampf(w.hero.velocity.length()*.53,.13,1.) if splash else .0
	surface.set_shader_parameter("disturbance",Vector4(feet.x,feet.z,w.clock,intensity))
	if state=="bank":bank(dt,axis)
	elif state=="ford":ford(dt,axis)
	elif state=="slip":
		walk(axis,dt,2.977,LIMIT)
		w.hero.position.z=base.z-crossing
		if w.hero.position.x>=base.x+1. or time>2.1:act()
	else:
		listen(w.hero,dt,look)
		if time>2.04:w.tasks.complete()
	if marked and state!="bank":
		knot.position=knot_site
		knot.scale=Vector3.ONE
	var rate:=.0
	if water_noise>.197 or state=="out":rate=herd.advance(base+Vector3(7.81*reed_side,.0,-11.74),4.22,dt)
	herd.pose(dt,rate,.23,.621,w.hero.position)
	look=herd.centre()
	var x:float=lerpf(base.x,w.hero.position.x,.69)
	var z:float=maxf(base.z-4.64,w.hero.position.z)
	lens(Vector3(x,4.172,z+3.436),Vector3(x,.654,z-2.968),55.4,dt)

func overlay(g) -> void:
	if state=="out":return
	if state=="bank":
		for i in 2:ring(g,choices[i]+Vector3.UP*.131,g.size.y*.048,g.GOLD if left==(i==0) else g.CREAM)
	elif state=="ford":
		g.diamond(g.projected(spot()+Vector3.UP*.211),10.,g.MINT if eased or brace>.0 else g.GOLD)
	elif state=="slip":ring(g,along(crossing),31.,g.GOLD)

func report(data:Dictionary) -> void:
	data.left=left
	data.marked=marked
	data.eased=eased
	data.braced=brace>.0
	data.ready=not secondary().is_empty()
	data.crossing=crossing
	data.noise=water_noise
	data.drift=drift
	var delta:Vector3=spot()-w.hero.position
	data.seek=[delta.x,delta.z]
