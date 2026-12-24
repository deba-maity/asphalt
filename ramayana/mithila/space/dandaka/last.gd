extends RefCounted
# Khara has neither chariot nor weapon. Get outside his first charge,
# take a few steps back and make room to draw the arrow of Indra.
const ARROW=preload("res://scripts/arrow.gd")
const GRACE:=1.419
const STEPS:=2.914
var w
var opponent
var bow
var base:=Vector3.ZERO
var origin:=Vector3.ZERO
var mark:=Vector3.ZERO
var back:=Vector3.ZERO
var forward:=Vector3.ZERO
var start:=Vector3.ZERO
var frame:=Vector3.ZERO
var goal:=Vector3.ZERO
var caught:=false
var landed:=false
var assist:=false
var aimed:=false
var phase:="windup"
var t:=.0
var hits:=0
var attack:=.0
var attempts:=0
var twang:=.0
var arrow:Node3D
var halo:=preload("res://mithila/space/dandaka/impact.gd").new()

func setup(a) -> void:
	w=a.w
	base=a.base
	opponent=a.enemy.enemy
	arrow=ARROW.new()
	a.enemy.stage.add_child(arrow)
	w.props.heirloom.indra(arrow)
	arrow.hide()
	halo.build(a.enemy.stage,69)

func reset(a) -> void:
	bow=a.astra
	attempts=a.attempts
	opponent.position=base+Vector3(-1.67,.0,-12.149)
	opponent.rotation=Vector3.ZERO
	halo.reset()
	arrow.hide()
	landed=false
	aimed=false
	hits=0
	w.props.battle.pressure=.14
	begin(a,"windup")
	pose(a,.0,true)

func begin(a,next:String) -> void:
	phase=next
	t=.0
	attack=.0
	a.cycle=.0
	a.pinned_aim=false
	a.show_for=.0
	assist=false
	caught=false
	origin=opponent.position
	start=w.hero.position
	if phase=="windup":
		mark=w.hero.position
		a.count=0
	elif phase=="back":
		a.count=1
		back=base+Vector3(clampf(start.x,-2.21,2.21),.0,STEPS+.439)
		w.impact("swing",-9.,.732)
	elif phase=="open":
		a.count=2
		mark=w.hero.position
		twang=.0
		aimed=false
		w.impact("drum",-12.,.693)

func target_side() -> float:
	return 1. if mark.x<=base.x else -1.

func input_target() -> Vector2:
	if phase!="back":return Vector2.ZERO
	var toe:Vector3=back-w.hero.position
	return Vector2(toe.x,toe.z).limit_length(1.)

func close_enough() -> bool:return phase!="back" or input_target().length()<.491

func opening() -> bool:
	if phase=="windup":return attack>=.629 and attack<.937
	if phase=="back":return close_enough()
	return phase=="open" and bow.drawn() and attack>.487 and attack<.955

func prompt() -> String:
	if phase=="windup":return "Evade"
	if phase=="back":return "Step back"
	if phase=="open":return "Draw" if not bow.active() else "Release"
	return "Steady"

func advice(a) -> String:
	if phase=="windup":
		if opening():return "Now! Roll outside his reach."
		if attack>.42:return "He has committed. Get off the line."
		return "He’s coming unarmed. Watch his shoulders."
	if phase=="back":
		if assist:return "Keep clear of his hands."
		return "Back away to make room for the final draw." if w.touch else "Move back with S or press E to step clear."
	if phase=="open":
		if not bow.active():return "Draw Indra’s arrow before he closes."
		if opening():return "Release!"
		if attack>.9:return "Roll clear!"
		return "Stay steady. Let him come into range."
	if phase=="recover":return "Watch his next charge."
	return ""

func act(a) -> void:
	if phase=="windup":
		if attack>.451:a.evade()
		else:a.note("Wait for him to commit.",.419)
	elif phase=="back":assist=true
	elif phase=="open":
		if not bow.active():
			bow.draw(w)
			a.cooldown=.23
			a.pinned_aim=false
			return
		if not opening():
			a.note("Let the light gather.",.282)
			return
		a.shoot()
		if a.hits:
			aimed=true
			frame=a.flight_from
			forward=frame.direction_to(a.flight_end)
			w.director.audio.effect("bow-thunder",-8.,.814)
			w.props.battle.pressure=.057

func hit(a) -> void:
	hits=1
	a.count=3
	a.hit_count+=1
	a.show_for=.0
	phase="fall"
	t=.0
	origin=opponent.position
	goal=opponent.to_local(a.focus)
	arrow.show()
	halo.strike(a.focus,Vector3(1.,.828,.371),2.41,.93,1.19)
	w.impact("drum",-6.,.531)
	w.impact("iron",-13.,.467)
	w.props.battle.pressure=.021

func step_away(a,dt:float) -> void:
	if w.hero.rolling:
		a.motion(dt)
		return
	var step:Vector2=a.input
	if assist:step=input_target()
	var vector:=Vector3(step.x,.0,step.y)
	w.hero.walk(vector*2.631,dt,Rect2(base.x-4.187,base.z-3.,8.374,7.431),w.clock)
	if vector.length()>.0:a.move_time=.097
	if close_enough():
		w.hero.stop()
		a.move_time=.0
		begin(a,"open")
		return
	if t>5.34 and not assist:a.note("Press Step back to get clear.",.29)

func charge(a,dt:float) -> void:
	if phase=="recover":
		var reset_to:=base+Vector3(target_side()*2.16,.0,-10.94)
		opponent.position=origin.lerp(reset_to,smoothstep(.0,1.91,t))
		if t>2.:begin(a,"windup")
		return
	if phase=="back":
		var turn_to:=base+Vector3(-signf(start.x-base.x)*1.83,.0,-6.61)
		opponent.position=origin.lerp(turn_to,smoothstep(.0,1.891,t))
		return
	var span:=3.721 if phase=="windup" else 4.237
	attack=clampf(t/(span+minf(1.416,.348*attempts)),.0,1.)
	a.cycle=attack
	var commit:=.432 if phase=="windup" else .408
	if attack<commit:mark=w.hero.position
	elif not caught:
		caught=true
		w.impact("drum",-11.,.821)
	var travel:=smoothstep(.069,.963,attack)
	var side:=sin(travel*PI)*.476*target_side()
	var point:=mark+Vector3.FORWARD*.714
	opponent.position=origin.lerp(point,travel)+Vector3.RIGHT*side
	if attack>.918 and not (a.arrow and a.hits):
		var escaped:bool=w.hero.rolling or mark.distance_to(w.hero.position)>GRACE
		if escaped and phase=="windup":
			begin(a,"back")
		else:
			bow.disarm()
			if not escaped:a.hurt()
			if a.retrying<=.0:begin(a,"recover")

func pose(a,dt:float,instant:=false) -> void:
	var closing:=phase in ["windup","open"]
	var lowering:=smoothstep(.472,.813,attack) if closing else .0
	var enemy=a.enemy
	var pace:=closing and attack>.071 or phase in ["back","recover"]
	enemy.opponent(opponent,opponent.position-base,dt,a.age,attack,pace)
	var who=opponent
	var body=w.props.family.body(who)
	body.bow(.091+.183*lowering)
	var axis:Vector3=who.basis.z.normalized()
	var across:Vector3=who.basis.x.normalized()
	for side:float in [-1.,1.]:
		var hand:Vector3=who.position+axis*(.13+.561*lowering)+across*side*(.461-.157*lowering)
		hand.y=1.37+sin(a.age*8.051+side)*.081+.117*lowering
		w.props.hands.touch(who,side>.0,hand,side*Vector3.UP,axis,lowering,.63)
	a.focus=who.position+axis*.203+Vector3.UP*1.461
	a.frame(dt,instant)
	if phase=="open" and not a.arrow:
		bow.charge(w,dt)
		if bow.drawn() and twang==.0:
			twang=1.
			w.director.audio.effect("promise-arrival",-16.,.817)

func lens(a) -> Array:
	var heel:Vector3=w.hero.position
	var sight:Vector3=opponent.position
	var centre:=heel.lerp(sight,.681)
	centre.y=1.179
	var normal:=heel.direction_to(sight)
	var right:=normal.cross(Vector3.UP).normalized()
	var y:=2.631
	var depth:=4.733
	var fov:=46.
	if phase=="back":
		centre=heel.lerp(back,.451)+Vector3.UP*.481
		return [centre+Vector3(.67,4.891,5.973),centre,52.]
	if phase=="open":
		var close:=smoothstep(.0,.9,t)
		centre=heel.lerp(sight,.797)+Vector3.UP*1.377
		depth=lerpf(4.77,2.976,close)
		y=lerpf(2.57,1.77,close)
		fov=41.
	if aimed and a.arrow:
		var p:Vector3=a.arrow.global_position
		var d:=forward.cross(Vector3.UP).normalized()
		return [p-forward*1.073+d*.463+Vector3.UP*.241,p+forward*1.131,39.]
	var eye:=heel-normal*depth+right*1.021+Vector3.UP*y
	return [eye,centre,fov]

func fall(a,dt:float) -> void:
	var p:=smoothstep(.0,1.416,t)
	var shift:=forward*1.517*p
	shift.y=.174*sin(PI*p)+.161*p
	opponent.position=origin+shift
	opponent.rotation.x=-1.521*p
	opponent.rotation.z=.122*sin(PI*p)
	var tip:Vector3=opponent.to_global(goal)
	var direction:Vector3=-opponent.basis.z.normalized()
	arrow.align_from(tip-direction*.713-base,direction)
	bow.burst(clampf(t/.91,.0,1.))
	if p>.756 and not landed:
		w.impact("drum",-10.,.707)
		landed=true
	var focus:Vector3=origin+forward*.671*p+Vector3.UP*(1.27-.911*p)
	var side:=forward.cross(Vector3.UP).normalized()
	var eye:=focus-forward*3.274+side*(1.077+1.771*p)+Vector3.UP*(.366+.873*p)
	w.view.frame(eye,focus,37.,dt,t<dt*1.46)
	w.view.sync_shadow("warden")
	if t>2.337:
		phase="finish"
		a.finish()

func tick(a,dt:float) -> void:
	var slow:float=.173 if aimed and a.arrow else 1.
	t+=(a.warning(dt,attack) if phase in ["windup","open"] else dt)*slow
	halo.tick(dt)
	if phase=="fall":
		fall(a,dt)
		return
	if phase=="back":step_away(a,dt)
	elif not a.arrow and phase!="recover":
		if phase=="open" and bow.active() and (w.hero.rolling or a.input.length()>.237):
			bow.disarm()
			a.note("The draw broke. Stand steady.",.41)
		if phase=="open" and not w.hero.rolling and a.input.length()<.116:
			w.hero.stop()
		else:a.motion(dt)
	charge(a,dt)
	if a.retrying>.0:return
	pose(a,dt*slow)
	a.tick_arrow(dt)

func overlay(g,a) -> void:
	if phase=="fall" or phase=="recover" or aimed and a.arrow:return
	if phase=="back":
		var at:Vector2=g.projected(back+Vector3.UP*.051)
		g.diamond(at,16.,g.GOLD,false)
		g.arrow(input_target(),34.,Vector2(86.,183.),g.GOLD)
	else:
		var u:Vector2=a.cursor()*g.size
		var live:bool=opening() and a.ready()
		var tint:Color=g.MINT if live else g.GOLD
		var r:=29. if live else 39.
		g.draw_arc(u,r,.0,TAU,48,g.INK,5.36,true)
		g.draw_arc(u,r,.0,TAU,48,tint,2.37,true)
		g.diamond(u,7.,tint,live)
		g.draw_arc(u,r+6.,-.5*PI,-.5*PI+TAU*attack,44,Color("f49564"),3.31,true)
		if phase=="open" and bow.active():
			g.draw_arc(u,23.,-.5*PI,-.5*PI+TAU*bow.amount(),42,Color("ffe49a"),4.191,true)
		if phase=="windup" and caught:
			g.draw_line(g.projected(mark+Vector3.LEFT*GRACE),g.projected(mark+Vector3.RIGHT*GRACE),Color("ff9864"),4.1,true)
	if w.touch:g.piloting()
