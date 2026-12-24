extends RefCounted
# Keep the bow from the entrance shot in Rama's left palm. His motion
# addresses the bird. There is no drawn arrow and no attack command.
var w
var arrival
var weight:=.0
var side:=.0
var state:="lower"
var nudge:=false
var ready_tick:=false

func setup(a) -> void:
	w=a.w
	arrival=w.props.raptor.descent
	# Skip may have been pressed while the bird was still in the air.
	arrival.approach(w,w.props.eagle)
	render(a,.0,true)

func open() -> bool:return state=="bank" and absf(side)>=.734
func prompt() -> String:
	if state=="lower":return "Ease bow"
	if not open():return "Choose"
	return "Reeds" if side>.0 else "Rocks"

func help(touch:bool) -> String:
	if state=="lower":
		if touch:return "Draw down on the stick to lower Rama’s bow."
		return "Pull down or hold %s to lower the bow."%w.key_label(KEY_S)
	if open():return "Ask Jatayu to watch the reeds first." if side>.0 else "Ask Jatayu to watch the rocks first."
	return "Which bank first? Turn left for rocks or right for reeds."

func choice(sign_x:float,size:Vector2) -> Vector2:
	return Vector2(size.x*.5+sign_x*132.,size.y-94.)

func hits(p:Vector2) -> bool:
	if state!="bank":return false
	return absf(p.y-w.size.y+94.)<=48. and absf(absf(p.x-w.size.x*.5)-132.)<=119.

func point(_a,p:Vector2) -> void:
	if state!="bank":return
	for sign_x:float in [-1.,1.]:
		if Rect2(choice(sign_x,w.size)-Vector2(119.,48.),Vector2(238.,96.)).has_point(p):
			side=sign_x

func act(a) -> void:
	if state=="lower":
		nudge=true
		return
	if not open():
		a.note("Nod toward a bank first.",.677)
		return
	w.chosen.sky_first="reeds" if side>.0 else "rocks"
	w.impact("call",-13.,1.047)
	a.finish()

func tick(a,dt:float) -> void:
	if state=="lower":
		var effort:float=maxf(a.input.y,1. if nudge else .0)
		weight=clampf(weight+dt*maxf(.0,effort)*.919,.0,1.)
		if weight>=1.:
			state="bank"
			w.foley.play("leaves",-13.)
	else:side=clampf(side+dt*a.input.x*3.313,-1.,1.)
	if open() and not ready_tick:w.director.audio.effect("promise-arrival",-21.,.867)
	ready_tick=open()
	render(a,dt)

func render(a,dt:float,instant:=false) -> void:
	var focus_point:Vector3=w.props.eagle.position+Vector3.UP*.946
	a.focus=focus_point
	for id in ["sita","lakshmana","rama"]:
		var actor=w.view.actors[id]
		var turn:Vector3=focus_point-actor.position
		var offset:=.334*side if id=="rama" else .0
		var yaw:=atan2(turn.x,turn.z)+offset
		actor.rotation.y=yaw if instant else rotate_toward(actor.rotation.y,yaw,dt*4.43)
		actor.acting(actor.rest_clip,dt,w.clock,w.clock,{},.0,"warm",focus_point,true)
		w.view.sync_shadow(id)
	arrival.hold(w,smoothstep(.0,1.,weight))
	var look:Vector3=w.hero.eye_position().lerp(focus_point,.543)
	look.y-=.219
	var eye:=look+Vector3(3.024,1.244,4.573)
	w.view.frame(eye,look,47.,dt,instant)

func sample(data:Dictionary) -> void:
	data.trust={"state":state,"weight":weight,"side":side,"ready":open(),"palm":arrival.error}

func overlay(g,_a) -> void:
	if state=="lower":
		var middle:=Vector2(g.size.x*.5,g.size.y*.69)
		g.draw_arc(middle,43.,.0,TAU,40,g.INK,12.,true)
		g.draw_arc(middle,43.,-PI*.5,-PI*.5+TAU*weight,40,g.GOLD,7.,true)
		g.arrow(Vector2.DOWN,26.,middle,g.CREAM)
	else:
		for sign_x:float in [-1.,1.]:
			var chosen:=side*sign_x>.731
			var mid:=choice(sign_x,g.size)
			var ink:Color=g.MINT if chosen else g.CREAM
			g.strip(Rect2(mid-Vector2(119.,48.),Vector2(238.,96.)))
			g.diamond(mid-Vector2(81.,.0),14.,ink,chosen)
			g.text_ink("Reeds first" if sign_x>.0 else "Rocks first",mid+Vector2(14.,6.),21,ink,175.,true)
	if w.touch:g.piloting()

func clear(world) -> void:world.props.hands.restore()
