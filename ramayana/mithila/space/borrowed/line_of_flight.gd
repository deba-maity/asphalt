extends "res://mithila/space/borrowed/hunt_field.gd"
# Use parallax rather than the trail marker. One of the two sight lines
# goes through the broken rim, the other through a hanging strip of silk.
const VISUAL=preload("res://mithila/space/borrowed/signwork.gd")
const EYE:=1.549
const WHEEL:=Vector3(-7.05,.374,32.94)
const AXLE:=Vector3(-9.11,.168,32.54)
const LIMIT:=Rect2(-5.18,21.226,11.116,5.61)
var brother
var stops:Array[Vector3]=[]
var evidence:Array[Vector3]=[]
var seen:=[false,false]
var sideways:=.0
var left:=false
var tolerance:=.0
var known:=0
var error:=.0
var aimed:=false
var proved:=false

func setup() -> void:
	change("place",true)
	brother=w.view.actors.lakshmana
	brother.walk_clearance=null
	w.hero.walk_clearance=null
	w.acting.showing("lakshmana",true)
	brother.position=base+Vector3(.38,.0,-1.566)
	known=1 if w.chosen.get("skywheel","east")=="west" else 0
	selected=1 if w.chosen.get("iv_petals","root")=="path" else 0
	left=w.chosen.get("iv_torn","left")=="left"
	evidence.assign([WHEEL,AXLE])
	choices.assign([base+Vector3(2.881,.0,-.525),base+Vector3(-2.917,.0,.753)])
	for i in 2:
		var slot:Vector3=(choices[i]+Vector3.UP*EYE).lerp(evidence[i],.381)
		stops.append(slot)
		var stick:=FORM.new()
		stick.rod(slot+Vector3.DOWN*slot.y,slot+Vector3.UP*.36,.084,.047,Color("705034"),6)
		stick.rod(slot+Vector3.DOWN*.219,slot+Vector3(-.62,.374,.0),.056,.028,Color("694631"),5)
		stick.finish(stage)
		var detail:=VISUAL.new()
		if i==0:detail.feather(stage,slot,1.448)
		else:
			var edge:float=1. if left else -1.
			detail.bar(stage,slot-Vector3.RIGHT*.217*edge,slot+Vector3.RIGHT*.184*edge,.021,"b12b19")
			detail.bar(stage,slot+Vector3.RIGHT*.183*edge,slot+Vector3(.309*edge,-.348,.0),.039,"e7a834")
	if w.chosen.has("iv_torn"):say("Lakshmana","A feather there. Farther off, a scrap of silk.",3.688)

func aim() -> Vector3:return choices[selected]
func distance() -> float:return aim().distance_to(w.hero.position)
func tolerance_for(i:int) -> float:return .159 if i==known else .123

func prompt() -> String:
	if state=="place":return "Look along" if distance()<1.582 else "Get closer"
	if state=="sight":return "Trace it" if aimed else "Line up"
	if state=="proof":return "Follow"
	return ""

func secondary() -> String:
	if state=="place":return "Find silk" if selected==0 else "Find feather"
	if state=="sight":return "Step away"
	if state=="proof" and seen.has(false):return "Check other"
	return ""

func alternate() -> void:
	if state=="sight":
		w.acting.showing("rama",true)
		change("place",true)
		return
	if secondary().is_empty():return
	selected=1-selected
	w.acting.showing("rama",true)
	change("place",state=="proof")
	moving_to=aim()

func advice() -> String:
	match state:
		"place":return "Choose a point to look across the slope. Feather or silk?"
		"sight":return "Step sideways until both marks line up."
		"proof":return "Follow the line toward the wreckage, or check the other side." if seen.has(false) else "Go down to the wreckage."
	return ""

func point(p:Vector2) -> void:
	if state=="place":selected=nearest(p)
	elif state=="sight" and not aimed:
		var sign_x:=1. if p.x>w.size.x*.5 else -1.
		sideways=clampf(sideways+sign_x*.379,-1.594,1.594)
		return
	act()

func act() -> void:
	match state:
		"place":
			if distance()>=1.582:
				moving_to=aim()
				return
			w.hero.stop()
			w.acting.showing("rama",false)
			change("sight",true)
			sideways=1.188 if selected==known else -1.424
			proved=false
		"sight":
			if not aimed:
				proved=true
				return
			seen[selected]=true
			change("proof")
			say("Rama","The feather is caught right above the broken wheel." if selected==0 else "The same torn silk is around that axle.",2.958)
		"proof":
			if time>.389:
				w.chosen.iv_sight="feather" if selected==0 else "silk"
				w.chosen.iv_compared=not seen.has(false)
				w.tasks.complete()

func place(dt:float,axis:Vector2) -> void:
	if absf(axis.x)>.23:selected=0 if axis.x<.0 else 1
	walk(-axis,dt,3.917,LIMIT)
	var focus:Vector3=w.hero.position.lerp(stops[selected],.423)
	var x:float=lerpf(base.x,focus.x,.462)
	lens(Vector3(x,4.03,base.z-5.481),Vector3(x,.774,base.z+1.929),54.78,dt)
	listen(brother,dt,stops[selected])

func sight(dt:float,axis:Vector2) -> void:
	var target:=evidence[selected]
	var ahead:=aim().direction_to(target)
	ahead.y=.0
	ahead=ahead.normalized()
	var across:=ahead.cross(Vector3.UP)
	if state=="sight":
		if absf(axis.x)>.136:
			sideways=clampf(sideways+axis.x*dt*1.513,-1.661,1.661)
			proved=false
		elif proved:sideways=move_toward(sideways,.0,dt*1.321)
	var goal:=aim()+across*sideways
	var direction:Vector3=goal-w.hero.position
	move(w.hero,(direction*9.).limit_length(3.438),dt,LIMIT,target)
	playing=direction.length()>.09
	var near:Vector3=w.hero.position+Vector3.UP*EYE
	var fraction:float=near.distance_to(stops[selected])/maxf(near.distance_to(target),.001)
	var projected:=near.lerp(target,fraction)
	error=stops[selected].distance_to(projected)
	tolerance=tolerance_for(selected)*w.director.profile.aim_assist
	aimed=error<tolerance and time>.436 and absf(sideways)<.217
	var spot:=stops[selected].lerp(target,.496)
	var upper:Vector3=near+(near-spot).normalized()*.113
	lens(upper+Vector3.UP*.049,spot,33.21,dt)
	listen(brother,dt,target)

func update(dt:float,axis:Vector2) -> void:
	if state=="place":place(dt,axis)
	else:sight(dt,axis)
	w.view.sync_shadow("lakshmana")

func overlay(g) -> void:
	if state=="place":
		for i in 2:
			var p:Vector2=g.projected(choices[i]+Vector3.UP*.126)
			var c:Color=g.MINT if seen[i] else g.GOLD if i==selected else g.CREAM
			g.diamond(p,13. if selected==i else 9.,c)
			g.text_ink("Feather" if i==0 else "Silk",p+Vector2.DOWN*32.,19,c,144.,true)
	else:
		var p:Vector2=g.projected(stops[selected])
		var q:Vector2=g.projected(evidence[selected])
		g.draw_line(p,q,g.INK,6.,true)
		g.draw_line(p,q,g.MINT if aimed else g.CREAM,2.5,true)
		ring(g,stops[selected],24.,g.MINT if aimed else g.GOLD)
		g.diamond(q,9.,g.CREAM)

func report(data:Dictionary) -> void:
	data.distance=distance()
	data.aimed=aimed
	data.error=error
	data.offset=sideways
	data.seen=seen
	var delta:Vector3=w.hero.position-aim()
	data.seek=[delta.x,delta.z]

func end() -> void:w.acting.showing("rama",true)
