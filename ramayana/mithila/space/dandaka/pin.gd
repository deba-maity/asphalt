extends RefCounted
# The brothers hang on opposite wrists. Pull each forearm off its line,
# then put both brothers' weight on the weakened grip. Viradha keeps
# walking until the pair turn him. Sita follows on foot.
const LEVER:=[Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN]
const GAIN:=[.461,.427,.386]
const SPAN:=[5.417,5.13,5.94]
var ground
var lean:=.0
var planted:=false
var w
var giant
var brother
var sita
var phase:="hold"
var time:=.0
var attack:=.0
var age:=.0
var hits:=0
var distance:=.0
var force:=.0
var step:=0
var stomp:=.0
var pull:=.0
var clamped:=false
var fallen:=false
var place:=Vector3.ZERO
var track:=Vector3.ZERO
var angle:=.0
var base:=Vector3.ZERO
var hold:=[.0,.0]
var marks:=[Vector3.ZERO,Vector3.ZERO]

func setup(a) -> void:
	w=a.w
	base=a.base
	giant=a.enemy.enemy
	brother=w.view.actors.lakshmana
	sita=w.view.actors.sita
	for id in ["guha","sita","rama","lakshmana"]:
		w.view.actors[id].walk_clearance=null

func reset(a) -> void:
	hits=a.count
	step=a.count
	time=.0
	age=.0
	stomp=.0
	ground=null
	w.props.pin_site=Vector3.INF
	distance=[.0,4.55,9.232][mini(2,step)]
	track=base+Vector3(-.841,.0,-15.191+distance)
	giant.rotation=Vector3.ZERO
	sita.position=track+Vector3(-2.717,.0,-3.711)
	hold=[1. if step>=1 else .0,1. if step>=2 else .0]
	phase="hold"
	fallen=false
	new_grip(a)
	pose(a,.0,true)

func new_grip(a) -> void:
	time=.0
	attack=.0
	clamped=false
	pull=.0
	force=.0
	a.cycle=.0
	a.show_for=.0
	phase="hold"
	lean=(.869 if cos(distance*1.789)>.0 else -.869) if step==2 else .0
	planted=step!=2

func input_target() -> Vector2:
	if phase=="foot":return ground.footing.limit_length(1.)
	if phase!="hold":return Vector2.ZERO
	if not planted:return Vector2(-signf(lean),.0)
	return LEVER[step]

func close_enough() -> bool:return phase!="foot" or ground.close()
func opening() -> bool:
	if phase=="foot":return ground.aligned() and time>=1.129
	return phase=="hold" and planted and pull>=.926

func prompt() -> String:
	if phase=="foot":return "Pin" if opening() else "Move in"
	if phase=="secured":return "Hold"
	if phase!="hold":return "Together"
	if not planted:return "Lean left" if lean>.0 else "Lean right"
	if opening():return "Break free" if step==2 else "Lock grip"
	return ["Pull right","Pull left","Bear down"][step]

func advice(a) -> String:
	if phase=="pin":return "Both grips break. Get clear."
	if phase=="foot":
		if opening():return "Keep his right arm down while Lakshmana takes the left."
		if ground.close():return "Hold your ground. Lakshmana is coming round."
		return "Move to his right wrist on the near side."
	if phase=="secured":return "He has stopped struggling. Listen."
	if phase=="hold" and not planted:return "Lean "+("left" if lean>.0 else "right")+" against his stride. Bring both arms level."
	if phase=="brace":return "Lakshmana has the left arm." if step==0 else "Now bring him down together."
	if phase=="recover":return "He shook you loose. Catch his wrist again."
	if opening():return "Both arms. Now!" if step==2 else "Hold the arm there. Lock your grip."
	if w.touch:
		return ["Pull the stick right to brace Lakshmana.","Pull left against the other wrist.","Pull down with both brothers."][step]
	return ["Hold %s to brace Lakshmana on the left arm."%w.key_label(KEY_D),"Hold %s to turn the other wrist."%w.key_label(KEY_A),"Hold %s to bring him to his knees."%w.key_label(KEY_S)][step]

func act(a) -> void:
	if phase=="foot":
		if not opening():
			a.note("Reach the wrist with your brother.",.477)
			return
		ground.start_press()
		phase="secured"
		a.count+=1
		a.hit_count+=1
		hits+=1
		time=.0
		w.foley.play("breath",-13.)
		return
	if phase!="hold":return
	if not opening():
		a.note("Lean into the pull before taking hold.",.397)
		return
	w.foley.play("breath",-11.)
	hits+=1
	a.count+=1
	a.hit_count+=1
	a.show_for=.0
	a.cycle=.0
	time=.0
	attack=.0
	pull=1.
	if step<2:
		hold[step]=1.
		phase="brace"
		w.impact("iron",-13.,.761+.103*step)
	else:
		phase="pin"
		place=track
		angle=giant.rotation.y
		w.impact("drum",-8.,.716)

func progress(a,dt:float) -> void:
	if phase=="hold":
		if not planted:
			lean=clampf(lean+dt*(a.input.x*1.437+signf(lean)*.189),-1.,1.)
			if absf(lean)<.163*clampf(float(w.director.profile.aim_assist),.76,1.32):
				planted=true
				lean=.0
				w.foley.play("leaves",-14.)
		var effort:float=a.input.dot(LEVER[step]) if planted else .0
		var grip:float=smoothstep(.117,.926,effort)
		var pressure:=.87+.136*sin(age*4.314)
		pull=clampf(pull+dt*(GAIN[step]*grip*pressure-(1.-grip)*(.34 if effort<-.23 else .047)),.0,1.)
		attack=clampf(time/(SPAN[step]+minf(2.613,a.attempts*.694)),.0,1.)
		a.cycle=attack
		if opening() and not clamped:
			clamped=true
			w.director.audio.effect("promise-arrival",-19.,.789)
		if attack>=1.:
			a.hurt()
			phase="recover"
			pull=.0
			time=.0
	elif phase=="brace" and time>.627:
		step+=1
		new_grip(a)
	elif phase=="recover" and time>1.:
		new_grip(a)
	force=lerpf(force,pull,1.-exp(-7.24*dt))

func march(a,dt:float) -> void:
	var speed:float=[2.146,1.837,1.265][step]*(1.-force*.35)
	distance=minf(14.446,distance+dt*speed)
	var lane:=distance/14.446
	var yaw:=.13*cos(lane*TAU)-.081
	var p:=Vector3(-.84+.716*sin(lane*TAU)+.753*lane,.0,-15.191+distance)
	track=base+p
	var turning:=float(hold[1]-hold[0])*.141+.318*lean
	giant.position=track
	giant.rotation=Vector3(.046*force,yaw+turning,.064*sin(age*3.77)+.039*turning+.192*lean)
	var moving:bool=distance<14.446
	var clip:String=giant.pace_clip if moving else giant.rest_clip
	giant.acting(clip,dt,distance*.618 if moving else age,w.clock,{},.0,"resolve",track+Vector3.BACK*7.,true)
	if moving and distance>stomp:
		stomp+=1.214
		w.impact("drum",-13.,.694+.052*sin(stomp))
		w.director.audio.effect("stone-step",-15.,.677)
	var wait:=track+Vector3(-2.881,.0,-3.416)
	var delta:Vector3=wait-sita.position
	sita.walk((delta*2.647).limit_length(3.317),dt,w.paths.LIMITS,w.clock)

func drop(dt:float) -> float:
	var kink:=smoothstep(.0,1.229,time)
	var loosen:=smoothstep(.08,.74,time)
	var lean:=smoothstep(.678,1.467,time)
	giant.position=place+Vector3(.0,.0,.523)*kink
	giant.rotation=Vector3(.196*kink,angle-.118*lean,-.071*lean)
	giant.acting(giant.rest_clip,dt,age,w.clock,{},.0,"loss",place+Vector3.BACK,true)
	w.props.family.body(giant).lower(kink,.51*lean,true,false)
	sita.acting(sita.rest_clip,dt,age,w.clock,{},.0,"alarm",giant.eye_position(),true)
	if kink>.9 and not fallen:
		fallen=true
		w.impact("drum",-6.,.48)
	return loosen

func pose(a,dt:float,instant:=false) -> void:
	var fall:=phase=="pin"
	var loosen:=.0
	if fall:loosen=drop(dt)
	else:march(a,dt)
	for j in 2:
		var actor=brother if j==0 else w.hero
		var clip:String="promise/Protect" if actor.player.has_animation("promise/Protect") else actor.rest_clip
		actor.acting(clip,dt,age,w.clock,{},.0,"resolve",giant.eye_position(),true)
		var side:=1. if j==0 else -1.
		var tension:float=force if j==step else .647*hold[j]+.147
		if step==2:tension+=force*.92+lean*side*.186
		if fall:tension=1.
		marks[j]=a.enemy.struggle.hold(w,giant,actor,side,age+j,minf(tension,1.),loosen)
		if loosen>.711:
			var settle:=sin(PI*smoothstep(.574,1.314,time))
			w.props.family.body(actor).lower(.371*settle,.481,false,false)
	a.focus=marks[step] if step<2 else (marks[0]+marks[1])*.5
	var knot:Vector3=giant.position+Vector3(.0,2.183,1.027)
	var swing:float=1.413 if step==0 else -1.29 if step==1 else .0
	var end:=smoothstep(.0,1.461,time) if fall else .0
	var eye:=knot+Vector3(swing+.347*sin(.641*age),.073,6.317+.691*end)
	knot.y-=.939*end
	w.view.frame(eye,knot,44.,dt,instant)
	for key in ["rama","lakshmana","sita","guha"]:w.view.sync_shadow(key)

func tick(a,dt:float) -> void:
	time+=a.warning(dt,attack) if phase=="hold" else dt
	age+=dt
	if phase=="pin" and time>1.532:
		phase="foot"
		time=.0
		ground=preload("res://mithila/space/dandaka/ground_pin.gd").new()
		ground.begin(a)
	if phase in ["foot","secured"]:
		ground.tick(a,dt,time,phase=="secured")
		if phase=="secured" and time>.948:
			phase="finish"
			a.finish()
		return
	progress(a,dt)
	if a.retrying<=.0:pose(a,dt)

func overlay(g,a) -> void:
	if phase in ["pin","secured"]:return
	if phase=="foot":
		ground.overlay(g,a)
		return
	for j in 2:
		if j!=step and step!=2 and hold[j]<1.:continue
		var wrist:Vector2=g.projected(marks[j])
		var point:=wrist+Vector2(52. if j==0 else -52.,54.)
		var towards:=point.direction_to(wrist)
		g.draw_line(point+towards*39.,wrist-towards*12.,g.INK,3.,true)
		g.draw_line(point+towards*39.,wrist-towards*12.,g.GOLD,1.2,true)
		var amount:float=pull if j==step or step==2 else hold[j]
		var ink:Color=g.MINT if amount>.926 else g.GOLD
		g.draw_arc(point,31.,.0,TAU,39,g.INK,7.,true)
		g.draw_arc(point,31.,-.5*PI,-.5*PI+TAU*maxf(.001,amount),39,ink,4.26,true)
		g.diamond(point,7.,ink,amount>.926)
		if j==step or step==2:g.draw_arc(point,39.,-.5*PI,-.5*PI+TAU*attack,39,Color("f68d5f"),3.42,true)
	if phase=="hold":
		var centre:=Vector2(g.size.x*.5,g.size.y-91.)
		if not planted:
			var way:=centre-Vector2(.0,56.)
			g.draw_line(way-Vector2(122.,.0),way+Vector2(122.,.0),g.INK,12.)
			g.draw_line(way-Vector2(23.,.0),way+Vector2(23.,.0),g.MINT,8.)
			g.diamond(way+Vector2(120.*lean,.0),12.,g.GOLD,true)
		g.arrow(input_target(),31.,centre,g.MINT if opening() else g.GOLD)
		if w.touch:g.piloting()
