extends "res://mithila/space/borrowed/hunt_field.gd"

# Lakshmana can take the burden, or wait and let Rama set the pace.
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const SHAPES=preload("res://mithila/space/borrowed/signwork.gd")
const BLUE:=Color("86bfff")
var hands:=HANDS.new()
var craft:=SHAPES.new()
var rama
var end_point:=Vector3.ZERO
var bow:Node3D
var nearby:=false
var ground:Rect2
var marker:=Vector3.ZERO
var eased:=false
var side:=1.

func setup() -> void:
	rama=w.view.actors.rama
	rama.walk_clearance=null
	w.hero.walk_clearance=null
	end_point=base+Vector3(-8.33,.0,.72)
	ground=Rect2(base.x-10.,base.z-2.26,12.,4.72)
	rama.position=base+Vector3(.514,.0,-.87)
	rama.rotation.y=-1.417
	w.hero.position=base+Vector3(-1.,.0,.71)
	w.hero.rotation.y=2.154
	bow=w.props.bundle(stage,Vector3.ZERO)
	craft.bent_bow(bow)
	var stem:=FORM.new()
	for i in 8:
		var p:=base+Vector3(-3.21-i*.34,.013,1.43+sin(i*2.4)*.17)
		if i==3:marker=p
		stem.oval(p,Vector3(.244,.018,.181),Color("50867b"),7)
		for j in 7:
			var a:=j*TAU/7.
			stem.oval(p+Vector3(.074*sin(a),.118,.074*cos(a)),Vector3(.073,.108,.055),BLUE if i%2 else Color("acb5fd"),6)
		stem.oval(p+Vector3.UP*.192,Vector3(.064,.027,.061),Color("ffcc67"),6)
	stem.finish(stage)
	choices.append(w.hero.position+Vector3.UP*.981)
	choices.append(rama.position+Vector3.UP*.981)
	change("choose",true)
	say("Rama","It is a long way round the lake.",2.6)

func act() -> void:
	match state:
		"choose":
			w.chosen.v_private="flowers" if selected==0 else "quiet"
			side=1. if selected==0 else -1.
			change("guide")
			moving_to=end_point+Vector3.BACK*.46*side
			say("Lakshmana","Let me carry your bow to the next bend." if selected==0 else "I will walk at your side.",2.72)
		"guide":
			if not nearby:moving_to=rama.position+Vector3(-.56,.0,side*.92)
			else:moving_to=end_point+Vector3.BACK*.46*side
		"look":
			eased=true
			change("guide",true)
			moving_to=end_point+Vector3.BACK*.46*side
			var white:bool=w.chosen.get("iv_blossom","amber")=="white"
			if selected==0:
				say("Lakshmana","At the hut she saved the white blossoms for you." if white else "At the hut she kept the gold blossoms beside your bow.",3.64)
			else:say("Rama","I turned to ask her the name of that blue lotus.",3.41)
		"rest":w.tasks.complete()

func point(p:Vector2) -> void:
	if state=="choose":selected=0 if p.x<w.size.x*.5 else 1
	act()

func guide(dt:float,axis:Vector2) -> void:
	var delta:Vector3=w.hero.position-rama.position
	delta.y=.0
	nearby=delta.length()<2.866
	var support:=Vector3(-.787,.0,side*.72)
	var goal:Vector3=w.hero.position-support if selected==0 else end_point
	goal.x=maxf(goal.x,end_point.x)
	var step:Vector3=goal-rama.position
	step.y=.0
	var max_speed:=1.711 if selected==0 else 1.338
	var speed:=max_speed if nearby else .0
	if selected==0 and step.x>.0:speed=.0
	if not eased and rama.position.x<=marker.x+.642:
		change("look",true)
		say("Rama","Look there. The blue ones have opened.",3.21)
		return
	if step.length()>.217 and speed>.0:
		move(rama,(step*2.3).limit_length(1.)*speed,dt,ground,w.hero.eye_position())
	else:listen(rama,dt,w.hero.eye_position())
	if moving_to.is_finite() and axis.length()<.14:
		var gap:float=rama.position.x-w.hero.position.x
		var delta_z:float=absf(delta.z)
		if not nearby and gap>1.9:moving_to=rama.position+support
		elif moving_to.x>end_point.x+.03 and nearby and delta_z<1.04:moving_to=end_point+Vector3.BACK*.46*side
		var stride:=max_speed+.219 if selected==0 else max_speed
		if gap>1.38 and delta_z<1.07:stride=max_speed*.71
		walk(axis,dt,stride,ground,rama.eye_position())
	else:walk(axis,dt,2.845,ground,rama.eye_position())
	var focus:Vector3=w.hero.position.lerp(rama.position,.5)
	lens(focus+Vector3(.171,2.6,4.34+maxf(.0,delta.length()-2.)),focus+Vector3.UP*.917,47.,dt)
	if eased and w.hero.position.x<end_point.x+.491 and rama.position.x<end_point.x+1.69 and nearby:
		change("rest",true)
		say("Rama","A little farther, then. Show me where to cross.",3.14)

func update(dt:float,axis:Vector2) -> void:
	hands.restore()
	if state=="guide":guide(dt,axis)
	else:
		var focus:=marker+Vector3.UP*.22
		var midpoint:Vector3=w.hero.position.lerp(rama.position,.5)
		if state=="choose":
			cycle(axis,2,dt)
			focus=midpoint+Vector3.UP*1.423
		listen(rama,dt,w.hero.eye_position() if state!="look" else focus,"loss")
		listen(w.hero,dt,rama.eye_position() if state!="look" else focus,"tender")
		if state=="look":
			var center:Vector3=midpoint.lerp(marker,.422)
			lens(center+Vector3(-2.348,1.715,3.579),center+Vector3.UP*.795,42.,dt)
		else:lens(midpoint+Vector3(-.462,1.632,3.184),midpoint+Vector3.UP*1.174,38.,dt)
		if state=="rest" and time>3.14:w.tasks.complete()
	var owner=w.hero if selected==0 and state!="choose" else rama
	var hold:Vector3=owner.to_global(Vector3(-.23,.973,.234))
	hands.touch(owner,false,hold,Vector3.RIGHT,Vector3.UP,.927,.5)
	bow.position=hold
	bow.rotation=Vector3(.127,owner.rotation.y,.354)

func prompt() -> String:
	match state:
		"choose":return "Carry bow" if selected==0 else "Walk beside"
		"guide":return "Stay close" if not nearby else "Walk together"
		"look":return "Share a memory" if selected==0 else "Wait beside him"
		"rest":return "Lead on"
	return ""

func advice() -> String:
	match state:
		"choose":return "Take his bow for a while or let Rama set the pace."
		"guide":return "Stay within reach of Rama." if not nearby else "Follow the bank west together."
		"look":return "Pause beside the blue lotuses."
	return ""

func overlay(g) -> void:
	if state=="choose" and remaining<=.0:
		for i in 2:
			var pos:=Vector2(g.size.x*(.382 if i==0 else .618),g.size.y*.707)
			g.text_ink("Carry his bow" if i==0 else "Keep him company",pos,21,g.GOLD if i==selected else g.CREAM,246.,true)
	if state=="guide":
		var target:Vector3=end_point if nearby else rama.position
		var p:Vector2=g.projected(target+Vector3.UP*.211)
		p.x=clampf(p.x,57.,g.size.x-57.)
		g.diamond(p,14.,g.MINT,true)

func report(data:Dictionary) -> void:
	data.close=nearby
	data.progress=rama.position.x-end_point.x

func end() -> void:hands.restore()
